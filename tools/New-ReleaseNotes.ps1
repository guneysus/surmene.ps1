#Requires -Version 7.0
<#
.SYNOPSIS
    Generate the release notes under docs/releases/.

.DESCRIPTION
    One page per release. A published version's page is built from that version's own package on the
    feed, not from the working tree: surmene/ no longer contains the module 0.0.4 shipped, so the
    repository cannot answer for it. The commands, their aliases and their help therefore come out of
    the package, and how each command moved is a diff against the version before it.

    The prose is not written here. Each release's lead line, Also and Notes are read from CHANGELOG.md,
    so the page and the changelog cannot disagree, and a reason an author recorded is used rather than
    one this script invents.

    next.md is the exception: the next release has no number and no package, so that page is read from
    the working tree and diffed against the newest release, with its reasons from the changelog's
    Unreleased section.

.PARAMETER Target
    Released, Next, or All (the default).

.PARAMETER Check
    Report what would change and exit non-zero, without writing anything. For CI.

.EXAMPLE
    ./tools/New-ReleaseNotes.ps1 -Target Next
    Regenerate just the unreleased page from the working tree.

.EXAMPLE
    ./tools/New-ReleaseNotes.ps1 -Check
    Fail if any page on disk differs from what would be generated.
#>
[CmdletBinding()]
param(
    [ValidateSet('All', 'Released', 'Next')]
    [string] $Target = 'All',

    [string] $Feed = 'guneysu',
    [string] $PackageId = 'surmene',
    [string] $RepoRoot = (Split-Path -Parent $PSScriptRoot),
    [string] $CacheDir,
    [switch] $Check
)

$ErrorActionPreference = 'Stop'

$moduleDir     = Join-Path $RepoRoot 'src'
$outDir        = Join-Path $RepoRoot 'docs/releases'
$changelogPath = Join-Path $RepoRoot 'CHANGELOG.md'
if (-not $CacheDir) { $CacheDir = Join-Path ([IO.Path]::GetTempPath()) 'surmene-release-notes' }

$Emoji = @{ added = '✨'; updated = '🔄'; renamed = '🔁'; unchanged = '➖'; removed = '❌' }

# Where commands removed by a release collect when the group they left no longer exists - the case
# when the previous release grouped by files and this one groups by theme.
$RemovedGroup = '(removed)'

# The 0.0.x line predates the theme layout, so its pages group by the file the old module kept each
# command in. Both the order and the labels are editorial and frozen: those releases are superseded and
# their packages will not change again.
$LegacyOrder = @(
    'surmene.psm1', 'prompts.psm1', 'other/auto-complete.psm1', 'other/auto-env.psm1',
    'other/auto-pip-env.psm1', 'other/dev.psm1', 'other/dotnet.psm1', 'other/git.psm1',
    'other/others.psm1', 'other/parsers.psm1'
)
$LegacyLabel = @{
    'surmene.psm1'             = 'root module'
    'prompts.psm1'             = 'prompt styles'
    'other/auto-complete.psm1' = 'command and alias discovery'
    'other/auto-env.psm1'      = 'automatic .env loading'
    'other/auto-pip-env.psm1'  = 'pip and virtualenv helpers'
    'other/dev.psm1'           = 'solution and project helpers'
    'other/dotnet.psm1'        = '.NET and EF Core'
    'other/git.psm1'           = 'Git'
    'other/others.psm1'        = 'miscellaneous'
    'other/parsers.psm1'       = 'parsing helpers'
}

function Get-CommentBlockAbove {
    param([string[]] $Lines, [int] $LineNumber)   # 1-based line of the `function` keyword
    $i = $LineNumber - 2
    while ($i -ge 0 -and $Lines[$i].Trim() -eq '') { $i-- }
    if ($i -lt 0) { return '' }
    if ($Lines[$i].Trim().EndsWith('#>')) {
        $j = $i
        while ($j -ge 0 -and $Lines[$j] -notmatch '<#') { $j-- }
        return ($Lines[$j..$i] -join "`n")
    }
    if ($Lines[$i].Trim().StartsWith('#')) {
        $j = $i
        while ($j - 1 -ge 0 -and $Lines[$j - 1].Trim().StartsWith('#')) { $j-- }
        return ($Lines[$j..$i] -join "`n")
    }
    return ''
}

function Get-Synopsis {
    param([string] $Block)
    if (-not $Block) { return '' }
    $m = [regex]::Match($Block, '\.SYNOPSIS:?\s*(?<b>[\s\S]*?)(?=\r?\n\s*\.\w|\r?\n\s*#>|$)')
    if (-not $m.Success) { return '' }
    foreach ($line in ($m.Groups['b'].Value -split "\r?\n")) {
        $c = $line.Trim().TrimStart('#').Trim()
        if ($c) { return $c }
    }
    return ''
}

function Get-CommandSortKey {
    <#
        Sort by the noun, so commands sharing one sit together: Get-Foo and Set-Foo are neighbours
        rather than a page apart. PowerShell names are Verb-Noun, so the noun is what follows the
        first hyphen; a bare alias like `gs` has no verb and sorts on its whole name.
    #>
    param([string] $Name)
    $i = $Name.IndexOf('-')
    if ($i -ge 0 -and $i -lt ($Name.Length - 1)) { $Name.Substring($i + 1).ToLowerInvariant() }
    else { $Name.ToLowerInvariant() }
}

function Get-ChangeClass {
    # added first, then removed, then everything carried over - the order the pages read in
    param([string] $Kind)
    switch ($Kind) { 'added' { 0 } 'removed' { 1 } default { 2 } }
}

