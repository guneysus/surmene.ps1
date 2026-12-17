#requires -Version 7.0
<#
    Theme: wrappers and aliases — the shortcut mechanism itself.
    Part of the surmene module; declared in the manifest's NestedModules.
#>

<#
.SYNOPSIS
    Create a wrapper function around an executable, with optional default arguments.
.DESCRIPTION
    The wrapper is a global function named after the wrapper, which calls the target and appends whatever you pass. The
    definitions are kept in $Global:Wrappers so Get-Wrappers can list them. If the default arguments contain '-', the
    wrapper also forwards pipeline input.
.PARAMETER Name
    The wrapper's name.
.PARAMETER Path
    The executable to wrap.
.PARAMETER DefaultArgs
    Arguments always passed to it.
.EXAMPLE
    xalias hugo /usr/local/bin/hugo
.EXAMPLE
    Set-Wrapper ack perl -DefaultArgs '/usr/bin/ack-single-file'
#>
function Set-Wrapper {
    [CmdletBinding()]
    [Alias('xalias')]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Name,

        [Parameter(Mandatory, Position = 1)]
        [ValidateNotNullOrEmpty()]
        [string] $Path,

        [Parameter(Position = 2)]
        [string[]] $DefaultArgs
    )

    $stdinRedirect = if ($DefaultArgs -contains '-') { '$input | &' } else { '&' }
    # @args, not $args: splatting an empty array adds nothing, where $args would be passed as an argument
    $functionBody = "$stdinRedirect `"$Path`" $($DefaultArgs -join ' ') @args"

    $Global:Wrappers ??= @{}
    $Global:Wrappers[$Name] = @{ Name = $Name; Path = $Path; Body = $functionBody }

    Set-Item -Path "function:global:$Name" -Value $functionBody -Force
    Write-Verbose "Wrapper '$Name' -> $Path"
}

<#
.SYNOPSIS
    List every wrapper currently defined.
.EXAMPLE
    wrappers
.OUTPUTS
    PSCustomObject
#>
function Get-Wrappers {
    [CmdletBinding()]
    [Alias('wrappers')]
    [OutputType([pscustomobject])]
    param()

    if (-not $Global:Wrappers -or $Global:Wrappers.Count -eq 0) {
        Write-Warning 'No wrappers defined. Create one with Set-Wrapper (alias: xalias).'
        return
    }

    $Global:Wrappers.Values | ForEach-Object {
        [pscustomobject]@{ Name = $_.Name; Path = $_.Path; Body = $_.Body }
    } | Sort-Object Name
}
