function Get-MatchingFolders {
    [CmdletBinding()]
    [Alias('gmf', 'glob')]
    param(
        [Parameter(Position = 0)]
        [string]$Pattern = '^\d{2}',

        [Parameter(Position = 1, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [string]$Path = '.'
    )

    process {
        Get-ChildItem -Path $Path -Directory | Where-Object { $_.Name -match $Pattern }
    }
}
