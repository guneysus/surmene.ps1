<#
.SYNOPSIS
    Show the loaded .NET assemblies in a grid, or as a table where there is no grid.
.DESCRIPTION
    Out-GridView exists only on Windows; elsewhere the output falls back to a table, so a pipeline stays usable.
.PARAMETER Filter
    Only assemblies whose full name matches this pattern.
.EXAMPLE
    Show-LoadedAssemblies -Filter 'System.*'
#>
function Show-LoadedAssemblies {
    [CmdletBinding()]
    param(
        [string] $Filter
    )

    $assemblies = Get-LoadedAssemblies
    if ($Filter) { $assemblies = $assemblies | Where-Object FullName -like $Filter }

    if ($IsWindows -and (Get-Command Out-GridView -ErrorAction SilentlyContinue)) {
        $assemblies | Out-GridView
    }
    else {
        $assemblies | Select-Object FullName, Version | Format-Table -AutoSize
    }
}
