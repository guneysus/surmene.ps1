<#
.SYNOPSIS
    Open the local git config in $EDITOR.
#>
function Edit-GitLocalConfig {
    [CmdletBinding()]
    [Alias('git-edit-local-conf')]
    param()

    git config --local --edit
}
