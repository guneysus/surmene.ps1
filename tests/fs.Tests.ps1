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

Describe 'Get-EmptyDirectory' {
    BeforeAll {
        # Fixture written per Describe: Pester empties a container's TestDrive when that container finishes, so a
        # fixture written at file level is gone by the time a later Describe runs.
        $script:Root = Join-Path $TestDrive 'empty'
        New-Item -ItemType Directory -Path (Join-Path $Root 'truly-empty') | Out-Null
        New-Item -ItemType Directory -Path (Join-Path $Root 'has-file') | Out-Null
        Set-Content -LiteralPath (Join-Path $Root 'has-file/f.txt') -Value 'x'
        New-Item -ItemType Directory -Path (Join-Path $Root 'only-dotfile') | Out-Null
        Set-Content -LiteralPath (Join-Path $Root 'only-dotfile/.gitignore') -Value 'x'
        New-Item -ItemType Directory -Path (Join-Path $Root 'only-empty-sub/sub') | Out-Null
    }

    It 'reports a directory with no entries at all' {
        (Get-EmptyDirectory -Path $Root).Name | Should -Contain 'truly-empty'
    }

    It 'does not report a directory that holds a file' {
        (Get-EmptyDirectory -Path $Root).Name | Should -Not -Contain 'has-file'
    }

    It 'does not report a directory that holds a subdirectory' {
        (Get-EmptyDirectory -Path $Root).Name | Should -Not -Contain 'only-empty-sub'
    }

    It 'does not call a directory holding only a hidden file empty' {
        # The trap this guards: Get-ChildItem omits hidden items, so a second listing would call this one empty
        # and a cleanup would delete a .gitignore.
        (Get-EmptyDirectory -Path $Root).Name | Should -Not -Contain 'only-dotfile'
    }

    It 'finds nested empty directories with -Recurse' {
        (Get-EmptyDirectory -Path $Root -Recurse).Name | Should -Contain 'sub'
    }

    It 'matches a tree with no files anywhere inside it only with -EmptyOfFiles' {
        (Get-EmptyDirectory -Path $Root).Name | Should -Not -Contain 'only-empty-sub'
        (Get-EmptyDirectory -Path $Root -EmptyOfFiles).Name | Should -Contain 'only-empty-sub'
        (Get-EmptyDirectory -Path $Root -EmptyOfFiles).Name | Should -Not -Contain 'has-file'
    }

    It 'emits DirectoryInfo objects the caller can pipe' {
        $found = Get-EmptyDirectory -Path $Root | Select-Object -First 1
        $found | Should -BeOfType [System.IO.DirectoryInfo]
        # Assert the contract, not a value: comparing FullName would pass even when nothing came back.
        Test-Path -LiteralPath $found.FullName | Should -BeTrue
    }

    It 'answers to its alias' {
        led -Path $Root -ErrorAction Stop | Should -Not -BeNullOrEmpty
    }

    It 'rejects a path that is not a directory' {
        { Get-EmptyDirectory -Path (Join-Path $Root 'has-file/f.txt') -ErrorAction Stop } | Should -Throw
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
