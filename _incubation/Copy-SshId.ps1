<#
.SYNOPSIS
    Copies a local SSH public key to a remote host using an alias defined in ~/.ssh/config.

.DESCRIPTION
    The Copy-SshId function emulates the Unix `ssh-copy-id` utility in PowerShell.
    It accepts a Host alias from your OpenSSH configuration file (~/.ssh/config),
    resolves all effective connection parameters via `ssh -G` (including HostName,
    User, Port, IdentityFile, and ProxyJump), locates or generates an appropriate
    SSH public key, and appends it to ~/.ssh/authorized_keys on the target host
    with secure permissions (700 for ~/.ssh and 600 for authorized_keys).

.PARAMETER HostName
    The Host alias defined in ~/.ssh/config (for example, 'my-server').
    Accepts positional input at position 0.

.PARAMETER IdentityFile
    Optional path to a specific private or public key file (supports '~' and
    environment variables). Overrides IdentityFile entries resolved from
    ~/.ssh/config and default key paths.

.INPUTS
    System.String
    You can pipe a Host alias string to Copy-SshId.

.OUTPUTS
    None
    Writes status messages to the host and errors to the error stream.

.EXAMPLE
    PS> Copy-SshId my-server

    Resolves 'my-server' from ~/.ssh/config, selects the matching or default
    public key, and installs it into ~/.ssh/authorized_keys on the remote host.

.EXAMPLE
    PS> Copy-SshId -HostName prod-db -IdentityFile ~/.ssh/deploy_ed25519

    Installs the specified public key (~/.ssh/deploy_ed25519.pub) onto the
    'prod-db' host defined in ~/.ssh/config.

.EXAMPLE
    PS> 'web-01', 'web-02' | Copy-SshId

    Iterates over multiple SSH config aliases via pipeline input and installs
    the public key on each host.

.NOTES
    Author:  PowerShell SSH Utilities
    Requires: OpenSSH Client (`ssh` and `ssh-keygen`) in PATH.
    Remote Target: Assumes a POSIX-compliant remote shell (`sh`/`bash`) supporting
    `mkdir -p`, `chmod`, and `printf`. Does not deduplicate existing entries in
    ~/.ssh/authorized_keys.

.LINK
    https://learn.microsoft.com/en-us/windows-server/administration/openssh/openssh_keymanagement
#>
function Copy-SshId {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$HostName,

        [Parameter(Mandatory = $false)]
        [string]$IdentityFile
    )

    begin {
        if (-not (Get-Command ssh -ErrorAction SilentlyContinue)) {
            throw "OpenSSH client ('ssh') was not found in PATH."
        }
    }

    process {
        # Resolve effective SSH config options for the given Host alias
        $sshConfigLines = & ssh -G $HostName 2>$null
        if ($LASTEXITCODE -ne 0 -or -not $sshConfigLines) {
            Write-Error "Could not resolve SSH config for host '$HostName'."
            return
        }

        $config = @{}
        foreach ($line in $sshConfigLines) {
            if ($line -match '^\s*(\S+)\s+(.*)$') {
                $key = $matches[1].ToLowerInvariant()
                $val = $matches[2].Trim()
                if (-not $config.ContainsKey($key)) {
                    $config[$key] = @()
                }
                $config[$key] += $val
            }
        }

        # Determine which public key to copy
        $pubKeyPath = $null
        if ($IdentityFile) {
            $expanded = [Environment]::ExpandEnvironmentVariables($IdentityFile) -replace '^~', $HOME
            $pubKeyPath = if ($expanded.EndsWith('.pub')) { $expanded } else { "$expanded.pub" }
        }
        elseif ($config.ContainsKey('identityfile')) {
            foreach ($id in $config['identityfile']) {
                $expanded = [Environment]::ExpandEnvironmentVariables($id) -replace '^~', $HOME
                $candidatePub = if ($expanded.EndsWith('.pub')) { $expanded } else { "$expanded.pub" }
                if (Test-Path -LiteralPath $candidatePub) {
                    $pubKeyPath = $candidatePub
                    break
                }
            }
        }

        # Fall back to common default keys or generate an ed25519 key if none exist
        if (-not $pubKeyPath -or -not (Test-Path -LiteralPath $pubKeyPath)) {
            $defaultPubs = @(
                "$HOME\.ssh\id_ed25519.pub",
                "$HOME\.ssh\id_rsa.pub",
                "$HOME\.ssh\id_ecdsa.pub"
            )
            $pubKeyPath = $defaultPubs | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1

            if (-not $pubKeyPath) {
                $newKey = "$HOME\.ssh\id_ed25519"
                Write-Host "No public key found. Generating $newKey..." -ForegroundColor Yellow
                if (-not (Test-Path -LiteralPath "$HOME\.ssh")) {
                    New-Item -ItemType Directory -Path "$HOME\.ssh" -Force | Out-Null
                }
                & ssh-keygen -t ed25519 -f $newKey
                if ($LASTEXITCODE -ne 0) {
                    Write-Error "ssh-keygen failed."
                    return
                }
                $pubKeyPath = "$newKey.pub"
            }
        }

        if (-not (Test-Path -LiteralPath $pubKeyPath)) {
            Write-Error "Public key file '$pubKeyPath' was not found."
            return
        }

        $pubKeyContent = (Get-Content -LiteralPath $pubKeyPath -Raw).Trim()
        if ([string]::IsNullOrWhiteSpace($pubKeyContent)) {
            Write-Error "Public key file '$pubKeyPath' is empty."
            return
        }

        # Escape single quotes for POSIX remote shell
        $escapedPubKey = $pubKeyContent -replace "'", "'\\''"
        $remoteCmd = "mkdir -p ~/.ssh && chmod 700 ~/.ssh && printf '%s\n' '$escapedPubKey' >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"

        Write-Host "Copying '$pubKeyPath' to '$HostName'..." -ForegroundColor Cyan
        & ssh $HostName $remoteCmd

        if ($LASTEXITCODE -eq 0) {
            Write-Host "SSH public key successfully installed on '$HostName'." -ForegroundColor Green
        }
        else {
            Write-Error "Failed to copy SSH key to '$HostName' (exit code $LASTEXITCODE)."
        }
    }
}