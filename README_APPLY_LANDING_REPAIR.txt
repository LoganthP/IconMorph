# IconMorph premium landing + deployment repair

The branch `fix/serde-json-security-audit` contains this repair package, but it does
not itself contain the landing source changes. The security PR was already merged
into `main`; this script creates a separate branch for the actual landing repair.

## What the script changes

- Restores Tailwind v4, the seven existing theme palettes, typography and design
  tokens by adapting the desktop app stylesheet for the landing site.
- Preserves the existing premium glassmorphism hero and motion effects.
- Fixes the landing TypeScript/lint issues and passes the fetched release tag to
  the download section and footer so version labels stay synchronized.
- Corrects the landing source-build instructions.
- Adds a dedicated landing build to PR/push CI.
- Leaves the Tauri/Rust desktop engine, native icon adapters and installer
  configuration untouched.

## Apply on Windows

1. Download and extract this ZIP.
2. Make sure your local IconMorph clone is clean and up to date.
3. Run PowerShell:

   `powershell -ExecutionPolicy Bypass -File .\\apply-iconmorph-landing-repair.ps1 -RepoPath "C:\\path\\to\\IconMorph"`

The script fetches `origin/main`, creates `fix/premium-landing-release-sync`,
applies guarded changes, adapts the bundled theme stylesheet, runs `npm ci` and
`npm run build` in `landing`, checks the diff, then commits and pushes the new
branch. It stops rather than overwriting an existing branch or dirty working tree.

Open the PR printed by the script and wait for the new `landing` CI job to pass.
After merge, the existing `.github/workflows/pages.yml` deploys changes under
`landing/**` to GitHub Pages.

## Release status

The latest published desktop release remains **v0.2.1**. The merged `serde_json`
security fix is in source, but the v0.2.1 installers were built before that fix.
Do not describe those existing installers as rebuilt security-patched binaries.

After the landing repair is merged, prepare v0.2.2 by synchronizing the workspace,
Tauri and npm versions, updating the changelog, running the cross-platform CI
matrix, and creating the `v0.2.2` tag to trigger the existing release workflow.
Keep the GitHub release in draft until all expected assets and checksums exist.

CI compilation is not the same as a real installation test. Before declaring
platform support verified, perform real install/launch/uninstall tests on Windows
x64 and ARM64, macOS Intel and Apple Silicon, and supported Linux desktop
environments. Do not claim every local configuration is verified from compilation
alone.
