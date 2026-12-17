<#
    SSH keys and host configuration — the everyday parts of working with ssh: what is in the config, making a
    throwaway pair, installing a key on a host, and fixing the permissions OpenSSH refuses to accept.
#>

<#
.SYNOPSIS
    List the hosts configured in an OpenSSH client config.
.DESCRIPTION
    Parses an OpenSSH client config — by default `~/.ssh/config` — and emits one object per host alias, carrying the
    HostName, User, Port and IdentityFile that apply to it. A `Host *` block is treated the way ssh treats it, as
    defaults for the hosts rather than as a host of its own, and a `Host a b` line yields an object per alias.

    This reads the file it is given; it does not resolve the config the way ssh does. `Include`, `Match` and pattern
    wildcards other than `*` are not expanded, and the first value of a keyword wins, as in ssh.
.PARAMETER ConfigPath
    The config file to read. Defaults to `~/.ssh/config`.
.PARAMETER Connect
    After listing, ask which host to connect to and run `ssh` for it. Needs `ssh` on the path.
.EXAMPLE
    Get-SshConfigHosts
.EXAMPLE
    Get-SshConfigHosts -Connect
.EXAMPLE
    Get-SshConfigHosts | Where-Object Port -ne 22

    The hosts that are not on the default port.
.OUTPUTS
    PSCustomObject with Host, HostName, User, Port and IdentityFile.
#>
function Get-SshConfigHosts {
    # SupportsShouldProcess for -Connect, which runs ssh and is therefore worth a -WhatIf.
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $ConfigPath = (Join-Path $HOME '.ssh/config'),

        [switch] $Connect
    )

    if (-not (Test-Path -LiteralPath $ConfigPath)) {
        Write-Error "No SSH config at '$ConfigPath'."
        return
    }

    # Parse into one block per Host line. Values are hashtables, so the first occurrence of a keyword wins, as in ssh.
    $blocks = [System.Collections.Generic.List[object]]::new()

    foreach ($line in Get-Content -LiteralPath $ConfigPath) {
        $trimmed = $line.Trim()
        if (-not $trimmed -or $trimmed.StartsWith('#')) { continue }

        $parts = $trimmed -split '\s+', 2
        $keyword = $parts[0].ToLowerInvariant()
        $value = if ($parts.Count -gt 1) { $parts[1].Trim() } else { '' }

        if ($keyword -eq 'host') {
            $blocks.Add([pscustomobject]@{
                    Aliases = @($value -split '[\s,]+' | Where-Object { $_ })
                    Values  = @{}
                })
            continue
        }

        if ($blocks.Count -eq 0) { continue }   # a setting before the first Host line applies to nothing
        $values = $blocks[$blocks.Count - 1].Values
        if (-not $values.ContainsKey($keyword)) { $values[$keyword] = $value }
    }

    # A `Host *` block is defaults for every host, wherever it sits in the file.
    $defaults = @{}
    foreach ($block in $blocks) {
        if ($block.Aliases -contains '*') {
            foreach ($key in $block.Values.Keys) {
                if (-not $defaults.ContainsKey($key)) { $defaults[$key] = $block.Values[$key] }
            }
        }
    }

    $hosts = foreach ($block in $blocks) {
        if ($block.Aliases -contains '*') { continue }

        foreach ($key in $defaults.Keys) {
            if (-not $block.Values.ContainsKey($key)) { $block.Values[$key] = $defaults[$key] }
        }

        foreach ($alias in $block.Aliases) {
            [pscustomobject]@{
                Host         = $alias
                HostName     = if ($block.Values.ContainsKey('hostname')) { $block.Values['hostname'] } else { $alias }
                User         = if ($block.Values.ContainsKey('user')) { $block.Values['user'] } else { [Environment]::UserName }
                Port         = if ($block.Values.ContainsKey('port')) { $block.Values['port'] } else { '22' }
                IdentityFile = if ($block.Values.ContainsKey('identityfile')) { $block.Values['identityfile'] } else { '' }
            }
        }
    }

    if (-not $hosts) {
        Write-Verbose "No hosts in $ConfigPath."
        return
    }

    $hosts

    if ($Connect) {
        $names = ($hosts.Host) -join ', '
        $choice = Read-Host "Connect to which host? ($names)"
        $match = $hosts | Where-Object Host -eq $choice | Select-Object -First 1

        if (-not $match) {
            Write-Error "'$choice' is not a host in $ConfigPath."
            return
        }

        if (-not (Get-Command ssh -ErrorAction SilentlyContinue)) {
            Write-Error 'ssh is not on the path.'
            return
        }

        if ($PSCmdlet.ShouldProcess($match.Host, 'ssh')) {
            & ssh $match.Host
        }
    }
}

