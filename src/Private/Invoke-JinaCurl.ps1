<#
.SYNOPSIS
    Fetch a page as clean, readable text through the Jina reader.
.DESCRIPTION
    Sends the URL to r.jina.ai, which returns the article as markdown. When $env:JINA_AI_TOKEN is set the request is
    authenticated, which also unlocks private pages; without it the public reader is still used, so the command
    degrades instead of failing.
.PARAMETER Url
    The page to fetch.
.EXAMPLE
    jcurl https://example.com/article
.OUTPUTS
    System.String
#>
function Invoke-JinaCurl {
    [CmdletBinding()]
    [Alias('jcurl')]
    [OutputType([string])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Url
    )

    $headers = @{}
    if ($env:JINA_AI_TOKEN) { $headers['Authorization'] = "Bearer $($env:JINA_AI_TOKEN)" }
    else { Write-Verbose 'JINA_AI_TOKEN is not set: using the unauthenticated reader.' }

    try {
        Invoke-RestMethod -Uri "https://r.jina.ai/$Url" -Headers $headers -ErrorAction Stop
    }
    catch {
        Write-Error "Jina reader request failed: $($_.Exception.Message)"
    }
}
