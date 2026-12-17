#requires -Version 7.0
<#
    Theme: network, web and local AI.
    Part of the surmene module; declared in the manifest's NestedModules.
#>

<#
.SYNOPSIS
    Print the current public IP address.
.EXAMPLE
    public-ip
.OUTPUTS
    System.String
#>
function Get-PublicIP {
    [CmdletBinding()]
    [Alias('public-ip')]
    [OutputType([string])]
    param()

    Invoke-RestMethod -Uri 'https://api.ipify.org'
}

<#
.SYNOPSIS
    Fetch a page as clean, readable text through the Jina reader.
.DESCRIPTION
    Sends the URL to r.jina.ai, which returns the article as markdown. When $env:JINA_AI_TOKEN is set the request is
    authenticated, which also unlocks private pages; without it the public reader is still used, so the command
    degrades instead of failing.
.PARAMETER Url
    The page to fetch.
.EXAMPLE
    jcurl https://example.com/article
.OUTPUTS
    System.String
#>
function Invoke-JinaCurl {
    [CmdletBinding()]
    [Alias('jcurl')]
    [OutputType([string])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Url
    )

    $headers = @{}
    if ($env:JINA_AI_TOKEN) { $headers['Authorization'] = "Bearer $($env:JINA_AI_TOKEN)" }
    else { Write-Verbose 'JINA_AI_TOKEN is not set: using the unauthenticated reader.' }

    try {
        Invoke-RestMethod -Uri "https://r.jina.ai/$Url" -Headers $headers -ErrorAction Stop
    }
    catch {
        Write-Error "Jina reader request failed: $($_.Exception.Message)"
    }
}

<#
.SYNOPSIS
    Summarize a URL with a local Ollama model.
.DESCRIPTION
    Asks Ollama to distill the given URL into at most ten sentences. The URL is summarized by the model itself, so
    this works with a model that can fetch — pair it with jcurl when you want the page text in front of you instead.
.PARAMETER Url
    The page to summarize.
.PARAMETER Model
    The Ollama model to use. Defaults to llama3.2:1b.
.PARAMETER KeepAlive
    How long the model stays loaded afterwards. Defaults to 0m, so it unloads immediately and frees memory.
.EXAMPLE
    summarize https://example.com/article
.EXAMPLE
    summarize https://example.com/article -Model qwen3:4b
#>
function Invoke-SummarizeWithOllama {
    [CmdletBinding()]
    [Alias('summarize')]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Url,

        [string] $Model = 'llama3.2:1b',

        [string] $KeepAlive = '0m'
    )

    if (-not (Get-Command ollama -ErrorAction SilentlyContinue)) {
        Write-Error 'summarize needs ollama on the PATH.'
        return
    }

    ollama run $Model --keepalive $KeepAlive "summarize this to me in max in 10 sentence: $Url"
}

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

<#
.SYNOPSIS
    Wake a machine by MAC address.
.DESCRIPTION
    Builds the magic packet — six 0xFF bytes followed by the MAC repeated sixteen times — in memory and broadcasts it
    over UDP. Needs no external tool.
.PARAMETER MacAddress
    The MAC to wake. Accepts aa:bb:cc:dd:ee:ff, aa-bb-cc-dd-ee-ff or the bare twelve hex digits.
.PARAMETER BroadcastAddress
    Where to send the packet. Defaults to 255.255.255.255.
.PARAMETER Port
    The UDP port. Defaults to 9 (discard), which every wake-on-LAN implementation listens on.
.PARAMETER PassThru
    Return the 102-byte magic packet instead of sending it.
.EXAMPLE
    wol 00:11:22:33:44:55
.EXAMPLE
    Send-WakeOnLan -MacAddress 001122334455 -BroadcastAddress 192.168.1.255
#>
function Send-WakeOnLan {
    [CmdletBinding()]
    [Alias('wol')]
    # returns the packet only with -PassThru and nothing otherwise, which the analyzer reads as System.Object[]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseOutputTypeCorrectly', '')]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidatePattern('^([0-9A-Fa-f]{2}[:-]){5}[0-9A-Fa-f]{2}$|^[0-9A-Fa-f]{12}$')]
        [string] $MacAddress,

        [string] $BroadcastAddress = '255.255.255.255',

        [ValidateRange(1, 65535)]
        [int] $Port = 9,

        [switch] $PassThru
    )

    $hex = $MacAddress -replace '[:-]', ''
    $mac = [byte[]]::new(6)
    for ($i = 0; $i -lt 6; $i++) { $mac[$i] = [Convert]::ToByte($hex.Substring($i * 2, 2), 16) }

    $packet = [byte[]]::new(102)
    for ($i = 0; $i -lt 6; $i++) { $packet[$i] = 0xFF }
    for ($i = 1; $i -le 16; $i++) { [Array]::Copy($mac, 0, $packet, $i * 6, 6) }

    if ($PassThru) {
        # Built but not sent: this is what makes the packet testable.
        return , $packet
    }

    $client = [System.Net.Sockets.UdpClient]::new()
    try {
        $client.EnableBroadcast = $true
        [void]$client.Send($packet, $packet.Length, $BroadcastAddress, $Port)
        Write-Verbose "Magic packet for $MacAddress sent to $BroadcastAddress`:$Port"
    }
    finally {
        $client.Dispose()
    }
}
