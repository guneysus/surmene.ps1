<#
.SYNOPSIS
    Reset the prompt to an empty one.
.EXAMPLE
    minimal-prompt
#>
function Set-MinimalPrompt {
    [CmdletBinding()]
    [Alias('minimal-prompt')]
    param()

    Set-Content -Path Function:global:prompt -Value { }
}
