<#
.SYNOPSIS
    List the loaded .NET assemblies.
.EXAMPLE
    Get-LoadedAssemblies
#>
function Get-LoadedAssemblies {
    [CmdletBinding()]
    param()

    [AppDomain]::CurrentDomain.GetAssemblies() | Where-Object Location | Sort-Object FullName
}