<#
.SYNOPSIS
    Restrict a file or folder to its owner, so OpenSSH will accept it.
.DESCRIPTION
    OpenSSH refuses a private key that other users can read, and says so in the two dialects: "Permissions 0644 for
    '...' are too open" on Unix, "Bad permissions. Try removing permissions for user: \Everyone" on Windows. This
    fixes either: mode 600 for a file, 700 for a folder, so the owner can read and write and can create keys inside.

    On Unix that is the mode bits. On Windows it drops the inherited ACEs that drag Everyone in, deletes the broad
    principals by SID so it behaves the same on any locale, and grants the owner read on a file or modify on a folder.
.PARAMETER Path
    The file or folder to restrict.
.EXAMPLE
    Set-SshKeyAcl ~/.ssh/id_ed25519
.EXAMPLE
    Set-SshKeyAcl ~/.ssh/temp -WhatIf
.INPUTS
    System.String. A path can be piped in.
#>
function Set-SshKeyAcl {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [string] $Path
    )

    process {
        if (-not (Test-Path -LiteralPath $Path)) {
            Write-Error "Nothing at '$Path'."
            return
        }

        # -Force: .ssh and authorized_keys are dotfiles, and Get-Item needs it to see them on Unix.
        $item = Get-Item -Force -LiteralPath $Path
        $folder = $item.PSIsContainer

        if ($IsWindows) {
            if (-not (Get-Command icacls -ErrorAction SilentlyContinue)) {
                Write-Error "icacls is needed to restrict '$Path' on Windows."
                return
            }

            $owner = if ([string]::IsNullOrEmpty($env:USERDOMAIN)) { $env:USERNAME }
            else { "$($env:USERDOMAIN)\$($env:USERNAME)" }
            $rights = if ($folder) { 'M' } else { 'R' }

            if (-not $PSCmdlet.ShouldProcess($Path, "strip inherited access and grant $owner ($rights)")) { return }

            # Inherited ACEs are how Everyone arrives from the parent folder.
            icacls $Path /inheritance:r | Out-Null

            # Delete broad principals by SID, not by name, so a localised Windows behaves the same.
            #   S-1-1-0     = Everyone   S-1-5-32-545 = BUILTIN\Users   S-1-5-11 = Authenticated Users
            foreach ($sid in '*S-1-1-0', '*S-1-5-32-545', '*S-1-5-11') {
                icacls $Path /remove:g $sid 2>&1 | Out-Null
            }

            # A folder needs modify, or a key cannot be created inside it.
            icacls $Path /grant:r "${owner}:($rights)" | Out-Null
        }
        else {
            if (-not (Get-Command chmod -ErrorAction SilentlyContinue)) {
                Write-Error "chmod is needed to restrict '$Path'."
                return
            }

            $mode = if ($folder) { '700' } else { '600' }
            if ($PSCmdlet.ShouldProcess($Path, "chmod $mode")) {
                & chmod $mode -- $Path
            }
        }
    }
}

<#
.SYNOPSIS
    Create a throwaway SSH key pair, with a name that cannot collide and permissions that are already correct.
.DESCRIPTION
    Generates an ed25519 (or rsa/ecdsa) key pair, by default under `~/.ssh/temp`, and returns an object describing it.
    The name combines the key type, a timestamp and a random suffix and is re-rolled until neither half exists, so an
    existing key is never overwritten. The containing folder is restricted before generation and the private key after
    it, which is what stops OpenSSH rejecting the key for its permissions.

    The public key is copied to the clipboard unless `-NoClipboard`. Throw the pair away when you are done with it —
    this is for a credential you intend to delete, not for a key you keep.
.PARAMETER Type
    Key algorithm: ed25519 (default), rsa or ecdsa.
.PARAMETER Bits
    Key size, used only with `-Type rsa`. Defaults to 4096, and is ignored for ed25519 and ecdsa.
.PARAMETER Comment
    Comment stored in the public key. Defaults to `temp-<user>@<machine>`.
.PARAMETER Passphrase
    Let ssh-keygen prompt for a passphrase instead of creating a key with none. A key with no passphrase is only
    appropriate for a short-lived, throwaway credential.
.PARAMETER Directory
    Where to create the pair. Defaults to `~/.ssh/temp`.
.PARAMETER NoClipboard
    Do not copy the public key to the clipboard.
.EXAMPLE
    New-SshKeyPair
.EXAMPLE
    $k = New-SshKeyPair -Type rsa -Bits 4096 -Passphrase
    ssh -i $k.PrivateKeyPath -o IdentitiesOnly=yes ahmed@my-server
