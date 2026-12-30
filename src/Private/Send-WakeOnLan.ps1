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
