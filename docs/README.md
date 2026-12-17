# surmene documentation

<p align="center">
  <img src="img/logo.jpg" alt="The surmene logo: a Sürmene knife beside the words SÜRMENE POWERSHELL" width="320">
</p>

The documentation for **surmene** — a personal PowerShell 7 module of the small commands worth having to hand: git
helpers, filesystem and navigation shortcuts, environment tooling, prompt styles, .NET and EF helpers, and a few
local-AI conveniences. **74 commands** across ten theme submodules, one theme per file, indexed below in the same
order as the code.

The project's front page is the [repository README](https://github.com/guneysus/surmene.ps1#readme): what the module
is, how to install it, the quickstart and the version history all live there, in one place, rather than being copied
here to drift.

## In this documentation

| Page | What it is |
| :-- | :-- |
| [Command index](COMMANDS.md) | Every command with its alias and one-line description, grouped by theme, with the external tools each one needs |
| [Build and development](BUILD.md) | Import, test, lint, validate the manifest, what CI runs, how to publish |
| [Migration](MIGRATION.md) | How the 0.0.6 module became this one: the per-function triage table, the defects fixed, the decisions taken |

Around the repository:

- [README](https://github.com/guneysus/surmene.ps1#readme) — overview, install, quickstart, layout
- [CHANGELOG](https://github.com/guneysus/surmene.ps1/blob/main/CHANGELOG.md) — what changed, release by release
- [LICENSE](https://github.com/guneysus/surmene.ps1/blob/main/LICENSE) — MIT
- [Issues](https://github.com/guneysus/surmene.ps1/issues) — bug reports and ideas

## How the module keeps itself honest

Two tests stop the documentation and the code from drifting apart: every exported command must appear in the command
index, and the manifest's `NestedModules` must match the theme files on disk. Continuous integration runs the whole
suite and PSScriptAnalyzer when a merge lands on `main`.
