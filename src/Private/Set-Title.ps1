<#
.SYNOPSIS
    Set the terminal title to the repository or folder name, or to a string you pass.
.DESCRIPTION
    Prefers the console API; when there is no console — a headless or redirected session — it falls back to the ANSI
    OSC sequence, which the terminal on this machine honours.
.PARAMETER Title
    The title to set. Defaults to the git repository name, or the current folder when not inside a repository.
.PARAMETER PassThru
    Also write the chosen title to the pipeline.
.EXAMPLE
    title
.EXAMPLE
    title 'release checks'
.OUTPUTS
    None. System.String when -PassThru is given.
#>
function Set-Title {
    [CmdletBinding()]
    [Alias('title')]
    param(
        [Parameter(Position = 0)]
        [string] $Title,

        [switch] $PassThru
    )

    if (-not $Title) {
        $repo = git rev-parse --show-toplevel 2>$null
        $Title = if ($LASTEXITCODE -eq 0 -and $repo) { Split-Path -Leaf $repo } else { Split-Path -Leaf (Get-Location) }
    }

    try {
        $host.UI.RawUI.WindowTitle = $Title
    }
    catch {
        Write-Host "$([char]27)]0;$Title$([char]7)" -NoNewline
    }

    if ($PassThru) { $Title }
}
