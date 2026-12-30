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
