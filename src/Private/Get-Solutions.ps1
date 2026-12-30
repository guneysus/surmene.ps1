<#
.SYNOPSIS
    List all .sln files recursively.
.EXAMPLE
    Get-Solutions
.OUTPUTS
    System.IO.FileInfo
#>
function Get-Solutions {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string] $Path = '.'
    )

    Get-ChildItem -LiteralPath $Path -Filter '*.sln' -Recurse -File -ErrorAction SilentlyContinue
}