.EXAMPLE
    $k = New-SshKeyPair -NoClipboard
    Copy-SshId -HostName my-server -IdentityFile $k.PrivateKeyPath
    Remove-Item $k.PrivateKeyPath, $k.PublicKeyPath -Force      # done with it
.OUTPUTS
    PSCustomObject with Type, PrivateKeyPath, PublicKeyPath, PublicKey, Fingerprint, Directory and CreatedAt.
.NOTES
    Needs `ssh-keygen`. Only ever share the .pub contents; never the private file.
#>
function New-SshKeyPair {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
    [OutputType([pscustomobject])]
    param(
        [ValidateSet('ed25519', 'rsa', 'ecdsa')]
        [string] $Type = 'ed25519',

        [ValidateRange(2048, 16384)]
        [int] $Bits = 4096,

        [string] $Comment = "temp-$([Environment]::UserName)@$([Environment]::MachineName)",

        [switch] $Passphrase,

        [string] $Directory = (Join-Path $HOME '.ssh/temp'),

        [switch] $NoClipboard
    )

    if (-not (Get-Command ssh-keygen -ErrorAction SilentlyContinue)) {
        Write-Error 'ssh-keygen is not on the path; on Windows that is the OpenSSH Client optional feature.'
        return
    }

    # Use the path as given until it exists: -WhatIf has to be able to report before anything is created.
    if (Test-Path -LiteralPath $Directory) {
        $Directory = (Resolve-Path -LiteralPath $Directory).Path
    }

    # Re-roll until neither half of the name exists, so nothing is ever overwritten.
    do {
        $suffix = -join (1..4 | ForEach-Object { '{0:x}' -f (Get-Random -Minimum 0 -Maximum 16) })
        $base = 'id_{0}_{1}_{2}' -f $Type, (Get-Date -Format 'yyyyMMdd-HHmmss'), $suffix
        $private = Join-Path $Directory $base
    } until (-not (Test-Path -LiteralPath $private) -and -not (Test-Path -LiteralPath "$private.pub"))

    if (-not $PSCmdlet.ShouldProcess($private, 'generate an SSH key pair')) { return }

    if (-not (Test-Path -LiteralPath $Directory)) {
        New-Item -ItemType Directory -Path $Directory -Force | Out-Null
    }

    # Restrict the folder first: a key created in a folder that inherits Everyone fails for its permissions afterwards.
    Set-SshKeyAcl -Path $Directory

    $keygenArgs = @('-t', $Type, '-f', $private)
    if ($Type -eq 'rsa') { $keygenArgs += @('-b', $Bits) }

    if ($Passphrase) {
        Write-Verbose 'ssh-keygen will prompt for the passphrase.'
    }
    else {
        # An empty passphrase has to survive native-argument marshalling as an empty argument, not as no argument.
        $keygenArgs += @('-N', '')
    }

    $keygenArgs += @('-C', $Comment)

    Write-Verbose ("ssh-keygen {0}" -f ($keygenArgs -join ' '))
    & ssh-keygen @keygenArgs

    if ($LASTEXITCODE -ne 0) {
        Write-Error "ssh-keygen failed with exit code $LASTEXITCODE (key: $private)"
        return
    }

    $public = "$private.pub"
    if (-not (Test-Path -LiteralPath $public)) {
        Write-Error "ssh-keygen reported success but $public is missing."
        return
    }

    Set-SshKeyAcl -Path $private
    Set-SshKeyAcl -Path $public

    $publicKey = (Get-Content -LiteralPath $public -Raw).Trim()
    # "256 SHA256:abc… comment (ED25519)" — the fingerprint is the second field.
    $fingerprint = ((& ssh-keygen -lf $public) -split '\s+')[1]

    if (-not $NoClipboard) {
        try {
            $publicKey | Set-Clipboard
            Write-Verbose 'Public key copied to the clipboard.'
        }
        catch {
            Write-Warning "Could not copy to the clipboard: $($_.Exception.Message)"
        }
    }

    [pscustomobject]@{
        Type           = $Type
        PrivateKeyPath = $private
        PublicKeyPath  = $public
        PublicKey      = $publicKey
        Fingerprint    = $fingerprint
        Directory      = $Directory
        CreatedAt      = Get-Date
    }
}

<#
.SYNOPSIS
    Install a local public key on a remote host, the way ssh-copy-id does.
.DESCRIPTION
    Resolves the host through `ssh -G`, so the alias, hostname, user, port and identity file all come from your own
    OpenSSH config rather than from this function's guesses, then appends the matching public key to
    `~/.ssh/authorized_keys` on the target and sets the permissions ssh expects there.

    It is safe to run twice: a key that is already in authorized_keys is left alone rather than appended again.
