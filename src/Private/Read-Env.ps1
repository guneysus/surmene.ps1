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
