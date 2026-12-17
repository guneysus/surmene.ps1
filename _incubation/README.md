# _incubation

Candidate commands: the functions most likely to become the next release of the module, but not part of it yet.

**Nothing in this folder ships.** Nothing here is exported, linted or tested by CI, because CI looks at `surmene/` and
`tests/` only. This is the scratchpad that sits in front of them — a place for a command to become right before it
becomes public API.

The old module kept a `_drafts/` folder for exactly this, and it paid off: `_drafts/send-wol-packets.ps1` is now
`Send-WakeOnLan`, living in `net.psm1` with tests and a row in the command index.

## What belongs here

- A command you reach for often enough that you want it in the next release, but whose shape is not settled.
- A rewrite of something already shipped, while you work out whether it replaces the original.
- The parts of a larger idea, while it is still unclear which parts survive.

## What does not

- Anything already shipped — that lives in `surmene/<theme>.psm1`, with its tests and its row in the command index.
- Anything you would not publish: credentials, machine-specific paths, someone else's code.
- A permanent home. This folder is a queue, not a shelf.

## One file per command

Name the file after the command it aims to become, so promoting it is a move rather than a rewrite:

```
_incubation/
├── README.md
├── TEMPLATE.ps1
└── Get-Something.ps1      # a candidate
```

Try a candidate in a session by dot-sourcing it — no module to import, no manifest to touch:

```powershell
. ./_incubation/Get-Something.ps1
Get-Something -Whatever 'a value'
```

## House style, even before it ships

Write it the way the module will want it, because that is what makes promotion cheap:

- **An approved verb, with the old name kept as an alias** if your fingers type something else.
- **Comment-based help** — a synopsis, the parameters, and at least one example.
- **`[CmdletBinding()]`**, so `-Verbose`, `-ErrorAction` and `ShouldProcess` behave like the rest of the module.
- **No machine-specific paths or credentials** — read them from the environment.
- **Emit objects, never formatted tables**, so a caller can pipeline the result.

`TEMPLATE.ps1` is that shape, ready to copy.

## Promoting a candidate

When a command has earned its place, it is an ordinary change to the module:

1. Move it into the theme module it belongs to. For a new theme, add `surmene/<theme>.psm1` **and** declare it in the
   manifest's `NestedModules` — the structure guard test fails until those two agree.
2. Add a test file under `tests/`, in the same shape as the others.
3. Add its row to `docs/COMMANDS.md` — the documentation guard test fails until every exported command is listed.
4. Bump `ModuleVersion`, add a `CHANGELOG.md` entry, and delete the file from here.
5. Publish it the usual way: a release from `main`.

A candidate that has shipped but is still sitting in this folder is the one way this folder can lie.

## Retiring a candidate

Delete it, and say why in the commit. An untouched file here is a decision nobody has made yet, and after a while the
honest answer is usually no.
