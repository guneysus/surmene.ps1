# Plan: rename MyGet NuGet package `surmene` → `surmene.ps1`

## Goal

The module published to the MyGet feed `guneysu` is currently the NuGet package `surmene` (versions 0.0.1–0.3.0). Rename the package id to `surmene.ps1` so consumers install with `Install-Module -Name surmene.ps1 -Repository guneysu`. The repo name `surmene.ps1` and folder `surmene/` stay unchanged.

## Constraints (from AGENTS.md and the guard tests)

- `surmene/surmene.psd1` is hand-written; never regenerate it (a `New-ModuleManifest` reinit would emit a new GUID and break the published module identity). `GUID` stays `d228f415-46aa-4d22-b5e0-942858b73f78`.
- `tests/surmene.Tests.ps1` pins `ModuleVersion` to `'0.3.0'` and requires the newest `## <version>` heading in CHANGELOG.md to equal the manifest version.
- Publishing happens only via `.github/workflows/release.yml` on a published release from `main` whose tag matches `ModuleVersion`. The tag and manifest must agree or the run fails without publishing.
- MyGet has two URL families; only `https://www.myget.org/feed/guneysu/package/nuget/<id>/<version>` works for a package page; `/F/.../package/nuget/...` 404s. The versionless page `.../package/nuget/surmene.ps1` also resolves and is what READMEs should link.

## Decisions

1. **Version: 0.4.0 (minor).** The install command changes for consumers, a breaking surface change; SemVer 0.x permits breaking changes in a minor release. Not a patch (not a fix), not major (module is pre-1.0).
2. **Package-id mechanism: add `ModuleName = 'surmene.ps1'` to `surmene/surmene.psd1`.** PowerShellGet derives the NuGet id from `ModuleName` when set; currently it falls back to the manifest base name `surmene`. Folder `surmene/` and file `surmene.psd1` stay as-is, so all `Import-Module ./surmene/surmene.psd1` references, CI, and tests keep working unchanged.
3. **Old package stays published.** `surmene` 0.0.1–0.3.0 remains on MyGet as the last release of the old id; `Install-Module -Name surmene` is frozen at 0.3.0. Document this in READMEs and CHANGELOG so consumers aren't surprised. MyGet versions are not deleted.
4. **`GUID` untouched.** Manifest identity is preserved; no manifest reinit.

## Risk and fallback

PowerShellGet publishes the nupkg with the folder as it exists on disk (`surmene/`), so installing id `surmene.ps1` may place `surmene/surmene.psd1` under `.../surmene.ps1/surmene/`, leaving `Import-Module surmene.ps1` unable to find `surmene.ps1.psd1` at the install root. Mitigation in validation below. Fallback: rename the folder and manifest to `surmene.ps1/surmene.ps1.psd1` and update every `surmene/surmene.psd1` path reference (tests/surmene.Tests.ps1 plus the per-theme tests, `.github/workflows/release.yml`, ci.yml, READMEs, AGENTS.md, BUILD.md).

## Files to change

| File | Change |
|------|--------|
| `surmene/surmene.psd1` | Add `ModuleName = 'surmene.ps1'`; bump `ModuleVersion` to `'0.4.0'`; update `ReleaseNotes` to mention the package rename |
| `.github/workflows/release.yml` | Step name; summary URL `.../package/nuget/surmene/$env:VERSION` → `surmene.ps1`; `Install-Module -Name surmene` → `surmene.ps1` in the release-body install section |
| `README.md` | `Install-Module -Name surmene` → `surmene.ps1`; rewrite the "Package on MyGet" paragraph: old `surmene` package stays at 0.3.0, new releases are `surmene.ps1` |
| `docs/README.md` | Same changes as README.md (links stay relative; the MyGet link is absolute so only the id changes) |
| `docs/BUILD.md` | Package-URL reference (line ~101); publishing example's module name mention (line ~141) |
| `CHANGELOG.md` | Add an Unreleased table row: `| Renamed | NuGet package `surmene` → `surmene.ps1` | ... |` (second cell starts with a backtick so the changelog guard regex accepts `Renamed`); add an Also/Notes line that the manifest gained `ModuleName` and the feed now ships the package as `surmene.ps1`, old `surmene` 0.3.0 left as superseded |
| `tests/surmene.Tests.ps1` | Version pin `'0.3.0'` → `'0.4.0'` (line 35). GUID assertion unchanged |
| `AGENTS.md` | Release example `--title "surmene 0.3.0"` → `"surmene.ps1 0.4.0"`; update the line about the `.ps1` suffix avoiding collision with the `surmene` NuGet package (module and package now share the name `surmene.ps1`) |

Not changed (no package-id references, or history): `docs/COMMANDS.md`, `docs/MIGRATION.md`, `docs/_config.yml`, `ci.yml`, theme submodules, per-theme tests.

## Release procedure (after edits)

1. Commit and push to `main`; CI (lint + tests) must go green.
2. Create release from `main`: `gh release create v0.4.0 --repo guneysus/surmene.ps1 --target main --title "surmene.ps1 0.4.0" --generate-notes`
3. `release.yml` publishes `surmene.ps1` 0.4.0 as a new package on MyGet feed `guneysu` (old `surmene` package untouched) and links the package page in the release body.
4. Verify on the feed: `https://www.myget.org/feed/guneysu/package/nuget/surmene.ps1/0.4.0` resolves.

## Validation

- `Test-ModuleManifest ./surmene/surmene.psd1` → Name `surmene.ps1`, Version 0.4.0, GUID unchanged.
- `Invoke-ScriptAnalyzer -Path ./surmene -Recurse -Settings ./PSScriptAnalyzerSettings.psd1 -EnableExit` clean.
- Full Pester suite as one `Invoke-Pester -Path ./tests` call: green (changelog guard: newest heading `0.4.0` == manifest).
- Release workflow dry-run: `gh workflow run release.yml -f dry_run=true -f version=0.4.0` — builds and validates the package with the new id, pushes nothing. Requires `gh` auth (ask item).
- Post-publish consumer check: fresh `pwsh`, `Register-PSRepository -Name guneysu ...`, `Install-Module -Name surmene.ps1 -Repository guneysu -Scope CurrentUser`, `Import-Module surmene.ps1`, `Get-Module surmene.ps1` → Name `surmene.ps1`. If import fails, apply the folder-rename fallback.

## Out of scope

PowerShell Gallery publish (mentioned as future work in BUILD.md/ci.yml); deleting the old `surmene` package from MyGet; renaming the repo or folder.
