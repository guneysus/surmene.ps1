<#
.SYNOPSIS
    Print the current public IP address.
.EXAMPLE
    public-ip
.OUTPUTS
    System.String
#>
function Get-PublicIP {
    [CmdletBinding()]
    [Alias('public-ip')]
    [OutputType([string])]
    param()

    Invoke-RestMethod -Uri 'https://api.ipify.org'
}
