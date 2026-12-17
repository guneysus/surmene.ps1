<#
.SYNOPSIS
    Parses the OpenSSH config file on Windows and displays configured hosts.
.DESCRIPTION
    Reads the OpenSSH config file (defaulting to $HOME\.ssh\config), parses parameters
    such as HostName, User, Port, and IdentityFile, and outputs structured objects.

    See: <https://gemini.google.com/app/91769337f6c11888>
.PARAMETER ConfigPath
    The path to the SSH config file. Defaults to "$HOME\.ssh\config".
.PARAMETER Connect
    When specified, prompts you to select a host and instantly launches an SSH session.
.EXAMPLE
    Get-SshConfigHosts
.EXAMPLE
    Get-SshConfigHosts -Connect
#>
function Get-SshConfigHosts {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$ConfigPath = "$HOME\.ssh\config",

        [Parameter(Mandatory = $false)]
        [switch]$Connect
    )

    # 1. Check if the config file exists
    if (-not (Test-Path -Path $ConfigPath)) {
        Write-Warning "SSH configuration file not found at: $ConfigPath"
        Write-Host "Creating a sample config file for you..." -ForegroundColor Cyan

        $dir = Split-Path -Parent $ConfigPath
        if (-not (Test-Path -Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }

        @"
# Sample SSH Config
Host myserver
    HostName 192.168.1.50
    User admin
    Port 22
    IdentityFile ~/.ssh/id_rsa
"@ | Out-File -FilePath $ConfigPath -Encoding utf8
    }

    # 2. Parse the SSH Config file
    $hostsList = @()
    $currentHost = $null

    foreach ($line in Get-Content -Path $ConfigPath) {
        $trimmed = $line.Trim()
        if ([string]::IsNullOrWhiteSpace($trimmed) -or $trimmed.StartsWith("#")) {
            continue
        }

        $tokens = $trimmed -split '\s+|,', 2
        $keyword = $tokens[0].ToLower()
        $value = if ($tokens.Count -gt 1) { $tokens[1].Trim() } else { "" }

        if ($keyword -eq "host") {
            if ($currentHost -ne $null) {
                $hostsList += [PSCustomObject]$currentHost
            }
            $currentHost = [ordered]@{
                Host         = $value
                HostName     = ""
                User         = $env:USERNAME
                Port         = "22"
                IdentityFile = ""
            }
        }
        elseif ($currentHost -ne $null) {
            switch ($keyword) {
                "hostname"     { $currentHost.HostName = $value }
                "user"         { $currentHost.User = $value }
                "port"         { $currentHost.Port = $value }
                "identityfile" { $currentHost.IdentityFile = $value }
            }
        }
    }

    if ($currentHost -ne $null) {
        $hostsList += [PSCustomObject]$currentHost
    }

    if ($hostsList.Count -eq 0) {
        Write-Host "No SSH hosts found in $ConfigPath." -ForegroundColor Yellow
        return
    }

    # 3. Output results as formatted table
    Write-Host "`nFound $($hostsList.Count) SSH Host configuration(s):`n" -ForegroundColor Green
    $hostsList | Format-Table -AutoSize Host, HostName, User, Port, IdentityFile

    # 4. Optional interactive connection
    if ($Connect) {
        $targetHost = Read-Host "Enter the exact 'Host' name to connect to"
        $selected = $hostsList | Where-Object { $_.Host -eq $targetHost }

        if ($selected) {
            Write-Host "Launching SSH connection to $($selected.Host)..." -ForegroundColor Cyan
            ssh $selected.Host
        } else {
            Write-Error "Host '$targetHost' not found in the parsed list."
        }
    }
}

