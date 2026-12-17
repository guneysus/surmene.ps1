#requires -Version 7.0
<#
    Theme: .NET and dev tooling.
    Part of the surmene module; declared in the manifest's NestedModules.
#>

<#
.SYNOPSIS
    List all .sln files recursively.
.EXAMPLE
    Get-Solutions
.OUTPUTS
    System.IO.FileInfo
#>
function Get-Solutions {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string] $Path = '.'
    )

    Get-ChildItem -LiteralPath $Path -Filter '*.sln' -Recurse -File -ErrorAction SilentlyContinue
}

<#
.SYNOPSIS
    Open every .sln found under the current directory.
.DESCRIPTION
    Hands each solution to the platform's own opener (xdg-open, open or the shell association). The old version
    dot-sourced the .sln files, which cannot work — a solution file is not PowerShell.
.PARAMETER Path
    Where to search. Defaults to the current directory.
.PARAMETER WhatIf
    Show which solutions would be opened.
.EXAMPLE
    Open-Solutions
#>
function Open-Solutions {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Position = 0)]
        [string] $Path = '.'
    )

    foreach ($solution in Get-Solutions -Path $Path) {
        if ($PSCmdlet.ShouldProcess($solution.FullName, 'Open')) {
            if ($IsWindows) { Start-Process -FilePath $solution.FullName }
            elseif ($IsMacOS) { Start-Process -FilePath 'open' -ArgumentList $solution.FullName }
            else { Start-Process -FilePath 'xdg-open' -ArgumentList $solution.FullName }
        }
    }
}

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

<#
.SYNOPSIS
    Generate a skeleton function from a verb, a noun and an argument list.
.PARAMETER Verb
    The function's verb.
.PARAMETER Noun
    The function's noun.
.PARAMETER Arguments
    Parameter names to declare. Accepts pipeline input.
.EXAMPLE
    New-Func Get Thing -Arguments Name, Count
.EXAMPLE
    'Name', 'Count' | New-Func Get Thing
.OUTPUTS
    System.String
#>
function New-Func {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Verb,

        [Parameter(Mandatory, Position = 1)]
        [ValidateNotNullOrEmpty()]
        [string] $Noun,

        [Parameter(Position = 2, ValueFromPipeline)]
        [string[]] $Arguments = @()
    )

    begin {
        "function $Verb-$Noun {"
        "[CmdletBinding()]"
        if ($Arguments.Count -gt 0) { 'param (' }
    }

    process {
        foreach ($argument in $Arguments) {
            "    [Parameter(Mandatory = `$false)] [string] `$$($argument.Trim()),"
        }
    }

    end {
        if ($Arguments.Count -gt 0) { ')' }
        '}'
    }
}

<#
.SYNOPSIS
    Scaffold a new PowerShell module: folder, manifest and root module.
.DESCRIPTION
    Creates the three files under the current directory and prints how to import it. Paths are built from the current
    location, so this works whatever directory you are in.
.PARAMETER Name
    The module name. Also the folder and file name.
.PARAMETER Author
    The author to stamp into the manifest. Defaults to $env:USER or the current user.
.PARAMETER Path
    Where to create the module folder. Defaults to the current directory.
.EXAMPLE
    New-PSModule -Name Widget -Author 'A Guneysu'
#>
function New-PSModule {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Name,

        [Parameter(Position = 1)]
        [string] $Author = ($env:USER ?? [Environment]::UserName),

        [string] $Path = '.'
    )

    $moduleDir = Join-Path -Path $Path -ChildPath $Name
    if (-not $PSCmdlet.ShouldProcess($moduleDir, 'Create module scaffold')) { return }

    New-Item -ItemType Directory -Path $moduleDir -Force | Out-Null
    New-ModuleManifest -Path (Join-Path -Path $moduleDir -ChildPath "$Name.psd1") `
        -RootModule "$Name.psm1" -Author $Author -Description "$Name" -FunctionsToExport @()
    New-Item -ItemType File -Path (Join-Path -Path $moduleDir -ChildPath "$Name.psm1") | Out-Null

    Write-Host -ForegroundColor Green "Created $moduleDir. Use: Import-Module ./$Name/$Name.psd1"
}

<#
.SYNOPSIS
    Print the definition of a command.
.PARAMETER Name
    The command to look up.
.EXAMPLE
    def Get-Wrappers
#>
function Get-Definition {
    [CmdletBinding()]
    [Alias('def')]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Name
    )

    (Get-Command -Name $Name).Definition
}

<#
.SYNOPSIS
    Show which module provides a command.
.PARAMETER Name
    The command to look up.
.EXAMPLE
    Get-CommandModule Get-Wrappers
#>
function Get-CommandModule {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Name
    )

    (Get-Command -Name $Name).Module.Path
}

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
