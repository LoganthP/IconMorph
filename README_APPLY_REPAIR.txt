# IconMorph consolidated repair

This package makes a narrowly scoped landing-page correction and changes the existing
Rust security-refresh workflow from a broad `cargo update` to a targeted update of
`serde_json` to 1.0.157, the first version that fixes all three advisories reported
by the current RustSec run.

## What the repair changes

- Removes the unused `OS_META` import and `osLabel` local in `landing/src/App.tsx`.
  The landing TypeScript config has `noUnusedLocals: true`.
- Makes `DownloadSection` accept the `version` prop already passed by `App.tsx`.
- Passes the live GitHub release tag to the footer and displays that tag in both
  download and footer sections.
- Corrects the source-build requirements from Rust 1.80 / Node 20 to Rust 1.89 /
  Node 22, matching the repository MSRV and Pages workflow.
- Changes the existing security-refresh workflow to run only:
  `cargo update -p serde_json --precise 1.0.157`
  This avoids upgrading the whole dependency graph unnecessarily.

## Exact audit findings from the failed CI log

Blocking vulnerabilities:
- RUSTSEC-2026-0650 — serde_json stack-overflow issue; patched in >=1.0.157.
- RUSTSEC-2026-0659 — serde_json invalid UTF-8 error-message / undefined behaviour issue;
  patched in >=1.0.156.
- RUSTSEC-2026-0649 — serde_json RawValue validation issue; patched in >=1.0.157.

The same log reports GLib 0.18.5 RUSTSEC-2024-0429 as an `unsound` informational
warning (fixed in GLib >=0.20.0), plus unmaintained-crate notices. RustSec's log
reports three vulnerabilities as the failing critical count. This package does not
silence the GLib warning or claim it has been fixed. A Tauri / GTK dependency-stack
upgrade should be planned and tested separately if the separate Security audit
continues to flag it.

## Apply on Windows

1. Extract this ZIP.
2. Ensure your local IconMorph clone has no uncommitted changes.
3. Open PowerShell and run:

   `powershell -ExecutionPolicy Bypass -File .\apply-iconmorph-repair.ps1 -RepoPath "C:\path\to\IconMorph"`

The script fetches `origin/main`, creates/switches to
`chore/security-deps-tauri-2-13`, applies the edits, runs `npm ci` and
`npm run build` in `landing`, then commits and pushes the branch.

It stops if the working tree is dirty, if expected source text differs, or if the
landing build fails. It does not alter Rust application source, native icon
adapters, installer configuration, release tags, or the main branch.

## After the script

The existing `.github/workflows/rust-security-refresh.yml` triggers on that branch.
It will perform the precise Cargo lockfile update, run RustSec, validate on Ubuntu,
Windows and macOS, and only commit the updated Cargo.lock if all required checks pass.

Then open a pull request from `chore/security-deps-tauri-2-13` to `main`.
After merge, the Pages workflow will deploy the corrected landing page. Do not create
a new desktop release until the security and platform checks are green.
