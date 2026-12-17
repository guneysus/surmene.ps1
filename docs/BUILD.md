# surmene Build & Development

A PowerShell module for Surmene.

## Requirements

- PowerShell 7.0 or higher
- [Pester](https://github.com/pester/Pester) (v5+) for running tests
- [PSScriptAnalyzer](https://github.com/PowerShell/PSScriptAnalyzer) for linting and code quality

## Local Development

Import the module manifest into your current session:

```powershell
Import-Module ./surmene/surmene.psd1 -Force
```

## Static Analysis (Linting)

Run PSScriptAnalyzer across the module:

```powershell
Invoke-ScriptAnalyzer -Path ./surmene -Recurse
```

## Testing

Run tests with Pester:

```powershell
Invoke-Pester -Path ./tests/ -Output Detailed
```

## Manifest Validation

Verify that the module manifest is well-formed:

```powershell
Test-ModuleManifest ./surmene/surmene.psd1
```

## Continuous integration

`.github/workflows/ci.yml` runs the manifest check, PSScriptAnalyzer and the whole Pester suite in one process, on a
push to `main` and on a manual dispatch — and on nothing else, so a pull request spends no CI minutes. It never
publishes.

Run the same checks locally before pushing:

```powershell
Test-ModuleManifest ./surmene/surmene.psd1
Invoke-ScriptAnalyzer -Path ./surmene -Recurse -Settings ./PSScriptAnalyzerSettings.psd1 -EnableExit
$r = Invoke-Pester -Path ./tests -Output Detailed -PassThru; if ($r.FailedCount) { throw "$($r.FailedCount) failed" }
```

Run the suite as a **single** `Invoke-Pester` call like that: a loop that runs one file per process does not exercise
container lifetimes the way CI does.

## Documentation site

GitHub Pages publishes this folder as a site — *Settings → Pages → Deploy from a branch → `main` /docs*. The home page
is the `README.md` in here, served as the index by `jekyll-readme-index`, so there is no separate index to keep in step.

## Publishing

To publish the module to the PowerShell Gallery:

```powershell
Publish-Module -Path ./surmene -NuGetApiKey $ApiKey
```