function Sort-CommandRows {
    <#
        Order rows: added, then removed, then kept; within a class by the noun, so commands sharing one
        sit together.

        Ordinal, and compared part by part rather than as one joined string. Culture-aware comparison
        ignores punctuation, so a key like "2|..|.." collated the four dot aliases backwards and then
        tie-broke unpredictably - and because it is culture-aware, the generated pages would not even
        be identical on a machine set to another locale. Sorting the parts explicitly removes both.
    #>
    param([object[]] $Rows)
    $list = [System.Collections.Generic.List[object]]::new()
    $list.AddRange(@($Rows))
    $comparison = [System.Comparison[object]] {
        param($x, $y)
        $byClass = (Get-ChangeClass $x.Kind) - (Get-ChangeClass $y.Kind)
        if ($byClass -ne 0) { return $byClass }
        $byNoun = [string]::Compare((Get-CommandSortKey $x.Name), (Get-CommandSortKey $y.Name),
                                    [System.StringComparison]::OrdinalIgnoreCase)
        if ($byNoun -ne 0) { return $byNoun }
        [string]::Compare($x.Name, $y.Name, [System.StringComparison]::OrdinalIgnoreCase)
    }
    $list.Sort($comparison)
    return $list.ToArray()
}

function Get-ReleaseSurface {
    <#
        Read one tree of .psm1 files — a package, or the working module — and describe what it defines.
        The PowerShell AST is authoritative for what functions exist, because it sees every declaration
        form; the comment block immediately above a function is authoritative for its help, because that
        is where this module has always put it.
    #>
    param([string] $Root, [string] $Version)

    $manifestVersion = $null; $exported = @(); $manifestAliases = @(); $nested = @()
    $psd1 = Get-ChildItem -Path $Root -Filter 'surmene.psd1' -File -Recurse | Select-Object -First 1
    if ($psd1) {
        try {
            $d = Import-PowerShellDataFile -Path $psd1.FullName
            $manifestVersion = $d.ModuleVersion
            $exported        = @($d.FunctionsToExport)
            $manifestAliases = @($d.AliasesToExport)
            $nested          = @($d.NestedModules)
        } catch {
            $manifestVersion = "unreadable: $($_.Exception.Message)"
        }
    }

    $files = @(); $functions = @()
    foreach ($file in (Get-ChildItem -Path $Root -Include *.ps1, *.psm1 -File -Recurse | Sort-Object FullName)) {
        $rel   = $file.FullName.Substring($Root.TrimEnd('/', '\').Length).TrimStart('/', '\').Replace('\', '/')
        $raw   = Get-Content -Raw -LiteralPath $file.FullName
        $lines = $raw -split "\r?\n"
        $errs  = $null
        $ast   = [System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$null, [ref]$errs)

        $defs = @($ast.FindAll({ $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true))
        $files += [pscustomobject]@{
            Path      = $rel
            Functions = @($defs | ForEach-Object { $_.Name })
            ParseErrors = @($errs).Count
        }

        # aliases declared at file scope, in either parameter order or positionally
        $aliasMap = @{}
        foreach ($cmd in $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.CommandAst] }, $true)) {
            $n = $cmd.GetCommandName()
            if ($n -notin @('Set-Alias', 'New-Alias')) { continue }
            $els = @($cmd.CommandElements | Select-Object -Skip 1)
            $nm = $null; $vl = $null; $pos = @()
            for ($k = 0; $k -lt $els.Count; $k++) {
                $e = $els[$k]
                if ($e -is [System.Management.Automation.Language.CommandParameterAst]) {
                    $val = if ($k + 1 -lt $els.Count) { $els[$k + 1] } else { $null }
                    if ($e.ParameterName -in @('Name', 'n')) { $nm = $val }
                    elseif ($e.ParameterName -in @('Value', 'v')) { $vl = $val }
                } elseif ($e -is [System.Management.Automation.Language.StringConstantExpressionAst]) { $pos += $e.Value }
            }
            if (-not ($nm -and $vl) -and $pos.Count -ge 2) { $nm = $pos[0]; $vl = $pos[1] }
            if ($nm -and $vl) { $aliasMap[[string]$nm.Value] = [string]$vl.Value }
        }

        foreach ($f in $defs) {
            $own = @()
            if ($f.Body.ParamBlock) {
                foreach ($a in $f.Body.ParamBlock.Attributes) {
                    if ($a.TypeName.Name -eq 'Alias') {
                        foreach ($p in $a.PositionalArguments) {
                            if ($p -is [System.Management.Automation.Language.StringConstantExpressionAst]) { $own += $p.Value }
                        }
                    }
                }
            }
            $own += @($aliasMap.GetEnumerator() | Where-Object { $_.Value -eq $f.Name } | ForEach-Object { $_.Key })

            # hash the AST extent. Brace-accurate: a scan to the next `function` line shifts its boundary
            # whenever a function is inserted after this one, and reports untouched code as changed.
            $norm = ($f.Extent.Text -replace '\s+', ' ').Trim()
            $sha  = [System.Security.Cryptography.SHA256]::HashData([System.Text.Encoding]::UTF8.GetBytes($norm))

            $functions += [pscustomobject]@{
                Name     = $f.Name
                File     = $rel
                Line     = $f.Extent.StartLineNumber
                Lines    = ($f.Extent.Text -split "\r?\n").Count
                Hash     = ([System.BitConverter]::ToString($sha) -replace '-', '').ToLower().Substring(0, 12)
                Synopsis = (Get-Synopsis -Block (Get-CommentBlockAbove -Lines $lines -LineNumber $f.Extent.StartLineNumber))
                Aliases  = @($own | Sort-Object -Unique)
            }
        }
    }

    # An explicit manifest list is the surface, not merely a claim about it: a function the tree defines
    # but the manifest does not export is a private helper, not a command. This matters for the working
    # tree, which carries all of src/Private/ beside the exports — without it, a next.md built from the
    # working tree counts the helpers as part of the module. A legacy manifest that exported '*' has no
    # list, and there the surface really is whatever its files defined, which is what its page says.
    $explicit   = @($exported | Where-Object { $_ -and $_ -ne '*' })
    $surfaceFns = if ($explicit.Count) { @($functions | Where-Object { $_.Name -in $explicit }) } else { $functions }

    [pscustomobject]@{
        Version   = $Version
        Manifest  = $manifestVersion
        Exported  = $exported
        Aliases   = $manifestAliases
        Nested    = $nested
        Files     = $files
        Functions = $surfaceFns
    }
}

