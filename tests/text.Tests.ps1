$pester = Get-Module Pester -ListAvailable | Sort-Object Version -Descending | Select-Object -First 1
if (-not $pester -or $pester.Version -lt [version]'5.0.0') {
    throw 'Pester v5 or later is required. Install-Module Pester -MinimumVersion 5.0.0 -Scope CurrentUser -Force'
}

BeforeAll {
    $script:ManifestPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'src/surmene.psd1'
    $script:Module = Import-Module -Name $ManifestPath -PassThru -Force
}
AfterAll { if ($script:Module) { Remove-Module -ModuleInfo $script:Module -Force -ErrorAction SilentlyContinue } }

Describe 'Format-Upper and Format-Lower' {
    It 'uppercases pipeline input' { 'lorem' | Format-Upper | Should -Be 'LOREM' }
    It 'lowercases pipeline input' { 'LOREM' | Format-Lower | Should -Be 'lorem' }
    It 'handles several items' { @('a', 'b') | Format-Upper | Should -Be @('A', 'B') }
}

Describe 'Invoke-XArgs' {
    It 'runs the command once per item' {
        $result = @('one', 'two') | Invoke-XArgs -Command 'echo'
        $result | Should -Be @('one', 'two')
    }
}

Describe 'Select-Email' {
    It 'extracts an address from a line' {
        'ping me at first.last+tag@example.co.uk please' | Select-Email | Should -Be 'first.last+tag@example.co.uk'
    }

    It 'extracts several addresses from one line' {
        'a@b.co and c@d.org' | Select-Email | Should -Be @('a@b.co', 'c@d.org')
    }

    It 'returns nothing when there is no address' {
        'no address here' | Select-Email | Should -BeNullOrEmpty
    }

    It 'does not match angle brackets, which is what the old Select-Emails did' {
        '<not-an-address>' | Select-Email | Should -BeNullOrEmpty
    }
}

Describe 'Out-Clipboard' {
    # Set-Clipboard is called from inside the nested 'text' module, so the mock belongs there; the mock body runs in
    # the module's scope, so it reports through a global.
    It 'formats and copies the pipeline output' {
        $global:surmeneCopied = $null
        Mock Set-Clipboard { param($Value) $global:surmeneCopied = $Value } -ModuleName surmene
        'hello' | Out-Clipboard
        $global:surmeneCopied.Trim() | Should -Be 'hello'
    }

    It 'omits the trailing newline when asked' {
        $global:surmeneCopied = $null
        Mock Set-Clipboard { param($Value) $global:surmeneCopied = $Value } -ModuleName surmene
        'hello' | Out-Clipboard -NoNewline
        $global:surmeneCopied | Should -Be 'hello'
    }
}
