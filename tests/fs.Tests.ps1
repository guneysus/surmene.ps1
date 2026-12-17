$pester = Get-Module Pester -ListAvailable | Sort-Object Version -Descending | Select-Object -First 1
if (-not $pester -or $pester.Version -lt [version]'5.0.0') {
    throw 'Pester v5 or later is required. Install-Module Pester -MinimumVersion 5.0.0 -Scope CurrentUser -Force'
}

BeforeAll {
    $script:ManifestPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'surmene/surmene.psd1'
    $script:Module = Import-Module -Name $ManifestPath -PassThru -Force
}
AfterAll { if ($script:Module) { Remove-Module -ModuleInfo $script:Module -Force -ErrorAction SilentlyContinue } }

Describe 'Invoke-Touch' {
    It 'creates a file that does not exist' {
        Invoke-Touch -File (Join-Path $TestDrive 'new.md')
        Test-Path -LiteralPath (Join-Path $TestDrive 'new.md') | Should -BeTrue
    }

    It 'bumps the timestamp of a file that does exist' {
        $file = Join-Path $TestDrive 'old.md'
        Set-Content -LiteralPath $file -Value 'x'
        (Get-Item -LiteralPath $file).LastWriteTime = (Get-Date).AddDays(-2)
        $before = (Get-Item -LiteralPath $file).LastWriteTime
        Invoke-Touch -File $file
        (Get-Item -LiteralPath $file).LastWriteTime | Should -BeGreaterThan $before
    }
}

Describe 'Invoke-ListDirectoryList' {
    It 'lists directories and not files' {
        New-Item -ItemType Directory -Path (Join-Path $TestDrive 'adir') | Out-Null
        Set-Content -LiteralPath (Join-Path $TestDrive 'afile.txt') -Value 'x'
        $result = Invoke-ListDirectoryList -Path $TestDrive
        $result.Name | Should -Contain 'adir'
        $result.Name | Should -Not -Contain 'afile.txt'
    }
}

Describe 'Get-MagicBytes' {
    It 'shows the first two bytes of a file' {
        $png = Join-Path $TestDrive 'magic.png'
        [IO.File]::WriteAllBytes($png, [byte[]](0x89, 0x50, 0x4E, 0x47, 0x00))
        $output = Get-MagicBytes -File $png | Out-String
        $output | Should -Match '89 50'
    }
}

Describe 'Set-Title' {
    It 'returns the repository name with -PassThru' {
        $leaf = Split-Path -Leaf (git rev-parse --show-toplevel)
        Set-Title -PassThru | Should -Be $leaf
    }

    It 'returns the title it was given' {
        Set-Title -Title 'explicit title' -PassThru | Should -Be 'explicit title'
    }
}

Describe 'directory shortcuts' {
    It 'pushes up one level and can be popped back' {
        Push-Location $TestDrive
        $before = (Get-Location).Path
        .. 
        (Get-Location).Path | Should -Not -Be $before
        Pop-Location
        Pop-Location
    }
}
