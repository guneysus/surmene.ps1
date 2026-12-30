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
