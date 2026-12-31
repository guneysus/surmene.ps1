# surmene.ps1

The PowerShell half of surmene: a personal PowerShell 7 module of the small commands worth having to hand.

It is named from the Turkish knives made in Sürmene, for the same reason as the .NET library beside it in the incubation
repository — many blades, always to hand. The `.ps1` suffix keeps the module's name from colliding with the `surmene`
NuGet package, while the module itself is published as `surmene`.

## Project overview

A toolkit, not a framework: git helpers, filesystem and navigation shortcuts, environment tooling, SSH helpers, prompt
styles, .NET and EF helpers, and a few local-AI conveniences. **14 exported commands** (the rest of the toolkit is
loaded, unexported, from `src/Private/`), each one function per file under `src/Public/`, with a command index grouped
so the code and the documentation sit on one axis.

Developed with an agentic approach, in the open: the repository is public, the module is published from it to a public
MyGet feed, and its documentation is served from it by GitHub Pages.

The module is organised to the house guidance in
[`docs/powershell-best-practices-guide.md`](docs/powershell-best-practices-guide.md): a `src/` tree split into
`Public/`, `Private/`, `Classes/` and `Formats/`, one exported function per file, an explicit manifest, a build step,
and guardrails (PSScriptAnalyzer and Pester) in CI. Where the guide and a rule below disagree, the rule below wins:
the two deliberate departures are that the manifest is hand-edited rather than generated, and that the name surface
is the module's own rather than noun-prefixed.

## Repository layout

```text
surmene.ps1/
├── AGENTS.md                  # this file: guidance for agents
├── README.md                  # the project's front page
├── CHANGELOG.md               # release by release, as a table of what happened to each command
├── LICENSE                    # MIT
├── PSScriptAnalyzerSettings.psd1   # lint settings; each exclusion carries its reason
├── src/
│   ├── Public/                # exported commands, one function per .ps1 file
│   ├── Private/               # internal helpers, not exported
│   ├── Classes/               # optional PowerShell classes / enums
│   ├── Formats/               # optional *.Format.ps1xml
│   ├── surmene.psd1           # manifest — hand-written, declares the exports
│   └── surmene.psm1           # loader
├── tests/                     # Pester tests, plus the guards
├── build/                     # build and publish script
├── tools/                     # repository maintenance: the release notes and the command-usage report
├── docs/                      # the documentation, published by GitHub Pages
└── .github/workflows/         # ci, release, pages
```

## The rules the tests enforce

These are not style preferences — tests fail if they are broken, and the tests are the specification for how to add a
command. Read them before changing the module.

- **One exported function = one file under `src/Public`.** The file is named after the function, and the structure guard
  fails until every function there is listed in the manifest's `FunctionsToExport`.
- **Private helpers go under `src/Private`.** They are loaded but never exported; the manifest's `FunctionsToExport` and
  `AliasesToExport` stay explicit lists.
- **Every exported command needs a row in `docs/COMMANDS.md`**, with the command name in backticks as the first cell,
  written *above* the "Wrappers created at load time" heading — the documentation guard reads only the tables before it.
- **The manifest is written and edited by hand.** Never regenerate it: a `New-ModuleManifest`-based reinit emits a fresh
  `GUID` and resets the version, which breaks the identity of a published module. This is a deliberate exception to the
  guide's "generate a manifest" advice; edit the `.psd1` in place instead.
- **`FunctionsToExport` and `AliasesToExport` are explicit lists.** Never a wildcard: that would export whatever happens
  to be in scope, helpers included.
- Tests pin things that must not drift — the `GUID`, and `ModuleVersion`. A deliberate version bump therefore also
  updates `tests/surmene.Tests.ps1`, and that friction is the point.
- **The changelog's newest released heading equals `ModuleVersion`.** Each release carries a table of what happened to
  every command — `Added`, `Removed`, `Updated`, `Renamed`, with the reason in a note — and the changelog guard fails
  when the newest released heading and the manifest disagree, when a release row uses a word outside those four, or when
  the `## Unreleased` section has gone missing. Work in progress goes under `## Unreleased`; releasing moves those rows
  into a section for the new version.

