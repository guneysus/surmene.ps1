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
    if ($PSCmdlet.ShouldProcess($Repository, "Publish-Module $src")) {
        Publish-Module -Path $src -Repository $Repository -NuGetApiKey $NuGetApiKey -Confirm:$false
    }
}
