# <see: https://gemini.google.com/app/5df590189d27b0e0>


<#
.SYNOPSIS
    Summarize a URL with a local Ollama model.
.DESCRIPTION
    Asks Ollama to distill the given URL into at most ten sentences. The URL is summarized by the model itself, so
    this works with a model that can fetch — pair it with jcurl when you want the page text in front of you instead.
.PARAMETER Url
    The page to summarize.
.PARAMETER Model
    The Ollama model to use. Defaults to llama3.2:1b.
.PARAMETER KeepAlive
    How long the model stays loaded afterwards. Defaults to 0m, so it unloads immediately and frees memory.
.EXAMPLE
    summarize https://example.com/article
.EXAMPLE
    summarize https://example.com/article -Model qwen3:4b
#>
function Invoke-SummarizeWithOllama {
    [CmdletBinding()]
    [Alias('summarize')]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Url,

        [string] $Model = 'llama3.2:1b',

        [string] $KeepAlive = '0m'
    )

    if (-not (Get-Command ollama -ErrorAction SilentlyContinue)) {
        Write-Error 'summarize needs ollama on the PATH.'
        return
    }

    ollama run $Model --keepalive $KeepAlive "summarize this to me in max in 10 sentence: $Url"
}



<#
.SYNOPSIS
    (A) Create a wrapper function around an executable, with optional default arguments.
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
(B) Create wrapper powershell functions or shortuts to your applications optionally with default values.

.DESCRIPTION
Long description

.PARAMETER name
Parameter description

.PARAMETER path
Parameter description

.EXAMPLE
add-wrapper "hugo" "C:\bin\hugo_0.135.0.exe"

.EXAMPLE
add-wrapper "ack" "perl" "$HOME\scoop\apps\ack\current\ack-single-file", "--ignore-dir=bin", "--ignore-dir=obj"

.EXAMPLE

add-wrapper "chrome-personal" "C:\Program Files\Google\Chrome\Application\chrome.exe"

.EXAMPLE
add-wrapper "chrome-automated" "C:\Program Files\Google\Chrome\Application\chrome.exe" "--enable-automation","other","extra", "arguments"

.EXAMPLE
xalias "exec" pwsh -noprofile, -nologo

.NOTES
General notes

STDIN redirection does not work as expected.

So this may not work:

xalias "exec" pwsh "-noprofile", -nologo, -command, -


#>
function Set-Wrapper {
    [Alias("xalias")]
    param (
        [Parameter(Mandatory = $true)][string]$name,
        [Parameter(Mandatory = $true)][string]$path,
        [Parameter(Mandatory = $false)][string[]]$defaultArgs
    )

    # Check if we need to handle stdin
    $stdinRedirect = if ($defaultArgs -contains '-') {
        '$input | &'
    }
    else {
        '&'
    }

    $functionBody = "$stdinRedirect ""$path"" $($defaultArgs) `$args"
    # Store wrapper info in global variable
    if (-not (Test-Path variable:global:Wrappers)) {
        $Global:Wrappers = @{}
    }
    $Global:Wrappers[$name] = @{
        Name = $name
        Body = $functionBody
    }
    # write-host -ForegroundColor Green $functionBody
    new-item -path function:\ -name "global:$name" -value $functionBody -Force | Out-Null

}
function p {
    param([string]$Query = "")
    $RepoRoot = "X:\git" # Change to your projects root

    # Finds directories up to 2 levels deep (or look for .git folders)
    $Target = Get-ChildItem -Path $RepoRoot -Directory -Depth 1 |
    Select-Object -ExpandProperty FullName |
    fzf --query="$Query" --select-1 --exit-0

    if ($Target) { Set-Location $Target }
}




function Edit-SshConfig {
    edit "${HOME}/.ssh/config"
}




function Save-YoutubePlayList {
    <#
    .SYNOPSIS
        Downloads a YouTube playlist as high-quality audio into F:\Music\youtube\<Playlist name>.
    .EXAMPLE
        ytms 'https://www.youtube.com/playlist?list=PLRYQTmlyXISU'
    .EXAMPLE
        ytms 'PLRYQTmlyXISU' -Archive      # skip tracks already downloaded
    #>
    [CmdletBinding()]
    [Alias('ytms')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [string[]]$Url,

        [string]$Root = 'F:\Music\youtube',

        [ValidateSet('m4a', 'opus', 'mp3', 'flac', 'best')]
        [string]$AudioFormat = 'm4a',

        [string]$CookiesFromBrowser = 'firefox',

        [string]$JsRuntime = 'node',

        [switch]$Archive,

        [switch]$Force
    )

    begin {
        if (-not (Get-Command yt-dlp -ErrorAction SilentlyContinue)) {
            throw 'yt-dlp not found on PATH. Install it first: winget install yt-dlp.yt-dlp'
        }
        if (-not (Test-Path -LiteralPath $Root)) {
            New-Item -ItemType Directory -Path $Root -Force | Out-Null
        }
    }

    process {
        foreach ($link in $Url) {

            $ytArgs = @(
                # --- audio extraction / quality ---
                '--extract-audio',
                '--audio-format', $AudioFormat,
                '--audio-quality', '0',              # best (VBR ~245k for AAC)
                '--format', 'bestaudio/best',

                # --- tagging ---
                '--embed-metadata',
                '--embed-thumbnail',
                '--convert-thumbnails', 'jpg',

                # --- file naming ---
                '--windows-filenames',
                '--trim-filenames', '200',

                # --- environment ---
                '--js-runtimes', $JsRuntime,
                '--cookies-from-browser', $CookiesFromBrowser,

                # --- robustness ---
                '--ignore-errors',                   # one dead video != failed playlist
                '--no-mtime',
                '--newline',

                # --- destination: <Root>\<Playlist name>\NN - <Title>.<ext> ---
                '--paths', $Root,
                '--output', '%(playlist_title|Singles)s/%(playlist_index)02d - %(title)s.%(ext)s'
            )

            if ($Archive) {
                $ytArgs += '--download-archive', (Join-Path $Root '.downloaded.txt')
            }
            if (-not $Force) {
                $ytArgs += '--no-overwrites'
            }

            Write-Host "`n>> $link" -ForegroundColor Cyan
            Write-Verbose ('yt-dlp ' + ($ytArgs -join ' '))

            & yt-dlp @ytArgs $link

            if ($LASTEXITCODE -ne 0) {
                Write-Warning "yt-dlp exited with code $LASTEXITCODE for '$link' - some items may have failed."
            }
        }
    }
}

