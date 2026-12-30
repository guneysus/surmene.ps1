<#
.SYNOPSIS
    Interactive fzf picker over the repos root, then switch to the chosen project.
.DESCRIPTION
    The root comes from $env:REPOS, falling back to ~/repos. Requires fzf.
.EXAMPLE
    repos
#>
function Invoke-NavigateProjects {
    [CmdletBinding()]
    [Alias('repos')]
    param()

    if (-not (Get-Command fzf -ErrorAction SilentlyContinue)) {
        Write-Error 'repos needs fzf on the PATH.'
        return
    }

    $reposRoot = if ($env:REPOS) { $env:REPOS } else { Join-Path -Path $HOME -ChildPath 'repos' }
    if (-not (Test-Path -LiteralPath $reposRoot)) {
        Write-Error "Repos root '$reposRoot' does not exist. Set `$env:REPOS or create it."
        return
    }

    $target = fzf --walker=dir --walker-root=$reposRoot --walker-skip='.git,node_modules,bin,obj'
    if ($target) { Push-Location -LiteralPath $target }
}
