#requires -Version 7.0
<#
    Theme: filesystem and navigation.
    Part of the surmene module; declared in the manifest's NestedModules.
#>

<#
.SYNOPSIS
    List directories only.
.EXAMPLE
    lsd
#>
function Invoke-ListDirectoryList {
    [CmdletBinding()]
    [Alias('lsd')]
    param(
        [Parameter(Position = 0)]
        [string] $Path = '.'
    )

    Get-ChildItem -LiteralPath $Path -Directory
}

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

<#
.SYNOPSIS
    Resolve a path and copy the absolute path to the clipboard.
.PARAMETER Path
    The path to resolve. Defaults to the current location.
.EXAMPLE
    cfp ./surmene
.EXAMPLE
    cfp
.OUTPUTS
    None
#>
function Invoke-CopyFullPath {
    [CmdletBinding()]
    [Alias('cfp')]
    param(
        [Parameter(Position = 0, ValueFromPipeline)]
        [string] $Path = '.'
    )

    process {
        $full = (Resolve-Path -LiteralPath $Path).Path
        try {
            Set-Clipboard -Value $full
            Write-Verbose "Copied: $full"
        }
        catch {
            Write-Error "Could not reach the clipboard: $($_.Exception.Message) On Linux this needs xclip/xsel (X11) or wl-clipboard (Wayland)."
        }
    }
}

<#
.SYNOPSIS
    Create a file, or bump its timestamp if it already exists.
.PARAMETER File
    The file to touch.
.EXAMPLE
    touch notes.md
.EXAMPLE
    touch config.yaml
#>
function Invoke-Touch {
    [CmdletBinding()]
    [Alias('touch')]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [ValidateNotNullOrEmpty()]
        [string] $File
    )

    process {
        $fullPath = if ([IO.Path]::IsPathRooted($File)) { $File } else { Join-Path -Path (Get-Location) -ChildPath $File }
        $fileInfo = [IO.FileInfo]::new($fullPath)

        if ($fileInfo.Exists) {
            $fileInfo.LastWriteTime = Get-Date
            Write-Verbose "Updated timestamp for $($fileInfo.FullName)"
        }
        else {
            try {
                New-Item -Path $fileInfo.FullName -ItemType File -Force | Out-Null
                Write-Verbose "Created $($fileInfo.FullName)"
            }
            catch {
                Write-Error "Could not create '$($fileInfo.FullName)': $($_.Exception.Message)"
            }
        }
    }
}

<#
.SYNOPSIS
    Show the first two bytes of a file — its magic number — as hex.
.PARAMETER File
    The file to sniff.
.EXAMPLE
    magix ./logo.jpg
#>
function Get-MagicBytes {
    [CmdletBinding()]
    [Alias('magix')]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string] $File
    )

    Get-Content -LiteralPath $File -AsByteStream -TotalCount 2 | Format-Hex
}

<#
.SYNOPSIS
    Set the terminal title to the repository or folder name, or to a string you pass.
.DESCRIPTION
    Prefers the console API; when there is no console — a headless or redirected session — it falls back to the ANSI
    OSC sequence, which the terminal on this machine honours.
.PARAMETER Title
    The title to set. Defaults to the git repository name, or the current folder when not inside a repository.
.PARAMETER PassThru
    Also write the chosen title to the pipeline.
.EXAMPLE
    title
.EXAMPLE
    title 'release checks'
.OUTPUTS
    None. System.String when -PassThru is given.
#>
function Set-Title {
    [CmdletBinding()]
    [Alias('title')]
    param(
        [Parameter(Position = 0)]
        [string] $Title,

        [switch] $PassThru
    )

    if (-not $Title) {
        $repo = git rev-parse --show-toplevel 2>$null
        $Title = if ($LASTEXITCODE -eq 0 -and $repo) { Split-Path -Leaf $repo } else { Split-Path -Leaf (Get-Location) }
    }

    try {
        $host.UI.RawUI.WindowTitle = $Title
    }
    catch {
        Write-Host "$([char]27)]0;$Title$([char]7)" -NoNewline
    }

    if ($PassThru) { $Title }
}

<#
.SYNOPSIS
    Pick a directory with fzf and switch to it.
.DESCRIPTION
    Requires fzf. The walker skips .git, node_modules, bin and obj so the picker stays readable in a code tree.
.EXAMPLE
    nav
#>
function Invoke-Nav {
    [CmdletBinding()]
    [Alias('nav')]
    param(
        [string] $Root = '.'
    )

    if (-not (Get-Command fzf -ErrorAction SilentlyContinue)) {
        Write-Error 'nav needs fzf on the PATH.'
        return
    }

    $target = fzf --walker=dir --walker-root=$Root --walker-skip='.git,node_modules,bin,obj'
    if ($target) { Push-Location -LiteralPath $target }
}

<#
.SYNOPSIS
    Interactive fzf picker over the repos root, then switch to the chosen project.
.DESCRIPTION
    The root comes from $env:REPOS, falling back to ~/repos. Requires fzf.
.EXAMPLE
    repos
#>
function Invoke-NavigateProjects {
    [CmdletBinding()]
    [Alias('repos')]
    param()

    if (-not (Get-Command fzf -ErrorAction SilentlyContinue)) {
        Write-Error 'repos needs fzf on the PATH.'
        return
    }

    $reposRoot = if ($env:REPOS) { $env:REPOS } else { Join-Path -Path $HOME -ChildPath 'repos' }
    if (-not (Test-Path -LiteralPath $reposRoot)) {
        Write-Error "Repos root '$reposRoot' does not exist. Set `$env:REPOS or create it."
        return
    }

    $target = fzf --walker=dir --walker-root=$reposRoot --walker-skip='.git,node_modules,bin,obj'
    if ($target) { Push-Location -LiteralPath $target }
}

<#
.SYNOPSIS
    Exit the current session.
#>
function Invoke-Exit {
    [CmdletBinding()]
    [Alias('q')]
    param()

    exit
}

<#
.SYNOPSIS
    Push-Location up one directory.
#>
function .. { Push-Location .. }

<#
.SYNOPSIS
    Push-Location up two directories.
#>
function ... { Push-Location ../.. }

<#
.SYNOPSIS
    Push-Location up three directories.
#>
function .... { Push-Location ../../.. }

<#
.SYNOPSIS
    Push-Location up four directories.
#>
function ..... { Push-Location ../../../.. }
