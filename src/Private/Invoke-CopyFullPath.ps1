<#
.SYNOPSIS
    Resolve a path and copy the absolute path to the clipboard.
.PARAMETER Path
    The path to resolve. Defaults to the current location.
.EXAMPLE
    cfp ./surmene
.EXAMPLE
    cfp
.OUTPUTS
    None
#>
function Invoke-CopyFullPath {
    [CmdletBinding()]
    [Alias('cfp')]
    param(
        [Parameter(Position = 0, ValueFromPipeline)]
        [string] $Path = '.'
    )

    process {
        $full = (Resolve-Path -LiteralPath $Path).Path
        try {
            Set-Clipboard -Value $full
            Write-Verbose "Copied: $full"
        }
        catch {
            Write-Error "Could not reach the clipboard: $($_.Exception.Message) On Linux this needs xclip/xsel (X11) or wl-clipboard (Wayland)."
        }
    }
}