function Get-FeedIndex {
    param([string] $Feed, [string] $PackageId)
    $uri = "https://www.myget.org/F/$Feed/api/v2/FindPackagesById()?id='$PackageId'"
    $xml = [xml](Invoke-WebRequest -Uri $uri).Content
    # Read the elements by name through a namespace manager. PowerShell's XML adapter is not
    # reliable here: for one element [string] yields the text and InnerText yields nothing, and
    # for the next it is the other way round.
    $nsm = [System.Xml.XmlNamespaceManager]::new($xml.NameTable)
    $nsm.AddNamespace('d', 'http://schemas.microsoft.com/ado/2007/08/dataservices')
    $nsm.AddNamespace('m', 'http://schemas.microsoft.com/ado/2007/08/dataservices/metadata')
    $out = @()
    foreach ($props in $xml.SelectNodes('//m:properties', $nsm)) {
        $published = $props.SelectSingleNode('d:Published', $nsm).InnerText
        if ($published -match '^\d{4}-\d{2}-\d{2}') { $published = $Matches[0] }
        $out += [pscustomobject]@{
            Version   = $props.SelectSingleNode('d:Version', $nsm).InnerText
            Published = $published
        }
    }
    $out | Sort-Object { [version]$_.Version }
}

function Get-ExpandedRelease {
    param([string] $Feed, [string] $PackageId, [string] $Version, [string] $CacheDir)
    $dir = Join-Path $CacheDir "x/$Version"
    if (Test-Path (Join-Path $dir '.complete')) { return $dir }
    $null = New-Item -ItemType Directory -Force -Path $dir
    $nupkg = Join-Path $CacheDir "$PackageId.$Version.nupkg"
    Invoke-WebRequest -Uri "https://www.myget.org/F/$Feed/api/v2/package/$PackageId/$Version" -OutFile $nupkg
    Expand-Archive -Path $nupkg -DestinationPath $dir -Force
    Set-Content -Path (Join-Path $dir '.complete') -Value '' -NoNewline
    return $dir
}

function Get-ChangelogIndex {
    <#
        Split CHANGELOG.md into its release sections. Each yields the lead line, the change rows, and the
        Also and Notes paragraphs, which are what the pages quote back rather than paraphrasing.
    #>
    param([string] $Path)
    $text = Get-Content -Raw -LiteralPath $Path
    $sections = @{}
    $parts = [regex]::Split($text, '(?m)^## ')
    foreach ($part in $parts[1..($parts.Count - 1)]) {
        $lines = $part -split "\r?\n"
        $heading = $lines[0].Trim()
        $body = $lines[1..($lines.Count - 1)]

        $key = if ($heading -match '^([0-9]+\.[0-9]+\.[0-9]+)') { $Matches[1] } else { $heading }
        $lead = ($body | Where-Object { $_.Trim() -and -not $_.StartsWith('|') } | Select-Object -First 1)
        $rows = @()
        foreach ($l in $body) {
            $m = [regex]::Match($l, '^\|\s*([A-Za-z]+)\s*\|\s*([^|]+?)\s*\|\s*(.*?)\s*\|$')
            if ($m.Success -and $m.Groups[1].Value -ne 'Change' -and $m.Groups[2].Value.Trim() -ne 'Function') {
                $rows += [pscustomobject]@{
                    Change   = $m.Groups[1].Value
                    Function = $m.Groups[2].Value.Trim()
                    Note     = $m.Groups[3].Value.Trim()
                }
            }
        }
        $also  = ($body | Where-Object { $_ -match '^\*\*Also\*\*' }) -join ' '
        $notes = ($body | Where-Object { $_ -match '^\*\*Notes\*\*' }) -join ' '
        $sections[$key] = [pscustomobject]@{
            Heading = $heading; Date = if ($heading -match '—\s*(\d{4}-\d{2}-\d{2})') { $Matches[1] } else { $null }
            Lead = $lead; Rows = $rows; Also = $also; Notes = $notes
        }
    }
    return $sections
}

function Get-ThemeMap {
    <#
        Theme display names, matched position by position between the manifest's NestedModules (the
        module's own declaration, in order) and the headings of the command index. No table here to fall
        out of date: both sides are read.
    #>
    param([string] $RepoRoot, [string[]] $Nested)
    $map = [ordered]@{}   # insertion order is the manifest's, which is the page's group order
    $index = Join-Path $RepoRoot 'docs/COMMANDS.md'
    if (-not (Test-Path $index)) { return $map }
    $themes = @((Select-String -Path $index -Pattern '^## ').Line | ForEach-Object { $_ -replace '^## ', '' })
    $i = 0
    foreach ($n in $Nested) {
        if ($n -eq 'surmene.psm1') { continue }
        $base = [IO.Path]::GetFileNameWithoutExtension($n)
        if ($i -lt $themes.Count) { $map[$base] = $themes[$i] } else { $map[$base] = $base }
        $i++
    }
    return $map
}

