<#
.SYNOPSIS
    List the aliases that shipped with PowerShell itself.
.DESCRIPTION
    Filters by module rather than trusting a hardcoded list, so it stays right as PowerShell adds semantics.
.EXAMPLE
    Get-MicrosoftAliases
#>
function Get-MicrosoftAliases {
    [CmdletBinding()]
    param()

    Get-Alias | Where-Object {
        $_.Source -like 'Microsoft.PowerShell.*'
    }
}
