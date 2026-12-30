<#
.SYNOPSIS
    Extract email addresses from piped text.
.DESCRIPTION
    Replaces the old Select-Emails, whose pattern matched anything between angle brackets rather than an address.
.PARAMETER InputObject
    Lines to search. Accepts pipeline input.
.EXAMPLE
    Get-Content mail.log | emails
.EXAMPLE
    'ping me at first.last+tag@example.co.uk' | Select-Email
.OUTPUTS
    System.String
#>
function Select-Email {
    [CmdletBinding()]
    [Alias('emails')]
    [OutputType([string])]
    param(
        [Parameter(ValueFromPipeline)]
        [string] $InputObject
    )

    process {
        if ($null -eq $InputObject) { return }
        foreach ($match in [regex]::Matches($InputObject, '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}')) {
            $match.Value
        }
    }
}