function Compare-Surface {
    <#
        How each command in `New` moved relative to `Old`.

        Where a release has a changelog section, that table decides: it is the curated, reviewed statement of what
        happened to each command, and it says nothing about most of them because nothing happened. Taking the raw
        text diff instead would mark a whole release as "updated" when it was rewritten onto a new layout with the
        behaviour intact - which is exactly what 0.2.0 was. The diff is still computed, and any command whose source
        differs without a changelog row is returned as drift, so a change nobody wrote down is visible on the page
        rather than hidden by the curated record.

        For the 0.0.x line there is no changelog, so the diff is all there is.
    #>
    param($Old, $New, $Changelog, [switch] $Legacy)
    $oldHash = @{}; foreach ($f in $Old.Functions) { $oldHash[$f.Name] = $f.Hash }
    $oldCount = @{}; $newCount = @{}
    foreach ($f in $Old.Functions) { $oldCount[$f.Name] = 1 + [int]$oldCount[$f.Name] }
    foreach ($f in $New.Functions) { $newCount[$f.Name] = 1 + [int]$newCount[$f.Name] }

    $reason = @{}
    if ($Changelog) {
        foreach ($r in $Changelog.Rows) {
            $names = [regex]::Matches($r.Function, '`([^`]+)`') | ForEach-Object { $_.Groups[1].Value }
            switch ($r.Change) {
                'Updated' { foreach ($n in $names) { $reason[$n] = @{ Kind = 'updated'; Note = $r.Note } } }
                'Renamed' { foreach ($n in $names) { $reason[$n] = @{ Kind = 'renamed'; Note = $r.Note } } }
                'Added'   { foreach ($n in $names) { $reason[$n] = @{ Kind = 'added';   Note = $r.Note } } }
                'Removed' {
                    foreach ($n in $names) {
                        if ($oldHash.ContainsKey($n)) { $reason[$n] = @{ Kind = 'removed'; Note = $r.Note } }
                    }
                }
            }
        }
    }
    $curated = [bool]($Changelog -and $Changelog.Rows.Count)

    $status = [ordered]@{}
    $drift = @()
    foreach ($f in $New.Functions) {
        $n = $f.Name
        $kind = $null; $note = ''
        if (-not $oldHash.ContainsKey($n)) {
            $kind = 'added'
            if ($reason.ContainsKey($n) -and $reason[$n].Kind -eq 'added') { $note = $reason[$n].Note }
        } elseif ($curated) {
            if ($reason.ContainsKey($n) -and $reason[$n].Kind -eq 'renamed') { $kind = 'renamed'; $note = $reason[$n].Note }
            elseif ($reason.ContainsKey($n) -and $reason[$n].Kind -eq 'updated') { $kind = 'updated'; $note = $reason[$n].Note }
            else {
                $kind = 'unchanged'
                if ($oldHash[$n] -ne $f.Hash) { $drift += $n }
            }
        } elseif ($oldHash[$n] -ne $f.Hash) {
            $kind = 'updated'
            # the 0.0.x line published no changelog, so for those releases the note says what the
            # page can support rather than implying a reason exists somewhere
            $note = if ($Legacy) { 'Body changed; the 0.0.x line published no changelog, so the reason is not on record.' }
                    else { 'Changed in this release.' }
        } else {
            $kind = 'unchanged'
        }
        $status[$n] = @{ Kind = $kind; Note = $note }
    }
    foreach ($r in $Changelog.Rows) {
        if ($r.Change -ne 'Removed') { continue }
        foreach ($n in ([regex]::Matches($r.Function, '`([^`]+)`') | ForEach-Object { $_.Groups[1].Value })) {
            if ($oldHash.ContainsKey($n) -and -not $status.Contains($n)) {
                $status[$n] = @{ Kind = 'removed'; Note = $r.Note }
            }
        }
    }
    [pscustomobject]@{ Status = $status; OldCount = $oldCount; NewCount = $newCount; Drift = @($drift) }
}

