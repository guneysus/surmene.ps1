<#
.SYNOPSIS
    Find the commits whose diff contains a pattern, optionally within matching paths.
.DESCRIPTION
    Searches history rather than the working tree, using git's -G: a commit matches when a line added or removed in
    its diff matches the pattern — so the answer is the change, not the file's current content. The pattern is a
    regular expression, because that is what -G takes.

    The default is the current branch; -All widens the search to every ref. Merge commits are not searched, which is
    git's own behaviour for -G. Emits one object per commit, in the order git reports them.
.PARAMETER Pattern
    A regular expression matched against the added and removed lines of each commit's diff.
.PARAMETER Path
    An optional git pathspec limiting the search: '*.cs', a directory, or 'src/*.ps1'. Passed to git unchanged.
.PARAMETER All
    Search all refs instead of only the current branch.
.PARAMETER MaxCount
    Stop after this many matching commits.
.EXAMPLE
    Find-GitHistory 'WebInvoke'
.EXAMPLE
    Find-GitHistory 'HttpClient' -Path '*.cs'
.EXAMPLE
    Find-GitHistory 'TODO' -Path src/ -All -MaxCount 5
.OUTPUTS
    PSCustomObject with Sha, Date, Author and Subject.
#>
function Find-GitHistory {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Pattern,

        [Parameter(Position = 1)]
        [ValidateNotNullOrEmpty()]
        [string] $Path,

        [switch] $All,

        [ValidateRange(1, [int]::MaxValue)]
        [int] $MaxCount
    )

    # An ASCII unit separator, not a tab or a pipe: a commit subject can contain those, and the fields must not blur.
    $gitArgs = @('log', "-G$Pattern", '--date=iso-strict', '--format=%H%x1f%ad%x1f%an%x1f%s')
    if ($All) { $gitArgs += '--all' }
    if ($PSBoundParameters.ContainsKey('MaxCount')) { $gitArgs += @('-n', $MaxCount) }
    if ($PSBoundParameters.ContainsKey('Path')) { $gitArgs += @('--', $Path) }

    $logOutput = & git @gitArgs 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Error ("git log failed with exit code {0}. {1}" -f $LASTEXITCODE, ($logOutput -join ' '))
        return
    }

    foreach ($logLine in $logOutput) {
        if (-not $logLine) { continue }
        $fields = $logLine -split ([char]0x1f)
        if ($fields.Count -lt 4) { continue }   # anything that is not one of our records is not a commit
        [pscustomobject]@{
            Sha     = $fields[0]
            Date    = [datetimeoffset]::Parse($fields[1], [cultureinfo]::InvariantCulture)
            Author  = $fields[2]
            Subject = $fields[3]
        }
    }
}
