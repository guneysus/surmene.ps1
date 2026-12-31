# surmene next

**Unreleased** · tracks the integration branch · the manifest still reports `0.3.0` · [changes since v0.3.0](https://github.com/guneysus/surmene.ps1/compare/v0.3.0...main) · [from v0.3.0](v0.3.0.md)

This page is **the next release, before it has a number**. It is generated from the working tree rather than a published package — the one page here that is — and diffed against v0.3.0, so it answers what is in the module now that is not in the newest release. When a version is cut, the rows move out of `## Unreleased` in `CHANGELOG.md` into a dated heading, `vX.Y.Z.md` replaces this page, and this one returns to empty.

**14 commands** across 14 groups, with 7 aliases — 1 added since v0.3.0.

Change markers below are **relative to v0.3.0**:

| | Meaning |
| :-- | :-- |
| ✨ | new since v0.3.0, not in any release yet |
| 🔄 | changed since v0.3.0 |

## Commands, by group

Only what is new since the last release: what it added, then what it removed. What v0.3.0 already had and this keeps unchanged is not listed — the page is a release note, not an inventory. Sorted by the noun, so commands sharing one sit together — `Get-Foo` beside `Set-Foo`.

### Update-WinGetPackageByPrefix — `Update-WinGetPackageByPrefix`

| | Command | Alias | What it does |
| :-- | :-- | :-- | :-- |
| ✨ | `Update-WinGetPackageByPrefix` |  | _(no help published)_ |

## What has changed since v0.3.0

| Change | Command | Why |
| :-- | :-- | :-- |
| ✨ Added | `Update-WinGetPackageByPrefix` | Upgrade every installed WinGet package whose id starts with a prefix, listing what it found before it starts. The filter is an id prefix rather than a source or a name, so `Microsoft.` upgrades the Microsoft apps and leaves the rest alone. Windows only. |
| ❌ Removed | `67 commands` | The module was slimmed from 80 exported commands to 14. Every one of them survives, unexported, under `src/Private/`, so nothing is lost — the itemised list, by group, is in [`docs/releases/next.md`](docs/releases/next.md). |

**Also** — the layout moved to one function per file behind a `src/Public` / `src/Private` split, so a command's `NestedModules` theme file is gone and `surmene.psm1` is now a loader rather than a load-time initialiser — which retires the wrapper aliases and `Hide-Path`-style initialisation it used to perform. The 72 assertions covering the 67 kept commands were **moved, not deleted**, to `tests-disabled/`, which sits outside the path the runner is given so Pester cannot collect them; they are the tests that come back with a command promoted into `src/Public/`. The command index, both READMEs, the command count in `AGENTS.md`, the manifest's `Description` and its missing BOM, and three dead variables in the new WinGet command were brought into line with the new surface.

**Notes** — the 67 removals are one row rather than 67 because this is a change of direction, not 67 decisions: the module keeps what it reaches for and shelves the rest where it can be promoted back without being rewritten. The rows this section carried before — `Find-GitHistory` added, `Get-EmptyDirectory` added, `New-BranchName` updated with a `feature/` default and type switches — are all still true of the code and still tested; those commands are simply private now, and their tests are in `tests-disabled/`.
