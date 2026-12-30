<#
.SYNOPSIS
    List the EF Core DbContexts in the current project (dotnet ef dbcontext list).
.EXAMPLE
    Find-DbContexts
#>
function Find-DbContexts {
    [CmdletBinding()]
    param()

    dotnet ef dbcontext list
}
