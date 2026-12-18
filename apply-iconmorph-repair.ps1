param(
  [Parameter(Mandatory = $true)]
  [string]$RepoPath
)

$ErrorActionPreference = "Stop"
$RepoPath = (Resolve-Path $RepoPath).Path
$Branch = "chore/security-deps-tauri-2-13"

function Git {
  param([string[]]$GitArgs)
  & git -C $RepoPath @GitArgs
  if ($LASTEXITCODE -ne 0) { throw "Git failed: git $($GitArgs -join ' ')" }
}
function Replace-Exactly {
  param([string]$Text, [string]$Old, [string]$New, [string]$Label)
  $count = ([regex]::Matches($Text, [regex]::Escape($Old))).Count
  if ($count -ne 1) { throw "Expected exactly one match for '$Label'; found $count. Stopping without committing." }
  return $Text.Replace($Old, $New)
}

if (!(Test-Path (Join-Path $RepoPath ".git"))) { throw "RepoPath is not a Git working tree." }
if (!(Test-Path (Join-Path $RepoPath "Cargo.lock"))) { throw "Cargo.lock not found at repository root." }
$dirty = & git -C $RepoPath status --porcelain
if ($LASTEXITCODE -ne 0) { throw "Could not inspect Git status." }
if ($dirty) { throw "Working tree is not clean. Commit or stash your existing work first; nothing was changed." }

Write-Host "Fetching origin/main..."
Git @("fetch", "origin", "main")

$branchExists = & git -C $RepoPath show-ref --verify --quiet "refs/heads/$Branch"
if ($LASTEXITCODE -eq 0) {
  Git @("switch", $Branch)
  $dirty = & git -C $RepoPath status --porcelain
  if ($dirty) { throw "Refresh branch has uncommitted changes. Stopping safely." }
  Git @("merge", "--ff-only", "origin/main")
} else {
  Git @("switch", "-c", $Branch, "origin/main")
}

$appPath = Join-Path $RepoPath "landing\src\App.tsx"
$downloadPath = Join-Path $RepoPath "landing\src\components\DownloadAndFaq.tsx"
$workflowPath = Join-Path $RepoPath ".github\workflows\rust-security-refresh.yml"

$app = Get-Content -Raw $appPath
$app = Replace-Exactly $app 'import { detectOs, OS_META, SITE_CONFIG } from "./config";' 'import { detectOs, SITE_CONFIG } from "./config";' "remove unused OS_META import"
if ($app.Contains("  const osLabel = OS_META[detectedOs].label;`r`n")) {
  $app = $app.Replace("  const osLabel = OS_META[detectedOs].label;`r`n", "")
} elseif ($app.Contains("  const osLabel = OS_META[detectedOs].label;`n")) {
  $app = $app.Replace("  const osLabel = OS_META[detectedOs].label;`n", "")
} else {
  throw "Could not find osLabel declaration; stopping for manual review."
}
if ($app.Contains("osLabel")) { throw "osLabel remains in App.tsx; stopping for manual review." }
$app = Replace-Exactly $app '<Footer showTop={showTop} />' '<Footer showTop={showTop} version={release.tag} />' "pass dynamic release version to footer"
Set-Content -Path $appPath -Value $app -NoNewline -Encoding utf8

$download = Get-Content -Raw $downloadPath
$download = Replace-Exactly $download 'export function DownloadSection({ detectedOs }: { detectedOs: OsKind }) {' 'export function DownloadSection({ detectedOs, version }: { detectedOs: OsKind; version: string }) {' "accept dynamic release version"
$download = Replace-Exactly $download '{SITE_CONFIG.version}' '{version}' "use dynamic version in download heading"
$download = Replace-Exactly $download 'export function Footer({ showTop }: { showTop: boolean }) {' 'export function Footer({ showTop, version }: { showTop: boolean; version: string }) {' "accept dynamic version in footer"
$download = Replace-Exactly $download '{SITE_CONFIG.version}' '{version}' "use dynamic version in footer"
$download = Replace-Exactly $download 'Rust 1.80+ · Node.js 20+' 'Rust 1.89+ · Node.js 22+' "correct source build requirements"
Set-Content -Path $downloadPath -Value $download -NoNewline -Encoding utf8

$workflow = Get-Content -Raw $workflowPath
$oldUpdate = "      - name: Update compatible dependencies`r`n        run: cargo update"
$newUpdate = "      - name: Update serde_json to the patched release`r`n        run: cargo update -p serde_json --precise 1.0.157"
if ($workflow.Contains($oldUpdate)) {
  $workflow = $workflow.Replace($oldUpdate, $newUpdate)
} else {
  $oldUpdate = "      - name: Update compatible dependencies`n        run: cargo update"
  $newUpdate = "      - name: Update serde_json to the patched release`n        run: cargo update -p serde_json --precise 1.0.157"
  if (!$workflow.Contains($oldUpdate)) { throw "Could not locate cargo update workflow step; stopping safely." }
  $workflow = $workflow.Replace($oldUpdate, $newUpdate)
}
Set-Content -Path $workflowPath -Value $workflow -NoNewline -Encoding utf8

Write-Host "Running landing-page production build..."
Push-Location (Join-Path $RepoPath "landing")
try {
  npm ci
  if ($LASTEXITCODE -ne 0) { throw "npm ci failed." }
  npm run build
  if ($LASTEXITCODE -ne 0) { throw "Landing production build failed. No commit was created." }
} finally { Pop-Location }

Git @("add", "landing/src/App.tsx", "landing/src/components/DownloadAndFaq.tsx", ".github/workflows/rust-security-refresh.yml")
Git @("commit", "-m", "fix: align landing release version and patch serde_json audit")
Git @("push", "-u", "origin", $Branch)

Write-Host ""
Write-Host "Pushed branch: $Branch"
Write-Host "The existing Rust security-refresh workflow will run the targeted serde_json update, RustSec audit, and Windows/macOS/Linux validation."
Write-Host "Open a PR after the workflow completes; do not merge if any required check fails."
