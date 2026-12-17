<#
.SYNOPSIS
    Restricts a file or folder to owner-only access, for OpenSSH on Windows.

.DESCRIPTION
    Removes inherited ACEs (the way Everyone/S-1-1-0 usually leaks in), deletes the broad
    principals by SID so it behaves identically on any Windows locale, then grants the owner
    read access and nothing else. This is what clears the
    "Bad permissions ... Everyone (S-1-1-0)" error from ssh.

.PARAMETER Path
    File or directory to restrict.
#>
function Set-SshKeyAcl {
    [CmdletBinding()]
    param([Parameter(Mandatory, Position = 0)][string]$Path)

    if (-not (Get-Command icacls -ErrorAction SilentlyContinue)) { return }

    $me = if ([string]::IsNullOrEmpty($env:USERDOMAIN)) { $env:USERNAME }
          else { "${env:USERDOMAIN}\${env:USERNAME}" }

    # 1. Drop inherited ACEs — inherited ACLs are what drag Everyone in from the parent folder.
    icacls $Path /inheritance:r | Out-Null

    # 2. Delete broad principals by SID, not by name, so it works on a localised Windows.
    #    S-1-1-0     = Everyone
    #    S-1-5-32-545 = BUILTIN\Users
    #    S-1-5-11     = NT AUTHORITY\Authenticated Users
    foreach ($sid in '*S-1-1-0', '*S-1-5-32-545', '*S-1-5-11') {
        icacls $Path /remove:g $sid 2>&1 | Out-Null
    }

    # 3. Grant the owner read-only. Use (F) or (M) if a tool ever needs to write the file.
    icacls $Path /grant:r "${me}:(R)" | Out-Null
}