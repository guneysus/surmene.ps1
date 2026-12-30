<#
.SYNOPSIS
    Print the global git config.
.EXAMPLE
    git-global-conf
#>
function Get-GitGlobalConfig {
    [CmdletBinding()]
    [Alias('git-global-conf')]
    param()

    git config --list --global
}
