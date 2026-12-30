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
