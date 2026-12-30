<#
.SYNOPSIS
    Show the first two bytes of a file — its magic number — as hex.
.PARAMETER File
    The file to sniff.
.EXAMPLE
    magix ./logo.jpg
#>
function Get-MagicBytes {
    [CmdletBinding()]
    [Alias('magix')]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string] $File
    )

    Get-Content -LiteralPath $File -AsByteStream -TotalCount 2 | Format-Hex
}
