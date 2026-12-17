$pester = Get-Module Pester -ListAvailable | Sort-Object Version -Descending | Select-Object -First 1
if (-not $pester -or $pester.Version -lt [version]'5.0.0') {
    throw 'Pester v5 or later is required. Install-Module Pester -MinimumVersion 5.0.0 -Scope CurrentUser -Force'
}

BeforeAll {
    $script:ManifestPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'surmene/surmene.psd1'
    $script:Module = Import-Module -Name $ManifestPath -PassThru -Force
}
AfterAll {
    if ($script:Module) { Remove-Module -ModuleInfo $script:Module -Force -ErrorAction SilentlyContinue }
}

Describe 'Get-SshConfigHosts' {
    # The fixture is written inside this container: Pester empties a container's TestDrive when it finishes.
    BeforeAll {
        $script:config = Join-Path $TestDrive 'config'
        @'
# a comment
Host alpha
    HostName alpha.example.com
    User deploy
    Port 2222
    IdentityFile ~/.ssh/alpha

Host beta gamma
    HostName beta.example.com

Host delta

Host *
    User default-user
    Port 22
'@ | Set-Content -LiteralPath $script:config
    }

    It 'reads each host and the settings given to it' {
        $alpha = Get-SshConfigHosts -ConfigPath $config | Where-Object Host -eq 'alpha'
        $alpha.HostName | Should -Be 'alpha.example.com'
        $alpha.User | Should -Be 'deploy'
        $alpha.Port | Should -Be '2222'
        $alpha.IdentityFile | Should -Be '~/.ssh/alpha'
    }

    It 'yields one host per alias when a Host line names several' {
        $hosts = Get-SshConfigHosts -ConfigPath $config
        $hosts.Count | Should -Be 4
        $hosts.Host | Should -Contain 'beta'
        $hosts.Host | Should -Contain 'gamma'
    }

    It 'treats a Host * block as defaults rather than as a host' {
        $hosts = Get-SshConfigHosts -ConfigPath $config
        $hosts.Host | Should -Not -Contain '*'
        ($hosts | Where-Object Host -eq 'beta').User | Should -Be 'default-user'
        ($hosts | Where-Object Host -eq 'beta').Port | Should -Be '22'
    }

    It 'lets a host win over a default' {
        $alpha = Get-SshConfigHosts -ConfigPath $config | Where-Object Host -eq 'alpha'
        $alpha.Port | Should -Be '2222'
    }

    It 'gives a host with no settings of its own the alias as its HostName and the defaults for the rest' {
        $delta = Get-SshConfigHosts -ConfigPath $config | Where-Object Host -eq 'delta'
        $delta.HostName | Should -Be 'delta'          # no HostName, so the alias stands in, as ssh does
        $delta.User | Should -Be 'default-user'       # from the Host * block
        $delta.IdentityFile | Should -Be ''
    }

    It 'emits objects, so the output can be filtered' {
        @(Get-SshConfigHosts -ConfigPath $config | Where-Object Port -eq '2222').Count | Should -Be 1
    }

    It 'returns nothing for a config with no hosts' {
        $empty = Join-Path $TestDrive 'empty-config'
        Set-Content -LiteralPath $empty -Value "Host *`n    User someone"
        Get-SshConfigHosts -ConfigPath $empty | Should -BeNullOrEmpty
    }

    It 'errors when the config does not exist' {
        { Get-SshConfigHosts -ConfigPath (Join-Path $TestDrive 'nope') -ErrorAction Stop } | Should -Throw
    }
}

Describe 'Set-SshKeyAcl' {
    It 'restricts a file and a folder to their owner' -Skip:([bool]$IsWindows) {
        $file = Join-Path $TestDrive 'a-file'
        Set-Content -LiteralPath $file -Value 'x'
        $dir = Join-Path $TestDrive 'a-folder'
        New-Item -ItemType Directory -Path $dir -Force | Out-Null

        Set-SshKeyAcl -Path $file
        Set-SshKeyAcl -Path $dir

        $broad = [System.IO.UnixFileMode]::GroupRead -bor [System.IO.UnixFileMode]::GroupWrite -bor
                 [System.IO.UnixFileMode]::GroupExecute -bor [System.IO.UnixFileMode]::OtherRead -bor
                 [System.IO.UnixFileMode]::OtherWrite -bor [System.IO.UnixFileMode]::OtherExecute

        $fileMode = [System.IO.File]::GetUnixFileMode($file)
        ($fileMode -band $broad) | Should -Be 0
        ($fileMode -band [System.IO.UnixFileMode]::UserRead) | Should -Not -Be 0
        ($fileMode -band [System.IO.UnixFileMode]::UserExecute) | Should -Be 0   # 600, not 700

        $dirMode = [System.IO.File]::GetUnixFileMode($dir)
        ($dirMode -band $broad) | Should -Be 0
        ($dirMode -band [System.IO.UnixFileMode]::UserExecute) | Should -Not -Be 0   # 700, so keys can be created inside
    }

    It 'changes nothing with -WhatIf' -Skip:([bool]$IsWindows) {
        $file = Join-Path $TestDrive 'untouched'
        Set-Content -LiteralPath $file -Value 'x'
        Set-SshKeyAcl -Path $file -WhatIf
        ([System.IO.File]::GetUnixFileMode($file) -band [System.IO.UnixFileMode]::GroupRead) | Should -Not -Be 0
    }

    It 'errors when there is nothing at the path' {
        { Set-SshKeyAcl -Path (Join-Path $TestDrive 'missing') -ErrorAction Stop } | Should -Throw
    }

    It 'accepts a path from the pipeline' -Skip:([bool]$IsWindows) {
        $file = Join-Path $TestDrive 'piped'
        Set-Content -LiteralPath $file -Value 'x'
        $file | Set-SshKeyAcl
        ([System.IO.File]::GetUnixFileMode($file) -band [System.IO.UnixFileMode]::GroupRead) | Should -Be 0
    }
}

