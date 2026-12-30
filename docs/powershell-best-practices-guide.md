# Best Practices for Organizing and Packaging Many Small PowerShell Functions

When a collection of scripts grows into dozens or hundreds of tiny PowerShell functions, the main risks are **command-name pollution**, **slow import times**, and **unclear boundaries** between public commands and internal helpers. The standard solution is to organize your code as a **script module** with strict visibility and a build step.

---

## 1. Decide Which Tiny Functions Should Actually Exist

Before structuring folders, prune unnecessary surface area:

* **Promote vs. inline:** If a helper is only called once or wraps a simple 2-line pipeline, inline it. Keep tiny functions only when they represent a clear domain concept, are reused in multiple places, or isolate risky side effects.
* **Use Approved Verbs & Noun Prefixes:** Follow `Verb-Noun` naming conventions and prefix nouns with a module or domain tag (e.g., `Get-AcmeInvoice`, `Convert-AcmeToken`) to prevent collisions across modules.
* **Return objects, not formatted text:** Keep functions composable for the pipeline. Avoid `Write-Host` inside reusable functions; prefer `Write-Verbose`, `Write-Output`, or structured `[pscustomobject]` results.
* **Avoid aliases in code:** Always use full cmdlet and parameter names inside functions and modules so behavior never depends on a user's personal profile.

---

## 2. Organize Source Code with Public / Private Boundaries

In source control, separate exported commands from internal helpers:

```text
Acme.Tools/
├── src/
│   ├── Public/          # Exported commands (1 function per .ps1 file)
│   ├── Private/         # Internal helpers (not exported to callers)
│   ├── Classes/         # Optional PowerShell classes / enums
│   ├── Formats/         # Optional *.Format.ps1xml
│   ├── Acme.Tools.psd1  # Module manifest
│   └── Acme.Tools.psm1  # Loader (for dev) or entry point
├── tests/               # Pester unit/integration tests
├── build/               # Build/publish scripts (e.g., ModuleBuilder / psake / Invoke-Build)
└── docs/                # Markdown / PlatyPS help
```

* **One function per file:** Improves discoverability, keeps navigation instant, and minimizes Git merge conflicts.
* **Group by capability only when needed:** Once a folder passes roughly 50–100 files, subfolders like `Public/Users/` or `Private/Auth/` help keep things readable—just ensure your loader or build script recurses intentionally.
* **Hide micro-helpers in `Private/`:** Users should not see dozens of internal parsing or validation functions when running `Get-Command -Module Acme.Tools`.

---

## 3. Package with a Manifest (`.psd1`) and Explicit Exports

* **Generate a manifest** using `New-ModuleManifest` and keep `FunctionsToExport` **explicit** rather than using `*` in production releases so accidental functions are not exposed.
* **Declare dependencies & compatibility** in the manifest (`PowerShellVersion`, `RequiredModules`, `FormatsToProcess`).
* **Align `RootModule`** with your module folder and file name so auto-loading works cleanly from `$env:PSModulePath`.

---

## 4. Don't Ship Hundreds of Dot-Sourced Files

Dot-sourcing dozens or hundreds of individual `.ps1` files at import time adds filesystem overhead (especially on Windows or network shares) and complicates code signing and packaging.

* **Develop modularly:** Keep one function per file in `src/` alongside Pester tests in `tests/`.
* **Build/compile for release:** During CI, bundle your public and private functions into a single output `.psm1` (or clean release folder), automatically update `FunctionsToExport` in the manifest, and publish the built artifact to the PowerShell Gallery or an internal NuGet/PSRepository feed.

---

## 5. Split Unrelated Utilities into Focused Modules

If your functions span unrelated domains (for example, Active Directory, Kubernetes, billing, and CSV math), avoid packing them into a single monolithic utility module:

* Create cohesive modules (e.g., `Acme.Identity`, `Acme.Billing`, `Acme.Core`) that share naming and style conventions.
* Version and release each module independently so a small change in one domain doesn't force upgrades elsewhere.

---

## 6. Guardrails That Scale with Function Count

* **PSScriptAnalyzer in CI:** Automatically catch unapproved verbs, aliases, missing `[CmdletBinding()]`, and potential security issues before merge.
* **Pester tests:** Test public commands against their expected contracts, and use module-scoped testing (`InModuleScope`) only when you need to directly verify complex private helpers.
* **Comment-based help & examples:** Document every public function so `Get-Help` remains genuinely useful as your command catalog grows.