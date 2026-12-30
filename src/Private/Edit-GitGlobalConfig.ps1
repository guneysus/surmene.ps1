<#
.SYNOPSIS
    Open the global git config in $EDITOR.
#>
function Edit-GitGlobalConfig {
    [CmdletBinding()]
    [Alias('git-edit-global-conf')]
    param()

    git config --global --edit
}
