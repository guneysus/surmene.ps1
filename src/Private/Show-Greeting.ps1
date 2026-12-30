<#
.SYNOPSIS
    Print the current date and time as a greeting.
.EXAMPLE
    Greet
#>
function Show-Greeting {
    [CmdletBinding()]
    [Alias('Greet')]
    param()

    Write-Host (Get-Date -Format 'dddd, MMMM dd, yyyy HH:mm:ss')
}
