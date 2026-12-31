$pester = Get-Module Pester -ListAvailable | Sort-Object Version -Descending | Select-Object -First 1
if (-not $pester -or $pester.Version -lt [version]'5.0.0') {
    throw 'Pester v5 or later is required. Install-Module Pester -MinimumVersion 5.0.0 -Scope CurrentUser -Force'
}

BeforeAll {
    $script:ManifestPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'src/surmene.psd1'
    $script:Module = Import-Module -Name $ManifestPath -PassThru -Force
}
AfterAll { if ($script:Module) { Remove-Module -ModuleInfo $script:Module -Force -ErrorAction SilentlyContinue } }

Describe 'Get-Solutions' {
    It 'finds a solution file recursively' {
        $nested = Join-Path $TestDrive 'src/app'
        New-Item -ItemType Directory -Path $nested -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $nested 'App.slnx') -Value ''
        Set-Content -LiteralPath (Join-Path $nested 'App.sln') -Value ''
        (Get-Solutions -Path $TestDrive).Name | Should -Contain 'App.sln'
    }
}

Describe 'Open-Solutions' {
    It 'hands each solution to the platform opener instead of dot-sourcing it' {
        Set-Content -LiteralPath (Join-Path $TestDrive 'One.sln') -Value ''
        # Start-Process is called from inside the surmene module — the theme submodules are gone, everything is dot-sourced into one, so that is where the mock must land
        Mock Start-Process { } -ModuleName surmene
        Open-Solutions -Path $TestDrive -Confirm:$false
        Should -Invoke Start-Process -ModuleName surmene -Times 1 -Exactly
    }

    It 'opens nothing with -WhatIf' {
        Mock Start-Process { } -ModuleName surmene
        Open-Solutions -Path $TestDrive -WhatIf
        Should -Invoke Start-Process -ModuleName surmene -Times 0 -Exactly
    }
}

Describe 'New-Func' {
    It 'emits a function skeleton with the given parameters' {
        $code = New-Func Get Thing -Arguments Name, Count | Out-String
        $code | Should -Match 'function Get-Thing \{'
        $code | Should -Match '\[string\] \$Name'
        $code | Should -Match '\[string\] \$Count'
    }

    It 'emits no parameter block when there are no arguments' {
        $code = New-Func Get Thing | Out-String
        $code | Should -Not -Match 'param \('
    }
}

Describe 'introspection helpers' {
    It 'Get-Definition prints a command definition' {
        Get-Definition Get-Wrappers | Should -Not -BeNullOrEmpty
    }

    It 'Get-CommandModule reports the file that provides a command' {
        (Get-CommandModule Get-Wrappers) | Should -BeLike '*.psm1'
    }

    It 'Get-Functions lists more than a handful of functions' {
        (Get-Functions).Count | Should -BeGreaterThan 10
    }
}
