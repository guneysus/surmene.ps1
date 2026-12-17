<#
.SYNOPSIS
    Creates an SSH key pair under ~/.ssh/temp with a collision-proof name and owner-only ACLs.

.DESCRIPTION
    Generates an ed25519 (or rsa/ecdsa) key pair in ~/.ssh/temp by default and returns an object
    describing it. The file name combines the key type, a timestamp and a random suffix, and is
    re-rolled until neither the private key nor the .pub exists — so existing keys are never
    overwritten and repeat runs never collide.

    On Windows the containing folder and the private key are locked down to the owning user
    (Set-SshKeyAcl). Restricting the folder *before* generation matters: a key created in a folder
    that inherits Everyone from its parent fails with
    "Bad permissions. Try removing permissions for user: \Everyone (S-1-1-0) on file".

    The public key is copied to the clipboard by default. Delete the pair when no longer needed.

.PARAMETER Type
    Key algorithm: ed25519 (default), rsa or ecdsa.

.PARAMETER Bits
    Key size, used only for -Type rsa. Defaults to 4096. Ignored for ed25519/ecdsa.

.PARAMETER Comment
    Comment stored in the public key. Defaults to temp-<user>@<machine>.

.PARAMETER Passphrase
    Prompt for a passphrase instead of creating a passphrase-less key. A passphrase-less key is
    only appropriate for a short-lived, throwaway credential.

.PARAMETER Directory
    Where to create the pair. Defaults to ~/.ssh/temp.

.PARAMETER NoClipboard
    Skip copying the public key to the clipboard.

.OUTPUTS
    PSCustomObject with: Type, PrivateKeyPath, PublicKeyPath, PublicKey, Fingerprint,
    Directory, CreatedAt.

.EXAMPLE
    New-SshKeyPair

    Creates ~/.ssh/temp/id_ed25519_<stamp>_<rand>, locks the ACLs, and copies the public key
    to the clipboard.

.EXAMPLE
    $k = New-SshKeyPair -Type rsa -Bits 4096 -Passphrase
    ssh -i $k.PrivateKeyPath -o IdentitiesOnly=yes ahmed@100.111.239.67

.EXAMPLE
    $k = New-SshKeyPair -Directory "$HOME\.ssh\temp" -NoClipboard
    Get-Content $k.PublicKeyPath | Set-Clipboard
    Remove-Item $k.PrivateKeyPath, $k.PublicKeyPath -Force   # cleanup

.NOTES
    Requires the OpenSSH client (ssh-keygen) — the "OpenSSH Client" optional feature on
    Windows 10/11. ACL handling applies on Windows; on other platforms it is skipped.

    Sharing rules: send only the .pub contents. Never share, paste or accept the private file.
#>
function New-SshKeyPair {

    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [ValidateSet('ed25519', 'rsa', 'ecdsa')]
[string]$Type = 'ed25519',

        [ValidateRange(2048, 16384)]
        [int]$Bits = 4096,

        [string]$Comment = "temp-$(whoami)@$env:COMPUTERNAME",

        [switch]$Passphrase,

        [string]$Directory = (Join-Path $HOME '.ssh/temp'),

        [switch]$NoClipboard
    )

    # --- preflight -----------------------------------------------------------
    if (-not (Get-Command ssh-keygen -ErrorAction SilentlyContinue)) {
        throw "ssh-keygen not found. Install the 'OpenSSH Client' optional feature."
    }

    if (-not (Test-Path -LiteralPath $Directory)) {
        New-Item -ItemType Directory -Path $Directory -Force | Out-Null
    }
    $Directory = (Resolve-Path -LiteralPath $Directory).Path

    $onWindows = $IsWindows -or ($env:OS -eq 'Windows_NT')

    # Lock the FOLDER first so the key created inside inherits owner-only, not Everyone.
    if ($onWindows) { Set-SshKeyAcl -Path $Directory }

    # --- collision-proof base name -------------------------------------------
    # type + timestamp + 4 random hex chars, re-rolled while either half exists
    do {
        $suffix = -join (1..4 | ForEach-Object { '{0:x}' -f (Get-Random -Minimum 0 -Maximum 16) })
        $base   = 'id_{0}_{1}_{2}' -f $Type, (Get-Date -Format 'yyyyMMdd-HHmmss'), $suffix
        $priv   = Join-Path $Directory $base
    } until (-not (Test-Path -LiteralPath $priv) -and -not (Test-Path -LiteralPath "$priv.pub"))

    # --- build the ssh-keygen argument list ----------------------------------
    $keygenArgs = @('-t', $Type, '-f', $priv)

    if ($Type -eq 'rsa') { $keygenArgs += '-b', $Bits }

    if ($Passphrase) {
        Write-Verbose 'ssh-keygen will prompt for the passphrase interactively.'
    }
    else {
        # An empty passphrase has to survive native-argument marshalling intact.
        # PowerShell 5.1 drops a bare empty string ('') when calling a native command, so the
        # CRT sees -N with nothing behind it and ssh-keygen starts prompting. The literal
        # two-quote token is parsed by the CRT as an empty argument. PowerShell 7.3+ marshals
        # '' correctly and would instead treat '""' as a two-character passphrase — hence the split.
        if ($PSVersionTable.PSVersion -ge [version]'7.3') { $keygenArgs += '-N', '' }
        else                                             { $keygenArgs += '-N', '""' }
    }
    $keygenArgs += @('-C', $Comment)

    # --- generate ------------------------------------------------------------
    Write-Verbose ("Running: ssh-keygen {0}" -f ($keygenArgs -join ' '))
    & ssh-keygen @keygenArgs
    if ($LASTEXITCODE -ne 0) {
        throw "ssh-keygen failed with exit code $LASTEXITCODE (key: $priv)"
    }

    $pub = "$priv.pub"
    if (-not (Test-Path -LiteralPath $pub)) {
        throw "ssh-keygen reported success but $pub is missing."
    }

    # --- lock down and verify -------------------------------------------------
    if ($onWindows) {
        Set-SshKeyAcl -Path $priv
        Set-SshKeyAcl -Path $pub      # <-- add this line

        # Confirm nothing broad survived; warn loudly if it did.
        $broadSids = 'S-1-1-0', 'S-1-5-32-545', 'S-1-5-11'
        $leftover = try {
            (Get-Acl -LiteralPath $priv).Access |
                Where-Object {
                    $sid = $_.IdentityReference.Translate(`
                        [System.Security.Principal.SecurityIdentifier]).Value
                    $broadSids -contains $sid
                } |
                ForEach-Object { $_.IdentityReference.Value }
        }
        catch { @() }

        if ($leftover) {
            Write-Warning "Broad ACL entries still present on $priv`: $($leftover -join ', ')"
        }
    }

    $publicKey   = (Get-Content -LiteralPath $pub -Raw).Trim()
    $fingerprint = (& ssh-keygen -lf $pub) -join ' '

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
        PrivateKeyPath = $priv
        PublicKeyPath  = $pub
        PublicKey      = $publicKey
        Fingerprint    = $fingerprint
        Directory      = $Directory
        CreatedAt      = Get-Date
    }
}