## Conventions

- **An approved verb on the function, with any legacy name kept as an alias** — the surface gets correct, muscle memory
  survives. Never alias a name the platform already owns: `ssh-copy-id` is a real binary, so it is not an alias here.
  Noun prefixes are not added to the names: the surface is the module's own, and the aliases carry the short forms.
- **Use full cmdlet and parameter names inside the code.** Aliases exist for the caller's prompt, not for the
  implementation; a function must not depend on a user's profile.
- **Promote only what earns a function.** A helper called once, or a two-line pipeline wrapper, is inlined; keep a
  private helper when it is reused, isolates a risky side effect, or names a clear domain concept.
- **Comment-based help on everything** — synopsis, description, parameters, at least one example, and `.OUTPUTS`.
- **`[CmdletBinding()]`**, plus `SupportsShouldProcess` on anything that changes something, including something remote.
- **Emit objects, never formatted tables.** A function ending in `Format-Table` cannot be piped or filtered.
- **Group by capability once a folder gets crowded.** At roughly 50–100 files in `src/Public/` or `src/Private/`,
  subfolders such as `Public/Ssh/` are fine — but the loader must recurse intentionally, and the structure guard
  must still find every command.
- **Never build a path by hand.** `Join-Path`, `Split-Path`, `[IO.Path]::PathSeparator`; a backslash is an ordinary
  character on Linux, and `"$HOME\.ssh\x"` is one filename there.
- **Adapt rather than drop** when a Windows-only tool has a real equivalent — `icacls` and `chmod` are one command with
  a platform branch. When a tool is missing, name it in the error instead of returning quietly.
- **Say what it does not protect.** The crypto and SSH helpers are for convenience; their help should be honest about
  that, and a private key must never be printed, logged or committed. Only `.pub` is shareable.
- **LF line endings**, and a UTF-8 BOM on PowerShell files carrying non-ASCII (the analyzer checks for it).
- **No secrets in the repository.** Credentials come from the environment or from CI secrets.

## Development workflow

```powershell
Import-Module ./src/surmene.psd1 -Force     # load the working copy
Invoke-Pester -Path ./tests -Output Detailed    # tests, as ONE process — see below
Invoke-ScriptAnalyzer -Path ./src -Recurse -Settings ./PSScriptAnalyzerSettings.psd1
Test-ModuleManifest ./src/surmene.psd1      # manifest sanity
```

Run the suite as a **single** `Invoke-Pester` call, the way CI does. A loop that runs one file per process hides things:
Pester empties a container's `TestDrive` when that container finishes, so a fixture written in a file-level `BeforeAll`
is gone by the second `Describe`, and an assertion comparing two possibly-empty values will happily pass while the
fixture is missing.

The loader in `src/surmene.psm1` dot-sources `Public/` and `Private/` for development and import from a checkout. It is
fine at this size; if the module grows to hundreds of files, the guide's rule applies: build a bundled release `.psm1`
in `build/` for publishing rather than shipping hundreds of dot-sourced files, and keep `src/` as the development
layout. Private helpers are tested through their public callers; use module-scoped testing (`InModuleScope`) only when
a complex private helper needs direct verification.

A command that is not ready to ship starts outside the module, in a folder named `_incubation/` at the repository root
(files there are neither linted nor tested, which is the point). Promoting one is an ordinary change to the module: move
it into `src/Public/<FunctionName>.ps1`, add the test, add the index row, bump the version, add a changelog entry, delete the file. Fix
what the review finds before promoting: the recurring defects are hand-built paths, a getter that writes, `Format-Table`
output, a silent return when a tool is missing, and a write to a remote that is not idempotent.

## Documentation

The documentation moves in lockstep with the code, because two of its claims are tested:

- `docs/COMMANDS.md` — the command index, with `†` marking commands that need an external tool.
- `README.md` and `docs/README.md` — the second mirrors the first with its links made relative, so it works both when
  browsing `docs/` and on the published site. Keep the two in step; the diff is mechanical (normalise the relative
  links back to root-relative and compare).
