# IconMorph branded Windows installer patch

This patch changes only Tauri's Windows NSIS installer branding. It does not modify
the React UI, Tauri commands, Rust crates, icon-generation engine, database, native
platform adapters, or existing application icon assets.

## Apply

1. Extract this ZIP into the root of your existing `LoganthP/IconMorph` checkout.
2. Allow the included `src-tauri/tauri.conf.json` to replace the current file.
3. Keep the existing `src-tauri/icons/icon.ico` and `assets/brand/mark.svg` files.
   The installer uses the existing IconMorph app icon and the supplied branded
   header/sidebar artwork, built around the existing mascot mark.
4. Build the Windows NSIS installer:

   ```powershell
   npm ci
   npm run tauri build -- --bundles nsis
   ```

5. Find the generated installer under:

   `src-tauri/target/release/bundle/nsis/`

## What changes

- IconMorph-branded NSIS setup wizard header and welcome/finish artwork.
- Existing IconMorph `.ico` used for installer and uninstaller identity.
- Current-user installation remains the default (no admin prompt for a normal
  per-user install).
- Start Menu shortcut is grouped under `IconMorph`.
- English installer UI and LZMA compression.
- Uninstaller receives matching branding.

The existing release workflow already builds Tauri Windows bundles. No change to
the core application or release workflow is required for this branding patch.
The Windows `.exe` NSIS installer is the wizard-style installer shown in the
reference recording. MSI packaging remains available in the existing release
workflow.

## Validation

Before publishing a release, run the project's existing checks and build the
NSIS target on Windows. Then test install, launch, Start Menu shortcut, upgrade,
uninstall, and reinstall on a clean Windows account. Also verify that a native
folder icon applied by IconMorph remains applied after the app is closed.
