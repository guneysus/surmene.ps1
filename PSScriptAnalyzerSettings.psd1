@{
    # Rules silenced on purpose, each for a reason that belongs to this module rather than to a style preference.
    ExcludeRules = @(
        # The one-keystroke git shorthands (gs, gd, gpull, ...) and the directory jumps (.., ..., ....) are the
        # module's whole point: they are named for the command they run, not for a PowerShell verb.
        'PSUseApprovedVerbs'

        # A prompt/terminal-UI module writes to the host on purpose; Write-Host is the correct call for colour that
        # must not go down the pipeline.
        'PSAvoidUsingWriteHost'

        # Get-Solutions, Get-Wrappers, Get-PredefinedAliases, Get-LoadedAssemblies and friends return collections
        # deliberately — a plural name is the honest name.
        'PSUseSingularNouns'

        # $Global:Wrappers is the documented registry the wrapper mechanism reads back in Get-Wrappers.
        'PSAvoidGlobalVars'

        # A Set-*/New-* verb here is a UI or session convenience, not a state change worth confirming: Set-Title sets
        # the window title, Set-MinimalPrompt swaps the prompt, and New-BranchName and New-Func only emit strings.
        # Where a command genuinely writes something (Set-GitPersonalEmail edits git config, Update-OpenWebUi replaces
        # a container) it implements ShouldProcess itself.
        'PSUseShouldProcessForStateChangingFunctions'
    )
}
