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
