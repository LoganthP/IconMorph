param(
  [Parameter(Mandatory = $true)]
  [string]$RepoPath
)

$ErrorActionPreference = "Stop"
$RepoPath = (Resolve-Path $RepoPath).Path
$PatchPath = Join-Path $PSScriptRoot "Cargo.toml.patch"
$WorkflowSource = Join-Path $PSScriptRoot ".github\workflows\rust-security-refresh.yml"
$WorkflowDir = Join-Path $RepoPath ".github\workflows"
$WorkflowTarget = Join-Path $WorkflowDir "rust-security-refresh.yml"
$Branch = "chore/security-deps-tauri-2-13"

function Git {
  param([string[]]$GitArgs)
  & git -C $RepoPath @GitArgs
  if ($LASTEXITCODE -ne 0) { throw "Git command failed: git $($GitArgs -join ' ')" }
}

if (!(Test-Path (Join-Path $RepoPath ".git"))) { throw "RepoPath is not a Git working tree." }
if (!(Test-Path (Join-Path $RepoPath "Cargo.toml"))) { throw "Cargo.toml was not found in RepoPath." }
if (!(Test-Path $PatchPath)) { throw "Cargo.toml.patch is missing beside this script." }
if (!(Test-Path $WorkflowSource)) { throw "Workflow file is missing from the ZIP." }

$dirty = & git -C $RepoPath status --porcelain
if ($LASTEXITCODE -ne 0) { throw "Could not inspect Git status." }
if ($dirty) { throw "Your repository has uncommitted changes. Stopping safely; nothing was changed. Commit or stash them first." }

Write-Host "Fetching latest main..."
Git @("fetch", "origin", "main")

$branchExists = & git -C $RepoPath show-ref --verify --quiet "refs/heads/$Branch"
if ($LASTEXITCODE -eq 0) {
  Git @("switch", $Branch)
  $dirty = & git -C $RepoPath status --porcelain
  if ($dirty) { throw "The refresh branch has uncommitted changes. Stopping safely." }
} else {
  Git @("switch", "-c", $Branch, "origin/main")
}

$versionLine = Select-String -Path (Join-Path $RepoPath "Cargo.toml") -Pattern '^rust-version\s*=\s*"1\.92"$'
if (!$versionLine) {
  Push-Location $RepoPath
  try {
    & git apply $PatchPath
    if ($LASTEXITCODE -ne 0) { throw "Could not apply Cargo.toml.patch. No commit was made." }
  } finally { Pop-Location }
}

New-Item -ItemType Directory -Force -Path $WorkflowDir | Out-Null
Copy-Item -Force $WorkflowSource $WorkflowTarget

Git @("add", "Cargo.toml", ".github/workflows/rust-security-refresh.yml")
$staged = & git -C $RepoPath diff --cached --name-only
if ($LASTEXITCODE -ne 0) { throw "Could not inspect staged changes." }

if ($staged) {
  Git @("commit", "-m", "chore(deps): prepare Rust security refresh")
} else {
  Write-Host "Patch is already present on the refresh branch."
}

Git @("push", "-u", "origin", $Branch)
Write-Host ""
Write-Host "Pushed $Branch."
Write-Host "GitHub Actions will now update Cargo.lock, run RustSec, and validate Windows, macOS and Linux."
Write-Host "The workflow commits Cargo.lock only if audit and all platform checks pass."
