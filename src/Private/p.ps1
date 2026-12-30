function p {
    param([string]$Query = "")
    $RepoRoot = "X:\git" # Change to your projects root

    # Finds directories up to 2 levels deep (or look for .git folders)
    $Target = Get-ChildItem -Path $RepoRoot -Directory -Depth 1 |
    Select-Object -ExpandProperty FullName |
    fzf --query="$Query" --select-1 --exit-0

    if ($Target) { Set-Location $Target }
}
