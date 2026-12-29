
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
