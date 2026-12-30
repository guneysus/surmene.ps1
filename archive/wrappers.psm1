#requires -Version 7.0
<#
    Theme: wrappers and aliases — the shortcut mechanism itself.
    Part of the surmene module; declared in the manifest's NestedModules.
#>


<#
.SYNOPSIS
    (C) Create a wrapper function around an executable, with optional default arguments.
.DESCRIPTION
    Defines a global wrapper function (aliased as xalias) that preserves argument boundaries,
    supports optional stdin forwarding when '-' is present in DefaultArgs, and records
    structured metadata in $Global:Wrappers for inspection or export.
.PARAMETER Name
    The wrapper function's name.
.PARAMETER Path
    The executable path or command name to invoke.
.PARAMETER DefaultArgs
    Default arguments prepended before any arguments passed at call time.
.PARAMETER PassThru
    Returns the metadata hashtable recorded in $Global:Wrappers.
.EXAMPLE
    xalias hugo /usr/local/bin/hugo
.EXAMPLE
    Set-Wrapper ack perl -DefaultArgs @('/usr/bin/ack-single-file', '--ignore-dir=bin')
.EXAMPLE
    Set-Wrapper chrome-auto 'C:\Program Files\Google\Chrome\Application\chrome.exe' '--enable-automation', '--no-first-run'
#>
function Set-Wrapper {
    [CmdletBinding(SupportsShouldProcess)]
    [Alias('xalias')]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Name,

        [Parameter(Mandatory, Position = 1)]
        [ValidateNotNullOrEmpty()]
        [string] $Path,

        [Parameter(Position = 2)]
        [string[]] $DefaultArgs = @(),

        [switch] $PassThru
    )

    $forwardStdin = $DefaultArgs -contains '-'

    # Serialize literals safely so paths/args with spaces, quotes, or '$' survive scriptblock creation.
    $serializeLiteral = {
        param([string] $Value)
        "'" + ($Value -replace "'", "''") + "'"
    }

    $pathLiteral = & $serializeLiteral $Path
    $defaultArgsLiteral = if ($DefaultArgs.Count -gt 0) {
        '@(' + (($DefaultArgs | ForEach-Object { & $serializeLiteral $_ }) -join ', ') + ')'
    }
    else {
        '@()'
    }

    # Build a real scriptblock instead of string-interpolating @args/$args so splatting works.
    $bodyLines = [System.Collections.Generic.List[string]]::new()
    $bodyLines.Add('param([Parameter(ValueFromRemainingArguments)] [object[]] $RemainingArgs)')
    $bodyLines.Add("`$target = $pathLiteral")
    $bodyLines.Add("`$prefixArgs = $defaultArgsLiteral")
    $bodyLines.Add('if ($null -eq $RemainingArgs) { $RemainingArgs = @() }')
    $bodyLines.Add('$allArgs = @($prefixArgs) + @($RemainingArgs)')

    if ($forwardStdin) {
        $bodyLines.Add('$input | & $target @allArgs')
    }
    else {
        $bodyLines.Add('& $target @allArgs')
    }

    $bodyLines.Add('$global:LASTEXITCODE = $LASTEXITCODE')

    $functionBody = $bodyLines -join [Environment]::NewLine
    $scriptBlock = [scriptblock]::Create($functionBody)

    $metadata = [ordered]@{
        Name         = $Name
        Path         = $Path
        DefaultArgs  = @($DefaultArgs)
        ForwardStdin = [bool] $forwardStdin
        Body         = $functionBody
    }

    if ($PSCmdlet.ShouldProcess("function:global:$Name", "Create wrapper for '$Path'")) {
        if ($null -eq $Global:Wrappers) {
            $Global:Wrappers = @{}
        }
        elseif ($Global:Wrappers -isnot [System.Collections.IDictionary]) {
            Write-Warning '$Global:Wrappers is not a dictionary; replacing it with a hashtable.'
            $Global:Wrappers = @{}
        }

        $Global:Wrappers[$Name] = $metadata
        Set-Item -Path "function:global:$Name" -Value $scriptBlock -Force
        Write-Verbose "Wrapper '$Name' -> $Path (ForwardStdin=$forwardStdin)"

        if ($PassThru) {
            return [pscustomobject] $metadata
        }
    }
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
