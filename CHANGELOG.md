# Changelog

All notable changes to the `surmene` PowerShell module. The manifest's `ModuleVersion` is the single source of truth, and
this file follows it: `tests/surmene.Tests.ps1` fails if the newest released heading does not match the manifest.

## How this file is kept

One table per release, listing what happened to each **command**:

| Change | Means |
|---|---|
| `Added` | a new command in the public surface |
| `Removed` | a command deleted from the public surface — the note says what replaced it, or why it was never worth its surface area |
| `Updated` | an existing command whose behaviour, help, parameters or alias changed |
| `Renamed` | the function changed name; the old name survives as an alias where muscle memory is worth keeping |

Aliases appear in the same row as their command, because the alias is part of the surface. Everything that is not a
command — a theme file, the manifest, the docs, the workflows — goes in the **Also** line under the table, and anything
needing more than a line of explanation goes in **Notes** below that, so the table stays skimmable without the reasoning
being lost.

Work in progress goes under `## Unreleased`; a release moves those rows into a new version heading dated with the day it
was published.

## Unreleased

| Change | Function | Note |
|---|---|---|

## 0.4.0 — 2026-12-31

| Change | Function | Note |
|---|---|---|
| Added | `Update-WinGetPackageByPrefix` | Upgrade every installed WinGet package whose id starts with a prefix, listing what it found before it starts. The filter is an id prefix rather than a source or a name, so `Microsoft.` upgrades the Microsoft apps and leaves the rest alone. Windows only. |
| Removed | 67 commands | The module was slimmed from 80 exported commands to 14. Every one of them survives, unexported, under `src/Private/`, so nothing is lost — the itemised list, by group, is in [`docs/releases/next.md`](docs/releases/next.md). |

**Also** — the layout moved to one function per file behind a `src/Public` / `src/Private` split, so a command's `NestedModules` theme file is gone and `surmene.psm1` is now a loader rather than a load-time initialiser — which retires the wrapper aliases and `Hide-Path`-style initialisation it used to perform. The 72 assertions covering the 67 kept commands were **moved, not deleted**, to `tests-disabled/`, which sits outside the path the runner is given so Pester cannot collect them; they are the tests that come back with a command promoted into `src/Public/`. The command index, both READMEs, the command count in `AGENTS.md`, the manifest's `Description` and its missing BOM, and three dead variables in the new WinGet command were brought into line with the new surface.

**Notes** — the 67 removals are one row rather than 67 because this is a change of direction, not 67 decisions: the module keeps what it reaches for and shelves the rest where it can be promoted back without being rewritten. The rows this section carried before — `Find-GitHistory` added, `Get-EmptyDirectory` added, `New-BranchName` updated with a `feature/` default and type switches — are all still true of the code and still tested; those commands are simply private now, and their tests are in `tests-disabled/`.

Release pages no longer list the commands a version carried over unchanged. The change table already excluded them; the group tables now do too, so a small release reads as what happened rather than as an inventory — `docs/COMMANDS.md` is the inventory, and a version's own package is its surface.

## 0.3.0 — 2026-12-17

The ssh theme: four commands covering the everyday parts of working with ssh, reviewed and promoted from the candidate
folder.

| Change | Function | Note |
|---|---|---|
| Added | `Get-SshConfigHosts` | List the hosts in an OpenSSH config with the settings that apply to each: a `Host *` block counts as defaults for the hosts rather than as a host, and a `Host a b` line as two hosts. `-Connect` resolves the host through `ssh` to report what really applies. |
| Added | `New-SshKeyPair` | Create a throwaway key pair under `~/.ssh/temp` with a name that cannot collide and permissions already correct. |
| Added | `Copy-SshId` | Install a local public key in a remote `authorized_keys`, resolving the host through `ssh -G`; safe to run twice, because a key already present is not appended again. |
| Added | `Set-SshKeyAcl` | Restrict a key file or folder to its owner, so OpenSSH accepts it — mode 600/700 on Unix, inherited access dropped on Windows. |

**Also** — `ssh.psm1` added as the eleventh theme, with `tests/ssh.Tests.ps1`; `ModuleVersion` → `0.3.0`; the manifest's
`Description`, `ReleaseNotes` and `FunctionsToExport` updated; the command index and the theme tables in both READMEs
gained their SSH rows; the candidate folder `_incubation/` was deleted, because promotion is a move rather than a copy.

**Notes** — the four commands arrived as candidates and were fixed before promotion, which is why none of it needs a row
of its own: the config and key defaults were built with backslashes, so on Linux the default key lookup found nothing and
would have created a directory literally named `.ssh`; reading the config no longer writes a sample file when none
exists, and copying a key no longer generates one — a `Get-` returns what it found, and a missing key is an error naming
`New-SshKeyPair`; `Get-SshConfigHosts` emits objects instead of a formatted table; `Set-SshKeyAcl` grants a folder
modify rather than read, since read-only prevented creating the key it had just made room for; and
`New-SshKeyPair -WhatIf` resolves its directory after asking, so a dry run does nothing instead of failing.

