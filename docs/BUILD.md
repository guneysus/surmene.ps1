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

## Publishing

To publish the module to the PowerShell Gallery:

```powershell
Publish-Module -Path ./surmene -NuGetApiKey $ApiKey
```
