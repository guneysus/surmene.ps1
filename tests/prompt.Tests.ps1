$pester = Get-Module Pester -ListAvailable | Sort-Object Version -Descending | Select-Object -First 1
if (-not $pester -or $pester.Version -lt [version]'5.0.0') {
    throw 'Pester v5 or later is required. Install-Module Pester -MinimumVersion 5.0.0 -Scope CurrentUser -Force'
}

BeforeAll {
    $script:ManifestPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'surmene/surmene.psd1'
    $script:Module = Import-Module -Name $ManifestPath -PassThru -Force
}
AfterAll { if ($script:Module) { Remove-Module -ModuleInfo $script:Module -Force -ErrorAction SilentlyContinue } }

Describe 'Switch-Prompt' {
    AfterEach { Set-MinimalPrompt }

    It 'installs a prompt in the session, not inside the module' {
        Switch-Prompt -PromptName Basic
        (Get-Command -Name prompt -CommandType Function -ErrorAction Stop) | Should -Not -BeNullOrEmpty
    }

    It 'returns a string from the installed prompt' {
        Switch-Prompt -PromptName Minimal
        (prompt) | Should -Be '> '
    }

    It 'accepts every PromptType value without throwing' {
        # the enum is defined inside the module and is not session-visible, so ask the parameter for its type
        $enumType = (Get-Command Switch-Prompt).Parameters['PromptName'].ParameterType
        $names = [Enum]::GetNames($enumType)
        $names.Count | Should -BeGreaterThan 0
        foreach ($name in $names) {
            { Switch-Prompt -PromptName $name } | Should -Not -Throw
        }
    }
}

Describe 'Set-MinimalPrompt' {
    It 'leaves an empty prompt' {
        Switch-Prompt -PromptName Fancy
        Set-MinimalPrompt
        (prompt) | Should -BeNullOrEmpty
    }
}

Describe 'Write-CurrentDir and Show-Greeting' {
    It 'write to the host without throwing' {
        { Write-CurrentDir } | Should -Not -Throw
        { Show-Greeting } | Should -Not -Throw
    }
}

Describe 'Edit-Profile' {
    It 'errors clearly when $env:EDITOR points at nothing' {
        $saved = $env:EDITOR
        try {
            $env:EDITOR = 'definitely-not-an-editor-xyz'
            { Edit-Profile -ErrorAction Stop } | Should -Throw
        }
        finally { $env:EDITOR = $saved }
    }
}