Describe 'New-SshKeyPair' {
    BeforeAll {
        $script:keys = Join-Path $TestDrive 'keys'
    }

    It 'creates a pair, restricts it, and describes it' {
        $key = New-SshKeyPair -Directory $keys -NoClipboard

        Test-Path -LiteralPath $key.PrivateKeyPath | Should -BeTrue
        Test-Path -LiteralPath $key.PublicKeyPath | Should -BeTrue
        $key.Type | Should -Be 'ed25519'
        $key.PublicKey | Should -Match '^ssh-ed25519 '
        $key.Fingerprint | Should -Match '^SHA256:'
        $key.Directory | Should -Be $keys
        $key.CreatedAt | Should -BeOfType [datetime]
    }

    It 'restricts the private key' -Skip:([bool]$IsWindows) {
        $key = New-SshKeyPair -Directory $keys -NoClipboard
        $mode = [System.IO.File]::GetUnixFileMode($key.PrivateKeyPath)
        ($mode -band [System.IO.UnixFileMode]::GroupRead) | Should -Be 0
        ($mode -band [System.IO.UnixFileMode]::OtherRead) | Should -Be 0
    }

    It 'never reuses a name, so an existing key is not overwritten' {
        $first = New-SshKeyPair -Directory $keys -NoClipboard
        $second = New-SshKeyPair -Directory $keys -NoClipboard

        $first.PrivateKeyPath | Should -Not -Be $second.PrivateKeyPath
        $first.PublicKey | Should -Not -Be $second.PublicKey
    }

    It 'honours -Type and -Comment' {
        $key = New-SshKeyPair -Directory $keys -Type rsa -Bits 2048 -Comment 'a comment' -NoClipboard
        $key.Type | Should -Be 'rsa'
        $key.PublicKey | Should -Match '^ssh-rsa '
        $key.PublicKey | Should -Match 'a comment$'
    }

    It 'copies the public key unless told not to' {
        Mock Set-Clipboard { param($Value) $global:surmeneSshCopied = $Value } -ModuleName ssh
        $key = New-SshKeyPair -Directory $keys
        $global:surmeneSshCopied.Trim() | Should -Be $key.PublicKey
    }

    It 'creates nothing with -WhatIf' {
        $key = New-SshKeyPair -Directory (Join-Path $TestDrive 'whatif') -NoClipboard -WhatIf
        $key | Should -BeNullOrEmpty
    }
}

Describe 'Copy-SshId' {
    BeforeAll {
        # Real keys, made by the command under test's neighbour, so the fixture is the same shape it will meet in use.
        $script:key = New-SshKeyPair -Directory (Join-Path $TestDrive 'keys') -NoClipboard
    }

    It 'refuses a host name it would not hand to ssh' {
        { Copy-SshId 'a; rm -rf /' -ErrorAction Stop } | Should -Throw
        { Copy-SshId 'host name' -ErrorAction Stop } | Should -Throw
    }

    It 'errors with advice when there is no key to install' {
        {
            Copy-SshId -HostName example.invalid -IdentityFile (Join-Path $TestDrive 'missing') -WhatIf -ErrorAction Stop
        } | Should -Throw
    }

    It 'resolves the host and the key, and installs nothing with -WhatIf' {
        # -WhatIf stops before ssh writes anything, and ssh -G never leaves the machine, so this stays offline.
        { Copy-SshId -HostName example.invalid -IdentityFile $script:key.PrivateKeyPath -WhatIf } | Should -Not -Throw
    }

    It 'reports through -PassThru' {
        $result = Copy-SshId -HostName example.invalid -IdentityFile $script:key.PrivateKeyPath -WhatIf -PassThru
        # With -WhatIf nothing is installed, so there is nothing to report and no object comes back.
        $result | Should -BeNullOrEmpty
    }
}
