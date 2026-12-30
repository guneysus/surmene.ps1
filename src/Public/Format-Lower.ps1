<#
.SYNOPSIS
    Lowercase the pipeline input.
.EXAMPLE
    'LOREM IPSUM' | lower
#>
function Format-Lower {
    [CmdletBinding()]
    [Alias('lower')]
    [OutputType([string])]
    param(
        [Parameter(ValueFromPipeline)]
        [string] $InputObject
    )

    process {
        if ($null -ne $InputObject) { $InputObject.ToLowerInvariant() }
    }
}
