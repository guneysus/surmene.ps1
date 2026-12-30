<#
.SYNOPSIS
    Return a QR-code image URL for the text you pass.
.PARAMETER Text
    The text to encode.
.PARAMETER Size
    Image size in pixels, in WxH form. Defaults to 300x300.
.EXAMPLE
    Get-QrLink 'https://example.com'
.OUTPUTS
    System.String
#>
function Get-QrLink {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Text,

        [string] $Size = '300x300'
    )

    'https://api.qrserver.com/v1/create-qr-code/?size={0}&data={1}' -f $Size, [uri]::EscapeDataString($Text)
}
