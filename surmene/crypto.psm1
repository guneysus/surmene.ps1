#requires -Version 7.0
<#
    Theme: crypto helpers.
    Part of the surmene module; declared in the manifest's NestedModules.

    Both commands here are built on unauthenticated AES-CBC with a key derived by PBKDF2. That is fine for
    obfuscating a throwaway string and wrong for anything that must stay secret: the ciphertext carries no integrity
    tag, so it can be altered without detection, and the same passphrase and salt always produce the same key. Use a
    real secret store for real secrets.
#>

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

<#
.SYNOPSIS
    AES-CBC encrypt a string, returning Base64.
.DESCRIPTION
    Derives a key and IV from the passphrase and salt with PBKDF2 and encrypts the text. The passphrase is prompted
    for when -Pass is omitted. The result is unauthenticated ciphertext: it hides the value, it does not protect it.
.PARAMETER Text
    The text to encrypt.
.PARAMETER Salt
    The salt to mix into the key derivation.
.PARAMETER Pass
    The passphrase. Omit it to be prompted.
.EXAMPLE
    Get-AesEncrypted -Text 'hello' -Salt 'project'
.OUTPUTS
    System.String
#>
function Get-AesEncrypted {
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Text,

        [Parameter(Mandatory, Position = 1)]
        [ValidateNotNullOrEmpty()]
        [string] $Salt,

        [System.Security.SecureString] $Pass
    )

    if (-not $Pass) { $Pass = Read-Host -Prompt 'Passphrase' -AsSecureString }
    $plain = [System.Net.NetworkCredential]::new('', $Pass).Password

    $derive = [System.Security.Cryptography.Rfc2898DeriveBytes]::new(
        $plain, [Text.Encoding]::UTF8.GetBytes($Salt), 100000,
        [System.Security.Cryptography.HashAlgorithmName]::SHA256)
    $aes = [System.Security.Cryptography.Aes]::Create()
    try {
        $aes.Key = $derive.GetBytes(32)
        $aes.IV = $derive.GetBytes(16)
        $aes.Mode = [System.Security.Cryptography.CipherMode]::CBC

        $encryptor = $aes.CreateEncryptor()
        $plainBytes = [Text.Encoding]::UTF8.GetBytes($Text)
        $cipherBytes = $encryptor.TransformFinalBlock($plainBytes, 0, $plainBytes.Length)
        [Convert]::ToBase64String($cipherBytes)
    }
    finally {
        $aes.Dispose()
        $derive.Dispose()
    }
}
