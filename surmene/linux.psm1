#requires -Version 7.0
<#
    Theme: Linux and system — host facts and system-level helpers.
    Part of the surmene module; declared in the manifest's NestedModules.
#>

<#
.SYNOPSIS
    Show $PSVersionTable.
.EXAMPLE
    psversion
#>
function Get-PSVersionInfo {
    [CmdletBinding()]
    [Alias('psversion')]
    param()

    $PSVersionTable
}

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

<#
.SYNOPSIS
    Show this machine's hardware model.
.EXAMPLE
    Get-ComputerModel
#>
function Get-ComputerModel {
    [CmdletBinding()]
    param()

    foreach ($file in '/sys/class/dmi/id/product_name', '/sys/class/dmi/id/board_name') {
        if (Test-Path -LiteralPath $file) {
            $value = (Get-Content -LiteralPath $file -ErrorAction SilentlyContinue | Select-Object -First 1)
            if ($value) { return $value.Trim() }
        }
    }

    if (Get-Command hostnamectl -ErrorAction SilentlyContinue) {
        $line = hostnamectl 2>$null | Where-Object { $_ -match 'Hardware Model|Model name' } | Select-Object -First 1
        if ($line) { return ($line -split ':', 2)[1].Trim() }
    }

    Write-Error 'Could not read the hardware model on this host.'
}

<#
.SYNOPSIS
    Show the system serial number.
.DESCRIPTION
    Reads /sys/class/dmi/id/product_serial. On most distributions that file is root-only, so a permission problem is
    reported as such rather than as an empty result.
.EXAMPLE
    Get-SerialNumber
#>
function Get-SerialNumber {
    [CmdletBinding()]
    param()

    $file = '/sys/class/dmi/id/product_serial'
    if (-not (Test-Path -LiteralPath $file)) { Write-Error "No $file on this host."; return }

    try {
        (Get-Content -LiteralPath $file -ErrorAction Stop | Select-Object -First 1).Trim()
    }
    catch [System.UnauthorizedAccessException] {
        Write-Error "$file is not readable as $(whoami); try again with privileges."
    }
}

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

<#
.SYNOPSIS
    Print the PATH entries as a numbered table.
.DESCRIPTION
    Splits on the platform's own separator, so it is correct on Linux (colon) and Windows (semicolon) alike.
.EXAMPLE
    Show-Path
#>
function Show-Path {
    [CmdletBinding()]
    param()

    $entries = $env:PATH -split [IO.Path]::PathSeparator
    $index = 0
    $entries | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | ForEach-Object {
        [pscustomobject]@{ Index = ++$index; Path = $_ }
    }
}

<#
.SYNOPSIS
    Pull the latest Open WebUI image and recreate its container.
.DESCRIPTION
    Uses podman — the container runtime on this estate — and maps the service on port 3000 with a persistent volume,
    so data survives the recreation.
.PARAMETER Port
    Host port to publish. Defaults to 3000.
.EXAMPLE
    Update-OpenWebUi
#>
function Update-OpenWebUi {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [int] $Port = 3000
    )

    if (-not (Get-Command podman -ErrorAction SilentlyContinue)) {
        Write-Error 'Update-OpenWebUi needs podman.'
        return
    }

    if (-not $PSCmdlet.ShouldProcess('the open-webui container', 'Pull the latest image and recreate it')) { return }

    podman pull ghcr.io/open-webui/open-webui:main
    podman rm -f open-webui 2>$null | Out-Null
    podman run -d -p "${Port}:8080" `
        --add-host=host.docker.internal:host-gateway `
        -v open-webui:/app/backend/data `
        --name open-webui --restart always `
        ghcr.io/open-webui/open-webui:main | Out-Null

    Write-Verbose 'open-webui recreated.'
}
