<#
.SYNOPSIS
    Run a command once per piped item, substituting each item into {}.
.DESCRIPTION
    The command is split into an executable and its arguments and invoked with the call operator — never through
    Invoke-Expression — so a piped value cannot turn into code.
.PARAMETER InputObject
    The items to substitute. Accepts pipeline input.
.PARAMETER Command
    The command line, containing {} where the item goes.
.EXAMPLE
    Get-ChildItem *.md | xargs echo
.EXAMPLE
    'surmene', 'atelier' | Invoke-XArgs -Command 'git -C ~/repos/{} status'
#>
function Invoke-XArgs {
    [CmdletBinding()]
    [Alias('xargs')]
    param(
        [Parameter(Position = 0, Mandatory, ValueFromPipeline)]
        [string[]] $InputObject,

        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $Command
    )

    process {
        $parts = $Command -split '\s+'
        $executable = $parts[0]
        $argumentTemplate = if ($parts.Count -gt 1) { $parts[1..($parts.Count - 1)] } else { @() }

        $hasPlaceholder = $Command.Contains('{}')

        foreach ($item in $InputObject) {
            # with no {} in the command the item is appended, which is what xargs does
            # @() around the whole assignment: a PowerShell if-expression unrolls a one-element array, which would
            # turn the single item into a scalar and make the splat below pass it character by character.
            $arguments = @(
                if ($hasPlaceholder) {
                    $argumentTemplate | ForEach-Object { $_.Replace('{}', $item) }
                }
                else {
                    @($argumentTemplate) + $item
                }
            )

            Write-Verbose "$executable $($arguments -join ' ')"
            & $executable @arguments
        }
    }
}
