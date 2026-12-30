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
