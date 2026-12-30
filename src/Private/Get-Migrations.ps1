<#
.SYNOPSIS
    List the EF Core migrations in the current project (dotnet ef migrations list).
.EXAMPLE
    Get-Migrations
#>
function Get-Migrations {
    [CmdletBinding()]
    param()

    dotnet ef migrations list
}
