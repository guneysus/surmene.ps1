#requires -Version 7.0
<#
    Theme: text and pipeline.
    Part of the surmene module; declared in the manifest's NestedModules.
#>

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

<#
.SYNOPSIS
    Send the pipeline output to the clipboard as text.
.DESCRIPTION
    Formats the incoming objects with Out-String and puts the result on the clipboard. The one command kept from the
    0.1.0 scaffold, because it is genuinely useful and nothing else in the module does it.
.PARAMETER InputObject
    The objects to copy. Accepts pipeline input.
.PARAMETER NoNewline
    Omit the trailing newline that Out-String adds.
.PARAMETER Width
    Characters per line. Longer lines are truncated, not wrapped.
.EXAMPLE
    Get-Process | Out-Clipboard
.EXAMPLE
    'hello' | Out-Clipboard -NoNewline
.OUTPUTS
    None
#>
function Out-Clipboard {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [AllowNull()]
        [object[]] $InputObject,

        [switch] $NoNewline,

        [int] $Width
    )

    process {
        $params = @{ InputObject = $InputObject }
        if ($NoNewline) { $params.NoNewline = $true }
        if ($PSBoundParameters.ContainsKey('Width')) { $params.Width = $Width }

        $text = Out-String @params
        try {
            Set-Clipboard -Value $text
        }
        catch {
            Write-Error "Could not reach the clipboard: $($_.Exception.Message) On Linux this needs xclip/xsel (X11) or wl-clipboard (Wayland)."
        }
    }
}
