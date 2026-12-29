# Command usage — 80 exported commands

Measured 2026-12-29. **Repository evidence only: no invocation history was supplied.**

PSReadLine records what is typed, and that is the only real usage record PowerShell keeps. Where it cannot be
read — as on the machine that generated this report — **every verdict below that is not a structural defect is
a statement about the repository, not about usage.** Most commands in this module are typed at a prompt and
called by nothing, so `eliminate?` reads *"nothing in this repository names it"* and **not** *"nobody uses
it"*. Pass `-History <path>` to settle it.

| Verdict | Commands | Meaning |
| :-- | ---: | :-- |
| defect | 0 | dead by construction — fix, not a judgement call |
| eliminate? | 0 | nothing in this repository names it |
| focus | 8 | referenced, but costly to change, undocumented or untested |
| keep | 72 | referenced, and no focus signal above the threshold |

**34 of 80 commands are named nowhere in `tests/`**, and one unwrapped signal is mostly
that on its own - which is why `focus` above needs 2. Single-signal rows are in the CSV.

## Structural findings

- **PATH shadowing**: `dotenv -> /var/home/ahmed/.hermes/installs/66737cebb3666abe/environments/e4f1d98506494945b719e65a763a102b/venv/bin/dotenv` — importing the module takes this name
- **PATH shadowing**: `gs -> /usr/sbin/gs` — importing the module takes this name
- **PATH shadowing**: `touch -> /usr/sbin/touch` — importing the module takes this name
- **PATH shadowing**: `xargs -> /usr/sbin/xargs` — importing the module takes this name

## Worth focusing

Referenced, so they are earning their place, but they carry 2 or more signals: 6+ branch points, 5+ parameters, 60+ lines, placeholder help, or no test. Ranked by how many signals fired.

| Command | Alias | Theme | Refs | Boiler | Callers | Tests | Params | Branch | Lines | Help | Score | Why |
| :-- | :-- | :-- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :-- | ---: | :-- |
| `New-SshKeyPair` |  | ssh.psm1 | 17 | 7 | 0 | 9 | 6 | 11 | 99 | present | 3 | 11 branch points; 6 parameters; 99 lines |
| `New-BranchName` | branch-name | git.psm1 | 25 | 21 | 0 | 11 | 8 | 6 | 68 | present | 3 | 6 branch points; 8 parameters; 68 lines |
| `Get-SshConfigHosts` |  | ssh.psm1 | 15 | 6 | 0 | 9 | 2 | 25 | 96 | present | 2 | 25 branch points; 96 lines |
| `Copy-SshId` |  | ssh.psm1 | 13 | 5 | 0 | 6 | 3 | 20 | 108 | present | 2 | 20 branch points; 108 lines |
| `Invoke-Clone` | clone | git.psm1 | 14 | 23 | 0 | 0 | 2 | 6 | 43 | present | 2 | 6 branch points; untested |
| `gd` |  | git.psm1 | 4 | 9 | 0 | 0 | 0 | 0 | 1 | placeholder | 2 | placeholder help; untested |
| `gpull` |  | git.psm1 | 3 | 9 | 0 | 0 | 0 | 0 | 1 | placeholder | 2 | placeholder help; untested |
| `gs` |  | git.psm1 | 7 | 9 | 0 | 0 | 0 | 0 | 1 | placeholder | 2 | placeholder help; untested |

## Keep

72 commands: referenced, tested, help present, unremarkable complexity. Full evidence in the CSV.

`..`, `...`, `....`, `.....`, `Edit-GitGlobalConfig`, `Edit-GitLocalConfig`, `Edit-Profile`, `Find-DbContexts`, `Find-GitHistory`, `Format-Lower`, `Format-Upper`, `gaa`, `gco`, `gds`, `Get-AesEncrypted`, `Get-BootTime`, `Get-CloneCommand`, `Get-CommandModule`, `Get-ComputerModel`, `Get-Definition`, `Get-EmptyDirectory`, `Get-Functions`, `Get-GitDirectory`, `Get-GitGlobalConfig`, `Get-GitLocalConfig`, `Get-Key`, `Get-LoadedAssemblies`, `Get-MagicBytes`, `Get-MicrosoftAliases`, `Get-Migrations`, `Get-PredefinedAliases`, `Get-PSVersionInfo`, `Get-PublicIP`, `Get-QrLink`, `Get-RecentErrors`, `Get-SerialNumber`, `Get-Solutions`, `Get-Wrappers`, `gf`, `Import-Env`, `Invoke-CopyFullPath`, `Invoke-Exit`, `Invoke-Export`, `Invoke-JinaCurl`, `Invoke-ListDirectoryList`, `Invoke-Nav`, `Invoke-NavigateProjects`, `Invoke-SummarizeWithOllama`, `Invoke-Touch`, `Invoke-XArgs`, `New-Func`, `New-PSModule`, `Open-Solutions`, `Out-Clipboard`, `Read-Env`, `Reset-GitAuthors`, `Resolve-EnvFilePath`, `Select-Email`, `Send-WakeOnLan`, `Set-GitPersonalEmail`, `Set-MinimalPrompt`, `Set-SshKeyAcl`, `Set-Title`, `Set-Wrapper`, `Show-Greeting`, `Show-LoadedAssemblies`, `Show-Path`, `Start-Project`, `Switch-EnvFile`, `Switch-Prompt`, `Update-OpenWebUi`, `Write-CurrentDir`

## Method

Reference counts exclude documentation that a guard requires - the command index, the changelog and the
per-release pages - because every command has those by rule and counting them would make ``eliminate?``
impossible to reach. The ``Boiler`` column in the CSV holds that figure separately from ``Refs``.

Signals come from the module AST — parameters, branch points, extent lines, and which commands each
function invokes — from a text scan of the repository with **every alias** as a search term, and from
the enumerator's synopsis. The definition's own extent is excluded from its reference count, so a
command cannot reference itself.

```
pwsh -NoProfile -File ./tools/Measure-CommandUsage.ps1 -Out docs/command-usage.md -Csv docs/command-usage.csv
```