.PARAMETER HostName
    The host alias from your ssh config, or anything else `ssh` accepts.
.PARAMETER IdentityFile
    The private or public key to install. Defaults to the identity file the config gives for the host, then to
    `id_ed25519`, `id_rsa` and `id_ecdsa` in `~/.ssh`. A missing key is an error — use New-SshKeyPair to make one.
.EXAMPLE
    Copy-SshId my-server
.EXAMPLE
    Copy-SshId -HostName prod-db -IdentityFile ~/.ssh/deploy_ed25519
.EXAMPLE
    'web-01', 'web-02' | Copy-SshId
.INPUTS
    System.String. Host names can be piped in.
.OUTPUTS
    PSCustomObject with Host, PublicKeyPath, Added and Fingerprint, when `-PassThru` is given.
.NOTES
    Needs `ssh`. The remote side must be a POSIX shell with `mkdir`, `chmod`, `printf` and `grep`.
#>
function Copy-SshId {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string] $HostName,

        [string] $IdentityFile,

        [switch] $PassThru
    )

    begin {
        if (-not (Get-Command ssh -ErrorAction SilentlyContinue)) {
            throw 'ssh is not on the path.'
        }
    }

    process {
        if ($HostName -notmatch '^[A-Za-z0-9._@-]+$') {
            Write-Error "'$HostName' is not a host name this will pass to ssh."
            return
        }

        $config = @{}
        foreach ($line in (& ssh -G $HostName 2>$null)) {
            if ($line -match '^\s*(\S+)\s+(.*)$') {
                $key = $Matches[1].ToLowerInvariant()
                if (-not $config.ContainsKey($key)) { $config[$key] = @() }
                $config[$key] += $Matches[2].Trim()
            }
        }

        if (-not $config.ContainsKey('hostname')) {
            Write-Error "Could not resolve '$HostName' through ssh -G."
            return
        }

        $expand = {
            param([string] $value)
            $value = [Environment]::ExpandEnvironmentVariables($value)
            if ($value.StartsWith('~')) { $value = Join-Path $HOME $value.Substring(1).TrimStart('/', '\') }
            $value
        }

        $candidates = [System.Collections.Generic.List[string]]::new()

        if ($IdentityFile) {
            $candidates.Add((& $expand $IdentityFile))
        }
        else {
            foreach ($id in @($config['identityfile'])) { $candidates.Add((& $expand $id)) }
            foreach ($name in 'id_ed25519', 'id_rsa', 'id_ecdsa') { $candidates.Add((Join-Path (Join-Path $HOME '.ssh') $name)) }
        }

        $publicKeyPath = $null
        foreach ($candidate in $candidates) {
            $path = if ($candidate.EndsWith('.pub')) { $candidate } else { "$candidate.pub" }
            if (Test-Path -LiteralPath $path) { $publicKeyPath = $path; break }
        }

        if (-not $publicKeyPath) {
            Write-Error "No public key found for '$HostName'. Create one with New-SshKeyPair, or pass -IdentityFile."
            return
        }

        $publicKey = (Get-Content -LiteralPath $publicKeyPath -Raw).Trim()
        if (-not $publicKey) {
            Write-Error "'$publicKeyPath' is empty."
            return
        }

        if (-not $PSCmdlet.ShouldProcess($HostName, "install $publicKeyPath into ~/.ssh/authorized_keys")) { return }

        # Single quotes are the only character the remote shell would interpret.
        $quoted = $publicKey.Replace("'", "'\''")

        # Idempotent: -F is a fixed-string match, so the key's characters are not read as a pattern.
        & ssh $HostName "grep -qF '$quoted' ~/.ssh/authorized_keys 2>/dev/null"
        $alreadyThere = ($LASTEXITCODE -eq 0)

        if (-not $alreadyThere) {
            $remote = "mkdir -p ~/.ssh && chmod 700 ~/.ssh && printf '%s\n' '$quoted' >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"
            & ssh $HostName $remote

            if ($LASTEXITCODE -ne 0) {
                Write-Error "Could not install the key on '$HostName' (exit code $LASTEXITCODE)."
                return
            }
        }

        $fingerprint = ((& ssh-keygen -lf $publicKeyPath) -split '\s+')[1]

        if ($PassThru) {
            [pscustomobject]@{
                Host           = $HostName
                PublicKeyPath  = $publicKeyPath
                Fingerprint    = $fingerprint
                Added          = -not $alreadyThere
            }
        }
        else {
            $verb = if ($alreadyThere) { 'already installed on' } else { 'installed on' }
            Write-Verbose "$publicKeyPath $verb $HostName."
        }
    }
}
