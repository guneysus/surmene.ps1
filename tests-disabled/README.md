# Disabled tests

Tests for commands that the slim-down took out of the public surface. They are **preserved, not deleted** — the
functions they cover still exist under `src/Private/`, and a command promoted back into `src/Public/` should bring its
test back with it.

They live here rather than in `tests/` because Pester's directory scan is recursive: a file inside `tests/` is
collected whatever it is called, so the only reliable home for a test that must not run is outside the path the
runner is given (`Invoke-Pester -Path ./tests`, in CI and in `docs/BUILD.md`).

Nothing points at this folder — not CI, not the analyzer (which runs on `src/`), not the build script.

| File | Covered |
|---|---|
| `git.Tests.ps1` | the git theme, including `New-BranchName`'s prefix and type switches |
| `fs.Tests.ps1` | filesystem and navigation, including `Get-EmptyDirectory` |
| `dotnet.Tests.ps1` | the .NET and EF helpers |
| `crypto.Tests.ps1` | `Get-Key`, `Get-AesEncrypted` |
| `env.Tests.ps1` | `Import-Env`, `Read-Env`, `Invoke-Export` |
| `linux.Tests.ps1` | the system-info commands |
| `prompt.Tests.ps1` | `Switch-Prompt`, `Set-MinimalPrompt`, `Write-CurrentDir` |
| `wrappers.Tests.ps1` | `Set-Wrapper`, `Get-Wrappers` and the load-time wrapper loader |
| `net.Tests.ps1` | `Get-PublicIP`, `Invoke-JinaCurl`, `Get-QrLink`, `Send-WakeOnLan` |

To re-enable one, promote its command back into `src/Public/`, add it to the manifest's `FunctionsToExport` and to
`docs/COMMANDS.md`, then move the file back:

```bash
git mv tests-disabled/git.Tests.ps1 tests/
```

The tests that remain in `tests/` are the ones whose commands are still exported, plus `surmene.Tests.ps1` — the
manifest, structure, documentation and changelog guards, which apply to whatever surface the module has.