- `CHANGELOG.md` — a table per release of what happened to each command, with an alias in its command's own row and
  anything that is not a command on an `Also` line below the table.
- `docs/releases/vX.Y.Z.md` — one page per published release, generated from that release's own package on the feed
  rather than from the working tree, so it describes what was actually shipped.
- `docs/releases/next.md` — the next release before it has a number, tracking whatever is unreleased on the
  integration branch. The one page read from the working tree instead of a package.
- `docs/BUILD.md` — the development and release procedure in full.
- `docs/command-usage.md` — the command inventory: per-command evidence and a verdict, generated by
  `tools/Measure-CommandUsage.ps1`. Regenerate it, never edit it, and read `eliminate?` as *"nothing in this
  repository names it"* rather than *"unused"* — most commands here are typed at a prompt and called by nothing.
- `docs/powershell-best-practices-guide.md` — the house guide for organizing many small functions: promote vs.
  inline, approved verbs, `Public`/`Private` boundaries, explicit exports, bundling for release, splitting unrelated
  domains, and the analyzer/Pester guardrails. The conventions above implement it, with the manifest and naming
  departures noted.

### Release notes, one page per version

`docs/releases/vX.Y.Z.md` exists for every release the feed carries, including the superseded `0.0.x` line. Each page
holds, in this order:

1. **The commands grouped by group**, as a table of **function · alias · what it does**. Only the commands the release
   **touched** appear — a command it carried over unchanged is on no page of the release notes, because a release page
   is a note about the change, not an inventory of the module; `docs/COMMANDS.md` is the inventory. A group left with
   nothing to show is skipped rather than headed. The group is the theme for
   `0.2.0` and later, and for `0.0.x` the file the old module kept the command in (`prompts.psm1`, `other/git.psm1`,
   …) — the module's own grouping, not one invented for the page.
2. **A change table** — `Added` / `Removed` / `Updated` / `Renamed`, the same four words the changelog guard enforces,
   with the reason in the note column. For an update the note says why it changed, not what the diff was.

**The rows read in a fixed order: added, then removed** — in the group tables and the change table alike —
and **within each class by the noun**, so `Get-Foo` and `Set-Foo` are neighbours rather than a page apart. A command a
release dropped is not in its surface at all, so it is read from the previous release and shown in the group it left;
where that group no longer exists, because the previous layout was a different one, they collect under a single
**Removed in this release** heading rather than dragging dead file names onto a page about themes.

Sort ordinal, part by part. A composite key compared culture-aware collates punctuation as if it were not there — the
`..` `...` aliases came out backwards — and, worse, would order differently on a machine set to another locale, so the
generated pages would not be reproducible.

Mark how each command moved in that release with an emoji, in both tables, and repeat the legend on every page so a
page stands alone:

| Emoji | Meaning |
| :-- | :-- |
| ✨ | added in this release |
| 🔄 | updated in this release |
| 🔁 | renamed in this release |
| ❌ | removed in this release |

**The package on the feed is the source of truth, not this repository.** `0.2.0` and `0.3.0` are read from
`surmene/<version>` on MyGet and the `0.0.x` line from the same package id, because the module those versions shipped
no longer exists here — the working tree is `0.3.0` plus unreleased work and will not answer for `0.0.4`. Read the
functions from the `.psm1` files in the package with the **AST**, and each function's help from the comment block
immediately **above** it, which is where this module puts comment-based help in both generations.

Two things to get right rather than assume:

- **A legacy manifest exported `*`,** so its published surface is whatever its files defined — not a list the manifest
  names. Say so on the page instead of pretending the older releases had an explicit export list.
- **The count the manifest reports can differ from the number of functions defined,** and both are worth stating when
  they disagree. A `0.0.x` page that silently reconciled them would be inventing a fact.

**Generate them; do not hand-write them.** `tools/New-ReleaseNotes.ps1` builds every page, and `-Check` fails without
writing anything if one is stale:

