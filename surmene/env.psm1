#requires -Version 7.0
<#
    Theme: environment and configuration — .env handling and environment inspection.
    Part of the surmene module; declared in the manifest's NestedModules.
#>

<#
.SYNOPSIS
    Import a .env file as environment variables, or as script variables.
.DESCRIPTION
    Reads KEY=VALUE pairs (comment and blank lines are skipped) and sets them. Supports -WhatIf, so the work can be
    previewed, and -Dump, which shows what was parsed instead of setting anything.
.PARAMETER Path
    The .env file. Defaults to ./.env.
.PARAMETER Type
    Environment (the default) sets environment variables; Regular sets script-scoped variables instead.
.PARAMETER Dump
    Print the parsed pairs and change nothing.
.EXAMPLE
    dotenv
.EXAMPLE
    dotenv path/to/.env -WhatIf
.EXAMPLE
    dotenv -Type Regular
#>
function Import-Env {
    [CmdletBinding(SupportsShouldProcess)]
    [Alias('dotenv')]
    param(
        [Parameter(Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Path = '.env',

        [ValidateSet('Environment', 'Regular')]
        [string] $Type = 'Environment',

        [switch] $Dump
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        Write-Error "No .env file at '$Path'."
        return
    }

    $pairs = Get-Content -LiteralPath $Path -Raw | ConvertFrom-StringData

    if ($Dump) { $pairs | Out-Default; return }

    foreach ($entry in $pairs.GetEnumerator()) {
        if ($PSCmdlet.ShouldProcess($entry.Name, "Importing $Type variable")) {
            switch ($Type) {
                'Environment' { Set-Content -Path "env:\$($entry.Name)" -Value $entry.Value }
                'Regular' { Set-Variable -Name $entry.Name -Value $entry.Value -Scope Script }
            }
        }
    }
}

<#
.SYNOPSIS
    Load ./.env into environment variables and show what was set.
.DESCRIPTION
    Comment and blank lines are skipped. Unlike Import-Env this always reports the pairs it applied, which makes it the
    convenient one for a quick look at a repository you are exploring.
.PARAMETER Path
    The .env file. Defaults to ./.env.
.EXAMPLE
    Read-Env
#>
function Read-Env {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)]
        [string] $Path = '.env'
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        Write-Error "No .env file at '$Path'."
        return
    }

    $applied = foreach ($line in Get-Content -LiteralPath $Path) {
        $trimmed = $line.Trim()
        if (-not $trimmed -or $trimmed.StartsWith('#')) { continue }

        $name, $value = $trimmed.Split('=', 2)
        if (-not $value) { continue }

        Set-Item -Path "env:\$name" -Value $value
        [pscustomobject]@{ Name = $name; Value = $value }
    }

    # objects, not a formatted table: a caller must be able to filter and pipeline the result
    $applied
}

<#
.SYNOPSIS
    Point the module at a different .env file and import it.
.PARAMETER Path
    The .env file to switch to.
.EXAMPLE
    Switch-EnvFile ./config/.env.staging
#>
function Switch-EnvFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Path
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        Write-Error "No .env file at '$Path'."
        return
    }

    Write-Host "> Reading env from: $([char]27)[38;5;54;48;5;183m$Path$([char]27)[0m"
    Set-Variable -Name ENV_FILE -Value $Path -Scope Script
    Import-Env -Path $Path -Dump
}

<#
.SYNOPSIS
    Resolve which .env file applies to the current folder or repository root.
.DESCRIPTION
    Prefers a .env in the current directory; otherwise the .env at the root of the repository. Returns nothing when
    neither exists. Always available — the automatic import driven by it is what stays behind $SURMENE_AUTO_ENV.
.EXAMPLE
    Resolve-EnvFilePath
.OUTPUTS
    System.String
#>
function Resolve-EnvFilePath {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    # -Force is required: on PowerShell 7 on Linux, Get-Item without it reports "Could not find item" for a
    # dotfile — Test-Path finds the same path happily — so the resolved path came back empty.
    $current = Join-Path -Path (Get-Location) -ChildPath '.env'
    if (Test-Path -LiteralPath $current) { return (Get-Item -Force -LiteralPath $current).FullName }

    $gitDir = Get-GitDirectory
    if ($gitDir) {
        $repoRoot = Join-Path -Path $gitDir -ChildPath '..'
        $repoEnv = Join-Path -Path $repoRoot -ChildPath '.env'
        if (Test-Path -LiteralPath $repoEnv) { return (Get-Item -Force -LiteralPath $repoEnv).FullName }
    }
}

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