function Format-FileDeltas {
    param([string] $OldRoot, [string] $NewRoot)
    $tree = {
        param($Root)
        $out = @{}
        foreach ($f in Get-ChildItem -Path $Root -Include *.ps1, *.psm1 -File -Recurse) {
            $rel = $f.FullName.Substring($Root.TrimEnd('/', '\').Length).TrimStart('/', '\').Replace('\', '/')
            $out[$rel] = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
        }
        return $out
    }
    $a = & $tree $OldRoot
    $b = & $tree $NewRoot
    [pscustomobject]@{
        Added   = @($b.Keys | Where-Object { -not $a.ContainsKey($_) } | Sort-Object)
        Removed = @($a.Keys | Where-Object { -not $b.ContainsKey($_) } | Sort-Object)
        Changed = @($a.Keys | Where-Object { $b.ContainsKey($_) -and $a[$_] -ne $b[$_] } | Sort-Object)
    }
}

function New-ReleasePage {
    param($Surface, $Previous, $PreviousRoot, $Root, $Published, $Changelog, $IsLatest, $ThemeMap)

    $v       = $Surface.Version
    $legacy  = $v -like '0.0.*'
    $fns     = @($Surface.Functions)
    $cmp     = if ($Previous) { Compare-Surface -Old $Previous -New $Surface -Changelog $Changelog -Legacy:$legacy }
               else { [pscustomobject]@{ Status = [ordered]@{} } }
    $status  = $cmp.Status
    $rows    = [System.Collections.Generic.List[object]]::new()

    # One row per command to show. The release's own commands first; then whatever it removed,
    # taken from the previous release, because a dropped command is not in this surface at all.
    $fns | ForEach-Object {
        [pscustomobject]@{
            Name     = $_.Name
            Aliases  = @($_.Aliases)
            Synopsis = $_.Synopsis
            Group    = if ($legacy) { $_.File } else { [IO.Path]::GetFileNameWithoutExtension($_.File) }
            Kind     = $status[$_.Name].Kind
        }
    } | ForEach-Object { $rows.Add($_) }
    $ownGroups = [ordered]@{}
    foreach ($r in $rows) { if (-not $ownGroups.Contains($r.Group)) { $ownGroups[$r.Group] = 0 }; $ownGroups[$r.Group]++ }

    if ($Previous) {
        foreach ($n in ($status.Keys | Where-Object { $status[$_].Kind -eq 'removed' })) {
            $pf = $Previous.Functions | Where-Object { $_.Name -eq $n } | Select-Object -First 1
            if (-not $pf) { continue }
            # Attribute it to the group it left, when this release still has that group. A released
            # page's own grouping is the module's; where the previous layout was a different one
            # entirely - 0.2.0 against the 0.0.x line - they collect under one heading instead of
            # dragging four dead file names onto a page about themes.
            $g = if ($legacy) { $pf.File } else { [IO.Path]::GetFileNameWithoutExtension($pf.File) }
            if (-not $ownGroups.Contains($g)) { $g = $RemovedGroup }
            $rows.Add([pscustomobject]@{
                Name = $pf.Name; Aliases = @($pf.Aliases); Synopsis = $pf.Synopsis; Group = $g; Kind = 'removed'
            })
        }
    }

    $groups = [ordered]@{}
    foreach ($r in $rows) { if (-not $groups.Contains($r.Group)) { $groups[$r.Group] = @() }; $groups[$r.Group] += $r }
    $order = if ($legacy) {
        @($LegacyOrder | Where-Object { $ownGroups.Contains($_) }) +
        @($ownGroups.Keys | Where-Object { $_ -notin $LegacyOrder })
    } else {
        # the manifest's theme order, not the order the files happened to be read in
        @($ThemeMap.Keys | Where-Object { $ownGroups.Contains($_) }) +
        @($ownGroups.Keys | Where-Object { -not $ThemeMap.Contains($_) })
    }
    $order = @($order | Where-Object { $groups.Contains($_) }) +
             @($groups.Keys | Where-Object { $_ -notin $order })

    $ndef = $fns.Count
    $nuniq = @($fns | Select-Object -ExpandProperty Name -Unique).Count
    $nali = @($fns | ForEach-Object { $_.Aliases } | Select-Object -Unique).Count
    $nplaceholder = @($fns | Where-Object { $_.Synopsis -in @('Short description', 'Long description') }).Count

    $L = [System.Collections.Generic.List[string]]::new()
    $L.Add("# surmene $v"); $L.Add('')
    $state = if ($IsLatest) { 'the latest release' } elseif ($v -eq '0.0.1') { 'the first published package' } else { 'superseded' }
    $L.Add("Released **$Published** · $state · [package on MyGet](https://www.myget.org/feed/guneysu/package/nuget/surmene/$v)")
    $L.Add('')

    if ($v -eq '0.0.1') {
        $L.Add("An empty package. The manifest is the ``New-ModuleManifest`` template — ``Copyright = '(TODO)'``, " +
               "``ReleaseNotes = 'TODO'``, and a GUID of its own — and ``surmene.psm1`` is **0 bytes**, so this " +
               "release publishes a name and nothing else. The first commands appear in 0.0.2.")
        $L.Add(''); $L.Add('**No commands.** 1 file, 0 bytes of module code.')
        $L.Add(''); $L.Add('## What changed in 0.0.1'); $L.Add('')
        $L.Add('Nothing — this release has no commands. [0.0.2](v0.0.2.md) adds the first 36.')
        $L.Add('')
        return ($L -join "`n")
    }

    $L.Add("**$nuniq commands** across $($groups.Count) group$(if ($groups.Count -ne 1) { 's' })" +
           $(if ($nali) { ", with $nali aliases" }) +
           $(if ($legacy) { ". The manifest exported ``*``, so the published surface is whatever its files defined." } else { '.' }))
    $L.Add('')

    # what the release's own contents reveal, stated before the tables
    $notes = @()
    $dups = @($fns | Group-Object Name | Where-Object Count -gt 1)
    if ($dups) {
        $bits = foreach ($d in $dups) {
            "``$($d.Name)`` is defined in " + (@($d.Group | ForEach-Object { "``$($_.File)``" } | Sort-Object) -join ' and ')
        }
        $notes += "**$($ndef - $nuniq) definitions are duplicates.** " + ($bits -join '; ') +
                  ". Whichever file loaded last won, silently."
    }
    $aliasOwners = @{}
    foreach ($f in $fns) { foreach ($a in $f.Aliases) { if (-not $aliasOwners.ContainsKey($a)) { $aliasOwners[$a] = @() }; $aliasOwners[$a] += $f.Name } }
    foreach ($a in ($aliasOwners.Keys | Sort-Object)) {
        $owners = @($aliasOwners[$a] | Select-Object -Unique)
        if ($owners.Count -gt 1) {
            $notes += "**``$a`` is claimed by more than one command** — " +
                      (@($owners | Sort-Object | ForEach-Object { "``$_``" }) -join ' and ') + ". Only one of them answers to it."
        }
    }
    if ($legacy -and $nplaceholder) {
        $notes += "**$nplaceholder of the $ndef function definitions shipped the manifest's template help** — a " +
                  "``.SYNOPSIS`` of ``Short description``, which documents nothing. The description column " +
                  "reproduces what the package actually published, placeholder and all."
    }
    if ($legacy) {
        $empty = @($Surface.Files | Where-Object { $_.Functions.Count -eq 0 } | ForEach-Object { $_.Path })
        if ($empty) {
            $notes += "**" + ((@($empty | ForEach-Object { "``$_``" })) -join ', ') +
                      $(if ($empty.Count -eq 1) { ' holds' } else { ' hold' }) + " no command at all** — the file ships in the package and defines nothing."
        }
    }
    foreach ($n in $notes) { $L.Add("> $n"); $L.Add('') }

    if ($legacy -and $Previous) {
        $L.Add("Changes below are **derived by diffing the published packages**, because the 0.0.x line shipped no " +
               "changelog: an update's note says what changed in the package, not what the author was thinking.")
        $L.Add('')
        $fd = Format-FileDeltas -OldRoot $PreviousRoot -NewRoot $Root
        if ($fd.Added -or $fd.Changed) {
            $bits = @()
            if ($fd.Added)   { $bits += "added "   + ((@($fd.Added   | ForEach-Object { "``$_``" })) -join ', ') }
            if ($fd.Changed) { $bits += "changed " + ((@($fd.Changed | ForEach-Object { "``$_``" })) -join ', ') }
            $L.Add("**Files in this release** — " + ($bits -join '; ') + ". A file can change while no command's " +
                   "marker does: where a name is defined twice, the marker follows the copy that survived, so an " +
                   "edit to the shadowed one is invisible above.")
            $L.Add('')
        }
    }

    $L.Add('How each command moved in this release:'); $L.Add('')
    $L.Add('| | Meaning |'); $L.Add('| :-- | :-- |')
    $L.Add('| ✨ | added in this release |')
    $L.Add('| 🔄 | updated in this release |')
    $L.Add('| 🔁 | renamed in this release |')
    $L.Add('| ❌ | removed in this release — it is no longer in the surface, so it is listed with the reason in the change table |')
    $L.Add('')

    $L.Add('## Commands, by group'); $L.Add('')
    $L.Add('Only what this release touched: what it added, then what it removed. A command it carried over unchanged ' +
           'is not listed — the page is a release note, not an inventory. Sorted by the noun, so commands sharing ' +
           'one sit together — `Get-Foo` beside `Set-Foo`.')
    $L.Add('')
    foreach ($g in $order) {
        # Only the commands this release touched. A command it carried over unchanged is not listed: a release page
        # is a release note, and what a version holds without changing is in the module and in docs/COMMANDS.md.
        $grows = @(Sort-CommandRows -Rows $groups[$g] | Where-Object { $_.Kind -ne 'unchanged' })
        if (-not $grows) { continue }
        if ($g -eq $RemovedGroup) {
            $L.Add('### Removed in this release'); $L.Add('')
            $L.Add('No longer in the surface, so they are grouped here rather than under a theme; the reason each was ' +
                   'left behind is in the change table below.')
            $L.Add('')
        } else {
            $label = if ($legacy) { $LegacyLabel[$g] } else { $ThemeMap[$g] }
            if (-not $label) { $label = $g }
            $L.Add("### $label — ``$g``"); $L.Add('')
        }
        $L.Add('| | Command | Alias | What it does |'); $L.Add('| :-- | :-- | :-- | :-- |')
        foreach ($r in $grows) {
            $al = if ($r.Aliases.Count) { (@($r.Aliases | ForEach-Object { "``$_``" })) -join ', ' } else { '' }
            $syn = if ($r.Synopsis) { $r.Synopsis.Replace('|', '\|') } else { '_(no help published)_' }
            $L.Add("| $($Emoji[$r.Kind]) | ``$($r.Name)`` | $al | $syn |")
        }
        $L.Add('')
    }

    $L.Add("## What changed in $v"); $L.Add('')
    $changeRows = @($status.Keys |
        Where-Object { $status[$_].Kind -in @('added', 'updated', 'renamed', 'removed') } |
        ForEach-Object { [pscustomobject]@{ Name = $_; Kind = $status[$_].Kind } })
    $changed = @(Sort-CommandRows -Rows $changeRows | ForEach-Object { $_.Name })
    if (-not $changed) {
        $L.Add('No command was added, removed, updated or renamed in this release.'); $L.Add('')
    } else {
        $L.Add('| Change | Command | Why |'); $L.Add('| :-- | :-- | :-- |')
        foreach ($n in $changed) {
            $k = $status[$n].Kind
            $note = if ($status[$n].Note) { $status[$n].Note.Replace('|', '\|') } else { '—' }
            $L.Add("| $($Emoji[$k]) $((Get-Culture).TextInfo.ToTitleCase($k)) | ``$n`` | $note |")
        }
        $L.Add('')
    }

    if (-not $legacy -and $cmp.Drift.Count) {
        $L.Add("> **$($cmp.Drift.Count) commands differ in source from the previous release without a changelog row.** " +
               "The markers above follow the changelog, which is this release's curated record of what happened to " +
               "each command; this line is the raw text diff behind it. A change nobody wrote down stays visible " +
               "here rather than being hidden by the record. For 0.2.0 the number is most of the module, because " +
               "the port rewrote every function onto the theme layout with the behaviour intact.")
        $L.Add('')
    }

    # what the release did that is not a command: the duplicate definitions it retired
    if ($legacy -and $Previous) {
        $dropped = @($cmp.OldCount.Keys | Where-Object { $cmp.OldCount[$_] -gt 1 -and $cmp.OldCount[$_] -gt [int]$cmp.NewCount[$_] } | Sort-Object)
        $prevFiles = @{}; foreach ($f in $Previous.Files) { $prevFiles[$f.Path] = @($f.Functions) }
        $nowFiles = @($Surface.Files | ForEach-Object { $_.Path })
        $gone = @($prevFiles.Keys | Where-Object { $_ -notin $nowFiles })
        $withfns = @($gone | Where-Object { $prevFiles[$_].Count })
        $empty = @($gone | Where-Object { -not $prevFiles[$_].Count })
        if ($withfns -or $dropped -or $empty) {
            $parts = @()
            if ($withfns) {
                $parts += "the package drops " + ((@($withfns | ForEach-Object { "``$_``" })) -join ', ') +
                          $(if ($dropped) { ", which carried a second copy of " + ((@($dropped | ForEach-Object { "``$_``" })) -join ', ') })
            }
            if ($empty) { $parts += ((@($empty | ForEach-Object { "``$_``" })) -join ', ') + " goes too, and defined nothing" }
            $L.Add("**Also** — " + ($parts -join '; ') + ". The surviving copies are byte-identical to the ones " +
                   "they shadowed, so no behaviour changed: duplicate definitions are gone, not code.")
            $L.Add('')
        }
    } elseif ($Changelog -and $Changelog.Also) {
        $L.Add($Changelog.Also); $L.Add('')
    }
    if ($Changelog -and $Changelog.Notes) { $L.Add($Changelog.Notes); $L.Add('') }

    return ($L -join "`n")
}

function New-NextPage {
    param($Surface, $Latest, $Unreleased, $ThemeMap)

    $fns  = @($Surface.Functions)
    $cmp  = Compare-Surface -Old $Latest -New $Surface -Changelog $Unreleased
    $status = $cmp.Status
    # the same row shape a released page uses: added, then removed, then kept, by noun within each
    $rows = @($fns | ForEach-Object {
        [pscustomobject]@{
            Name     = $_.Name
            Aliases  = @($_.Aliases)
            Synopsis = $_.Synopsis
            Group    = [IO.Path]::GetFileNameWithoutExtension($_.File)
            Kind     = $status[$_.Name].Kind
        }
    })
    $groups = [ordered]@{}
    foreach ($r in $rows) { if (-not $groups.Contains($r.Group)) { $groups[$r.Group] = @() }; $groups[$r.Group] += $r }
    $nuniq = @($fns | Select-Object -ExpandProperty Name -Unique).Count
    $nali  = @($fns | ForEach-Object { $_.Aliases } | Select-Object -Unique).Count
    $nadded = @($status.Keys | Where-Object { $status[$_].Kind -eq 'added' }).Count
    $nupd   = @($status.Keys | Where-Object { $status[$_].Kind -eq 'updated' }).Count
    $nren   = @($status.Keys | Where-Object { $status[$_].Kind -eq 'renamed' }).Count
    $nrem   = @($status.Keys | Where-Object { $status[$_].Kind -eq 'removed' }).Count
    $last = $Latest.Version

    $L = [System.Collections.Generic.List[string]]::new()
    $L.Add('# surmene next'); $L.Add('')
    $L.Add("**Unreleased** · tracks the integration branch · the manifest still reports ``$($Surface.Manifest)`` · " +
           "[changes since v$last](https://github.com/guneysus/surmene.ps1/compare/v$last...main) · [from v$last](v$last.md)")
    $L.Add('')
    $L.Add("This page is **the next release, before it has a number**. It is generated from the working tree rather " +
           "than a published package — the one page here that is — and diffed against v$last, so it answers what is " +
           "in the module now that is not in the newest release. When a version is cut, the rows move out of " +
           "``## Unreleased`` in ``CHANGELOG.md`` into a dated heading, ``vX.Y.Z.md`` replaces this page, and this " +
           "one returns to empty.")
    $L.Add('')
    $changes = @()
    if ($nadded) { $changes += "$nadded added" }
    if ($nupd)   { $changes += "$nupd updated" }
    if ($nren)   { $changes += "$nren renamed" }
    if ($nrem)   { $changes += "$nrem removed" }
    $since = if ($changes) { ($changes -join ', ') + " since v$last" } else { "nothing changed since v$last" }
    $L.Add("**$nuniq commands** across $($groups.Count) groups, with $nali aliases — $since.")
    $L.Add('')
    $L.Add("Change markers below are **relative to v$last**:"); $L.Add('')
    $L.Add('| | Meaning |'); $L.Add('| :-- | :-- |')
    $L.Add("| ✨ | new since v$last, not in any release yet |")
    $L.Add("| 🔄 | changed since v$last |")
    $L.Add('')

    $order = @($ThemeMap.Keys | Where-Object { $groups.Contains($_) }) +
             @($groups.Keys | Where-Object { -not $ThemeMap.Contains($_) })
    $L.Add('## Commands, by group'); $L.Add('')
    $L.Add('Only what is new since the last release: what it added, then what it removed. What v' + $last +
           ' already had and this keeps unchanged is not listed — the page is a release note, not an inventory. ' +
           'Sorted by the noun, so commands sharing one sit together — `Get-Foo` beside `Set-Foo`.')
    $L.Add('')
    foreach ($g in $order) {
        $grows = @(Sort-CommandRows -Rows $groups[$g] | Where-Object { $_.Kind -ne 'unchanged' })
        if (-not $grows) { continue }
        $label = if ($ThemeMap[$g]) { $ThemeMap[$g] } else { $g }
        $L.Add("### $label — ``$g``"); $L.Add('')
        $L.Add('| | Command | Alias | What it does |'); $L.Add('| :-- | :-- | :-- | :-- |')
        foreach ($r in $grows) {
            $al = if ($r.Aliases.Count) { (@($r.Aliases | ForEach-Object { "``$_``" })) -join ', ' } else { '' }
            $syn = if ($r.Synopsis) { $r.Synopsis.Replace('|', '\|') } else { '_(no help published)_' }
            $L.Add("| $($Emoji[$r.Kind]) | ``$($r.Name)`` | $al | $syn |")
        }
        $L.Add('')
    }

    $L.Add("## What has changed since v$last"); $L.Add('')
    if ($Unreleased -and $Unreleased.Rows.Count) {
        $L.Add('| Change | Command | Why |'); $L.Add('| :-- | :-- | :-- |')
        $urows = Sort-CommandRows -Rows @($Unreleased.Rows | ForEach-Object {
            [pscustomobject]@{ Name = $_.Function.Trim('`'); Kind = $_.Change.ToLower(); Row = $_ }
        })
        foreach ($r in $urows) {
            $k = $r.Kind
            $L.Add("| $($Emoji[$k]) $($r.Row.Change) | ``$($r.Name)`` | $($r.Row.Note) |")
        }
        $L.Add('')
    } else {
        $L.Add('_Empty — nothing is in flight. Every command below is already in a release._'); $L.Add('')
    }
    if ($Unreleased -and $Unreleased.Also)  { $L.Add($Unreleased.Also); $L.Add('') }
    if ($Unreleased -and $Unreleased.Notes) { $L.Add($Unreleased.Notes); $L.Add('') }

    return ($L -join "`n")
}

function New-IndexPage {
    param($Surfaces, $Published, $LatestVersion, $IndexCount)
    $L = [System.Collections.Generic.List[string]]::new()
    $L.Add('# Release notes'); $L.Add('')
    $L.Add("One page per release of the ``surmene`` module, newest first. Each page is generated — every one from " +
           "that release's own package on the [MyGet feed](https://www.myget.org/F/guneysu), except " +
           "[``next.md``](next.md), which is read from the working tree because it has not been published — and lists " +
           "the commands that release touched, grouped the way the module grouped them, with the alias of each and " +
           "a marker for how it moved. A command the release carried over unchanged is not listed: an inventory is " +
           "``docs/COMMANDS.md``, and a release's own package is its surface.")
    $L.Add('')
    $L.Add('| | Meaning |'); $L.Add('| :-- | :-- |')
    $L.Add('| ✨ | added in this release |')
    $L.Add('| 🔄 | updated in this release |')
    $L.Add('| 🔁 | renamed in this release |')
    $L.Add('| ❌ | removed in this release — listed in the change table, since it is gone from the surface |')
    $L.Add('')
    $L.Add('| Release | Date | Commands | Grouping |'); $L.Add('| :-- | :-- | ---: | :-- |')
    $L.Add("| [next](next.md) — unreleased | — | $IndexCount | theme |")
    foreach ($v in ($Surfaces.Keys | Sort-Object { [version]$_ } -Descending)) {
        $s = $Surfaces[$v]
        $n = @($s.Functions | Select-Object -ExpandProperty Name -Unique).Count
        $g = if ($v -like '0.0.*') { "the module's own files" } else { 'theme' }
        $label = "[v$v](v$v.md)"
        if ($v -eq $LatestVersion) { $label += ' **(latest release)**' }
        $L.Add("| $label | $($Published[$v]) | $n | $g |")
    }
    $L.Add('')
    $L.Add("``0.0.1`` through ``0.0.6`` are the earlier, prompt-focused module, published from a private GitLab " +
           "repository. It had no tests and no CI, and ``0.2.0`` is its successor rather than a continuation of its " +
           "layout. ``0.0.1`` is an empty package: the manifest and a zero-byte module.")
    $L.Add('')
    return ($L -join "`n")
}

# ---------------------------------------------------------------------------------------------
# main
# ---------------------------------------------------------------------------------------------

$themeMap = Get-ThemeMap -RepoRoot $RepoRoot -Nested @(
    (Get-ChildItem -Path (Join-Path $moduleDir 'Public') -Filter '*.ps1' -File | Sort-Object Name | ForEach-Object BaseName)
)
$changelog = Get-ChangelogIndex -Path $changelogPath
# Note the name: PowerShell variable names are case-insensitive, so a local called $feed is the
# SAME variable as the $Feed parameter. Passing that parameter in and assigning the result back to
# it clobbers the argument, which is why this is $feedIndex and not $feed.
$feedIndex = Get-FeedIndex -Feed $Feed -PackageId $PackageId
$versions  = @($feedIndex | ForEach-Object { $_.Version })
$published = @{}; foreach ($e in $feedIndex) { $published[$e.Version] = $e.Published }
$latest = $versions[-1]

$pages = [ordered]@{}

if ($Target -in @('All', 'Released')) {
    $surfaces = @{}
    $roots = @{}
    foreach ($v in $versions) {
        $roots[$v] = Get-ExpandedRelease -Feed $Feed -PackageId $PackageId -Version $v -CacheDir $CacheDir
        $surfaces[$v] = Get-ReleaseSurface -Root $roots[$v] -Version $v
    }
    for ($i = 0; $i -lt $versions.Count; $i++) {
        $v = $versions[$i]
        $prev = if ($i -gt 0) { $surfaces[$versions[$i - 1]] } else { $null }
        $prevRoot = if ($i -gt 0) { $roots[$versions[$i - 1]] } else { $null }
        $cl = if ($changelog.ContainsKey($v)) { $changelog[$v] } else { $null }
        $pages["v$v.md"] = New-ReleasePage -Surface $surfaces[$v] -Previous $prev -PreviousRoot $prevRoot `
            -Root $roots[$v] -Published $published[$v] -Changelog $cl -IsLatest:($v -eq $latest) -ThemeMap $themeMap
    }
}

if ($Target -in @('All', 'Next')) {
    $work = Get-ReleaseSurface -Root $moduleDir -Version 'next'
    if (-not $pages.Contains('v0.0.1.md')) {
        # Next on its own still needs the newest release's surface to diff against
        $latestRoot = Get-ExpandedRelease -Feed $Feed -PackageId $PackageId -Version $latest -CacheDir $CacheDir
        $latestSurface = Get-ReleaseSurface -Root $latestRoot -Version $latest
    } else {
        $latestSurface = Get-ReleaseSurface -Root $roots[$latest] -Version $latest
    }
    $unreleased = if ($changelog.ContainsKey('Unreleased')) { $changelog['Unreleased'] } else { $null }
    $pages['next.md'] = New-NextPage -Surface $work -Latest $latestSurface -Unreleased $unreleased -ThemeMap $themeMap
}

if ($Target -eq 'All') {
    # The index lists next.md too, so it needs the working tree's command count.
    $surfacesAll = @{}
    foreach ($v in $versions) { $surfacesAll[$v] = Get-ReleaseSurface -Root $roots[$v] -Version $v }
    $workCount = @((Get-ReleaseSurface -Root $moduleDir -Version 'next').Functions |
                   Select-Object -ExpandProperty Name -Unique).Count
    $pages['README.md'] = New-IndexPage -Surfaces $surfacesAll -Published $published -LatestVersion $latest -IndexCount $workCount
}

$drift = @()
foreach ($name in $pages.Keys) {
    $path = Join-Path $outDir $name
    $new = $pages[$name]
    $old = if (Test-Path $path) { (Get-Content -Raw -LiteralPath $path) } else { $null }
    if ($null -eq $old -or $old.TrimEnd("`n") -ne $new.TrimEnd("`n")) {
        $drift += $name
        if ($Check) {
            Write-Host "would change: docs/releases/$name"
        } else {
            $null = New-Item -ItemType Directory -Force -Path (Split-Path -Parent $path)
            Set-Content -LiteralPath $path -Value $new -NoNewline -Encoding utf8
            Write-Host "wrote: docs/releases/$name"
        }
    }
}

if ($Check) {
    if ($drift.Count) {
        Write-Error "$($drift.Count) page(s) are out of date: $($drift -join ', '). Run tools/New-ReleaseNotes.ps1."
    } else {
        Write-Host 'release notes are up to date'
    }
}
