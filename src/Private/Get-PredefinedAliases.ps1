<#
.SYNOPSIS
    List the aliases that are defined outside any module.
.EXAMPLE
    Get-PredefinedAliases
#>
function Get-PredefinedAliases {
    [CmdletBinding()]
    param()

    Get-Alias | Where-Object Source -EQ ''
}
