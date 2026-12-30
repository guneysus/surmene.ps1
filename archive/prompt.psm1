#requires -Version 7.0
<#
    Theme: prompt, shell and appearance.
    Part of the surmene module; declared in the manifest's NestedModules.
#>

<#
    The prompt styles Switch-Prompt can install.
#>
enum PromptType {
    Default
    Minimal
    Basic
    TimeBased
    Fancy
    Advance
    Custom
    MinimalCustom
    MinimalCustomAlt
}

<#
.SYNOPSIS
    Swap the prompt to one of the predefined styles.
.DESCRIPTION
    Replaces the prompt function for the session. Every style is a script block that writes the prompt and returns a
    string, and the path handling is done with PowerShell's own path helpers, so the same style works on Linux and
    Windows.
.PARAMETER PromptName
    Which style to install.
.EXAMPLE
    Switch-Prompt Basic
.EXAMPLE
    Switch-Prompt -PromptName TimeBased
#>
function Switch-Prompt {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [PromptType] $PromptName
    )

    $prompts = @{
        Default = {
            "PS $($executionContext.SessionState.Path.CurrentLocation)> "
        }
        Minimal = { '> ' }

        Basic = {
            $path = $executionContext.SessionState.Path.CurrentLocation.Path.Replace($HOME, '~')
            $branch = git rev-parse --abbrev-ref HEAD 2>$null
            if ($LASTEXITCODE -eq 0 -and $branch) {
                Write-Host "$path [$branch] " -NoNewline -ForegroundColor Cyan
            }
            else {
                Write-Host "$path " -NoNewline
            }
            '> '
        }

        TimeBased = {
            "[$(Get-Date -Format 'HH:mm:ss')] $($executionContext.SessionState.Path.CurrentLocation)> "
        }

        Fancy = {
            "❯ $($executionContext.SessionState.Path.CurrentLocation)> "
        }

        Advance = {
            Write-CurrentDir
            '❯ '
        }

        Custom = {
            Write-Host ''
            $path = (Get-Location).Path.Replace($HOME, '~')
            if (Test-Path variable:\PromptEnvironment) { Write-Host " $PromptEnvironment" -NoNewline }
            Write-Host "$path ❯ " -NoNewline -ForegroundColor Magenta
            ' '
        }

        MinimalCustom = { Write-CurrentDir; '❯ ' }

        MinimalCustomAlt = { Write-CurrentDir; '$ ' }
    }

    Set-Content -Path Function:global:prompt -Value $prompts[$PromptName.ToString()]
    Write-Verbose "Prompt set to $PromptName."
}

<#
.SYNOPSIS
    Reset the prompt to an empty one.
.EXAMPLE
    minimal-prompt
#>
function Set-MinimalPrompt {
    [CmdletBinding()]
    [Alias('minimal-prompt')]
    param()

    Set-Content -Path Function:global:prompt -Value { }
}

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

<#
.SYNOPSIS
    Print the current date and time as a greeting.
.EXAMPLE
    Greet
#>
function Show-Greeting {
    [CmdletBinding()]
    [Alias('Greet')]
    param()

    Write-Host (Get-Date -Format 'dddd, MMMM dd, yyyy HH:mm:ss')
}

<#
.SYNOPSIS
    Open your PowerShell profile in $EDITOR.
.DESCRIPTION
    Uses $env:EDITOR when it is set, and falls back to a platform default: notepad on Windows, vi elsewhere. The old
    version hardcoded a Notepad++ path that exists nowhere else.
.PARAMETER ProfilePath
    The file to open. Defaults to $PROFILE.
.EXAMPLE
    edit-profile
#>
function Edit-Profile {
    [CmdletBinding()]
    [Alias('edit-profile')]
    param(
        [string] $ProfilePath = $PROFILE
    )

    $editor = if ($env:EDITOR) { $env:EDITOR } elseif ($IsWindows) { 'notepad' } else { 'vi' }
    if (-not (Get-Command $editor -ErrorAction SilentlyContinue)) {
        Write-Error "Editor '$editor' not found. Set `$env:EDITOR to something that exists."
        return
    }

    & $editor $ProfilePath
}