```powershell
./tools/New-ReleaseNotes.ps1            # every page
./tools/New-ReleaseNotes.ps1 -Target Next   # next.md only, from the working tree
./tools/New-ReleaseNotes.ps1 -Check     # write nothing; fail if a page is stale
```

Add a new page to the `docs/releases/README.md` index in the same change — the tool writes that index too, so adding a
release to the feed is all it takes for the row to appear.

**`next.md` is the exception, and the only one.** A release that has not happened has no number and no package, so
that one page is generated from the working tree, diffed against the newest released version, with its reasons taken
from the `## Unreleased` section of `CHANGELOG.md` — the same rows a release moves into a dated heading. Markers there
are therefore relative to the newest *release*, not to a release of its own. So cutting a version regenerates two
pages rather than one: the new `vX.Y.Z.md` from the published package, and `next.md` back to empty.

The site is built by GitHub Pages from `docs/` only, and it serves `docs/README.md` as its index. Two consequences: a
page's title comes from the first heading, so nothing goes above the `#` (a comment above it silently costs the page its
title), and the area tables in both READMEs must agree or the site documents an area that no longer exists.

## Releasing

**A version is released by creating a GitHub release from `main`, after the version in the manifest has been bumped.**
The order matters, and the workflow enforces the parts it can:

1. Bump `ModuleVersion` in `src/surmene.psd1` — a fix is a patch, new commands are a minor version.
2. Update the version pinned in `tests/surmene.Tests.ps1`, and move the rows under `## Unreleased` in `CHANGELOG.md` into
   a section for the new version — the changelog guard fails until the newest released heading matches the manifest.
3. Commit and push to `main`. Wait for `ci` to go green: the release workflow runs the same tests again before it
   publishes anything.
4. Create the release from `main`, with a tag that **matches the manifest exactly**:

   ```bash
   gh release create v0.3.0 --repo guneysus/surmene.ps1 --target main \
       --title "surmene 0.3.0" --generate-notes
   ```

   `--target main` matters: it puts the tag on `main`'s tip, which is what the workflow's ancestry check requires. Do
   not pass `--draft` — a draft triggers nothing; publishing it later does. A prerelease triggers the same event, so its
   tag must still equal the manifest version.
5. The `release` workflow then checks the tag against the manifest, checks the commit is on `main`, lints, runs the
   suite, publishes to the MyGet feed `guneysu`, and writes the install instructions and package URL into the release
   body. Watch it with `gh run list --workflow release.yml`.
6. Confirm the package is on the feed:

   ```bash
   curl -s "https://www.myget.org/F/guneysu/api/v2/Packages?semVerLevel=2.0.0" \
     | grep -o '<d:Version>[^<]*</d:Version>' | sort -u
   ```

A tag that does not match the manifest **fails the run rather than publishing a mislabelled version**, and a release not
from `main` publishes nothing and says so. Nothing publishes from a push. To exercise the pipeline without releasing,
dispatch it by hand — a manual run defaults to a dry run: `gh workflow run release.yml -f dry_run=true`.

The MyGet API key is a repository secret, `MYGET_API_KEY`, and never appears in the repository or in a workflow file.
Set it with `gh secret set MYGET_API_KEY`.

**A link to the feed is one of two URL families, and the wrong one is a 404 rather than a redirect.** A package page is
`https://www.myget.org/feed/<feed>/package/nuget/<id>/<version>`; the feed root and the NuGet v2 API are
`https://www.myget.org/F/<feed>`. Release bodies get the first form, with the version the run just published, and the
README uses it without a version so it cannot go stale.

## CI/CD

- **`ci.yml`** — the manifest check, PSScriptAnalyzer and the whole suite, on a push to `main` and on nothing else. It
  never publishes; a pull request starts no run at all.
- **`release.yml`** — publishing, triggered by a published release from `main`. Dry runs by default when dispatched by
  hand.
- **`pages.yml`** — builds and deploys the documentation site, only for changes under `docs/` (or to the workflow
  itself). It builds with GitHub's own Jekyll action, which is what makes `docs/README.md` the site index and rewrites
  the relative `.md` links to `.html`.
