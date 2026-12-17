$pester = Get-Module Pester -ListAvailable | Sort-Object Version -Descending | Select-Object -First 1
if (-not $pester -or $pester.Version -lt [version]'5.0.0') {
    throw 'Pester v5 or later is required. Install-Module Pester -MinimumVersion 5.0.0 -Scope CurrentUser -Force'
}

BeforeAll {
    $script:ManifestPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'surmene/surmene.psd1'
    $script:Module = Import-Module -Name $ManifestPath -PassThru -Force
}
AfterAll { if ($script:Module) { Remove-Module -ModuleInfo $script:Module -Force -ErrorAction SilentlyContinue } }

Describe 'New-BranchName' {
    It 'takes a leading issue key as the prefix' {
        New-BranchName 'PICR-390 Image Recognition Backend API Connection' |
            Should -Be 'PICR-390/image-recognition-backend-api-connection'
    }

    It 'uses an explicit prefix when the text carries no issue key' {
        New-BranchName -Text 'Add retry to the client' -Prefix feat | Should -Be 'feat/add-retry-to-the-client'
    }

    It 'returns a bare slug when there is no prefix at all' {
        New-BranchName 'Fix the flaky test' | Should -Be 'fix-the-flaky-test'
    }

    It 'transliterates and strips punctuation from the slug' {
        New-BranchName 'Kırıntı: clean-up, round 2 (final!)' | Should -Be 'kirinti-clean-up-round-2-final'
    }
}

Describe 'Get-GitDirectory' {
    It 'returns the .git directory of the containing repository' {
        Get-GitDirectory | Should -BeLike '*/.git'
    }
}

Describe 'Get-GitLocalConfig' {
    It 'prints the local config' {
        { Get-GitLocalConfig } | Should -Not -Throw
    }
}

Describe 'Set-GitPersonalEmail' {
    It 'sets the local address without touching the global one' {
        $globalBefore = git config --global user.email
        $localBefore = git config --local user.email
        try {
            Set-GitPersonalEmail -Email 'test@example.com' | Out-Null
            (git config --local user.email) | Should -Be 'test@example.com'
            (git config --global user.email) | Should -Be $globalBefore
        }
        finally {
            # never leave the checkout's config altered
            if ($localBefore) { git config --local user.email $localBefore }
            else { git config --local --unset user.email }
        }
    }
}
