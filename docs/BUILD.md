# surmene Build & Development

A PowerShell module for Surmene.

## Requirements

- PowerShell 7.0 or higher
- [Pester](https://github.com/pester/Pester) (v5+) for running tests
- [PSScriptAnalyzer](https://github.com/PowerShell/PSScriptAnalyzer) for linting and code quality

## Local Development

Import the module manifest into your current session:

```powershell
Import-Module ./surmene/surmene.psd1 -Force
```

## Static Analysis (Linting)

Run PSScriptAnalyzer across the module:

```powershell
Invoke-ScriptAnalyzer -Path ./surmene -Recurse
```

## Testing

Run tests with Pester:

```powershell
Invoke-Pester -Path ./tests/ -Output Detailed
```

## Manifest Validation

Verify that the module manifest is well-formed:

```powershell
Test-ModuleManifest ./surmene/surmene.psd1
```

## Continuous integration

`.github/workflows/ci.yml` runs the manifest check, PSScriptAnalyzer and the whole Pester suite in one process, on a
push to `main` and on a manual dispatch — and on nothing else, so a pull request spends no CI minutes. It never
publishes.

Run the same checks locally before pushing:

```powershell
Test-ModuleManifest ./surmene/surmene.psd1
Invoke-ScriptAnalyzer -Path ./surmene -Recurse -Settings ./PSScriptAnalyzerSettings.psd1 -EnableExit
$r = Invoke-Pester -Path ./tests -Output Detailed -PassThru; if ($r.FailedCount) { throw "$($r.FailedCount) failed" }
```

Run the suite as a **single** `Invoke-Pester` call like that: a loop that runs one file per process does not exercise
container lifetimes the way CI does.

## Documentation site

GitHub Pages publishes this folder as a site — *Settings → Pages → Deploy from a branch → `main` /docs*. The home page
is the `README.md` in here, served as the index by `jekyll-readme-index`, so there is no separate index to keep in step.

## Candidate commands

A command starts outside the module, as a file you dot-source in a session. Keep such files in a folder named
`_incubation/` at the repository root if they should be shared and reviewed rather than kept in a scratch directory:
outside `surmene/` and `tests/`, so CI neither lints nor tests them, which is the point — a candidate can be rough while
its shape settles. Give each one its own file, named after the command it aims to become, and write it in the house
style (approved verb, comment-based help, `[CmdletBinding()]`, no machine-specific paths, objects rather than formatted
tables) so that promoting it is a move rather than a rewrite.

Promotion is an ordinary change to the module: move the command into its theme file, add a test file under `tests/`, add
its row to `docs/COMMANDS.md`, add its row to the `## Unreleased` table in `CHANGELOG.md`, bump `ModuleVersion`,
and delete the file. Two guard tests hold
the middle of that list: the structure guard fails until the manifest's `NestedModules` and the theme files agree, and
the documentation guard fails until every exported command is in the index. Nothing should sit in such a folder for
long — an untouched candidate is a decision nobody has made.

## Working with an agent

`AGENTS.md` at the repository root is the written contract for an AI agent working here: the layout, the rules the guard
tests enforce, the documentation that has to move in lockstep, and the release procedure below. Read it before changing
the module — most of what it says is enforced by a failing test rather than by taste.

## Publishing a release

**Publishing is triggered by a GitHub release**, from `main` — `.github/workflows/release.yml`:

1. Bump `ModuleVersion` in `surmene/surmene.psd1` — a fix is a patch, new commands a minor version — and update the
   version pinned in `tests/surmene.Tests.ps1`, which the changelog guard also holds against the manifest.
2. Move the `## Unreleased` rows of `CHANGELOG.md` into a new `## <version> — <date>` section: the table of commands
   added, removed, updated and renamed, with the **Also** and **Notes** lines underneath it. A release whose changes are
   not in that table is a release nobody wrote down.
3. Commit and push to `main`, and let CI go green.
4. Create a release from `main` with a matching tag (`v0.3.0` for `ModuleVersion = '0.3.0'`).
5. The workflow checks the tag against the manifest, checks the tagged commit is on `main`, lints and tests, and
   publishes to the MyGet feed **<https://www.myget.org/F/guneysu/>** — the feed that already holds `0.0.1`–`0.0.6`
   of this module, so the version continues that package. It then writes the install instructions and the package URL
   (`https://www.myget.org/feed/guneysu/package/nuget/surmene/<version>`) into the release body, so the release says
   *Package* with a link that resolves. **MyGet has two URL families and only one form of each works:** a package page is
   `/feed/<feed>/package/nuget/<id>/<version>`, while the feed root and the NuGet v2 endpoint (`/api/v2`, what
   `Register-PSRepository` needs) are `/F/<feed>`. The wrong family is a 404, not a redirect — verified in both
   directions, which is how the `/F/…/package/nuget/…` link that shipped in the 0.3.0 release body got found. A
   version-less package link (`/feed/<feed>/package/nuget/<id>`) also resolves, so that is what the READMEs point at: it
   cannot go stale.

The tag and the manifest must agree: a mismatch **fails the run** rather than publishing a mislabelled version, and a
release not from `main` publishes nothing and says so.

The MyGet API key is a repository secret and never lives in the repository:

```bash
gh secret set MYGET_API_KEY      # paste the key from myget.org -> Profile -> Security -> API keys
```

### Trying it without publishing

Run the workflow by hand — a manual dispatch **defaults to a dry run**, which registers the feed, builds the package
and pushes nothing:

```bash
gh workflow run release.yml -f dry_run=true
gh run watch
```

### Publishing by hand

Same thing, in a session, if CI is unavailable:

```powershell
Register-PSRepository -Name myget `
    -SourceLocation 'https://www.myget.org/F/guneysu/api/v2' `
    -PublishLocation 'https://www.myget.org/F/guneysu/api/v2/package' `
    -InstallationPolicy Trusted

Publish-Module -Path ./surmene -Repository myget -NuGetApiKey $env:MYGET_API_KEY
```

The PowerShell Gallery is not used yet; `Publish-Module -Repository PSGallery` with the module name `surmene` — free
there — would be one more step in the workflow if that is wanted.
