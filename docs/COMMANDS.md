# surmene command index

Every exported command. Each command is one file under `src/Public/`, so a row here maps one-to-one to a file you can read.

Legend: **Alias** is the shorthand you can type instead; an empty alias cell means the function name is the only way
in. Commands marked `†` need an external tool (noted in the row).

The 67 commands this module used to export — the git, filesystem, Linux, prompt, crypto, .NET and local-AI helpers —
are kept in the repository under `src/Private/`: loaded by the module, not exported, so nothing is lost and any of
them can be promoted back into `src/Public/`. The tests that cover them are in
[`tests-disabled/`](../tests-disabled/README.md).

---

## SSH

| Command | Alias | What it does |
|---|---|---|
| `Get-SshConfigHosts` | | List the hosts in `~/.ssh/config`, with the settings — and the `Host *` defaults — that apply to each. † (`ssh` with `-Connect`) |
| `New-SshKeyPair` | | Create a throwaway key pair under `~/.ssh/temp`, with a name that cannot collide and permissions already correct. † (`ssh-keygen`) |
| `Copy-SshId` | | Install a local public key in the remote `~/.ssh/authorized_keys`, resolving the host through `ssh -G`; safe to run twice. † (`ssh`) |
| `Set-SshKeyAcl` | | Restrict a key file or folder to its owner so OpenSSH accepts it — mode 600/700 on Unix, inherited access dropped on Windows. † (`chmod`, or `icacls` on Windows) |

## Git

| Command | Alias | What it does |
|---|---|---|
| `Set-GitPersonalEmail` | `git-set-personal` | Set the local repository's `user.email` to the personal (noreply) address — for a personal repo on a machine whose global identity is a work one. Only the local repository is touched. |

## Environment and configuration

| Command | Alias | What it does |
|---|---|---|
| `Switch-EnvFile` | | Point the module at a different `.env` file and re-import it. |

## Text, pipeline and clipboard

| Command | Alias | What it does |
|---|---|---|
| `Format-Upper` | `upper` | Uppercase the pipeline input. |
| `Format-Lower` | `lower` | Lowercase the pipeline input. |
| `Invoke-XArgs` | `xargs` | Run a command once per piped item, substituting each into `{}`. |
| `Select-Email` | `emails` | Extract email addresses from piped text. |
| `Out-Clipboard` | | Format the pipeline output and copy it to the clipboard. † |

## Introspection

| Command | Alias | What it does |
|---|---|---|
| `Get-Definition` | `def` | Print the definition of a command. |

## Wrappers

| Command | Alias | What it does |
|---|---|---|
| `Set-Wrapper` | `xalias` | Create a wrapper function around an executable, with optional default arguments. |

## Windows packages

| Command | Alias | What it does |
|---|---|---|
| `Update-WinGetPackageByPrefix` | | Upgrade every installed WinGet package whose id starts with a prefix. Windows only. † (`winget`) |
