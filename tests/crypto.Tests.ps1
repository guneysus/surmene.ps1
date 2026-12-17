$pester = Get-Module Pester -ListAvailable | Sort-Object Version -Descending | Select-Object -First 1
if (-not $pester -or $pester.Version -lt [version]'5.0.0') {
    throw 'Pester v5 or later is required. Install-Module Pester -MinimumVersion 5.0.0 -Scope CurrentUser -Force'
}

BeforeAll {
    $script:ManifestPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'surmene/surmene.psd1'
    $script:Module = Import-Module -Name $ManifestPath -PassThru -Force
}
AfterAll { if ($script:Module) { Remove-Module -ModuleInfo $script:Module -Force -ErrorAction SilentlyContinue } }

Describe 'Get-Key' {
    It 'derives 32 bytes from a passphrase and salt' {
        $secure = ConvertTo-SecureString 'correct horse' -AsPlainText -Force
        $key = Get-Key -Salt 'test-salt' -Pass $secure
        $key.Length | Should -Be 32
    }

    It 'returns Base64 when asked' {
        $secure = ConvertTo-SecureString 'correct horse' -AsPlainText -Force
        $b64 = Get-Key -Salt 'test-salt' -Pass $secure -AsBase64
        $b64 | Should -BeOfType [string]
        [Convert]::FromBase64String($b64).Length | Should -Be 32
    }

    It 'derives the same key twice for the same inputs' {
        $secure = ConvertTo-SecureString 'correct horse' -AsPlainText -Force
        $a = Get-Key -Salt 'same' -Pass $secure -AsBase64
        $b = Get-Key -Salt 'same' -Pass $secure -AsBase64
        $a | Should -Be $b
    }

    It 'derives a different key for a different salt' {
        $secure = ConvertTo-SecureString 'correct horse' -AsPlainText -Force
        (Get-Key -Salt 'one' -Pass $secure -AsBase64) | Should -Not -Be (Get-Key -Salt 'two' -Pass $secure -AsBase64)
    }
}

Describe 'Get-AesEncrypted' {
    BeforeAll {
        $script:pass = ConvertTo-SecureString 'correct horse' -AsPlainText -Force
        function script:Unprotect-Surmene {
            param([string] $Cipher, [string] $Salt, [System.Security.SecureString] $Pass)
            $plain = [System.Net.NetworkCredential]::new('', $Pass).Password
            $derive = [System.Security.Cryptography.Rfc2898DeriveBytes]::new(
                $plain, [Text.Encoding]::UTF8.GetBytes($Salt), 100000,
                [System.Security.Cryptography.HashAlgorithmName]::SHA256)
            $aes = [System.Security.Cryptography.Aes]::Create()
            $aes.Key = $derive.GetBytes(32)
            $aes.IV = $derive.GetBytes(16)
            $aes.Mode = [System.Security.Cryptography.CipherMode]::CBC
            $decryptor = $aes.CreateDecryptor()
            $bytes = [Convert]::FromBase64String($Cipher)
            [Text.Encoding]::UTF8.GetString($decryptor.TransformFinalBlock($bytes, 0, $bytes.Length))
        }
    }

    It 'round-trips the text back with the same passphrase and salt' {
        $cipher = Get-AesEncrypted -Text 'the secret value' -Salt 'project' -Pass $pass
        Unprotect-Surmene -Cipher $cipher -Salt 'project' -Pass $pass | Should -Be 'the secret value'
    }

    It 'produces different ciphertext for a different salt' {
        (Get-AesEncrypted -Text 'x' -Salt 'a' -Pass $pass) | Should -Not -Be (Get-AesEncrypted -Text 'x' -Salt 'b' -Pass $pass)
    }
}
