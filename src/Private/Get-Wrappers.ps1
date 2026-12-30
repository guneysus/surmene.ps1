<#
.SYNOPSIS
    List every wrapper currently defined.
.EXAMPLE
    wrappers
.OUTPUTS
    PSCustomObject
#>
function Get-Wrappers {
    [CmdletBinding()]
    [Alias('wrappers')]
    [OutputType([pscustomobject])]
    param()

    if (-not $Global:Wrappers -or $Global:Wrappers.Count -eq 0) {
        Write-Warning 'No wrappers defined. Create one with Set-Wrapper (alias: xalias).'
        return
    }

    $Global:Wrappers.Values | ForEach-Object {
        [pscustomobject]@{ Name = $_.Name; Path = $_.Path; Body = $_.Body }
    } | Sort-Object Name
}
