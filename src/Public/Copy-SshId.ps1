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
