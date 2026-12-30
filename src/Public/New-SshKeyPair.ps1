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
