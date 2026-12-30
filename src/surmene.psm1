#requires -Version 7.0
<#
    Loader for the surmene module.

    Dot-sources the classes, private helpers and public commands in dependency order, then loads any
    *.Format.ps1xml files found in Formats/. The manifest declares the explicit export list.
#>

$script:ModuleRoot = $PSScriptRoot

foreach ($folder in 'Classes', 'Private', 'Public') {
    $path = Join-Path $PSScriptRoot $folder
    if (-not (Test-Path -LiteralPath $path)) { continue }
    foreach ($file in Get-ChildItem -LiteralPath $path -Filter '*.ps1' -File | Sort-Object Name) {
        . $file.FullName
    }
}

$formatsPath = Join-Path $PSScriptRoot 'Formats'
if (Test-Path -LiteralPath $formatsPath) {
    foreach ($file in Get-ChildItem -LiteralPath $formatsPath -Filter '*.Format.ps1xml' -File | Sort-Object Name) {
        Update-FormatData -PrependPath $file.FullName
    }
}
