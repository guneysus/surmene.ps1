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
