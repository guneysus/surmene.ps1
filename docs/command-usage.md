# Command usage — 0 exported commands

Measured 2026-12-31. **Repository evidence only: no invocation history was supplied.**

PSReadLine records what is typed, and that is the only real usage record PowerShell keeps. Where it cannot be
read — as on the machine that generated this report — **every verdict below that is not a structural defect is
a statement about the repository, not about usage.** Most commands in this module are typed at a prompt and
called by nothing, so `eliminate?` reads *"nothing in this repository names it"* and **not** *"nobody uses
it"*. Pass `-History <path>` to settle it.

| Verdict | Commands | Meaning |
| :-- | ---: | :-- |
| defect | 0 | dead by construction — fix, not a judgement call |
| eliminate? | 0 | nothing in this repository names it |
| focus | 0 | referenced, but costly to change, undocumented or untested |
| keep | 0 | referenced, and no focus signal above the threshold |

**0 of 0 commands are named nowhere in `tests/`**, and one unwrapped signal is mostly
that on its own - which is why `focus` above needs 2. Single-signal rows are in the CSV.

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
