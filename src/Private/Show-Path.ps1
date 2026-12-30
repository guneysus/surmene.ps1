<#
.SYNOPSIS
    Print the PATH entries as a numbered table.
.DESCRIPTION
    Splits on the platform's own separator, so it is correct on Linux (colon) and Windows (semicolon) alike.
.EXAMPLE
    Show-Path
#>
function Show-Path {
    [CmdletBinding()]
    param()

    $entries = $env:PATH -split [IO.Path]::PathSeparator
    $index = 0
    $entries | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | ForEach-Object {
        [pscustomobject]@{ Index = ++$index; Path = $_ }
    }
}
