# IconMorph landing-page build fix

This ZIP contains a minimal source patch for the current `main` branch of
https://github.com/LoganthP/IconMorph

## What it fixes
1. Removes the unused `OS_META` import and `osLabel` variable from
   `landing/src/App.tsx` (the landing TypeScript config enables `noUnusedLocals`).
2. Makes `DownloadSection` accept the `version` prop already passed by `App.tsx`.
3. Displays the live release version passed from `App.tsx` in the Download section,
   rather than the static fallback version.

## Apply
1. Download and extract this ZIP.
2. Open a terminal at the IconMorph repository root.
3. Apply `IconMorph_Landing_Build_Fix.patch` with Git:

   `git apply IconMorph_Landing_Build_Fix.patch`

   If your patch file is outside the repository root, pass its full path.
4. Verify locally:

   `cd landing`
   `npm ci`
   `npm run build`

5. Return to the repository root, review the diff, then commit and push:

   `git diff`
   `git add landing/src/App.tsx landing/src/components/DownloadAndFaq.tsx`
   `git commit -m "Fix landing page release version build"`
   `git push origin main`

## Scope / safety
- This patch changes only the landing-page TypeScript files listed above.
- It does not modify Rust/Tauri core functionality, installer configuration,
  application behavior, app icons, release assets, or existing installers.
- It does not claim cross-platform installer execution has been tested.
- Keep your existing local changes; inspect `git status` before applying.
