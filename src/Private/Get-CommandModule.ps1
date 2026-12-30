<#
.SYNOPSIS
    Show which module provides a command.
.PARAMETER Name
    The command to look up.
.EXAMPLE
    Get-CommandModule Get-Wrappers
#>
function Get-CommandModule {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Name
    )

    (Get-Command -Name $Name).Module.Path
}
