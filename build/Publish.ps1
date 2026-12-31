#requires -Version 7.0
<#
.SYNOPSIS
    Validate the src module and publish it.

.DESCRIPTION
    Build helper for the src layout. It validates the manifest, lints the source tree, runs the Pester
    suite, and optionally publishes the module to a PowerShell repository.

.PARAMETER Repository
    Registered repository name to publish to. Omit to build only.

.PARAMETER NuGetApiKey
    API key for the target repository when publishing.

.PARAMETER SkipTests
    Skip the Pester suite while building.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string] $Repository,
    [string] $NuGetApiKey = $env:MYGET_API_KEY,
    [switch] $SkipTests
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $root 'src'
$manifest = Join-Path $src 'surmene.psd1'

Test-ModuleManifest -Path $manifest -ErrorAction Stop | Out-Null
Invoke-ScriptAnalyzer -Path $src -Recurse -Settings (Join-Path $root 'PSScriptAnalyzerSettings.psd1') -EnableExit
if (-not $SkipTests) {
    $result = Invoke-Pester -Path (Join-Path $root 'tests') -Output Detailed -PassThru
    if ($result.FailedCount -gt 0) { throw "$($result.FailedCount) test(s) failed." }
}

if ($Repository) {
    if (-not $NuGetApiKey) { throw 'NuGetApiKey or MYGET_API_KEY is required when publishing.' }
    # PowerShellGet resolves a module by the folder name, so the src/ layout cannot be published directly:
    # Publish-Module -Path $src fails with 'no valid module was found with that path'. Stage it under its own name.
    # The same staging lives in .github/workflows/release.yml — keep the two in step.
    $stage  = Join-Path ([IO.Path]::GetTempPath()) ('surmene-publish-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
    $module = Join-Path $stage 'surmene'
    New-Item -ItemType Directory -Path $module -Force | Out-Null
    Copy-Item -Path (Join-Path $src '*') -Destination $module -Recurse -Force
    try {
        if ($PSCmdlet.ShouldProcess($Repository, "Publish-Module $module")) {
            Publish-Module -Path $module -Repository $Repository -NuGetApiKey $NuGetApiKey -Confirm:$false
        }
    }
    finally {
        Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue
    }
}
