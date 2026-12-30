# Pester v5 or later is required: these tests use BeforeAll/AfterAll, which the 3.x that ships with Windows
# PowerShell does not have. Fail early and clearly rather than confusingly.
$pester = Get-Module Pester -ListAvailable | Sort-Object Version -Descending | Select-Object -First 1
if (-not $pester -or $pester.Version -lt [version]'5.0.0') {
    throw 'Pester v5 or later is required. Install it with: Install-Module Pester -MinimumVersion 5.0.0 -Scope CurrentUser -Force'
}

BeforeAll {
    $script:ModuleRoot   = Split-Path -Parent $PSScriptRoot
    $script:ManifestPath = Join-Path $ModuleRoot 'src/surmene.psd1'
    $script:IndexPath    = Join-Path $ModuleRoot 'docs/COMMANDS.md'
    $script:Module       = Import-Module -Name $ManifestPath -PassThru -Force
    $script:Manifest     = Test-ModuleManifest -Path $ManifestPath

    $script:publicFiles = Get-ChildItem -Path (Join-Path $ModuleRoot 'src/Public') -Filter '*.ps1' -File

    $script:definedFunctions = foreach ($file in $publicFiles) {
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$null, [ref]$null)
        $ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true).Name
    }
}

AfterAll {
    if ($script:Module) { Remove-Module -ModuleInfo $script:Module -Force -ErrorAction SilentlyContinue }
}

Describe 'surmene manifest' {
    It 'is valid' {
        { Test-ModuleManifest -Path $ManifestPath -ErrorAction Stop } | Should -Not -Throw
    }

    It 'keeps the module identity' {
        $Manifest.Guid.ToString() | Should -Be 'd228f415-46aa-4d22-b5e0-942858b73f78'
        $Manifest.Version.ToString() | Should -Be '0.3.0'
    }

    It 'targets PowerShell 7 on Core only' {
        $Manifest.PowerShellVersion.ToString() | Should -Be '7.0'
        $Manifest.CompatiblePSEditions | Should -Be @('Core')
    }

    It 'exports no wildcards' {
        (Get-Content -Raw $ManifestPath) | Should -Not -Match "ToExport\s*=\s*@\('\*'\)"
    }
}

Describe 'structure guard' {
    It 'has one exported function per file under src/Public' {
        foreach ($file in $publicFiles) {
            $ast = [System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$null, [ref]$null)
            $functions = @($ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true))
            $functions.Count | Should -Be 1
            $functions[0].Name | Should -Be $file.BaseName
        }
    }

    It 'exports every function defined under src/Public' {
        $missing = $definedFunctions | Where-Object { $_ -notin $Manifest.ExportedFunctions.Keys }
        $missing | Should -BeNullOrEmpty
    }

    It 'resolves every exported function' {
        foreach ($name in $Manifest.ExportedFunctions.Keys) {
            Get-Command -Name $name -Module surmene -ErrorAction Stop | Should -Not -BeNullOrEmpty
        }
    }

    It 'resolves every exported alias' {
        foreach ($name in $Manifest.ExportedAliases.Keys) {
            Get-Alias -Name $name -ErrorAction Stop | Should -Not -BeNullOrEmpty
        }
    }

    It 'does not shadow a name the shell already owns' {
        foreach ($reserved in 'which', 'apt', 'apt-get', 'e') {
            $Manifest.ExportedAliases.Keys | Should -Not -Contain $reserved
            $Manifest.ExportedFunctions.Keys | Should -Not -Contain $reserved
        }
    }
}

Describe 'documentation guard' {
    BeforeAll {
        $script:index = Get-Content -Raw -Path $IndexPath
        # only the command sections: everything before the table of wrappers created at load time, which documents
        # wrappers rather than exported commands
        $script:commandSection = ($index -split 'Wrappers created at load time')[0]
        # command names are the first cell of each table row, written in backticks
        $script:indexed = [regex]::Matches($commandSection, '(?m)^\|\s*`([^`]+)`') |
            ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique
    }

    It 'documents every exported command' {
        $undocumented = $Manifest.ExportedFunctions.Keys | Where-Object {
            $index -notmatch [regex]::Escape('`' + $_ + '`')
        }
        $undocumented | Should -BeNullOrEmpty
    }

    It 'documents nothing that does not exist' {
        $imaginary = $indexed | Where-Object { $_ -notin $Manifest.ExportedFunctions.Keys }
        $imaginary | Should -BeNullOrEmpty
    }
}

Describe 'changelog guard' {
    BeforeAll {
        $script:changelog = Get-Content -Raw -Path (Join-Path $ModuleRoot 'CHANGELOG.md')
        # a release row is a table row whose first cell is a bare change word and whose second cell is a command in
        # backticks — which excludes the header rows, the legend (backticked first cell) and the Unreleased placeholder
        $script:changeWords = [regex]::Matches($changelog, '(?m)^\|\s*([A-Za-z]+)\s*\|\s*`[^`]') |
            ForEach-Object { $_.Groups[1].Value }
        $script:releasedVersions = [regex]::Matches($changelog, '(?m)^##\s+(\d+\.\d+\.\d+)') |
            ForEach-Object { $_.Groups[1].Value }
    }

    It 'keeps an Unreleased section, where a change goes before it is released' {
        $changelog | Should -Match '(?m)^##\s+Unreleased\s*$'
    }

    It 'names the manifest version as the newest released section' {
        $releasedVersions | Should -Not -BeNullOrEmpty
        $releasedVersions[0] | Should -Be $Manifest.Version.ToString()
    }

    It 'uses only the four change words in its tables' {
        $unknown = $changeWords | Where-Object { $_ -notin 'Added', 'Removed', 'Updated', 'Renamed' }
        $unknown | Should -BeNullOrEmpty
    }
}

Describe 'load-time initialisation' {
    It 'defines no global wrappers when the current module has no wrapper loader' {
        if (-not (Get-Command Set-Wrapper -ErrorAction SilentlyContinue)) {
            $Global:Wrappers | Should -BeNullOrEmpty
        }
    }

    It 'does not register the old lazygit alias unless its loader is present' {
        if (-not (Get-Command Set-Wrapper -ErrorAction SilentlyContinue)) {
            (Get-Alias gg -ErrorAction SilentlyContinue) | Should -BeNullOrEmpty
        }
    }
}
