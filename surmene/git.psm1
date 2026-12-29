#requires -Version 7.0
<#
    Theme: Git — repository helpers and one-keystroke shortcuts.
    Part of the surmene module; declared in the manifest's NestedModules.
#>

<#
.SYNOPSIS
    Path to the current repository's .git directory.
.DESCRIPTION
    Resolves through git itself, so it works from a subdirectory of the repository and honours worktrees.
.EXAMPLE
    Get-GitDirectory
.OUTPUTS
    System.String
#>
function Get-GitDirectory {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    $gitDir = git rev-parse --git-dir 2>$null
    if (-not $gitDir) { return }
    [IO.Path]::GetFullPath((Join-Path -Path (Get-Location) -ChildPath $gitDir))
}

<#
.SYNOPSIS
    Print the repository's local git config.
.EXAMPLE
    git-local-conf
#>
function Get-GitLocalConfig {
    [CmdletBinding()]
    [Alias('git-local-conf')]
    param()

    git config --list --local
}

<#
.SYNOPSIS
    Print the global git config.
.EXAMPLE
    git-global-conf
#>
function Get-GitGlobalConfig {
    [CmdletBinding()]
    [Alias('git-global-conf')]
    param()

    git config --list --global
}

<#
.SYNOPSIS
    Open the local git config in $EDITOR.
#>
function Edit-GitLocalConfig {
    [CmdletBinding()]
    [Alias('git-edit-local-conf')]
    param()

    git config --local --edit
}

<#
.SYNOPSIS
    Open the global git config in $EDITOR.
#>
function Edit-GitGlobalConfig {
    [CmdletBinding()]
    [Alias('git-edit-global-conf')]
    param()

    git config --global --edit
}

<#
.SYNOPSIS
    Set the local repository's user.email to your personal (noreply) address.
.DESCRIPTION
    Useful after a machine migration, when the global identity is a work address and a personal repository needs the
    noreply one instead. Only the local repository is touched.
.PARAMETER Email
    The address to set. Defaults to the GitHub noreply address.
.EXAMPLE
    git-set-personal
.EXAMPLE
    git-set-personal -Email me@example.com
#>
function Set-GitPersonalEmail {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
    [Alias('git-set-personal')]
    param(
        [Parameter(Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Email = '949232+guneysus@users.noreply.github.com'
    )

    if ($PSCmdlet.ShouldProcess('the local repository', "set user.email to $Email")) {
        git config --local user.email $Email
        Write-Verbose "Local user.email set to $Email"
    }
}

<#
.SYNOPSIS
    Rewrite history from the root and re-stamp every commit with the current identity.
.DESCRIPTION
    Rebases the whole history from the root commit and amends every commit with --reset-author, so authorship is
    recomputed from the current user.name and user.email. Destructive: commit hashes change for the entire branch.
    Confirmation is required unless -Force is given, and the rewrite is skipped wholesale when -WhatIf is used.
.PARAMETER Force
    Skip the confirmation prompt.
.EXAMPLE
    git-reset-authors
.EXAMPLE
    git-reset-authors -WhatIf
#>
function Reset-GitAuthors {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    [Alias('git-reset-authors')]
    param(
        [switch] $Force
    )

    if (-not $PSCmdlet.ShouldProcess('the entire branch', 'Rewrite history and reset authorship')) { return }
    if (-not $Force -and -not $PSCmdlet.ShouldContinue('Every commit hash in this branch will change.', 'Rewrite history?')) { return }

    git rebase -r --root --exec 'git commit --amend --no-edit --reset-author'
}

<#
.SYNOPSIS
    Copy a ready-to-run git clone line for the current repository to the clipboard.
.EXAMPLE
    clone-command
#>
function Get-CloneCommand {
    [CmdletBinding()]
    [Alias('clone-command')]
    param()

    $remote = git remote get-url origin 2>$null
    if (-not $remote) { Write-Error 'No origin remote in the current repository.'; return }

    $cloneCommand = "clone $remote"
    $cloneCommand | Set-Clipboard
    Write-Host "'$cloneCommand' copied to clipboard."
}

<#
.SYNOPSIS
    Clone a repository into the repos root and switch to it.
.DESCRIPTION
    Derives a nested destination path from the URL itself — host and owner become directories — under $env:REPOS
    (default ~/repos), so clones from different hosts and organisations stay separated without you naming a path.
.PARAMETER GitUrl
    An SSH (git@host:owner/repo) or HTTP(S) URL.
.PARAMETER Branch
    Clone only this branch.
.EXAMPLE
    clone git@github.com:guneysus/surmene.ps1.git
.EXAMPLE
    clone https://github.com/psf/requests -Branch main
#>
function Invoke-Clone {
    [CmdletBinding()]
    [Alias('clone')]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $GitUrl,

        [Parameter(Position = 1)]
        [string] $Branch
    )

    if ($GitUrl -match '^git@') {
        $urlParts = $GitUrl -replace '^git@', '' -replace ':', '/' -split '/'
    }
    elseif ($GitUrl -match '^https?://') {
        $urlParts = $GitUrl -replace '^https?://(www\.)?', '' -split '/'
    }
    else {
        throw "Unsupported Git URL format: $GitUrl"
    }

    $repoName = [IO.Path]::GetFileNameWithoutExtension($urlParts[-1])
    $urlParts[-1] = "$repoName.git"

    $root = if ($env:REPOS) { $env:REPOS } else { Join-Path -Path $HOME -ChildPath 'repos' }
    $clonePath = $root
    foreach ($part in $urlParts) { $clonePath = Join-Path -Path $clonePath -ChildPath $part }

    if (-not (Test-Path -LiteralPath $clonePath)) {
        New-Item -ItemType Directory -Path $clonePath -Force | Out-Null
    }

    if ($PSBoundParameters.ContainsKey('Branch')) {
        git clone --single-branch --branch $Branch $GitUrl $clonePath
    }
    else {
        git clone $GitUrl $clonePath
    }

    if ($LASTEXITCODE -ne 0) { Write-Error "git clone failed with exit code $LASTEXITCODE."; return }
    Set-Location -LiteralPath $clonePath
}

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

<#
.SYNOPSIS
    git status.
#>
function gs { git status }

<#
.SYNOPSIS
    git add . — stage everything in the current directory.
#>
function gaa { git add . }

<#
.SYNOPSIS
    git diff.
#>
function gd { git diff }

<#
.SYNOPSIS
    git diff --staged.
#>
function gds { git diff --staged }

<#
.SYNOPSIS
    git pull.
#>
function gpull { git pull }

<#
.SYNOPSIS
    git checkout.
#>
function gco { git checkout @args }

<#
.SYNOPSIS
    git fetch --all.
#>
function gf { git fetch --all }
