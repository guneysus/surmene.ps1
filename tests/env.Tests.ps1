$pester = Get-Module Pester -ListAvailable | Sort-Object Version -Descending | Select-Object -First 1
if (-not $pester -or $pester.Version -lt [version]'5.0.0') {
    throw 'Pester v5 or later is required. Install-Module Pester -MinimumVersion 5.0.0 -Scope CurrentUser -Force'
}

# Fixture placement, learned from a suite that passed locally and failed on the runner:
#   * Pester empties a container's TestDrive as soon as that container finishes, so a fixture written in a
#     file-level BeforeAll is gone by the time the second Describe runs;
#   * a file-level BeforeEach is rejected — "Each test setup is not supported in root";
#   * a helper function defined at file level is not visible inside a container.
# So every Describe that needs the .env writes it itself, in its own BeforeAll.

BeforeAll {
    $script:ManifestPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'surmene/surmene.psd1'
    $script:Module = Import-Module -Name $ManifestPath -PassThru -Force
}
AfterAll {
    if ($script:Module) { Remove-Module -ModuleInfo $script:Module -Force -ErrorAction SilentlyContinue }
    Remove-Item Env:\SURMENE_TEST_ONE, Env:\SURMENE_TEST_TWO -ErrorAction SilentlyContinue
}

Describe 'Import-Env' {
    BeforeAll {
        $script:envFile = Join-Path $TestDrive '.env'
        @'
# a comment
SURMENE_TEST_ONE=first
SURMENE_TEST_TWO=second value
'@ | Set-Content -LiteralPath $script:envFile
    }

    It 'sets environment variables from the file' {
        Import-Env -Path $envFile
        $env:SURMENE_TEST_ONE | Should -Be 'first'
    }

    It 'skips comments and blank lines' {
        Import-Env -Path $envFile
        $env:SURMENE_TEST_ONE | Should -Not -BeLike '*comment*'
    }

    It 'changes nothing with -WhatIf' {
        Remove-Item Env:\SURMENE_TEST_TWO -ErrorAction SilentlyContinue
        Import-Env -Path $envFile -WhatIf
        $env:SURMENE_TEST_TWO | Should -BeNullOrEmpty
    }

    It 'errors clearly when there is no such file' {
        { Import-Env -Path (Join-Path $TestDrive 'missing.env') -ErrorAction Stop } | Should -Throw
    }
}

Describe 'Resolve-EnvFilePath' {
    BeforeAll {
        $script:envFile = Join-Path $TestDrive '.env'
        @'
# a comment
SURMENE_TEST_ONE=first
SURMENE_TEST_TWO=second value
'@ | Set-Content -LiteralPath $script:envFile
    }

    It 'finds the .env in the current directory' {
        Push-Location $TestDrive
        try {
            $found = Resolve-EnvFilePath
            $found | Should -Not -BeNullOrEmpty
            # assert the contract, not the string: the function once returned an empty string for a hidden
            # .env, and an empty result compared to an empty expectation passes
            Test-Path -LiteralPath $found | Should -BeTrue
            # -Force, because a dotfile needs it on Linux
            $found | Should -Be (Get-Item -Force -LiteralPath $envFile).FullName
        }
        finally { Pop-Location }
    }

    It 'returns nothing when there is no .env anywhere up the tree' {
        Push-Location ([IO.Path]::GetTempPath())
        try { Resolve-EnvFilePath | Should -BeNullOrEmpty }
        finally { Pop-Location }
    }
}

Describe 'Read-Env' {
    BeforeAll {
        $script:envFile = Join-Path $TestDrive '.env'
        @'
# a comment
SURMENE_TEST_ONE=first
SURMENE_TEST_TWO=second value
'@ | Set-Content -LiteralPath $script:envFile
    }

    It 'reports what it applied' {
        Push-Location $TestDrive
        try {
            $rows = Read-Env | Where-Object Name -eq 'SURMENE_TEST_ONE'
            $rows.Value | Should -Be 'first'
        }
        finally { Pop-Location }
    }
}
