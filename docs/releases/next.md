# surmene next

**Unreleased** · tracks the integration branch · the manifest still reports `0.3.0` · [changes since v0.3.0](https://github.com/guneysus/surmene.ps1/compare/v0.3.0...main) · [from v0.3.0](v0.3.0.md)

This page is **the next release, before it has a number**. It is generated from the working tree rather than a published package — the one page here that is — and diffed against v0.3.0, so it answers what is in the module now that is not in the newest release. When a version is cut, the rows move out of `## Unreleased` in `CHANGELOG.md` into a dated heading, `vX.Y.Z.md` replaces this page, and this one returns to empty.

**10 commands** across 3 groups, with 5 aliases.

Change markers below are **relative to v0.3.0**:

| | Meaning |
| :-- | :-- |
| ✨ | new since v0.3.0, not in any release yet |
| 🔄 | changed since v0.3.0 |
| ➖ | already in v0.3.0, unchanged since |

## Commands, by group

Within a group: what is new since the last release, then what is kept. Sorted by the noun, so commands sharing one sit together — `Get-Foo` beside `Set-Foo`.

### common — `common`

| | Command | Alias | What it does |
| :-- | :-- | :-- | :-- |
| ➖ | `Get-Definition` | `def` | Print the definition of a command. |

### ssh — `ssh`

| | Command | Alias | What it does |
| :-- | :-- | :-- | :-- |
| ➖ | `Copy-SshId` |  | Install a local public key on a remote host, the way ssh-copy-id does. |
| ➖ | `Get-SshConfigHosts` |  | List the hosts configured in an OpenSSH client config. |
| ➖ | `New-SshKeyPair` |  | Create a throwaway SSH key pair, with a name that cannot collide and permissions that are already correct. |
| ➖ | `Set-SshKeyAcl` |  | Restrict a file or folder to its owner, so OpenSSH will accept it. |

### text — `text`

| | Command | Alias | What it does |
| :-- | :-- | :-- | :-- |
| ➖ | `Format-Lower` | `lower` | Lowercase the pipeline input. |
| ➖ | `Format-Upper` | `upper` | Uppercase the pipeline input. |
| ➖ | `Invoke-XArgs` | `xargs` | Run a command once per piped item, substituting each item into {}. |
| ➖ | `Out-Clipboard` |  | Send the pipeline output to the clipboard as text. |
| ➖ | `Select-Email` | `emails` | Extract email addresses from piped text. |

## What has changed since v0.3.0

_No command rows are recorded in `## Unreleased`; the module was re-laid out under `src/`._
