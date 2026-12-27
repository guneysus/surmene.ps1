# surmene documentation

<!-- Mirrors the repository README, with the links to its neighbours relative to this folder so they resolve both when
     browsing docs/ on GitHub and on the published site. Keep the two in step when either changes. -->

<p align="center">
  <img src="img/logo.jpg" alt="The surmene logo: a Sürmene knife beside the words SÜRMENE POWERSHELL" width="380">
</p>

A personal PowerShell module: git helpers, filesystem and navigation shortcuts, environment tooling, prompt styles and
a few local-AI conveniences — the small commands you reach for all day.

Named after the knives made in Sürmene (Trabzon), for the same reason: many blades, always to hand.

## In this documentation

| Page | What it is |
| :-- | :-- |
| [Command index](COMMANDS.md) | Every command with its alias and one-line description, grouped by theme, with the external tools each one needs |
| [Release notes](releases/README.md) | One page per release — the commands it carried, by group, with a marker for how each moved. Includes [`next`](releases/next.md), the unreleased one |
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
Import-Module ./surmene.ps1/surmene/surmene.psd1 -Force
```

Requires **PowerShell 7.0 or later**. Individual commands need external tools — `fzf`, `git`, `dotnet ef`, `podman`,
`ollama`, a clipboard provider — and each is marked in the [command index](COMMANDS.md).

## Quickstart

```powershell
repos                       # fzf-pick a project under $env:REPOS and jump there
branch-name -Text "PICR-390 Image Recognition Backend API Connection"
                            # -> PICR-390-image-recognition-backend-api-connection
dotenv                      # load ./.env into environment variables
jcurl  https://example.com  # fetch a page as clean text (needs JINA_AI_TOKEN)
summarize https://example.com
                            # summarise it with a local Ollama model
Get-Process | Out-Clipboard # send output straight to the clipboard
```

## What is inside

Commands are grouped into eleven themes; each theme is one submodule file under `surmene/`:

| Theme | File | Examples |
|---|---|---|
| Git | `git.psm1` | `gs`, `branch-name`, `clone`, `git-local-conf`, `git-reset-authors` |
| Filesystem and navigation | `fs.psm1` | `lsd`, `touch`, `cfp`, `nav`, `repos`, `..` `...` `....` |
| Linux and system | `linux.psm1` | `Get-BootTime`, `Show-Path`, `Get-RecentErrors`, `Update-OpenWebUi` |
| Environment and configuration | `env.psm1` | `dotenv`, `Read-Env`, `Switch-EnvFile`, `export` |
| Text and pipeline | `text.psm1` | `upper`, `lower`, `xargs`, `emails` |
| Network, web and AI | `net.psm1` | `public-ip`, `jcurl`, `summarize`, `wol` |
| SSH | `ssh.psm1` | `Get-SshConfigHosts`, `New-SshKeyPair`, `Copy-SshId`, `Set-SshKeyAcl` |
| .NET and dev tooling | `dotnet.psm1` | `Get-Solutions`, `Start-Project`, `Find-DbContexts`, `New-Func` |
| Prompt, shell and appearance | `prompt.psm1` | `Switch-Prompt`, `Write-CurrentDir`, `Greet`, `Edit-Profile` |
| Crypto | `crypto.psm1` | `Get-Key`, `Get-AesEncrypted` |
| Wrappers and aliases | `wrappers.psm1` | `xalias`, `wrappers` |

**Full command index: [COMMANDS.md](COMMANDS.md)** — every command with its alias and one-line description, grouped by
theme. One theme here is one file in `surmene/`.

**Repository: <https://github.com/guneysus/surmene.ps1>** — the source, the issues and the releases.

## Layout

```
surmene/
├── surmene.psd1     # manifest — declares the theme submodules and the exported commands
├── surmene.psm1     # root module — load-time initialisation only
└── *.psm1           # one file per theme (see the table above)
tests/               # Pester v5 tests, one file per theme
docs/                # this documentation · COMMANDS.md · BUILD.md · MIGRATION.md · _config.yml · img/
```

## Development

```powershell
Import-Module ./surmene/surmene.psd1 -Force     # load your working copy
Invoke-Pester -Path ./tests -Output Detailed    # tests
Invoke-ScriptAnalyzer -Path ./surmene -Recurse  # lint
Test-ModuleManifest ./surmene/surmene.psd1      # manifest sanity
```

See [BUILD.md](BUILD.md) for the details and [MIGRATION.md](MIGRATION.md) for the plan that brings the 0.0.6 module's
functionality into this one.

Two rules keep the module honest, both enforced by tests: every exported command is documented in `COMMANDS.md`, and
the manifest's `NestedModules` matches the theme files on disk.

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
