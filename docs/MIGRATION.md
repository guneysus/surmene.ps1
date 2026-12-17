# Migration plan: surmene 0.0.6 → 0.2.0

**Goal:** carry the real functionality of the published 0.0.6 module into the reborn 0.1.0 module, reorganise it into
one submodule per theme, document it, and make it releasable.

## Where the two versions live

| | 0.0.6 (legacy, shipped) | 0.1.0 (reborn, skeleton) |
|---|---|---|
| Source | `github.com/guneysus/archive` → `repos/gitlab.com/guneysu/surmene` (branch **`develop`**) | `gitlab.com/guneysu/project-incubation` → `surmene.ps1/` (branch `main`) |
| Manifest | `ModuleVersion 0.0.6`, GUID `f6378355-…`, `NestedModules = prompts.psm1` | `ModuleVersion 0.1.0`, GUID `d228f415-…` |
| Functions | **77**, plus 7 `pakefile.ps1` build tasks | **2** (`Get-Greeting` sample, `Out-Clipboard`) |
| Tests | none (pake `Test-Exports` is an import smoke test) | `tests/surmene.Tests.ps1`, Pester v5 |
| Published | MyGet feed `guneysu`, `0.0.6` | nowhere |
| Docs | good generated docs: `docs/README.md` + `docs/modules/*.md` | `README.md` + `docs/BUILD.md` |
| CI | none | none for `surmene.ps1` (the sibling `surmene/` .NET library has a pipeline) |

The two are **not** history-compatible and should not be merged as git histories — the reborn module was scaffolded
from a blueprint. This is a **port**, tracked as one new release: **0.2.0**.

## Target structure

One theme = one file = one section of `docs/COMMANDS.md`. The root module stays tiny and holds only load-time
initialisation; the manifest declares the themes as **NestedModules**.

```
surmene.ps1/
├── surmene/
│   ├── surmene.psd1            # manifest: NestedModules = the 10 theme files, FunctionsToExport explicit
│   ├── surmene.psm1            # root: load-time init only (aliases, pre-created wrappers)
│   ├── git.psm1                # Git
│   ├── fs.psm1                 # filesystem + navigation
│   ├── linux.psm1              # OS, system, containers
│   ├── env.psm1                # environment + .env
│   ├── text.psm1               # text + pipeline
│   ├── net.psm1                # network, web, AI
│   ├── dotnet.psm1             # .NET + dev tooling
│   ├── prompt.psm1             # prompt, shell, appearance
│   ├── crypto.psm1             # crypto helpers
│   └── wrappers.psm1           # wrapper mechanism + load-time wrappers
├── tests/
│   ├── surmene.Tests.ps1       # manifest, exports, structure guard, docs guard
│   ├── git.Tests.ps1           # …one per theme
│   └── …
├── docs/
│   ├── COMMANDS.md             # the themed command index
│   ├── BUILD.md                # how to develop, test, lint (already exists)
│   └── MIGRATION.md            # this file
├── .github/workflows/ci.yml    # lint + test on push and pull request (no publish step)
├── CHANGELOG.md
├── CONTRIBUTING.md
└── README.md
```

### Why NestedModules

Every theme is declared in the manifest's `NestedModules` — the platform's own submodule mechanism, which is what
0.0.6 already did with `prompts.psm1`. Verified on this machine with a three-file toy module:

