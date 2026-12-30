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
