# surmene command index

Every exported command, grouped by theme. Each theme is one submodule file under `surmene/`, so a group here maps
one-to-one to a file you can read.

Legend: **Alias** is the shorthand you can type instead; an empty alias cell means the function name is the only way
in. Commands marked `†` need an external tool (noted in the row).

---

## Git

| Command | Alias | What it does |
|---|---|---|
| `Get-GitDirectory` | | Path to the current repository's `.git` directory. |
| `Get-GitLocalConfig` | `git-local-conf` | Print the repository's local git config. |
| `Get-GitGlobalConfig` | `git-global-conf` | Print the global git config. |
| `Edit-GitLocalConfig` | `git-edit-local-conf` | Open the local git config in `$EDITOR`. |
| `Edit-GitGlobalConfig` | `git-edit-global-conf` | Open the global git config in `$EDITOR`. |
| `Set-GitPersonalEmail` | `git-set-personal` | Set the local repo's `user.email` to the personal (noreply) address. |
| `Reset-GitAuthors` | `git-reset-authors` | Rewrite history from the root and re-stamp every commit with the current identity. **Destructive.** |
| `Get-CloneCommand` | `clone-command` | Copy a ready-to-run `git clone <origin>` line for the current repo. |
| `Invoke-Clone` | `clone` | Clone a repo into the repos root (derives the path from the URL) and switch to it. |
| `New-BranchName` | `branch-name` | Slugify free text into a branch name — a leading issue key, or `feature/` by default and `bugfix/`, `hotfix/`, `chore/`, `docs/`, `refactor/`, `test/` from a switch. |
| `Find-GitHistory` | | Find commits whose diff contains a pattern, optionally limited to a pathspec such as `*.cs`. |
| `gs` `gaa` `gd` `gds` `gpull` `gco` `gf` | | One-keystroke git: `status`, `add .`, `diff`, `diff --staged`, `pull`, `checkout`, `fetch --all`. |

## Filesystem and navigation

| Command | Alias | What it does |
|---|---|---|
| `Invoke-ListDirectoryList` | `lsd` | List directories only, in the current location. |
| `Get-EmptyDirectory` | `led` | List the directories that hold nothing. Hidden entries count as content, so a directory holding only a `.gitignore` is not reported; `-EmptyOfFiles` matches a tree with no files anywhere inside it. |
| `Invoke-CopyFullPath` | `cfp` | Resolve a path and copy the absolute path to the clipboard. † |
| `Invoke-Touch` | `touch` | Create a file, or bump its timestamp if it already exists. |
| `Get-MagicBytes` | `magix` | Show the first two bytes of a file (magic number) as hex. |
| `..` `...` `....` `.....` | | `Push-Location` up one, two, three, four levels. |
| `Invoke-Nav` | `nav` | Pick a directory with `fzf` and `Push-Location` into it. † |
| `Invoke-NavigateProjects` | `repos` | `fzf` picker over the repos root (`$env:REPOS`), skipping `.git`, `node_modules`, `bin`, `obj`. † |
| `Set-Title` | `title` | Set the terminal title to the repo or folder name, or to a string you pass. |
| `Invoke-Exit` | `q` | Exit the current session. |

## Linux and system

| Command | Alias | What it does |
|---|---|---|
| `Get-PSVersionInfo` | `psversion` | Show `$PSVersionTable`. |
| `Get-BootTime` | | When the machine last booted. † |
| `Get-ComputerModel` | | Hardware model of this machine. † |
| `Get-SerialNumber` | | System serial number. † (may need root) |
| `Get-RecentErrors` | `errors-per-day` | Count system errors per day for the last 30 days (was `Get-ErrorsPerDay`, Event Log on Windows, `journalctl` here). † |
| `Show-Path` | | Print the `PATH` entries as a numbered table. |
| `Update-OpenWebUi` | | Pull and recreate the Open WebUI container. † (`podman`) |

## Environment and configuration

| Command | Alias | What it does |
|---|---|---|
| `Import-Env` | `dotenv` | Import a `.env` file as environment variables (or `-Type Regular` for script variables). Supports `-WhatIf`, `-Dump`. |
| `Read-Env` | | Read `.env` from the current directory into environment variables and show what was set. |
| `Switch-EnvFile` | | Point the module at a different `.env` file and re-import it. |
| `Resolve-EnvFilePath` | | Resolve which `.env` applies to the current folder or repo root. Always available; the automatic import driven by it stays behind `SURMENE_AUTO_ENV`. |
| `Invoke-Export` | `export` | List all environment variables. |

## Text and pipeline

| Command | Alias | What it does |
|---|---|---|
| `Format-Upper` | `upper` | Uppercase the pipeline input. |
| `Format-Lower` | `lower` | Lowercase the pipeline input. |
| `Invoke-XArgs` | `xargs` | Run a command once per piped item, substituting each into `{}`. |
| `Select-Email` | `emails` | Extract email addresses from piped text. |
| `Out-Clipboard` | | Format the pipeline output and copy it to the clipboard. † |