- the nested modules' bodies run **first**, then the root module's body;
- the root module **can** call a nested module's function at load time (`ROOT: called nested Get-GitThing at load
  time -> git`).

So load-time initialisation in `surmene.psm1` (global aliases, pre-created wrappers) can safely use functions defined
in the theme files. If a future refactor makes that ordering matter, the escape hatch is to dot-source the theme
files from the root instead, in an explicit order.

## Function mapping and triage

**port** = take it as it is · **adapt** = cross-platform or correctness change needed · **drop** = leave behind ·
**new** = written during the migration.

| Legacy | Alias | Target | Theme | Action |
|---|---|---|---|---|
| `Set-Title` | `title` | `Set-Title` | fs | port |
| `Invoke-NavigateProjects` | `repos` | `Invoke-NavigateProjects` | fs | adapt — default repos root from `$env:REPOS`, not `x:/git` |
| `Invoke-Nav` | `nav` | `Invoke-Nav` | fs | port |
| `Invoke-Clone` | `clone` | `Invoke-Clone` | git | adapt — default clone root from `$env:REPOS` |
| `Invoke-ListDirectoryList` | `lsd` | `Invoke-ListDirectoryList` | fs | port |
| `Invoke-CopyFullPath` | `cfp` | `Invoke-CopyFullPath` | fs | adapt — `Set-Clipboard` needs `xclip`/`wl-copy` on Linux |
| `Invoke-Touch` | `touch` | `Invoke-Touch` | fs | port |
| `Get-MagicBytes` | `magix` | `Get-MagicBytes` | fs | port |
| `..` `...` `....` `.....` | | unchanged | fs | port |
| `Invoke-Exit` | `q` | `Invoke-Exit` | fs | port |
| `Invoke-Export` | `export` | `Invoke-Export` | env | port |
| `Import-Env` | `dotenv` | `Import-Env` | env | port (best function in the module; keep `ShouldProcess`) |
| `Read-Env` | | `Read-Env` | env | port — merge with `Import-Env` later if they drift |
| `Switch-EnvFile` | | `Switch-EnvFile` | env | adapt — drop the `ENV_FILE_HASH`-by-ticks idea or make it a real hash |
| `Resolve-EnvFilePath` | | unchanged | env | port (still conditional on `SURMENE_AUTO_ENV`) |
| `Show-Path` | | `Show-Path` | env | adapt — split on `[IO.Path]::PathSeparator`, not `;` |
| `Format-Upper` / `Format-Lower` | `upper` / `lower` | `Format-Upper` / `Format-Lower` | text | port |
| `Invoke-XArgs` | `xargs` | `Invoke-XArgs` | text | adapt — replace `Invoke-Expression` with a real invocation |
| `Select-Emails` | | `Select-Email` | text | adapt — the shipped regex `'<([^>]+)>'` matches angle brackets, not addresses: **broken** |
| `Get-PublicIP` | `public-ip` | `Get-PublicIP` | net | port |
| `Invoke-JinaCurl` | `jcurl` | `Invoke-JinaCurl` | net | port — consider degrading gracefully when `JINA_AI_TOKEN` is unset |
| `Invoke-SummarizeWithOllama` | `summarize` | `Invoke-SummarizeWithOllama` | net | adapt — model name and keepalive as parameters; don't hardcode `llama3.2:1b` |
| `Get-QrLink` | | `Get-QrLink` | net | port |
| `_drafts/send-wol-packets.ps1` | | `Send-WakeOnLan` | net | new — finish the draft |
| `Get-GitDirectory` | | `Get-GitDirectory` | git | port |
| `Get-GitLocalConfig` | `git-local-conf` | `Get-GitLocalConfig` | git | port **+ fix alias collision** (see below) |
| `Get-GitGlobalConfig` | `git-local-conf` | `Get-GitGlobalConfig` | git | port — alias becomes `git-global-conf` |
| `Edit-GitLocalConfig` | `git-edit-local-conf` | `Edit-GitLocalConfig` | git | port |
| `Edit-GitGlobalConfig` | `git-edit-global-conf` | `Edit-GitGlobalConfig` | git | port |
| `Invoke-SetGitLocalPersonalEmail` | `git-set-personal` | `Set-GitPersonalEmail` | git | adapt — address as a parameter, not hardcoded |
| `Invoke-GitRewriteHistory_ResetAuthors` | `git-reset-authors` | `Reset-GitAuthors` | git | port — rename (no underscores, real verb); keep the alias |
| `Get-CloneCommand` | `clone-command` | `Get-CloneCommand` | git | port |
| `New-BranchName` | `branch-name` | `New-BranchName` | git | port |
| `gs` `gaa` `gd` `gds` `gpull` `gco` `gf` | | unchanged | git | port — expect PSScriptAnalyzer warnings; document the exception |
| `Get-Version` | | `Get-PSVersionInfo` | linux | adapt — rename; `Get-Version` is too generic |
| `Get-BootTime` | | `Get-BootTime` | linux | adapt — `wmic` is gone: use `uptime -s` |
| `Get-Model` | | `Get-ComputerModel` | linux | adapt — `Get-WmiObject` → `/sys/class/dmi/id/product_name` |
| `Get-SerialNumber` | | `Get-SerialNumber` | linux | adapt — same, and expect it to need root |
| `Get-ErrorsPerDay` | | `Get-RecentErrors` | linux | adapt — `Get-EventLog` → `journalctl -p err` |
| `Update-OpenWebUi` | | `Update-OpenWebUi` | linux | adapt — `docker` → `podman` |
| `Get-Functions` | | `Get-Functions` | dotnet | port |
| `Get-Drives` | | — | — | **drop** — it lists functions whose name contains `:` (an artefact, not a feature) |
| `Get-PredefinedAliases` | | `Get-PredefinedAliases` | dotnet | port |
| `Get-MicrosoftAliases` | | `Get-MicrosoftAliases` | dotnet | adapt — filter by the actually-loaded modules |
| `Get-Definition` | `def` | `Get-Definition` | dotnet | port |
| `Get-FunctionModulePath` | | `Get-CommandModule` | dotnet | adapt — rename to an approved verb |
| `Get-LoadedAssemblies` / `Show-LoadedAssemblies` | | unchanged | dotnet | adapt — `Out-GridView` is Windows-only |
| `New-Func` | | `New-Func` | dotnet | port |
| `Write-Module` | | `New-PSModule` | dotnet | adapt — rename to an approved verb, `Join-Path` instead of `.\` |
| `Get-Solutions` | | `Get-Solutions` | dotnet | port |
| `Open-Solutions` | | `Open-Solutions` | dotnet | adapt — it **dot-sources** each `.sln`; open it with the platform handler instead |
| `Start-Project` | | `Start-Project` | dotnet | adapt — the `**/*Host.csproj` glob is not expanded by `Get-ChildItem`; unimplemented `-Build`/`-Restore` switches should go |
| `Find-DbContexts` / `Get-Migrations` | | unchanged | dotnet | port |
| `signTool` | | — | — | **drop** — hardcoded Windows SDK path |
| `Switch-Prompt` | | `Switch-Prompt` | prompt | adapt — several prompt styles call `.Replace()` on a path *object* and split the path on `\`: both break off Windows |
| `Write-CurrentDir` | | `Write-CurrentDir` | prompt | adapt — split on `[IO.Path]::DirectorySeparatorChar` |
| `set_minimal_prompt` | | `Set-MinimalPrompt` | prompt | adapt — rename to an approved verb, keep `minimal-prompt` as the alias |
| `Greet` | | `Show-Greeting` | prompt | adapt — rename, keep `Greet` as the alias for muscle memory |
| `edit-profile` | | `Edit-Profile` | prompt | adapt — default to `$env:EDITOR`, not `C:\Program Files\Notepad++` |
| `Get-Key` / `Get-AesEncrypted` | | unchanged | crypto | port — document that AES-CBC here is unauthenticated |
| `Set-Wrapper` / `Get-Wrappers` | `xalias` / `wrappers` | unchanged | wrappers | port |
| load-time wrappers | | unchanged | wrappers | adapt — keep `create-virtual-env`, `upgrade-pip`, `dotnet-install-global-tool`, `kubectl`; **drop** `upgrade-all-silent` (winget), `chrome-automated`, `apt`→winget |
| global aliases `gg`, `which` | | unchanged | wrappers | port; **drop** `apt`→`winget` and `e`→`explorer` |
| `Enter-PersonalFolder` / `Enter-DockerFolder` | `personal` / `cd-docker` | — | — | **drop** — hardcoded `C:\git\…`; `repos` and `nav` cover this |
| `Remove-ZeroByteFiles` | | — | — | **drop** — destructive, `.md`-only, one-off |
| `pakefile.ps1` tasks | | — | — | **drop** — replaced by the CI pipeline |

Net effect: **77 legacy functions → 62 ported or adapted, 4 genuinely new, 11 dropped**, reorganised into 10 theme
files.

## Defects found that the port must fix

1. **Alias collision:** `Get-GitLocalConfig` and `Get-GitGlobalConfig` both declare `git-local-conf`. Only one wins.
2. **`Select-Emails` is broken:** the regex matches `<angle brackets>`, so the documented behaviour is wrong.
3. **`Open-Solutions` dot-sources `.sln` files** instead of opening them.
4. **`Start-Project`'s glob** (`Get-ChildItem **/*Host.csproj -Recurse`) is not how `-Path` globbing works, and the
   `-Build`/`-Restore` switches throw `Not Implemented`.
5. **Placeholder documentation:** most functions carry `.SYNOPSIS / Short description` boilerplate; the good docs live
   at the module level (`docs/README.md`), so keep that prose and put real help into each function as it is ported.
6. **`Switch-EnvFile`** stores a "hash" that is really a timestamp in ticks.
7. **Load-time side effects:** the old root module creates aliases and wrappers on import, including a `apt` → `winget`
   alias. On this machine `apt` is already a shim for `rpm-ostree`, so the alias must not come along.
8. **`Get-AesEncrypted` uses unauthenticated AES-CBC** with a PBKDF2-derived IV — fine for a throwaway string, wrong
   for anything you actually need to protect.

## Naming rule for the port

Use an approved verb for the function name and keep the old name or shorthand as an alias, so the migration never
breaks muscle memory:

```powershell
function Reset-GitAuthors { … }
Set-Alias -Name 'git-reset-authors' -Value 'Reset-GitAuthors'
```

## Versioning and publishing

- 0.1.0 is the scaffold; **the port lands as 0.2.0** with a `CHANGELOG.md` entry listing every command added.
- 0.0.6 on MyGet stays published as-is — do not unpublish it; note the supersession in the README instead.
- **Module name decision (needs your call):** the 0.1.0 README says `Install-Module surmene`, while the .NET
  library's README says the PowerShell package is `surmene.ps1` to avoid a clash on the shared MyGet feed. The name
  `surmene` is **free on PowerShell Gallery** (checked), so the recommendation is: keep the module named `surmene`,
  publish it to **PowerShell Gallery**, and keep the .NET package `surmene` on **MyGet**. If you would rather put
  both on MyGet, the module has to be named `surmene.ps1` and the manifest and README updated to match.

## CI

Mirror the sibling `surmene/` pipeline, scoped to `surmene.ps1/**`:

```yaml
build+test:  mcr.microsoft.com/powershell:7.5-alpine  →  Invoke-ScriptAnalyzer -Path ./surmene -Recurse
                                                          Invoke-Pester -Path ./tests
publish:     only on a v* tag  →  Publish-Module -Repository PSGallery -NuGetApiKey $PSGALLERY_API_KEY
```

The pipeline must never publish on a plain branch push — publishing stays a deliberate, tagged act.

## Tests to add

Beyond the ported `surmene.Tests.ps1`:

1. **Manifest and exports** — `Test-ModuleManifest` passes; every name in `FunctionsToExport` exists; no function in a
   theme file is missing from `FunctionsToExport`.
2. **Structure guard** — the manifest's `NestedModules` and the theme files on disk agree, and importing the module
   defines the load-time wrappers.
3. **Docs guard** — every exported command appears in `docs/COMMANDS.md`. This is what stops the index from drifting
   away from the code.
4. **One test file per theme** as the port proceeds, so each command lands with coverage.
5. **Platform guard** — assert nothing uses a Windows-only path or `\` as a separator, so the module keeps importing
   on Linux.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| Clipboard and picker commands depend on external tools (`fzf`, `xclip`/`wl-copy`) | Fail with a clear message naming the missing tool instead of a stack trace |
| `jcurl`, `summarize`, `dotnet ef`, `podman` need external binaries | Document each prerequisite in the command's help and in the index's `†` marks |
| Crypto helpers can leak secrets into history or transcripts | Never accept secrets positionally where they land in shell history; document the limit of AES-CBC |
| The old module is the one published, so users may keep installing 0.0.6 | Document the supersession in both READMEs and in `CHANGELOG.md` |
| Approved-verb linter noise on the deliberate shorthands (`gs`, `gd`, …) | A committed `PSScriptAnalyzerSettings.psd1` with those rules excluded and a comment saying why |

## Execution order

1. Create the theme files and the new manifest in place of the scaffold; keep `Get-Greeting`/`Out-Clipboard` only until
   `fs`/`text` own those jobs (`Out-Clipboard` is a keeper, `Get-Greeting` is sample code — drop it).
2. Port theme by theme in this order — **git → fs → env → text → prompt → linux → net → dotnet → crypto → wrappers** —
   one commit per theme, each with its test file.
3. Write `docs/COMMANDS.md` from the final state (this document's mapping is the checklist).
4. Add the CI pipeline, `PSScriptAnalyzerSettings.psd1`, `CHANGELOG.md`.
5. Bump to 0.2.0, run the full suite on PowerShell 7 on Linux, then tag when you are ready to publish.

## Acceptance criteria

- `Test-ModuleManifest ./surmene/surmene.psd1` passes; `Import-Module` works on Linux with PowerShell 7 and defines
  every documented command plus the load-time wrappers.
- `Invoke-Pester -Path ./tests` is green, including the structure and docs guards.
- `Invoke-ScriptAnalyzer -Path ./surmene -Recurse` reports nothing outside the documented exclusions.
- No Windows-only path, no `;`-separated `PATH` handling, no secrets in the repository.
- `docs/COMMANDS.md` lists every exported command, grouped by theme, with no orphans in either direction.
