<#
.SYNOPSIS
    List every environment variable.
.EXAMPLE
    export
.EXAMPLE
    export | Where-Object Name -like 'SURMENE*'
#>
function Invoke-Export {
    [CmdletBinding()]
    [Alias('export')]
    param()

    Get-ChildItem Env:
}
