<#
.SYNOPSIS
    Print the repository's local git config.
.EXAMPLE
    git-local-conf
#>
function Get-GitLocalConfig {
    [CmdletBinding()]
    [Alias('git-local-conf')]
    param()

    git config --list --local
}
