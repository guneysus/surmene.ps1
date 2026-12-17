# Changelog

All notable changes to the `surmene` PowerShell module. The manifest's `ModuleVersion` is the single source of truth.

## 0.2.0

The ported command set — the functionality of the archived 0.0.6 module, reorganised as one theme per submodule.

**Added**

- Ten theme submodules behind one manifest: `git`, `fs`, `linux`, `env`, `text`, `net`, `dotnet`, `prompt`,
  `crypto`, `wrappers` — declared as `NestedModules`, with the root module reduced to load-time initialisation.
- **74 commands** exported, up from 2. Ported from 0.0.6: the git helpers and shorthands, filesystem and navigation,
  `.env` tooling, prompt styles, the wrapper mechanism, the crypto helpers, and the .NET/EF helpers.
- New commands: `Send-WakeOnLan` (completing the old `_drafts/send-wol-packets.ps1`), `Get-Solution`-family
  fixes, and the structure and documentation guard tests.
- `docs/COMMANDS.md` — the command index, grouped by the same ten themes as the code, so the layout and the
  documentation stay on one axis.
- `docs/MIGRATION.md` — the plan this release implements, with the full triage table.
- `PSScriptAnalyzerSettings.psd1`, `.github/workflows/ci.yml`, `CHANGELOG.md`, `LICENSE`.

**Changed — renames, old names kept as aliases**

| Was | Now |
|---|---|
| `Greet` | `Show-Greeting` (alias `Greet`) |
| `edit-profile` | `Edit-Profile` (alias `edit-profile`) |
| `set_minimal_prompt` | `Set-MinimalPrompt` (alias `minimal-prompt`) |
| `Get-Version` | `Get-PSVersionInfo` (alias `psversion`) |
| `Invoke-GitRewriteHistory_ResetAuthors` | `Reset-GitAuthors` (alias `git-reset-authors`) |
| `Invoke-SetGitLocalPersonalEmail` | `Set-GitPersonalEmail` (alias `git-set-personal`) |
| `Write-Module` | `New-PSModule` |
| `Get-FunctionModulePath` | `Get-CommandModule` |
| `Select-Emails` | `Select-Email` (alias `emails`) |
| `Get-ErrorsPerDay` | `Get-RecentErrors` (alias `errors-per-day`) |
| `Get-Model` | `Get-ComputerModel` |

**Fixed**

- `Resolve-EnvFilePath` returned an empty string instead of a path whenever `.env` existed as a dotfile, which on Linux
  is always: `Get-Item -LiteralPath` reports *Could not find item* for a hidden file even though `Test-Path` finds the
  same path, so the automatic `SURMENE_AUTO_ENV` import silently did nothing.
- `Get-GitLocalConfig` and `Get-GitGlobalConfig` both declared the alias `git-local-conf`; the global one is now
  `git-global-conf`.
- `Select-Emails` matched `<angle brackets>` rather than email addresses, so its documented behaviour never worked.
- `Open-Solutions` dot-sourced `.sln` files instead of opening them.
- `Start-Project` used a `**` glob that `Get-ChildItem -Path` does not expand, and its `-Build`/`-Restore` switches
  threw `Not Implemented`.
- `Switch-EnvFile` stored a file timestamp and called it a hash.
- `Invoke-XArgs` ran its command through `Invoke-Expression`; it now invokes with the call operator, so a piped value
  cannot become code.
- Windows assumptions removed: `;`-separated `PATH`, `\`-split paths, `Notepad++`, `x:/git`,
  `wmic`, `Get-WmiObject`, `Get-EventLog`, `Out-GridView`, `docker`.
- Load-time aliases that hijacked names the shell owns (`apt` → `winget`, `e` → `explorer`) are gone.

**Removed**

- `Get-Drives`, `signTool`, `Enter-PersonalFolder`, `Enter-DockerFolder`, `Remove-ZeroByteFiles`, and the
  `pakefile.ps1` build tasks (the pipeline replaces them). See `docs/MIGRATION.md` for the reasoning per command.

**Supersedes**

- 0.0.6, published to MyGet from the archived repository. Left published, marked superseded; this module is its
  successor.
