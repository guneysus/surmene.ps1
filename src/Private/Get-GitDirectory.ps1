<#
.SYNOPSIS
    Path to the current repository's .git directory.
.DESCRIPTION
    Resolves through git itself, so it works from a subdirectory of the repository and honours worktrees.
.EXAMPLE
    Get-GitDirectory
.OUTPUTS
    System.String
#>
function Get-GitDirectory {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    $gitDir = git rev-parse --git-dir 2>$null
    if (-not $gitDir) { return }
    [IO.Path]::GetFullPath((Join-Path -Path (Get-Location) -ChildPath $gitDir))
}
