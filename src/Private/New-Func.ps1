<#
.SYNOPSIS
    Generate a skeleton function from a verb, a noun and an argument list.
.PARAMETER Verb
    The function's verb.
.PARAMETER Noun
    The function's noun.
.PARAMETER Arguments
    Parameter names to declare. Accepts pipeline input.
.EXAMPLE
    New-Func Get Thing -Arguments Name, Count
.EXAMPLE
    'Name', 'Count' | New-Func Get Thing
.OUTPUTS
    System.String
#>
function New-Func {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Verb,

        [Parameter(Mandatory, Position = 1)]
        [ValidateNotNullOrEmpty()]
        [string] $Noun,

        [Parameter(Position = 2, ValueFromPipeline)]
        [string[]] $Arguments = @()
    )

    begin {
        "function $Verb-$Noun {"
        "[CmdletBinding()]"
        if ($Arguments.Count -gt 0) { 'param (' }
    }

    process {
        foreach ($argument in $Arguments) {
            "    [Parameter(Mandatory = `$false)] [string] `$$($argument.Trim()),"
        }
    }

    end {
        if ($Arguments.Count -gt 0) { ')' }
        '}'
    }
}
