<#
.SYNOPSIS
    List the directories that hold nothing.
.DESCRIPTION
    Emits the empty directories under -Path as DirectoryInfo objects, so the result can be piped, filtered or
    sorted. An entry counts as content even when it is hidden: a directory holding only a .gitignore is NOT
    empty here, because Get-ChildItem omits hidden items and would call that directory empty, which is the
    answer that puts a directory on a delete list. The emptiness test reads the DirectoryInfo the listing
    already produced (GetFiles/GetDirectories), so it is one enumeration rather than one listing per
    directory.
.PARAMETER Path
    The directory to search. Defaults to the current location.
.PARAMETER Recurse
    Look inside subdirectories as well, not only at the immediate children.
.PARAMETER EmptyOfFiles
    Match a directory whose entire tree holds no files, only subdirectories - a tree that can be removed whole.
    The default test matches the narrower thing: a directory with no entries at all. This mode is the slower
    one, because it walks each candidate's subtree.
.EXAMPLE
    led
    The empty directories in the current location.
.EXAMPLE
    led -Recurse
    Every empty directory below the current location.
.EXAMPLE
    led -Recurse | Where-Object { $_.FullName -notmatch '\.git' }
    Skip the ones inside a repository's object store: a leaf-name test would not, because the empty
    directories in there are below .git, not named it.
.EXAMPLE
    led -Recurse -EmptyOfFiles | Sort-Object { $_.FullName.Length } -Descending
    Trees with no files anywhere inside them, deepest first - the order Remove-Item needs.
.OUTPUTS
    System.IO.DirectoryInfo
#>
function Get-EmptyDirectory {
    [CmdletBinding()]
    [Alias('led')]
    param(
        [Parameter(Position = 0, ValueFromPipeline)]
        [string] $Path = '.',

        [switch] $Recurse,

        [switch] $EmptyOfFiles
    )

    process {
        if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
            Write-Error "Not a directory: $Path" -Category InvalidArgument
            return
        }

        # -Force, or a hidden directory is never enumerated to be tested at all.
        $candidates = Get-ChildItem -LiteralPath $Path -Directory -Recurse:$Recurse -Force

        foreach ($directory in $candidates) {
            $isEmpty = if ($EmptyOfFiles) {
                -not (Get-ChildItem -LiteralPath $directory.FullName -Recurse -File -Force)
            }
            else {
                $directory.GetFiles().Count -eq 0 -and $directory.GetDirectories().Count -eq 0
            }

            if ($isEmpty) { $directory }
        }
    }
}
