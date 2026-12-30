<#
.SYNOPSIS
    Uppercase the pipeline input.
.EXAMPLE
    'lorem ipsum' | upper
#>
function Format-Upper {
    [CmdletBinding()]
    [Alias('upper')]
    [OutputType([string])]
    param(
        [Parameter(ValueFromPipeline)]
        [string] $InputObject
    )

    process {
        if ($null -ne $InputObject) { $InputObject.ToUpperInvariant() }
    }
}