## 0.2.0 — 2026-12-17

The port: the functionality of the archived 0.0.6 module, reorganised as one theme per submodule behind a single
manifest.

| Change | Function | Note |
|---|---|---|
| Added | 74 commands across ten themes | `git`, `fs`, `linux`, `env`, `text`, `net`, `dotnet`, `prompt`, `crypto`, `wrappers` — declared as `NestedModules`, with the root module reduced to load-time initialisation. The per-command list is the triage table in `docs/MIGRATION.md`. |
| Added | `Send-WakeOnLan` (alias `wol`) | New, completing the old `_drafts/send-wol-packets.ps1`. |
| Renamed | `Greet` → `Show-Greeting` | Alias `Greet` kept. |
| Renamed | `edit-profile` → `Edit-Profile` | Alias `edit-profile` kept. |
| Renamed | `set_minimal_prompt` → `Set-MinimalPrompt` | Alias `minimal-prompt` kept. |
| Renamed | `Get-Version` → `Get-PSVersionInfo` | Alias `psversion` kept. |
| Renamed | `Invoke-GitRewriteHistory_ResetAuthors` → `Reset-GitAuthors` | Alias `git-reset-authors` kept. |
| Renamed | `Invoke-SetGitLocalPersonalEmail` → `Set-GitPersonalEmail` | Alias `git-set-personal` kept. |
| Renamed | `Write-Module` → `New-PSModule` | No alias: a module-scaffolding name that no habit depends on. |
| Renamed | `Get-FunctionModulePath` → `Get-CommandModule` | No alias. |
| Renamed | `Select-Emails` → `Select-Email` | Alias `emails` kept — and the matching itself was fixed, see below. |
| Renamed | `Get-ErrorsPerDay` → `Get-RecentErrors` | Alias `errors-per-day` kept. |
| Renamed | `Get-Model` → `Get-ComputerModel` | No alias. |
| Removed | `Get-Drives` | Windows-only drive enumeration with no equivalent worth carrying. |
| Removed | `signTool` | Signed-artifact helper tied to a Windows SDK install. |
| Removed | `Enter-PersonalFolder`, `Enter-DockerFolder` | Personal navigation shortcuts, replaced by `Invoke-Nav` and `Invoke-NavigateProjects`. |
| Removed | `Remove-ZeroByteFiles` | Routine enough to type when needed; not worth a permanent name in the surface. |
| Removed | the `pakefile.ps1` build tasks | The CI workflow replaces them. |
| Removed | the load-time aliases that hijacked names the shell owns | `apt` → `winget` and `e` → `explorer` are gone; a module has no business taking `apt`. |
| Updated | `Resolve-EnvFilePath` | Returned an empty string instead of a path whenever `.env` existed as a dotfile, which on Linux is always. |
| Updated | `Get-GitGlobalConfig` | Declared the same alias as `Get-GitLocalConfig`; the global one is now `git-global-conf`. |
| Updated | `Select-Email` | Matched `<angle brackets>` rather than email addresses, so its documented behaviour never worked. |
| Updated | `Open-Solutions` | Dot-sourced `.sln` files instead of opening them. |
| Updated | `Start-Project` | Used a `**` glob that `Get-ChildItem -Path` does not expand, and its `-Build`/`-Restore` switches threw `Not Implemented`. |
| Updated | `Switch-EnvFile` | Stored a file timestamp and called it a hash. |
| Updated | `Invoke-XArgs` | Ran its command through `Invoke-Expression`; it now invokes with the call operator, so a piped value cannot become code. |
| Updated | many commands | Windows assumptions removed: `;`-separated `PATH`, `\`-split paths, `Notepad++`, `x:/git`, `wmic`, `Get-WmiObject`, `Get-EventLog`, `Out-GridView`, `docker`. |

**Also** — ten theme submodules behind one manifest; `docs/COMMANDS.md`, the command index grouped on the same axis as
the code; `docs/MIGRATION.md`, the plan this release implements; `PSScriptAnalyzerSettings.psd1`,
`.github/workflows/ci.yml`, `CHANGELOG.md` and `LICENSE`; the structure and documentation guard tests.

**Notes** — `Resolve-EnvFilePath` is worth the paragraph it gets above: `Get-Item -LiteralPath` reports *Could not find
item* for a hidden file even though `Test-Path` finds the same path and returns nothing rather than throwing, so the
automatic `.env` import silently did nothing on Linux, where every `.env` is a dotfile.

## 0.0.1 – 0.0.6 — superseded

Published to MyGet from the archived repository (`github.com/guneysus/archive` → `repos/gitlab.com/guneysu/surmene`),
77 commands behind a prompt-focused manifest, with no tests and no CI. These predate this file, so there is no table for
them; the per-command mapping into 0.2.0 is the triage table in `docs/MIGRATION.md`. Left published, marked superseded:
0.2.0 is its successor, and it continues the same MyGet package.
