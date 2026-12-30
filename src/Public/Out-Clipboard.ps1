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
