<#
.SYNOPSIS
    Pick a directory with fzf and switch to it.
.DESCRIPTION
    Requires fzf. The walker skips .git, node_modules, bin and obj so the picker stays readable in a code tree.
.EXAMPLE
    nav
#>
function Invoke-Nav {
    [CmdletBinding()]
    [Alias('nav')]
    param(
        [string] $Root = '.'
    )

    if (-not (Get-Command fzf -ErrorAction SilentlyContinue)) {
        Write-Error 'nav needs fzf on the PATH.'
        return
    }

    $target = fzf --walker=dir --walker-root=$Root --walker-skip='.git,node_modules,bin,obj'
    if ($target) { Push-Location -LiteralPath $target }
}
