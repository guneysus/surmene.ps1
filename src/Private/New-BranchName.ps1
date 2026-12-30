<#
.SYNOPSIS
    Slugify free text into a git branch name, with an issue key or a type prefix at the front.
.DESCRIPTION
    If the text starts with an issue key such as PICR-390, that becomes the first segment and the rest is slugified
    after a slash. Otherwise the prefix is used, which defaults to feature/.

    A type switch — Bug, Hotfix, Chore, Docs, Refactor or Test — replaces the prefix with that type's own, and when
    the text carries an issue key as well the key is kept as a segment after it. Pass at most one.
.PARAMETER Text
    The description to slugify. A leading issue key such as PICR-390 is recognised and kept.
.PARAMETER Prefix
    The first segment when the text carries no issue key of its own. Defaults to feature/, and accepts the trailing
    slash or not. Pass an empty string for a bare slug with no prefix at all.
.PARAMETER Bug
    Use bugfix/, overriding the prefix.
.PARAMETER Hotfix
    Use hotfix/, overriding the prefix.
.PARAMETER Chore
    Use chore/, overriding the prefix.
.PARAMETER Docs
    Use docs/, overriding the prefix.
.PARAMETER Refactor
    Use refactor/, overriding the prefix.
.PARAMETER Test
    Use test/, overriding the prefix.
.EXAMPLE
    branch-name 'Add retry to the client'
    # -> feature/add-retry-to-the-client
.EXAMPLE
    branch-name 'PICR-390 Image Recognition Backend API Connection'
    # -> PICR-390/image-recognition-backend-api-connection
.EXAMPLE
    branch-name 'PICR-390 fix the flaky test' -Bug
    # -> bugfix/PICR-390-fix-the-flaky-test
.EXAMPLE
    branch-name 'Drop the old client' -Prefix ''
    # -> drop-the-old-client
.OUTPUTS
    System.String
#>
function New-BranchName {
    [CmdletBinding()]
    [Alias('branch-name')]
    [OutputType([string])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Text,

        [Parameter(Position = 1)]
        [string] $Prefix = 'feature/',

        [switch] $Bug,
        [switch] $Hotfix,
        [switch] $Chore,
        [switch] $Docs,
        [switch] $Refactor,
        [switch] $Test
    )

    # The type switches, the prefix each one sets, and whether it was passed. Reading the switches here as
    # variables is also what satisfies the analyzer's unused-parameter rule, which does not follow a lookup
    # through $PSBoundParameters.
    $types = [ordered]@{
        Bug      = @{ Prefix = 'bugfix/';   Given = [bool]$Bug }
        Hotfix   = @{ Prefix = 'hotfix/';   Given = [bool]$Hotfix }
        Chore    = @{ Prefix = 'chore/';    Given = [bool]$Chore }
        Docs     = @{ Prefix = 'docs/';     Given = [bool]$Docs }
        Refactor = @{ Prefix = 'refactor/'; Given = [bool]$Refactor }
        Test     = @{ Prefix = 'test/';     Given = [bool]$Test }
    }

    # Passing two is refused rather than silently taking the first: the mistake would not surface until the
    # branch had been pushed.
    $passed = @($types.Keys | Where-Object { $types[$_].Given })
    if ($passed.Count -gt 1) {
        throw "Pass at most one type switch; got $($passed -join ', ')."
    }

    $type = $Prefix
    if ($passed.Count -eq 1) { $type = $types[$passed[0]].Prefix }
    # The trailing slash is this function's to add, so `feature` and `feature/` mean the same thing.
    $type = $type -replace '/+$', ''
    if ($type) { $type = "$type/" }

    $key = $null
    if ($Text -match '^\s*([A-Za-z]{2,10}-\d+)\b') {
        $key = $Matches[1].ToUpperInvariant()
        $Text = $Text -replace '^\s*[A-Za-z]{2,10}-\d+\b', ''
    }

    $text = $Text.ToLowerInvariant()
    foreach ($pair in @{
            'ç' = 'c'; 'ğ' = 'g'; 'ı' = 'i'; 'ö' = 'o'; 'ş' = 's'; 'ü' = 'u'
            'â' = 'a'; 'î' = 'i'; 'û' = 'u'; 'é' = 'e'; 'è' = 'e'; 'ñ' = 'n'
        }.GetEnumerator()) {
        $text = $text.Replace($pair.Key, $pair.Value)
    }

    $slug = $text -replace '[^a-z0-9]+', '-'
    $slug = $slug.Trim('-')

    # An issue key with no type switch keeps the shape it has always had. A type switch is an explicit
    # statement of what the branch is, so it leads and the key follows it in the slug.
    if ($key -and $passed.Count -eq 0) { "$key/$slug" }
    elseif ($key) { "$type$key-$slug" }
    else { "$type$slug" }
}
