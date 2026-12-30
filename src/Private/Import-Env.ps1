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
