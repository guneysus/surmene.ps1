@{
    # Written and edited by hand. Never regenerate it: a New-ModuleManifest-based "reinit" emits a fresh GUID and
    # resets the version, which breaks the identity of the published module. The GUID below is the module's identity.

    RootModule        = 'surmene.psm1'
    ModuleVersion     = '0.3.0'
    GUID              = 'd228f415-46aa-4d22-b5e0-942858b73f78'
    Author            = 'Seref Guneysu'
    CompanyName       = 'Guneysu'
    Copyright         = '(c) 2026 Seref Guneysu. MIT licensed.'
    Description       = 'Personal PowerShell toolkit: git, filesystem, environment, ssh, prompt and .NET helpers, grouped one theme per submodule.'
    PowerShellVersion = '7.0'

    # Core only: the code uses $IsWindows, the null-coalescing and ternary operators, and no .NET Framework surface.
    CompatiblePSEditions = @('Core')

    # One theme = one file. These bodies run before the root module's, so the root may call into them at load time.
    NestedModules = @(
        'git.psm1'
        'fs.psm1'
        'linux.psm1'
        'env.psm1'
        'text.psm1'
        'net.psm1'
        'ssh.psm1'
        'dotnet.psm1'
        'prompt.psm1'
        'crypto.psm1'
        'wrappers.psm1'
    )

    # Explicit, never a wildcard: a wildcard exports whatever happens to be in scope, helpers included.
    FunctionsToExport = @(
        # git.psm1
        'Get-GitDirectory'
        'Get-GitLocalConfig'
        'Get-GitGlobalConfig'
        'Edit-GitLocalConfig'
        'Edit-GitGlobalConfig'
        'Set-GitPersonalEmail'
        'Reset-GitAuthors'
        'Get-CloneCommand'
        'Invoke-Clone'
        'New-BranchName'
        'Find-GitHistory'
        'gs'
        'gaa'
        'gd'
        'gds'
        'gpull'
        'gco'
        'gf'
        # fs.psm1
        'Invoke-ListDirectoryList'
        'Get-EmptyDirectory'
        'Invoke-CopyFullPath'
        'Invoke-Touch'
        'Get-MagicBytes'
        'Set-Title'
        'Invoke-Nav'
        'Invoke-NavigateProjects'
        'Invoke-Exit'
        '..'
        '...'
        '....'
        '.....'
        # linux.psm1
        'Get-PSVersionInfo'
        'Get-BootTime'
        'Get-ComputerModel'
        'Get-SerialNumber'
        'Get-RecentErrors'
        'Show-Path'
        'Update-OpenWebUi'
        # env.psm1
        'Import-Env'
        'Read-Env'
        'Switch-EnvFile'
        'Resolve-EnvFilePath'
        'Invoke-Export'
        # text.psm1
        'Format-Upper'
        'Format-Lower'
        'Invoke-XArgs'
        'Select-Email'
        'Out-Clipboard'
        # net.psm1
        'Get-PublicIP'
        'Invoke-JinaCurl'
        'Invoke-SummarizeWithOllama'
        'Get-QrLink'
        'Send-WakeOnLan'
        # ssh.psm1
        'Get-SshConfigHosts'
        'Set-SshKeyAcl'
        'New-SshKeyPair'
        'Copy-SshId'
        # dotnet.psm1
        'Get-Solutions'
        'Open-Solutions'
        'Start-Project'
        'Find-DbContexts'
        'Get-Migrations'
        'Get-LoadedAssemblies'
        'Show-LoadedAssemblies'
        'New-Func'
        'New-PSModule'
        'Get-Definition'
        'Get-CommandModule'
        'Get-Functions'
        'Get-PredefinedAliases'
        'Get-MicrosoftAliases'
        # prompt.psm1
        'Switch-Prompt'
        'Set-MinimalPrompt'
        'Write-CurrentDir'
        'Show-Greeting'
        'Edit-Profile'
        # crypto.psm1
        'Get-Key'
        'Get-AesEncrypted'
        # wrappers.psm1
        'Set-Wrapper'
        'Get-Wrappers'
    )

    CmdletsToExport   = @()
    VariablesToExport = @()

    AliasesToExport = @(
        'git-local-conf'
        'git-global-conf'
        'git-edit-local-conf'
        'git-edit-global-conf'
        'git-set-personal'
        'git-reset-authors'
        'clone-command'
        'clone'
        'branch-name'
        'lsd'
        'led'
        'cfp'
        'touch'
        'title'
        'nav'
        'repos'
        'q'
        'psversion'
        'errors-per-day'
        'dotenv'
        'export'
        'upper'
        'lower'
        'xargs'
        'emails'
        'public-ip'
        'jcurl'
        'summarize'
        'wol'
        'def'
        'minimal-prompt'
        'Greet'
        'edit-profile'
        'xalias'
        'wrappers'
    )

    PrivateData = @{
        PSData = @{
            Tags         = @('git', 'filesystem', 'environment', 'prompt', 'dotnet', 'toolkit', 'cli')
            ProjectUri   = 'https://github.com/guneysus/surmene.ps1'
            LicenseUri   = 'https://github.com/guneysus/surmene.ps1/blob/main/LICENSE'
            IconUri      = 'https://raw.githubusercontent.com/guneysus/surmene.ps1/main/docs/img/logo.jpg'
            ReleaseNotes = '0.3.0 — SSH helpers: list configured hosts, create a throwaway key pair, install a public key on a host, and fix key permissions. 78 commands across eleven theme submodules.'
        }
    }
}
