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
