function Update-WinGetPackageByPrefix {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$IdPrefix,

        [Switch]$IncludeUnknown
    )

    process {
        Write-Host "Searching for installed packages with ID starting with '$IdPrefix'..." -ForegroundColor Cyan

        # Collect the upgradeable packages, then keep the ids that start with the prefix
        $allUpgrades = winget upgrade | Out-String -Stream

        $matchingIds = @()
        foreach ($line in $allUpgrades) {
            # Parse lines from winget output
            if ($line -match '^\s*.*?\s+([A-Za-z0-9\.\-_]+)\s+\d+') {
                $id = $Matches[1]
                if ($id.StartsWith($IdPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
                    $matchingIds += $id
                }
            }
        }

        $matchingIds = $matchingIds | Select-Object -Unique

        if ($matchingIds.Count -eq 0) {
            Write-Host "No upgradeable packages found starting with ID: '$IdPrefix'." -ForegroundColor Yellow
            return
        }

        Write-Host "Found $($matchingIds.Count) matching package(s) to upgrade:" -ForegroundColor Green
        $matchingIds | ForEach-Object { Write-Host " - $_" -ForegroundColor Gray }

        foreach ($id in $matchingIds) {
            Write-Host "`nUpgrading: $id..." -ForegroundColor Cyan

            $upgradeArgs = @(
                "upgrade",
                "--exact",
                "--id", $id,
                "--accept-source-agreements",
                "--accept-package-agreements"
            )

            if ($IncludeUnknown) {
                $upgradeArgs += "--include-unknown"
            }

            Start-Process -FilePath "winget.exe" -ArgumentList $upgradeArgs -Wait -NoNewWindow
        }

        Write-Host "`nUpgrade execution complete." -ForegroundColor Green
    }
}
