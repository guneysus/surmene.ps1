$pester = Get-Module Pester -ListAvailable | Sort-Object Version -Descending | Select-Object -First 1
if (-not $pester -or $pester.Version -lt [version]'5.0.0') {
    throw 'Pester v5 or later is required. Install-Module Pester -MinimumVersion 5.0.0 -Scope CurrentUser -Force'
}

BeforeAll {
    $script:ManifestPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'surmene/surmene.psd1'
    $script:Module = Import-Module -Name $ManifestPath -PassThru -Force
}
AfterAll { if ($script:Module) { Remove-Module -ModuleInfo $script:Module -Force -ErrorAction SilentlyContinue } }

Describe 'Get-QrLink' {
    It 'builds a QR service URL' {
        Get-QrLink 'https://example.com' | Should -BeLike 'https://api.qrserver.com/v1/create-qr-code/?size=300x300&data=*'
    }

    It 'escapes the payload' {
        Get-QrLink 'a b&c' | Should -Match 'a%20b%26c'
    }
}

Describe 'Send-WakeOnLan' {
    It 'builds the 102-byte magic packet: six 0xFF bytes then the MAC sixteen times' {
        $packet = Send-WakeOnLan -MacAddress '00:11:22:33:44:55' -PassThru
        $packet.Length | Should -Be 102
        ($packet[0..5] | ForEach-Object { $_.ToString('x2') }) -join '' | Should -Be 'ffffffffffff'
        $expected = [byte[]](0x00, 0x11, 0x22, 0x33, 0x44, 0x55)
        for ($i = 1; $i -le 16; $i++) {
            $packet[($i * 6)..(($i * 6) + 5)] | Should -Be $expected
        }
    }

    It 'accepts a bare twelve-digit MAC' {
        (Send-WakeOnLan -MacAddress '001122334455' -PassThru).Length | Should -Be 102
    }

    It 'rejects something that is not a MAC' {
        { Send-WakeOnLan -MacAddress 'not-a-mac' -PassThru } | Should -Throw
    }
}
