<#
.SYNOPSIS
    One line saying what the command does.
.DESCRIPTION
    A paragraph on what it does and why it exists. If it is a candidate to replace something that already ships, say
    so here — that is the decision the promotion will have to make.
.PARAMETER Whatever
    What this parameter means, and whether it is required.
.PARAMETER PassThru
    Emit the result instead of only showing it. Worth having on anything that produces a value.
.EXAMPLE
    Get-Something -Whatever 'a value'

    What a reader should expect to see.
.EXAMPLE
    'a value' | Get-Something -PassThru | Out-File ./out.txt

    A candidate that reads the pipeline is easier to promote, because that is how the module's own commands work.
.INPUTS
    What the pipeline may send here, if anything.
.OUTPUTS
    What it emits. Declare it in [OutputType()] below as well.
#>
function Get-Something {
    [CmdletBinding()]                   # -Verbose, -ErrorAction, -Confirm all behave as they should
    [Alias('something')]                # keep the name your fingers already type; add SupportsShouldProcess if it writes
    [OutputType([string])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string] $Whatever,

        [switch] $PassThru
    )

    process {
        # Do the work in one place, and emit objects rather than formatted tables so a caller can pipeline the result.
        # No machine-specific paths or credentials: read them from the environment.
        $result = $Whatever.ToUpperInvariant()

        if ($PassThru) {
            $result
        }
        else {
            Write-Host $result
        }
    }
}
