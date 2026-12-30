<#
.SYNOPSIS
    List directories only.
.EXAMPLE
    lsd
#>
function Invoke-ListDirectoryList {
    [CmdletBinding()]
    [Alias('lsd')]
    param(
        [Parameter(Position = 0)]
        [string] $Path = '.'
    )

    Get-ChildItem -LiteralPath $Path -Directory
}
