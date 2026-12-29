# surmene next

**Unreleased** · tracks the integration branch · the manifest still reports `0.3.0` · [changes since v0.3.0](https://github.com/guneysus/surmene.ps1/compare/v0.3.0...main) · [from v0.3.0](v0.3.0.md)

This page is **the next release, before it has a number**. It is generated from the working tree rather than a published package — the one page here that is — and diffed against v0.3.0, so it answers what is in the module now that is not in the newest release. When a version is cut, the rows move out of `## Unreleased` in `CHANGELOG.md` into a dated heading, `vX.Y.Z.md` replaces this page, and this one returns to empty.

**80 commands** across 11 groups, with 35 aliases — 2 added and 1 updated since v0.3.0, and no command removed or renamed.

Change markers below are **relative to v0.3.0**:

| | Meaning |
| :-- | :-- |
| ✨ | new since v0.3.0, not in any release yet |
| 🔄 | changed since v0.3.0 |
| ➖ | already in v0.3.0, unchanged since |

## Commands, by group

Within a group: what is new since the last release, then what is kept. Sorted by the noun, so commands sharing one sit together — `Get-Foo` beside `Set-Foo`.

### Git — `git`

| | Command | Alias | What it does |
| :-- | :-- | :-- | :-- |
| ✨ | `Find-GitHistory` |  | Find the commits whose diff contains a pattern, optionally within matching paths. |
| 🔄 | `New-BranchName` | `branch-name` | Slugify free text into a git branch name, with an issue key or a type prefix at the front. |
| ➖ | `Invoke-Clone` | `clone` | Clone a repository into the repos root and switch to it. |
| ➖ | `Get-CloneCommand` | `clone-command` | Copy a ready-to-run git clone line for the current repository to the clipboard. |
| ➖ | `gaa` |  | git add . — stage everything in the current directory. |
| ➖ | `gco` |  | git checkout. |
| ➖ | `gd` |  | git diff. |
| ➖ | `gds` |  | git diff --staged. |
| ➖ | `gf` |  | git fetch --all. |
| ➖ | `Reset-GitAuthors` | `git-reset-authors` | Rewrite history from the root and re-stamp every commit with the current identity. |
| ➖ | `Get-GitDirectory` |  | Path to the current repository's .git directory. |
| ➖ | `Edit-GitGlobalConfig` | `git-edit-global-conf` | Open the global git config in $EDITOR. |
| ➖ | `Get-GitGlobalConfig` | `git-global-conf` | Print the global git config. |
| ➖ | `Edit-GitLocalConfig` | `git-edit-local-conf` | Open the local git config in $EDITOR. |
| ➖ | `Get-GitLocalConfig` | `git-local-conf` | Print the repository's local git config. |
| ➖ | `Set-GitPersonalEmail` | `git-set-personal` | Set the local repository's user.email to your personal (noreply) address. |
| ➖ | `gpull` |  | git pull. |
| ➖ | `gs` |  | git status. |

### Filesystem and navigation — `fs`

| | Command | Alias | What it does |
| :-- | :-- | :-- | :-- |
| ✨ | `Get-EmptyDirectory` | `led` | List the directories that hold nothing. |
| ➖ | `..` |  | Push-Location up one directory. |
| ➖ | `...` |  | Push-Location up two directories. |
| ➖ | `....` |  | Push-Location up three directories. |
| ➖ | `.....` |  | Push-Location up four directories. |
| ➖ | `Invoke-CopyFullPath` | `cfp` | Resolve a path and copy the absolute path to the clipboard. |
| ➖ | `Invoke-Exit` | `q` | Exit the current session. |
| ➖ | `Invoke-ListDirectoryList` | `lsd` | List directories only. |
| ➖ | `Get-MagicBytes` |  | Show the first two bytes of a file — its magic number — as hex. |
| ➖ | `Invoke-Nav` | `nav` | Pick a directory with fzf and switch to it. |
| ➖ | `Invoke-NavigateProjects` | `repos` | Interactive fzf picker over the repos root, then switch to the chosen project. |
| ➖ | `Set-Title` | `title` | Set the terminal title to the repository or folder name, or to a string you pass. |
| ➖ | `Invoke-Touch` | `touch` | Create a file, or bump its timestamp if it already exists. |

### Linux and system — `linux`

| | Command | Alias | What it does |
| :-- | :-- | :-- | :-- |
| ➖ | `Get-BootTime` |  | Show when this machine last booted. |
| ➖ | `Get-ComputerModel` |  | Show this machine's hardware model. |
| ➖ | `Update-OpenWebUi` |  | Pull the latest Open WebUI image and recreate its container. |
| ➖ | `Show-Path` |  | Print the PATH entries as a numbered table. |
| ➖ | `Get-PSVersionInfo` | `psversion` | Show $PSVersionTable. |
| ➖ | `Get-RecentErrors` | `errors-per-day` | Count system errors per day for the last N days. |
| ➖ | `Get-SerialNumber` |  | Show the system serial number. |

### Environment and configuration — `env`

| | Command | Alias | What it does |
| :-- | :-- | :-- | :-- |
| ➖ | `Import-Env` | `dotenv` | Import a .env file as environment variables, or as script variables. |
| ➖ | `Read-Env` |  | Load ./.env into environment variables and show what was set. |
| ➖ | `Switch-EnvFile` |  | Point the module at a different .env file and import it. |
| ➖ | `Resolve-EnvFilePath` |  | Resolve which .env file applies to the current folder or repository root. |
| ➖ | `Invoke-Export` | `export` | List every environment variable. |

### Text and pipeline — `text`

| | Command | Alias | What it does |
| :-- | :-- | :-- | :-- |
| ➖ | `Out-Clipboard` |  | Send the pipeline output to the clipboard as text. |
| ➖ | `Select-Email` | `emails` | Extract email addresses from piped text. |
| ➖ | `Format-Lower` | `lower` | Lowercase the pipeline input. |
| ➖ | `Format-Upper` | `upper` | Uppercase the pipeline input. |
| ➖ | `Invoke-XArgs` | `xargs` | Run a command once per piped item, substituting each item into {}. |

### Network, web and AI — `net`

| | Command | Alias | What it does |
| :-- | :-- | :-- | :-- |
| ➖ | `Invoke-JinaCurl` | `jcurl` | Fetch a page as clean, readable text through the Jina reader. |
| ➖ | `Get-PublicIP` | `public-ip` | Print the current public IP address. |
| ➖ | `Get-QrLink` |  | Return a QR-code image URL for the text you pass. |
| ➖ | `Invoke-SummarizeWithOllama` | `summarize` | Summarize a URL with a local Ollama model. |
| ➖ | `Send-WakeOnLan` | `wol` | Wake a machine by MAC address. |

### SSH — `ssh`

| | Command | Alias | What it does |
| :-- | :-- | :-- | :-- |
| ➖ | `Get-SshConfigHosts` |  | List the hosts configured in an OpenSSH client config. |
| ➖ | `Copy-SshId` |  | Install a local public key on a remote host, the way ssh-copy-id does. |
| ➖ | `Set-SshKeyAcl` |  | Restrict a file or folder to its owner, so OpenSSH will accept it. |
| ➖ | `New-SshKeyPair` |  | Create a throwaway SSH key pair, with a name that cannot collide and permissions that are already correct. |

### .NET and dev tooling — `dotnet`

| | Command | Alias | What it does |
| :-- | :-- | :-- | :-- |
| ➖ | `Get-CommandModule` |  | Show which module provides a command. |
| ➖ | `Find-DbContexts` |  | List the EF Core DbContexts in the current project (dotnet ef dbcontext list). |
| ➖ | `Get-Definition` | `def` | Print the definition of a command. |
| ➖ | `New-Func` |  | Generate a skeleton function from a verb, a noun and an argument list. |
| ➖ | `Get-Functions` |  | List all available functions, newest sources first. |
| ➖ | `Get-LoadedAssemblies` |  | List the loaded .NET assemblies. |
| ➖ | `Show-LoadedAssemblies` |  | Show the loaded .NET assemblies in a grid, or as a table where there is no grid. |
| ➖ | `Get-MicrosoftAliases` |  | List the aliases that shipped with PowerShell itself. |
| ➖ | `Get-Migrations` |  | List the EF Core migrations in the current project (dotnet ef migrations list). |
| ➖ | `Get-PredefinedAliases` |  | List the aliases that are defined outside any module. |
| ➖ | `Start-Project` |  | Run each *Host.csproj found under the current directory. |
| ➖ | `New-PSModule` |  | Scaffold a new PowerShell module: folder, manifest and root module. |
| ➖ | `Get-Solutions` |  | List all .sln files recursively. |
| ➖ | `Open-Solutions` |  | Open every .sln found under the current directory. |

### Prompt, shell and appearance — `prompt`

| | Command | Alias | What it does |
| :-- | :-- | :-- | :-- |
| ➖ | `Write-CurrentDir` |  | Print the current directory with the home folder collapsed to ~ and middle segments abbreviated. |
| ➖ | `Show-Greeting` | `Greet` | Print the current date and time as a greeting. |
| ➖ | `Set-MinimalPrompt` | `minimal-prompt` | Reset the prompt to an empty one. |
| ➖ | `Edit-Profile` | `edit-profile` | Open your PowerShell profile in $EDITOR. |
| ➖ | `Switch-Prompt` |  | Swap the prompt to one of the predefined styles. |

### Crypto — `crypto`

| | Command | Alias | What it does |
| :-- | :-- | :-- | :-- |
| ➖ | `Get-AesEncrypted` |  | AES-CBC encrypt a string, returning Base64. |
| ➖ | `Get-Key` |  | Derive a 256-bit key from a passphrase and salt (PBKDF2). |

### Wrappers and aliases — `wrappers`

| | Command | Alias | What it does |
| :-- | :-- | :-- | :-- |
| ➖ | `Set-Wrapper` | `xalias` | Create a wrapper function around an executable, with optional default arguments. |
| ➖ | `Get-Wrappers` | `wrappers` | List every wrapper currently defined. |

## What has changed since v0.3.0

| Change | Command | Why |
| :-- | :-- | :-- |
| ✨ Added | `Get-EmptyDirectory` | List the directories that hold nothing, as objects that can be piped, filtered and sorted. Hidden entries count as content, so a directory holding only a `.gitignore` is not reported as empty; `-EmptyOfFiles` matches the wider thing, a tree with no files anywhere inside it. |
| ✨ Added | `Find-GitHistory` | Search history, not the working tree, for a text pattern across commits, optionally limited to a pathspec such as `*.cs`. Emits one object per matching commit with its sha, date, author and subject, so the result can be filtered and sorted rather than read off a screen. |
| 🔄 Updated | `New-BranchName` | The prefix now defaults to `feature/` where it previously produced a bare slug, and `-Bug`, `-Hotfix`, `-Chore`, `-Docs`, `-Refactor` and `-Test` select `bugfix/`, `hotfix/`, `chore/`, `docs/`, `refactor/` and `test/` in its place. A type switch leads and the issue key follows it, so `-Bug 'PICR-390 fix the flaky test'` gives `bugfix/PICR-390-fix-the-flaky-test`; an issue key with no switch keeps the shape it had. |

**Also** - `fs.psm1` and `git.psm1` each gained a command, the manifest's `FunctionsToExport` was extended, and the command index, `tests/fs.Tests.ps1`, `tests/git.Tests.ps1` and the command count in `AGENTS.md` were updated to match. `ModuleVersion` is unchanged: this is work in progress, and the release that carries it moves these rows into a version of its own. `docs/releases/` also gained a page per released version, generated from the published package, and `docs/releases/next.md` for this release, generated from the working tree. `New-BranchName`'s new default is carried through its help, its tests in `tests/git.Tests.ps1` and its command-index row, with `docs/command-usage.md` and `docs/releases/next.md` regenerated for it.

**Notes** — `Find-GitHistory` runs git's `-G`, so a commit matches when a line added or removed in its diff matches the pattern: the answer is the change itself rather than the file's content today, which is what separates it from grepping the working tree. A pathspec is passed through unchanged, so `-Path '*.cs'` means what git means by it. Its own test had to be fixed after the fact — the negative assertion wrote the pattern it was searching for as a literal in its own file, so from the commit that added the test `git log -G` found that literal there and the assertion matched the commit introducing it. The pattern is now built at run time, so it cannot appear in any commit, and the suite is re-run after the commit rather than before it.
