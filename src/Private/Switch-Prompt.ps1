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
