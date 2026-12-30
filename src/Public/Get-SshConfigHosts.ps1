<#
.SYNOPSIS
    List the hosts configured in an OpenSSH client config.
.DESCRIPTION
    Parses an OpenSSH client config — by default `~/.ssh/config` — and emits one object per host alias, carrying the
    HostName, User, Port and IdentityFile that apply to it. A `Host *` block is treated the way ssh treats it, as
    defaults for the hosts rather than as a host of its own, and a `Host a b` line yields an object per alias.

    This reads the file it is given; it does not resolve the config the way ssh does. `Include`, `Match` and pattern
    wildcards other than `*` are not expanded, and the first value of a keyword wins, as in ssh.
.PARAMETER ConfigPath
    The config file to read. Defaults to `~/.ssh/config`.
.PARAMETER Connect
    After listing, ask which host to connect to and run `ssh` for it. Needs `ssh` on the path.
.EXAMPLE
    Get-SshConfigHosts
.EXAMPLE
    Get-SshConfigHosts -Connect
.EXAMPLE
    Get-SshConfigHosts | Where-Object Port -ne 22

    The hosts that are not on the default port.
.OUTPUTS
    PSCustomObject with Host, HostName, User, Port and IdentityFile.
#>
function Get-SshConfigHosts {
    # SupportsShouldProcess for -Connect, which runs ssh and is therefore worth a -WhatIf.
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $ConfigPath = (Join-Path $HOME '.ssh/config'),

        [switch] $Connect
    )

    if (-not (Test-Path -LiteralPath $ConfigPath)) {
        Write-Error "No SSH config at '$ConfigPath'."
        return
    }

    # Parse into one block per Host line. Values are hashtables, so the first occurrence of a keyword wins, as in ssh.
    $blocks = [System.Collections.Generic.List[object]]::new()

    foreach ($line in Get-Content -LiteralPath $ConfigPath) {
        $trimmed = $line.Trim()
        if (-not $trimmed -or $trimmed.StartsWith('#')) { continue }

        $parts = $trimmed -split '\s+', 2
        $keyword = $parts[0].ToLowerInvariant()
        $value = if ($parts.Count -gt 1) { $parts[1].Trim() } else { '' }

        if ($keyword -eq 'host') {
            $blocks.Add([pscustomobject]@{
                    Aliases = @($value -split '[\s,]+' | Where-Object { $_ })
                    Values  = @{}
                })
            continue
        }

        if ($blocks.Count -eq 0) { continue }   # a setting before the first Host line applies to nothing
        $values = $blocks[$blocks.Count - 1].Values
        if (-not $values.ContainsKey($keyword)) { $values[$keyword] = $value }
    }

    # A `Host *` block is defaults for every host, wherever it sits in the file.
    $defaults = @{}
    foreach ($block in $blocks) {
        if ($block.Aliases -contains '*') {
            foreach ($key in $block.Values.Keys) {
                if (-not $defaults.ContainsKey($key)) { $defaults[$key] = $block.Values[$key] }
            }
        }
    }

    $hosts = foreach ($block in $blocks) {
        if ($block.Aliases -contains '*') { continue }

        foreach ($key in $defaults.Keys) {
            if (-not $block.Values.ContainsKey($key)) { $block.Values[$key] = $defaults[$key] }
        }

        foreach ($alias in $block.Aliases) {
            [pscustomobject]@{
                Host         = $alias
                HostName     = if ($block.Values.ContainsKey('hostname')) { $block.Values['hostname'] } else { $alias }
                User         = if ($block.Values.ContainsKey('user')) { $block.Values['user'] } else { [Environment]::UserName }
                Port         = if ($block.Values.ContainsKey('port')) { $block.Values['port'] } else { '22' }
                IdentityFile = if ($block.Values.ContainsKey('identityfile')) { $block.Values['identityfile'] } else { '' }
            }
        }
    }

    if (-not $hosts) {
        Write-Verbose "No hosts in $ConfigPath."
        return
    }

    $hosts

    if ($Connect) {
        $names = ($hosts.Host) -join ', '
        $choice = Read-Host "Connect to which host? ($names)"
        $match = $hosts | Where-Object Host -eq $choice | Select-Object -First 1

        if (-not $match) {
            Write-Error "'$choice' is not a host in $ConfigPath."
            return
        }

        if (-not (Get-Command ssh -ErrorAction SilentlyContinue)) {
            Write-Error 'ssh is not on the path.'
            return
        }

        if ($PSCmdlet.ShouldProcess($match.Host, 'ssh')) {
            & ssh $match.Host
        }
    }
}
