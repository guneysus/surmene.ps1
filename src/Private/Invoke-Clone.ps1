<#
.SYNOPSIS
    Clone a repository into the repos root and switch to it.
.DESCRIPTION
    Derives a nested destination path from the URL itself — host and owner become directories — under $env:REPOS
    (default ~/repos), so clones from different hosts and organisations stay separated without you naming a path.
.PARAMETER GitUrl
    An SSH (git@host:owner/repo) or HTTP(S) URL.
.PARAMETER Branch
    Clone only this branch.
.EXAMPLE
    clone git@github.com:guneysus/surmene.ps1.git
.EXAMPLE
    clone https://github.com/psf/requests -Branch main
#>
function Invoke-Clone {
    [CmdletBinding()]
    [Alias('clone')]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $GitUrl,

        [Parameter(Position = 1)]
        [string] $Branch
    )

    if ($GitUrl -match '^git@') {
        $urlParts = $GitUrl -replace '^git@', '' -replace ':', '/' -split '/'
    }
    elseif ($GitUrl -match '^https?://') {
        $urlParts = $GitUrl -replace '^https?://(www\.)?', '' -split '/'
    }
    else {
        throw "Unsupported Git URL format: $GitUrl"
    }

    $repoName = [IO.Path]::GetFileNameWithoutExtension($urlParts[-1])
    $urlParts[-1] = "$repoName.git"

    $root = if ($env:REPOS) { $env:REPOS } else { Join-Path -Path $HOME -ChildPath 'repos' }
    $clonePath = $root
    foreach ($part in $urlParts) { $clonePath = Join-Path -Path $clonePath -ChildPath $part }

    if (-not (Test-Path -LiteralPath $clonePath)) {
        New-Item -ItemType Directory -Path $clonePath -Force | Out-Null
    }

    if ($PSBoundParameters.ContainsKey('Branch')) {
        git clone --single-branch --branch $Branch $GitUrl $clonePath
    }
    else {
        git clone $GitUrl $clonePath
    }

    if ($LASTEXITCODE -ne 0) { Write-Error "git clone failed with exit code $LASTEXITCODE."; return }
    Set-Location -LiteralPath $clonePath
}
