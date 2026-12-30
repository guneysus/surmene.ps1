<#
.SYNOPSIS
    List all available functions, newest sources first.
.EXAMPLE
    Get-Functions
#>
function Get-Functions {
    [CmdletBinding()]
    param()

    Get-ChildItem Function: | Sort-Object Source -Descending
}
