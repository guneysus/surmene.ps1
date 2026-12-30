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
