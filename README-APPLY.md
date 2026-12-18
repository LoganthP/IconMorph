# IconMorph landing refresh patch

## Included
- `landing/src/App.tsx`: premium glassmorphism hero, layered atmospheric lighting,
  restrained float motion, stronger product story and a live GitHub latest-release
  lookup (with the current configured version as a safe fallback).
- `landing/src/index.css`: append-only hero styles. Keep all existing CSS.

## Apply safely
1. Create a branch from the latest `main`.
2. Replace `landing/src/App.tsx` with the included file.
3. Append the included CSS block to the END of your existing `landing/src/index.css`.
4. Apply the included `DownloadAndFaq.version.patch` from the repository root:
   `git apply DownloadAndFaq.version.patch`
5. Run:
   `cd landing && npm ci && npm run build`
6. Open a PR, wait for CI, review the preview/build, then merge to `main`. The existing
   `pages.yml` workflow deploys changes under `landing/**` to GitHub Pages.
7. Verify the live URL in a fresh browser session and inspect mobile, desktop, keyboard
   navigation and reduced-motion behavior.

## Important release safeguards
- This patch does not modify `src/`, `src-tauri/`, `crates/`, native adapters, lockfiles,
  application version, or installer configuration.
- Do not create a new desktop release merely for a website redesign.
- The current published desktop release is v0.2.1. Create a new desktop tag only after
  the release workflow passes and the generated packages are installed and launched on
  their target operating systems.
- GitHub release API lookup is rate-limited; the UI retains its configured fallback.
- No unsigned installer can guarantee a warning-free Windows SmartScreen experience.
  Authenticode signing with a trusted certificate is a separate release requirement.
