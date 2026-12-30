<#
.SYNOPSIS
    Print the current directory with the home folder collapsed to ~ and middle segments abbreviated.
.DESCRIPTION
    Segments are split on the platform's directory separator, so the abbreviation works on Linux and Windows alike.
.PARAMETER MaxSegments
    How many path segments to show before abbreviating the middle ones. Defaults to 3.
.EXAMPLE
    Write-CurrentDir
#>
function Write-CurrentDir {
    [CmdletBinding()]
    param(
        [ValidateRange(1, 20)]
        [int] $MaxSegments = 3
    )

    $path = (Get-Location).Path.Replace($HOME, '~')
    $separator = [IO.Path]::DirectorySeparatorChar
    $parts = $path.Split($separator)

    if ($parts.Count -gt $MaxSegments) {
        $shown = @($parts[0]) + ($parts | Select-Object -Skip 1 -First ($parts.Count - 2) | ForEach-Object { $_.Substring(0, 1) }) + @($parts[-1])
        $path = $shown -join $separator
    }

    Write-Host "$([char]27)[96m $path > $([char]27)[0m" -NoNewline
}
