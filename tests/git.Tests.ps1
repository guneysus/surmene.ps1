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

Describe 'Find-GitHistory' {
    # These run against this repository's own history, so they need a working tree — the module's own requirement.
    # The pattern is deliberately an older, already-committed name: this searches history, not the working tree,
    # so a pattern introduced by the very commit being tested would not be found yet.
    It 'finds a commit whose diff contains the pattern' {
        $found = Find-GitHistory 'Get-GitDirectory'
        $found | Should -Not -BeNullOrEmpty
        $found[0].Sha | Should -Match '^[0-9a-f]{40}$'
        $found[0].Subject | Should -Not -BeNullOrEmpty
        ($found[0].Date -is [datetimeoffset]) | Should -BeTrue
    }

    It 'limits the search to a pathspec' {
        (Find-GitHistory 'Get-GitDirectory' -Path 'surmene/*.psm1') | Should -Not -BeNullOrEmpty
    }

    It 'returns nothing when the pathspec excludes the only match' {
        (Find-GitHistory 'Get-GitDirectory' -Path 'no-such-directory/*.cs') | Should -BeNullOrEmpty
    }

    It 'returns nothing for a pattern that never appears' {
        # Built at run time on purpose. Written as a literal it would sit in this very file, and from the commit that
        # adds this test the pattern would match itself — a test that poisons its own fixture. Never search for text
        # your own test file contains.
        $absent = 'zzz-' + [guid]::NewGuid().ToString('N') + '-zzz'
        (Find-GitHistory $absent) | Should -BeNullOrEmpty
    }

    It 'honours -MaxCount' {
        (Find-GitHistory '.' -MaxCount 1 | Measure-Object).Count | Should -Be 1
    }
}
