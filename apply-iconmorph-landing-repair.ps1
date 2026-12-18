param(
  [Parameter(Mandatory = $true)]
  [string]$RepoPath
)

$ErrorActionPreference = "Stop"
$Branch = "fix/premium-landing-release-sync"

function Git {
  param([string[]]$GitArgs)
  & git -C $RepoPath @GitArgs
  if ($LASTEXITCODE -ne 0) { throw "Git failed: git $($GitArgs -join ' ')" }
}

function Replace-Exactly {
  param(
    [string]$Text,
    [string]$Old,
    [string]$New,
    [string]$Label,
    [int]$Expected = 1
  )
  $count = ([regex]::Matches($Text, [regex]::Escape($Old))).Count
  if ($count -ne $Expected) {
    throw "Expected $Expected match(es) for '$Label'; found $count. Stopping without committing."
  }
  return $Text.Replace($Old, $New)
}

$RepoPath = (Resolve-Path $RepoPath).Path
if (!(Test-Path (Join-Path $RepoPath ".git"))) { throw "RepoPath is not a Git working tree." }

$dirty = & git -C $RepoPath status --porcelain
if ($LASTEXITCODE -ne 0) { throw "Could not inspect Git status." }
if ($dirty) { throw "Working tree is not clean. Commit or stash existing work first; nothing was changed." }

Write-Host "Fetching latest main..."
Git @("fetch", "origin", "main")

$localBranch = & git -C $RepoPath branch --list $Branch
if ($localBranch) { throw "Branch '$Branch' already exists locally. Rename/remove it after checking its contents, then rerun." }

$remoteBranch = & git -C $RepoPath ls-remote --heads origin $Branch
if ($remoteBranch) { throw "Branch '$Branch' already exists on origin. Inspect it before rerunning." }

Git @("switch", "-c", $Branch, "origin/main")

$appPath = Join-Path $RepoPath "landing\src\App.tsx"
$downloadPath = Join-Path $RepoPath "landing\src\components\DownloadAndFaq.tsx"
$configPath = Join-Path $RepoPath "landing\src\config.ts"
$mainPath = Join-Path $RepoPath "landing\src\main.tsx"
$landingCssPath = Join-Path $RepoPath "landing\src\index.css"
$baseCssPath = Join-Path $RepoPath "landing\src\base.css"
$ciPath = Join-Path $RepoPath ".github\workflows\ci.yml"
$desktopCssPath = Join-Path $RepoPath "src\index.css"

foreach ($path in @($appPath,$downloadPath,$configPath,$mainPath,$landingCssPath,$ciPath,$desktopCssPath)) {
  if (!(Test-Path $path)) { throw "Required source file not found: $path" }
}

# 1) Repair the exact TypeScript errors recorded by the failed Pages build.
$app = Get-Content -Raw $appPath
$app = Replace-Exactly $app `
  'import { Download, ShieldCheck, Sparkles, ArrowUpRight, Github, WandSparkles } from "lucide-react";' `
  'import { Download, ShieldCheck, Sparkles, ArrowUpRight, WandSparkles } from "lucide-react";' `
  "remove unsupported lucide Github export"
$app = Replace-Exactly $app `
  'import { detectOs, OS_META, SITE_CONFIG } from "./config";' `
  'import { detectOs, SITE_CONFIG } from "./config";' `
  "remove unused OS_META import"
$app = Replace-Exactly $app `
  '  const osLabel = OS_META[detectedOs].label;' `
  '' `
  "remove unused osLabel"
# Use the repository's own inline GitHub mark instead of an unavailable Lucide export.
$anchor = 'import { DownloadSection, FaqSection, Footer } from "./components/DownloadAndFaq";'
$app = Replace-Exactly $app $anchor ($anchor + "`nimport { GitHubIcon } from ""./components/Logo"";") "add local GitHub mark"
$app = Replace-Exactly $app '<Github className="size-4" aria-hidden="true" />' '<GitHubIcon className="size-4" />' "replace unsupported Github JSX"
$app = Replace-Exactly $app '<Footer showTop={showTop} />' '<Footer showTop={showTop} version={release.tag} />' "pass dynamic release version to footer"
Set-Content -Path $appPath -Value $app -NoNewline -Encoding utf8

# 2) Make download and footer version labels use the live GitHub release tag.
$download = Get-Content -Raw $downloadPath
$download = Replace-Exactly $download `
  'export function DownloadSection({ detectedOs }: { detectedOs: OsKind }) {' `
  'export function DownloadSection({ detectedOs, version }: { detectedOs: OsKind; version: string }) {' `
  "accept dynamic release version in download section"
$download = Replace-Exactly $download `
  'export function Footer({ showTop }: { showTop: boolean }) {' `
  'export function Footer({ showTop, version }: { showTop: boolean; version: string }) {' `
  "accept dynamic release version in footer"
