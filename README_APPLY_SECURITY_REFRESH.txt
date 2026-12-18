# IconMorph Rust security refresh

This is an isolated, guarded update for the Rust dependency audit failures.

## Exact findings from the failed GitHub audit

- `serde_json 1.0.154` had three RustSec advisories; the audit report lists
  `>=1.0.157` as patched.
- `glib 0.18.5` triggered RUSTSEC-2024-0429. The patched GLib version is
  `>=0.20.0`.
- The current Tauri release line has a GTK 0.19 / GLib 0.20 update and raises
  the Rust MSRV to 1.92. This is the supported route to remove the old Linux
  GTK dependency chain, instead of hiding the advisory.

## Easiest application (Windows PowerShell)

1. Extract this ZIP anywhere.
2. Open PowerShell.
3. Run the script, replacing the path with your local IconMorph folder:

   `powershell -ExecutionPolicy Bypass -File .\apply-security-refresh.ps1 -RepoPath "C:\path\to\IconMorph"`

The script:
- checks that the repository is clean (it stops rather than overwrite local work);
- fetches `origin/main`;
- creates/switches to `chore/security-deps-tauri-2-13`;
- updates the workspace MSRV to 1.92;
- installs a branch-scoped GitHub Actions workflow;
- commits and pushes the branch.

You must already have Git installed and GitHub push authentication configured.

## What GitHub Actions then does

1. Runs `cargo update` to resolve current compatible versions (including the patched
   serde_json and the Tauri GTK/GLib dependency chain).
2. Runs RustSec audit.
3. Builds/tests on Ubuntu, Windows and macOS using the generated candidate lockfile.
4. Commits Cargo.lock to the refresh branch only if the audit and all three OS checks pass.

If audit or any platform validation fails, it stops without committing the candidate
lockfile. Review the workflow logs; do not suppress advisories to force a green badge.

## Scope

No React files, Rust application source, Tauri commands, native icon adapters,
database schema, installer configuration or release tags are modified. Prebuilt
end users do not need Rust 1.92; that MSRV applies to building IconMorph from source.
After the branch passes, open a PR to `main` and let the normal CI run before merging.
