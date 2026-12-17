$pester = Get-Module Pester -ListAvailable | Sort-Object Version -Descending | Select-Object -First 1
if (-not $pester -or $pester.Version -lt [version]'5.0.0') {
    throw 'Pester v5 or later is required. Install-Module Pester -MinimumVersion 5.0.0 -Scope CurrentUser -Force'
}

BeforeAll {
    $script:ManifestPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'surmene/surmene.psd1'
    $script:Module = Import-Module -Name $ManifestPath -PassThru -Force
}

Describe 'Set-Wrapper' {
    It 'creates a function in the session that calls the target' {
        Set-Wrapper -Name 'surmene-test-echo' -Path 'echo' -DefaultArgs 'wrapper says'
        # the wrapper lives in the session scope, so it is callable here
        (Get-Command surmene-test-echo -ErrorAction Stop) | Should -Not -BeNullOrEmpty
    }

    It 'records the wrapper for Get-Wrappers' {
        $Global:Wrappers.ContainsKey('surmene-test-echo') | Should -BeTrue
    }

    It 'passes the default arguments through' {
        Set-Wrapper -Name 'surmene-test-echo2' -Path 'echo' -DefaultArgs 'hello'
        (& surmene-test-echo2) | Should -Be 'hello'
    }
}

Describe 'Get-Wrappers' {
    It 'lists the defined wrappers' {
        (Get-Wrappers | Out-String) | Should -Match 'surmene-test-echo'
    }
}

Describe 'load-time wrappers' {
    It 'creates a wrapper for every tool it found at import time' {
        if (Get-Command python3, python -ErrorAction SilentlyContinue) {
            $Global:Wrappers.ContainsKey('create-virtual-env') | Should -BeTrue
        }
        if (Get-Command dotnet -ErrorAction SilentlyContinue) {
            $Global:Wrappers.ContainsKey('dotnet-install-global-tool') | Should -BeTrue
        }
    }
}
