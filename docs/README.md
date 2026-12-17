# surmene documentation

A personal PowerShell 7 module: git helpers, filesystem and navigation shortcuts, environment tooling, prompt styles
and a few local-AI conveniences — the small commands you reach for all day. Named after the knives made in Sürmene
(Trabzon), for the same reason: many blades, always to hand.

**74 commands** across ten theme submodules — `git`, `fs`, `linux`, `env`, `text`, `net`, `dotnet`, `prompt`, `crypto`
and `wrappers`. One theme is one file in `surmene/`, and the command index is grouped the same way, so the layout and
the documentation stay on one axis.

## Install

From the PowerShell Gallery, once `0.2.0` is published:

```powershell
Install-Module -Name surmene -Scope CurrentUser
```

From a checkout, which works today:

```powershell
git clone https://github.com/guneysus/surmene.ps1.git
Import-Module ./surmene.ps1/surmene/surmene.psd1 -Force
```

Requires **PowerShell 7.0 or later**. Individual commands need external tools — `fzf`, `git`, `dotnet ef`, `podman`,
`ollama`, a clipboard provider — and each one is marked in the command index.

## Quickstart

```powershell
repos                       # fzf-pick a project under $env:REPOS and jump there
branch-name -Text "PICR-390 Image Recognition Backend API Connection"
                            # -> PICR-390-image-recognition-backend-api-connection
dotenv                      # load ./.env into environment variables
summarize https://example.com
                            # summarise a page with a local Ollama model
```

## In this documentation

| Page | What it is |
| :-- | :-- |
| [Command index](COMMANDS.md) | Every command with its alias and one-line description, grouped by theme, with the external tools each needs |
| [Build and development](BUILD.md) | Import, test, lint, validate the manifest, publish |
| [Migration](MIGRATION.md) | How the 0.0.6 module became this one: the per-function triage table, the defects fixed, the decisions taken |

Around the repository:

- [README](https://github.com/guneysus/surmene.ps1#readme) — what the module is, the theme table, the layout
- [CHANGELOG](https://github.com/guneysus/surmene.ps1/blob/main/CHANGELOG.md) — what changed, release by release
- [LICENSE](https://github.com/guneysus/surmene.ps1/blob/main/LICENSE) — MIT
- [Issues](https://github.com/guneysus/surmene.ps1/issues) — bug reports and ideas

## How the module keeps itself honest

Two tests stop the documentation and the code from drifting apart: every exported command must appear in the command
index, and the manifest's `NestedModules` must match the theme files on disk. Continuous integration runs the whole
suite and PSScriptAnalyzer when a merge lands on `main`.
