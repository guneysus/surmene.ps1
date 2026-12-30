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