## Network, web and AI

| Command | Alias | What it does |
|---|---|---|
| `Get-PublicIP` | `public-ip` | Print the current public IP address. † |
| `Invoke-JinaCurl` | `jcurl` | Fetch a page as clean, readable markdown through the Jina reader. † (needs `JINA_AI_TOKEN`) |
| `Invoke-SummarizeWithOllama` | `summarize` | Summarize a URL in at most 10 sentences using a local Ollama model. † (needs `ollama`) |
| `Get-QrLink` | | Return a QR-code image URL for the text you pass. |
| `Send-WakeOnLan` | `wol` | Wake a machine by MAC address (MAC or IP:MAC, optional broadcast address and port). |

## SSH

| Command | Alias | What it does |
|---|---|---|
| `Get-SshConfigHosts` | | List the hosts in `~/.ssh/config`, with the settings — and the `Host *` defaults — that apply to each. † (`ssh` with `-Connect`) |
| `New-SshKeyPair` | | Create a throwaway key pair under `~/.ssh/temp`, with a name that cannot collide and permissions already correct. † (`ssh-keygen`) |
| `Copy-SshId` | | Install a local public key in the remote `~/.ssh/authorized_keys`, resolving the host through `ssh -G`; safe to run twice. † (`ssh`) |
| `Set-SshKeyAcl` | | Restrict a key file or folder to its owner so OpenSSH accepts it — mode 600/700 on Unix, inherited access dropped on Windows. † (`chmod`, or `icacls` on Windows) |

## .NET and dev tooling

| Command | Alias | What it does |
|---|---|---|
| `Get-Solutions` | | List all `.sln` files recursively. |
| `Open-Solutions` | | Open every `.sln` found (default app on the platform). |
| `Start-Project` | | Run each `*Host.csproj` found recursively with `dotnet run`. |
| `Find-DbContexts` | | List EF Core `DbContext`s (`dotnet ef`). † |
| `Get-Migrations` | | List EF Core migrations (`dotnet ef`). † |
| `Get-LoadedAssemblies` | | List the loaded .NET assemblies. |
| `Show-LoadedAssemblies` | | Same, in a grid view. |
| `New-Func` | | Generate a skeleton function from a verb, a noun and an argument list. |
| `New-PSModule` | | Scaffold a new PowerShell module (folder, manifest, `psm1`). |
| `Get-Definition` | `def` | Print the definition of a command. |
| `Get-CommandModule` | | Show which module provides a command. |
| `Get-Functions` | | List all available functions, newest sources first. |
| `Get-PredefinedAliases` | | List the aliases defined outside any module. |
| `Get-MicrosoftAliases` | | List the aliases that shipped with PowerShell itself. |

## Prompt, shell and appearance

| Command | Alias | What it does |
|---|---|---|
| `Switch-Prompt` | | Swap the prompt to a predefined style (`PromptType`: Default, Minimal, Basic, TimeBased, Fancy, Advance, Custom, MinimalCustom, MinimalCustomAlt). |
| `Set-MinimalPrompt` | `minimal-prompt` | Reset the prompt to an empty one. |
| `Write-CurrentDir` | | Print the current path, home collapsed to `~`, with colours. |
| `Show-Greeting` | `Greet` | Print the current date and time. |
| `Edit-Profile` | `edit-profile` | Open your PowerShell profile in `$EDITOR`. |

## Crypto

| Command | Alias | What it does |
|---|---|---|
| `Get-Key` | | Derive a 256-bit key from a passphrase and salt (PBKDF2). |
| `Get-AesEncrypted` | | AES-CBC encrypt a string with a passphrase and salt, returning Base64. |

> Both crypto helpers are built on unauthenticated AES-CBC. Treat them as obfuscation for throwaway values, not as a
> substitute for a real secret store, and never pass secrets on a command line that gets logged.

## Wrappers and aliases

| Command | Alias | What it does |
|---|---|---|
| `Set-Wrapper` | `xalias` | Create a wrapper function around an executable, with optional default arguments. |
| `Get-Wrappers` | `wrappers` | List every wrapper currently defined. |

Wrappers created at load time (cross-platform ones only):

| Wrapper | Wraps | Default arguments |
|---|---|---|
| `create-virtual-env` | `python` | `-m venv .venv` |
| `upgrade-pip` | `python` | `-m pip install --upgrade pip` |
| `dotnet-install-global-tool` | `dotnet` | `tool install -g --source https://api.nuget.org/v3/index.json` |
| `kubectl` | `minikube` | `kubectl --` |

Global aliases set at load: `gg` → `lazygit`, `which` → `Get-Command`.
