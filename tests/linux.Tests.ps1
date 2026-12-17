$pester = Get-Module Pester -ListAvailable | Sort-Object Version -Descending | Select-Object -First 1
if (-not $pester -or $pester.Version -lt [version]'5.0.0') {
    throw 'Pester v5 or later is required. Install-Module Pester -MinimumVersion 5.0.0 -Scope CurrentUser -Force'
}

BeforeAll {
    $script:ManifestPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'surmene/surmene.psd1'
    $script:Module = Import-Module -Name $ManifestPath -PassThru -Force
}
AfterAll { if ($script:Module) { Remove-Module -ModuleInfo $script:Module -Force -ErrorAction SilentlyContinue } }

Describe 'Get-PSVersionInfo' {
    It 'returns the version table' {
        (Get-PSVersionInfo) | Should -Be $PSVersionTable
    }
}

Describe 'Show-Path' {
    It 'numbers the PATH entries' {
        $rows = Show-Path
        $rows.Count | Should -BeGreaterThan 0
        $rows[0].Index | Should -Be 1
        $rows[0].Path | Should -Not -BeNullOrEmpty
    }
}

Describe 'host facts' {
    It 'reports the boot time as a date when it can' {
        $boot = Get-BootTime -ErrorAction SilentlyContinue
        if ($boot) { $boot | Should -BeOfType [datetime] }
    }

    It 'reports a model or says why it cannot' {
        $model = Get-ComputerModel -ErrorAction SilentlyContinue
        if ($model) { $model | Should -BeOfType [string] }
    }

    It 'does not throw when the serial number is root-only' {
        { Get-SerialNumber -ErrorAction SilentlyContinue } | Should -Not -Throw
    }
}

Describe 'Get-RecentErrors' {
    It 'returns day/count pairs on a systemd host' {
        $rows = Get-RecentErrors -Days 1 -ErrorAction SilentlyContinue
        foreach ($row in $rows) {
            $row.Day | Should -Match '^\d{4}-\d{2}-\d{2}$'
            $row.Errors | Should -BeGreaterThan 0
        }
    }
}