$download = Replace-Exactly $download '{SITE_CONFIG.version}' '{version}' "replace hardcoded version labels" 2
$download = Replace-Exactly $download `
  'Rust 1.80+ · Node.js 20+' `
  'Rust 1.89+ · Node.js 22+ · run from repository root' `
  "correct source build requirements"
Set-Content -Path $downloadPath -Value $download -NoNewline -Encoding utf8

# 3) Make the source build command match the root Tauri project and lockfile.
$config = Get-Content -Raw $configPath
$config = Replace-Exactly $config `
  'buildCommand: "npm install && npm run tauri build",' `
  'buildCommand: "npm ci && npm run tauri build",' `
  "use reproducible root npm ci build command"
Set-Content -Path $configPath -Value $config -NoNewline -Encoding utf8

# 4) Restore the landing page's missing Tailwind/theme foundation by reusing the
#    desktop app's existing, tested design tokens and fonts. Adapt only source paths
#    and page scrolling; do not touch the desktop app stylesheet.
$base = Get-Content -Raw $desktopCssPath
$base = Replace-Exactly $base '@source "../src";' '@source "./";' "point Tailwind at landing React source"
if (!$base.Contains('@source "../index.html";')) {
  $base = $base.Replace('@source "./";', '@source "./";' + "`n" + '@source "../index.html";')
}
$base = Replace-Exactly $base `
  'html, body, #root { height: 100%; }' `
  ("html { min-height: 100%; scroll-behavior: smooth; }" + "`n" + "body, #root { min-height: 100%; }") `
  "allow a naturally scrolling marketing page"
$base = Replace-Exactly $base 'url("./assets/fonts/' 'url("../../src/assets/fonts/' "rebase bundled font URLs for landing stylesheet" 3
$base = Replace-Exactly $base '  overflow: hidden;' '  overflow-x: hidden;' "allow vertical page scrolling"
$base = Replace-Exactly $base '  user-select: none;' '  user-select: auto;' "restore normal website text selection"
Set-Content -Path $baseCssPath -Value $base -NoNewline -Encoding utf8

$main = Get-Content -Raw $mainPath
$main = Replace-Exactly $main 'import "./index.css";' ('import "./base.css";' + "`n" + 'import "./index.css";') "load Tailwind theme foundation before landing effects"
Set-Content -Path $mainPath -Value $main -NoNewline -Encoding utf8

# 5) Make the landing build a required CI check on PRs and pushes.
$ci = Get-Content -Raw $ciPath
$landingJob = @'
jobs:
  landing:
    name: landing
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: 22
          cache: npm
          cache-dependency-path: landing/package-lock.json
      - run: npm ci
        working-directory: landing
      - run: npm run build
        working-directory: landing

  frontend:
'@
$pattern = '(?m)^jobs:\r?\n  frontend:'
$matches = [regex]::Matches($ci, $pattern)
if ($matches.Count -ne 1) { throw "Could not uniquely locate jobs/frontend in CI workflow; stopping safely." }
$ci = [regex]::Replace($ci, $pattern, [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $landingJob }, 1)
Set-Content -Path $ciPath -Value $ci -NoNewline -Encoding utf8

Write-Host "Running the landing production build..."
Push-Location (Join-Path $RepoPath "landing")
try {
  npm ci
  if ($LASTEXITCODE -ne 0) { throw "landing npm ci failed." }
  npm run build
  if ($LASTEXITCODE -ne 0) { throw "Landing TypeScript/Vite production build failed. No commit was created." }
} finally {
  Pop-Location
}

Write-Host "Checking patch whitespace..."
Git @("diff", "--check")
Git @("add", "landing/src/App.tsx", "landing/src/components/DownloadAndFaq.tsx", "landing/src/config.ts", "landing/src/main.tsx", "landing/src/base.css", ".github/workflows/ci.yml")
Git @("commit", "-m", "fix(landing): restore premium theme and sync release version")
Git @("push", "-u", "origin", $Branch)

Write-Host ""
Write-Host "Pushed branch: $Branch"
Write-Host "Open a pull request into main:"
Write-Host "https://github.com/LoganthP/IconMorph/compare/main...$Branch?expand=1"
Write-Host "The PR CI now includes a dedicated landing build. After merge, pages.yml will deploy because landing files changed."
