# surmene documentation

<!-- Mirrors the repository README, with the links to its neighbours relative to this folder so they resolve both when
     browsing docs/ on GitHub and on the published site. Keep the two in step when either changes. -->

<p align="center">
  <img src="img/logo.jpg" alt="The surmene logo: a Sürmene knife beside the words SÜRMENE POWERSHELL" width="380">
</p>

A personal PowerShell module: SSH helpers, environment files, git identity, text and clipboard utilities, command
introspection, wrappers and Windows package upgrades — the small commands you reach for all day.

The wider surface it used to carry — the git, filesystem, Linux, prompt, crypto, .NET and local-AI helpers — is kept
in the repository, unexported, under `src/Private/`.

Named after the knives made in Sürmene (Trabzon), for the same reason: many blades, always to hand.

## In this documentation

| Page | What it is |
| :-- | :-- |
| [Command index](COMMANDS.md) | Every command with its alias and one-line description, grouped by theme, with the external tools each one needs |
| [Release notes](releases/README.md) | One page per release — what it changed, by group, with a marker for how each command moved. Includes [`next`](releases/next.md), the unreleased one |
| [Build and development](BUILD.md) | Import, test, lint, validate the manifest, what CI runs, how a release is published |
| [Migration](MIGRATION.md) | How the 0.0.6 module became this one: the per-function triage table, the defects fixed, the decisions taken |

## Install

From MyGet (the feed is public — no credentials needed):

```powershell
Register-PSRepository -Name guneysu `
    -SourceLocation 'https://www.myget.org/F/guneysu/api/v2' `
    -PublishLocation 'https://www.myget.org/F/guneysu/api/v2/package' `
    -InstallationPolicy Trusted

Install-Module -Name surmene -Repository guneysu -Scope CurrentUser
```

[Package on MyGet](https://www.myget.org/feed/guneysu/package/nuget/surmene) — the feed also carries `0.0.1` to `0.0.6`
of the older module, so this version continues that package. The module is not on the PowerShell Gallery.

From a checkout:

```powershell
git clone https://github.com/guneysus/surmene.ps1.git
Import-Module ./surmene.ps1/src/surmene.psd1 -Force
```

Requires **PowerShell 7.0 or later**. Individual commands need external tools — `fzf`, `git`, `dotnet ef`, `podman`,
`ollama`, a clipboard provider — and each is marked in the [command index](COMMANDS.md).

## Quickstart

```powershell
Get-SshConfigHosts                     # every host in ~/.ssh/config, with the settings that apply
New-SshKeyPair                         # a throwaway key pair, permissions already correct
Set-GitPersonalEmail                   # this repo's user.email -> the personal noreply address
Switch-EnvFile ./config/.env.staging   # point the module at another .env file and import it
'Hello' | upper                        # upper-case the pipeline
def Get-Item                           # print any command's definition
Get-Process | Out-Clipboard            # send output straight to the clipboard
```

## What is inside

Commands are grouped under `src/Public` as one function per file; `src/Private` holds internal helpers that are not exported.

| Area | Commands |
|---|---|
| SSH | `Get-SshConfigHosts`, `New-SshKeyPair`, `Copy-SshId`, `Set-SshKeyAcl` |
| Text, pipeline and clipboard | `upper`, `lower`, `xargs`, `emails`, `Out-Clipboard` |
| Git identity | `Set-GitPersonalEmail` |
| Environment files | `Switch-EnvFile` |
| Introspection | `Get-Definition` |
| Wrappers | `Set-Wrapper` |
| Windows packages | `Update-WinGetPackageByPrefix` |

**Full command index: [COMMANDS.md](COMMANDS.md)** — every command with its alias and one-line description. Each command lives in its own file under `src/Public/`.

**Repository: <https://github.com/guneysus/surmene.ps1>** — the source, the issues and the releases.

## Layout

```
src/
├── Public/              # exported commands, one function per .ps1 file
├── Private/             # internal helpers, not exported
├── Classes/             # optional PowerShell classes / enums
├── Formats/             # optional *.Format.ps1xml
├── surmene.psd1         # hand-written module manifest
└── surmene.psm1         # loader
tests/                   # Pester v5 tests, plus the guards
tests-disabled/          # tests for commands outside the surface — kept, not run
build/                   # build / publish script
docs/                    # this documentation · COMMANDS.md · BUILD.md · MIGRATION.md · _config.yml · img/
```

## Development

```powershell
Import-Module ./src/surmene.psd1 -Force     # load your working copy
Invoke-Pester -Path ./tests -Output Detailed    # tests
Invoke-ScriptAnalyzer -Path ./src -Recurse  # lint
Test-ModuleManifest ./src/surmene.psd1      # manifest sanity
```

See [BUILD.md](BUILD.md) for the details and [MIGRATION.md](MIGRATION.md) for the plan that brings the 0.0.6 module's
functionality into this one.

Two rules keep the module honest, both enforced by tests: every exported command is documented in `COMMANDS.md`, and
every function under `src/Public` is exported by the manifest.

## Versioning

`ModuleVersion` in the manifest is the single source of truth. Continuous integration runs the tests and the analyzer
when a merge lands on `main`, and a published **release** from `main` publishes the version to MyGet — the tag must
match the manifest, and a manual run defaults to a dry run.

- `0.1.0` — scaffold
- `0.2.0` — the ported command set (see [MIGRATION.md](MIGRATION.md))

The previous PowerShell module, `0.0.6`, was published to MyGet from the archived repository and is superseded by this
one. The `surmene` **.NET library** is a separate project with its own package.

## License

MIT — see [LICENSE](https://github.com/guneysus/surmene.ps1/blob/main/LICENSE).
