<#
.SYNOPSIS
    Run each *Host.csproj found under the current directory.
.DESCRIPTION
    Finds the projects by filtering a real recursive listing — the old `Get-ChildItem **/*Host.csproj -Recurse` did
    not expand the glob at all — and runs them with dotnet run.
.PARAMETER Path
    Where to search. Defaults to the current directory.
.EXAMPLE
    Start-Project
#>
function Start-Project {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string] $Path = '.'
    )

    $projects = Get-ChildItem -LiteralPath $Path -Filter '*Host.csproj' -Recurse -File -ErrorAction SilentlyContinue
    if (-not $projects) { Write-Verbose "No *Host.csproj under '$Path'."; return }

    foreach ($project in $projects) {
        Write-Verbose "Running $($project.FullName)"
        dotnet run --project $project.FullName
    }
}
