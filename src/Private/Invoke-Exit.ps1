<#
.SYNOPSIS
    Exit the current session.
#>
function Invoke-Exit {
    [CmdletBinding()]
    [Alias('q')]
    param()

    exit
}
