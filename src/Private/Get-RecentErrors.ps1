<#
.SYNOPSIS
    Count system errors per day for the last N days.
.DESCRIPTION
    Reads the journal at error priority and groups entries by their date, so "what has been failing lately" is one
    command. Replaces the old Get-ErrorsPerDay, which read the Windows Application event log.
.PARAMETER Days
    How far back to look. Defaults to 30.
.EXAMPLE
    errors-per-day
.EXAMPLE
    Get-RecentErrors -Days 7
#>
function Get-RecentErrors {
    [CmdletBinding()]
    [Alias('errors-per-day')]
    param(
        [ValidateRange(1, 365)]
        [int] $Days = 30
    )

    if (-not (Get-Command journalctl -ErrorAction SilentlyContinue)) {
        Write-Error 'Get-RecentErrors needs journalctl (a systemd host).'
        return
    }

    $lines = journalctl -p err --since "$Days days ago" --no-pager -o short-iso 2>$null

    # $dates, not $days: PowerShell is case-insensitive, so a local named $days IS the [int] parameter $Days, and the
    # assignment would be coerced into an int and throw.
    $dates = foreach ($line in $lines) {
        if ($line -match '^(\d{4}-\d{2}-\d{2})') { $Matches[1] }
    }

    if (-not $dates) { Write-Verbose 'No error entries in that window.'; return }

    $dates | Group-Object | Sort-Object Name | ForEach-Object {
        [pscustomobject]@{ Day = $_.Name; Errors = $_.Count }
    }
}
