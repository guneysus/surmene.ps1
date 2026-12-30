<#
.SYNOPSIS
    Open your PowerShell profile in $EDITOR.
.DESCRIPTION
    Uses $env:EDITOR when it is set, and falls back to a platform default: notepad on Windows, vi elsewhere. The old
    version hardcoded a Notepad++ path that exists nowhere else.
.PARAMETER ProfilePath
    The file to open. Defaults to $PROFILE.
.EXAMPLE
    edit-profile
#>
function Edit-Profile {
    [CmdletBinding()]
    [Alias('edit-profile')]
    param(
        [string] $ProfilePath = $PROFILE
    )

    $editor = if ($env:EDITOR) { $env:EDITOR } elseif ($IsWindows) { 'notepad' } else { 'vi' }
    if (-not (Get-Command $editor -ErrorAction SilentlyContinue)) {
        Write-Error "Editor '$editor' not found. Set `$env:EDITOR to something that exists."
        return
    }

    & $editor $ProfilePath
}
