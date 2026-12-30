<#
.SYNOPSIS
    Show $PSVersionTable.
.EXAMPLE
    psversion
#>
function Get-PSVersionInfo {
    [CmdletBinding()]
    [Alias('psversion')]
    param()

    $PSVersionTable
}
