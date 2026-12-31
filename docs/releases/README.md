# Release notes

One page per release of the `surmene` module, newest first. Each page is generated — every one from that release's own package on the [MyGet feed](https://www.myget.org/F/guneysu), except [`next.md`](next.md), which is read from the working tree because it has not been published — and lists the commands that release touched, grouped the way the module grouped them, with the alias of each and a marker for how it moved. A command the release carried over unchanged is not listed: an inventory is `docs/COMMANDS.md`, and a release's own package is its surface.

| | Meaning |
| :-- | :-- |
| ✨ | added in this release |
| 🔄 | updated in this release |
| 🔁 | renamed in this release |
| ❌ | removed in this release — listed in the change table, since it is gone from the surface |

| Release | Date | Commands | Grouping |
| :-- | :-- | ---: | :-- |
| [next](next.md) — unreleased | — | 14 | theme |
| [v0.4.0](v0.4.0.md) **(latest release)** | 2026-12-31 | 14 | theme |
| [v0.3.0](v0.3.0.md) | 2026-12-17 | 78 | theme |
| [v0.2.0](v0.2.0.md) | 2026-12-17 | 74 | theme |
| [v0.0.6](v0.0.6.md) | 2025-08-17 | 77 | the module's own files |
| [v0.0.5](v0.0.5.md) | 2025-04-20 | 76 | the module's own files |
| [v0.0.4](v0.0.4.md) | 2025-04-20 | 76 | the module's own files |
| [v0.0.3](v0.0.3.md) | 2025-04-06 | 75 | the module's own files |
| [v0.0.2](v0.0.2.md) | 2025-04-05 | 36 | the module's own files |
| [v0.0.1](v0.0.1.md) | 2025-04-03 | 0 | the module's own files |

`0.0.1` through `0.0.6` are the earlier, prompt-focused module, published from a private GitLab repository. It had no tests and no CI, and `0.2.0` is its successor rather than a continuation of its layout. `0.0.1` is an empty package: the manifest and a zero-byte module.
