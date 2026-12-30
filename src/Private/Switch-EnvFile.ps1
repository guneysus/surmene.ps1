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
