# IconMorph premium landing + deployment repair

This is a guarded patch for the IconMorph repository. It preserves the Tauri/Rust
desktop engine, native icon adapters, app window configuration and installer
configuration. It only repairs the landing site, its release labels and CI coverage.

## What it fixes

1. Repairs the three TypeScript errors recorded in the failed GitHub Pages build:
   - removes the unsupported `Github` import from `lucide-react` and uses the
     repository's own `GitHubIcon` SVG;
   - removes the unused `osLabel`;
   - makes `DownloadSection` accept the `version` prop already passed by `App.tsx`.
2. Makes the download section and footer use the same live GitHub latest-release tag
   already fetched by the hero, instead of hardcoding an old release version.
3. Corrects the source-build instructions to use `npm ci`, Node 22+, Rust 1.89+,
   and run from the repository root.
4. Restores the missing landing Tailwind/theme foundation by adapting the existing
   desktop app stylesheet (fonts, seven theme palettes, design tokens, Tailwind v4
   theme mapping, and shared component styles) for the landing page. It preserves
   the premium hero glassmorphism and animation CSS already in `landing/src/index.css`.
   The landing page remains vertically scrollable and text-selectable.
5. Adds a dedicated `landing` CI job so future PRs cannot merge a broken Pages build.
   The existing `pages.yml` already deploys when `landing/**` changes on `main`.

## Apply (Windows PowerShell)

1. Extract this ZIP.
2. Make sure your IconMorph clone has no uncommitted changes.
3. Run:

   `powershell -ExecutionPolicy Bypass -File .\apply-iconmorph-landing-repair.ps1 -RepoPath "C:\path\to\IconMorph"`

The script:
- fetches the latest `origin/main`;
- creates `fix/premium-landing-release-sync`;
- applies guarded exact edits and stops if source text differs;
- runs `npm ci` and `npm run build` in `landing`;
- checks `git diff --check`;
- commits and pushes the new branch.

It does not commit to `main`, change the Rust engine, or create/publish a desktop release.

## After pushing

Open the PR link printed by the script. Wait for all checks, including the new
`landing` job, to pass. Merge only after they are green. Because this PR changes
`landing/**`, the existing GitHub Pages workflow should then build and deploy the
site from `main`.

## Desktop release and installer validation

The current published desktop release remains **v0.2.1**. The merged `serde_json`
security fix is in the source tree, but the existing v0.2.1 installers were built
before that fix and must not be represented as rebuilt security-patched binaries.

After the landing PR is merged, prepare a new patch release (proposed **v0.2.2**):
bump the workspace/Tauri/root package versions together, update the changelog,
run the full CI matrix, then create the `v0.2.2` tag to trigger the existing
cross-platform release workflow. Keep the GitHub release as a draft until its
Windows, macOS and Linux assets are present and checksums are generated.

CI compilation is not the same as a real installation test. Before publishing the
draft, test Windows x64 installer install/launch/uninstall on a Windows machine;
test ARM64 on native ARM64 Windows hardware; test macOS Intel and Apple Silicon
on their respective machines; and test Linux AppImage, DEB and RPM on supported
desktop environments. Do not claim every local configuration is verified based
only on successful compilation.
