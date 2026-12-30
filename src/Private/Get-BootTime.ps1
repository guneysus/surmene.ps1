<#
.SYNOPSIS
    Show when this machine last booted.
.DESCRIPTION
    Reads it from uptime, falling back to who when uptime is unavailable.
.EXAMPLE
    Get-BootTime
.OUTPUTS
    System.Byte[] or System.String
#>
function Get-BootTime {
    [CmdletBinding()]
    param()

    if (Get-Command uptime -ErrorAction SilentlyContinue) {
        $since = (uptime -s 2>$null | Select-Object -First 1)
        if ($since) { return ([datetime]$since) }
    }

    if (Get-Command who -ErrorAction SilentlyContinue) {
        $line = (who -b 2>$null | Select-Object -First 1)
        if ($line -and $line -match '\d{4}-\d{2}-\d{2} \d{2}:\d{2}') { return ([datetime]$Matches[0]) }
    }

    Write-Error 'Could not determine the boot time on this host.'
}
