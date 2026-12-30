<#
.SYNOPSIS
    Open every .sln found under the current directory.
.DESCRIPTION
    Hands each solution to the platform's own opener (xdg-open, open or the shell association). The old version
    dot-sourced the .sln files, which cannot work — a solution file is not PowerShell.
.PARAMETER Path
    Where to search. Defaults to the current directory.
.PARAMETER WhatIf
    Show which solutions would be opened.
.EXAMPLE
    Open-Solutions
#>
function Open-Solutions {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Position = 0)]
        [string] $Path = '.'
    )

    foreach ($solution in Get-Solutions -Path $Path) {
        if ($PSCmdlet.ShouldProcess($solution.FullName, 'Open')) {
            if ($IsWindows) { Start-Process -FilePath $solution.FullName }
            elseif ($IsMacOS) { Start-Process -FilePath 'open' -ArgumentList $solution.FullName }
            else { Start-Process -FilePath 'xdg-open' -ArgumentList $solution.FullName }
        }
    }
}
