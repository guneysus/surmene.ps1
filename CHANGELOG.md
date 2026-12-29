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
| Added | `Find-GitHistory` | Search history, not the working tree, for a text pattern across commits, optionally limited to a pathspec such as `*.cs`. Emits one object per matching commit with its sha, date, author and subject, so the result can be filtered and sorted rather than read off a screen. |
| Added | `Get-EmptyDirectory` | List the directories that hold nothing, as objects that can be piped, filtered and sorted. Hidden entries count as content, so a directory holding only a `.gitignore` is not reported as empty; `-EmptyOfFiles` matches the wider thing, a tree with no files anywhere inside it. |
| Updated | `New-BranchName` | The prefix now defaults to `feature/` where it previously produced a bare slug, and `-Bug`, `-Hotfix`, `-Chore`, `-Docs`, `-Refactor` and `-Test` select `bugfix/`, `hotfix/`, `chore/`, `docs/`, `refactor/` and `test/` in its place. A type switch leads and the issue key follows it, so `-Bug 'PICR-390 fix the flaky test'` gives `bugfix/PICR-390-fix-the-flaky-test`; an issue key with no switch keeps the shape it had. |

**Also** - `fs.psm1` and `git.psm1` each gained a command, the manifest's `FunctionsToExport` was extended, and the command index, `tests/fs.Tests.ps1`, `tests/git.Tests.ps1` and the command count in `AGENTS.md` were updated to match. `ModuleVersion` is unchanged: this is work in progress, and the release that carries it moves these rows into a version of its own. `docs/releases/` also gained a page per released version, generated from the published package, and `docs/releases/next.md` for this release, generated from the working tree. `New-BranchName`'s new default is carried through its help, its tests in `tests/git.Tests.ps1` and its command-index row, with `docs/command-usage.md` and `docs/releases/next.md` regenerated for it.

**Notes** — `Find-GitHistory` runs git's `-G`, so a commit matches when a line added or removed in its diff matches the pattern: the answer is the change itself rather than the file's content today, which is what separates it from grepping the working tree. A pathspec is passed through unchanged, so `-Path '*.cs'` means what git means by it. Its own test had to be fixed after the fact — the negative assertion wrote the pattern it was searching for as a literal in its own file, so from the commit that added the test `git log -G` found that literal there and the assertion matched the commit introducing it. The pattern is now built at run time, so it cannot appear in any commit, and the suite is re-run after the commit rather than before it.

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
