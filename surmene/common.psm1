
<#
.SYNOPSIS
    Print the definition of a command.
.PARAMETER Name
    The command to look up.
.EXAMPLE
    def Get-Wrappers
#>
function Get-Definition {
    [CmdletBinding()]
    [Alias('def')]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Name
    )

    (Get-Command -Name $Name).Definition
}