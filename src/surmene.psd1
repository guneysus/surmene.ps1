@{
    # Written and edited by hand. Never regenerate it: a New-ModuleManifest-based "reinit" emits a fresh GUID and
    # resets the version, which breaks the identity of the published module. The GUID below is the module's identity.

    RootModule        = 'surmene.psm1'
    ModuleVersion     = '0.4.0'
    GUID              = 'd228f415-46aa-4d22-b5e0-942858b73f78'
    Author            = 'Ahmed Seref Guneysu'
    CompanyName       = 'guneysus'
    Copyright         = '(c) 2026 Ahmed Seref Guneysu. MIT licensed.'
    Description       = 'Personal PowerShell toolkit: ssh, environment, git, text, clipboard, introspection, wrapper and package helpers — one exported command per file.'
    PowerShellVersion = '7.0'

    # Core only: the code uses $IsWindows, the null-coalescing and ternary operators, and no .NET Framework surface.
    CompatiblePSEditions = @('Core')

    # Explicit, never a wildcard: a wildcard exports whatever happens to be in scope, helpers included.
    FunctionsToExport = @(
        # Public
        'Get-Definition'
        'Get-SshConfigHosts'
        'Set-SshKeyAcl'
        'New-SshKeyPair'
        'Copy-SshId'
        'Format-Upper'
        'Format-Lower'
        'Invoke-XArgs'
        'Select-Email'
        'Out-Clipboard'
        'Set-GitPersonalEmail'
        'Set-Wrapper'
        'Switch-EnvFile'
        'Update-WinGetPackageByPrefix'
    )

    CmdletsToExport   = @()
    VariablesToExport = @()

    AliasesToExport = @(
        'def'
        'upper'
        'lower'
        'xargs'
        'emails'
        'git-set-personal'
        'xalias'
    )

    PrivateData = @{
        PSData = @{
            Tags         = @('git', 'filesystem', 'environment', 'prompt', 'dotnet', 'toolkit', 'cli')
            ProjectUri   = 'https://github.com/guneysus/surmene.ps1'
            LicenseUri   = 'https://github.com/guneysus/surmene.ps1/blob/main/LICENSE'
            IconUri      = 'https://raw.githubusercontent.com/guneysus/surmene.ps1/main/docs/img/logo.jpg'
            ReleaseNotes = '0.4.0 — the module slimmed to its 14-command surface. The 67 commands that left it are loaded but unexported under src/Private/, and come back by promotion rather than a rewrite; this release adds Update-WinGetPackageByPrefix.'
        }
    }
}
