@{
    # Written and edited by hand. Never regenerate it: a New-ModuleManifest-based "reinit" emits a fresh GUID and
    # resets the version, which breaks the identity of the published module. The GUID below is the module's identity.

    RootModule        = 'surmene.psm1'
    ModuleVersion     = '0.3.0'
    GUID              = 'd228f415-46aa-4d22-b5e0-942858b73f78'
    Author            = 'Ahmed Seref Guneysu'
    CompanyName       = 'guneysus'
    Copyright         = '(c) 2026 Ahmed Seref Guneysu. MIT licensed.'
    Description       = 'Personal PowerShell toolkit: git, filesystem, environment, ssh, prompt and .NET helpers, grouped one theme per submodule.'
    PowerShellVersion = '7.0'

    # Core only: the code uses $IsWindows, the null-coalescing and ternary operators, and no .NET Framework surface.
    CompatiblePSEditions = @('Core')

    # One theme = one file. These bodies run before the root module's, so the root may call into them at load time.
    NestedModules = @(
        'common.psm1'
        'ssh.psm1'
        'text.psm1'
    )

    # Explicit, never a wildcard: a wildcard exports whatever happens to be in scope, helpers included.
    FunctionsToExport = @(
        # common.psm1
        'Get-Definition'
        # ssh.psm1
        'Get-SshConfigHosts'
        'Set-SshKeyAcl'
        'New-SshKeyPair'
        'Copy-SshId'
        # text.psm1
        'Format-Upper'
        'Format-Lower'
        'Invoke-XArgs'
        'Select-Email'
        'Out-Clipboard'
    )

    CmdletsToExport   = @()
    VariablesToExport = @()

    AliasesToExport = @(
        # common.psm1
        'def'
        # text.psm1
        'upper'
        'lower'
        'xargs'
        'emails'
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
