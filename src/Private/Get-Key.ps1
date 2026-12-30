<#
.SYNOPSIS
    Derive a 256-bit key from a passphrase and salt (PBKDF2).
.DESCRIPTION
    The passphrase is prompted for when -Pass is omitted, so it does not have to appear in shell history. The key is
    written to the pipeline as bytes unless -AsBase64 is given.
.PARAMETER Pass
    The passphrase. Omit it to be prompted.
.PARAMETER Salt
    The salt to mix in.
.PARAMETER Iterations
    PBKDF2 iteration count. Defaults to 100000.
.PARAMETER AsBase64
    Return the key as a Base64 string instead of bytes.
.EXAMPLE
    Get-Key -Salt 'project'
.EXAMPLE
    $key = Get-Key -Salt 'project' -AsBase64
.OUTPUTS
    System.Byte[] or System.String
#>
function Get-Key {
    [CmdletBinding()]
    # returns byte[] by default and a string with -AsBase64; the analyzer reads the union as System.Array
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseOutputTypeCorrectly', '')]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $Salt,

        [System.Security.SecureString] $Pass,

        [ValidateRange(10000, 1000000)]
        [int] $Iterations = 100000,

        [switch] $AsBase64
    )

    if (-not $Pass) { $Pass = Read-Host -Prompt 'Passphrase' -AsSecureString }
    $plain = [System.Net.NetworkCredential]::new('', $Pass).Password

    $derive = [System.Security.Cryptography.Rfc2898DeriveBytes]::new(
        $plain, [Text.Encoding]::UTF8.GetBytes($Salt), $Iterations,
        [System.Security.Cryptography.HashAlgorithmName]::SHA256)
    try {
        $key = $derive.GetBytes(32)
    }
    finally {
        $derive.Dispose()
    }

    if ($AsBase64) { [Convert]::ToBase64String($key) } else { , $key }
}
