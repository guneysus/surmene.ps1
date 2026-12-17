#requires -Version 7.0
<#
    Root module — load-time initialisation only.

    Every command lives in a theme submodule (git, fs, linux, env, text, net, dotnet, prompt, crypto, wrappers),
    declared as NestedModules in the manifest. Nested module bodies run before this one, so the calls below may rely
    on them; keep it that way and this file stays a list of side effects you can read in one sitting.

    Deliberately NOT created here:
      `which`  — the shell already defines it, and Get-Command is the PowerShell spelling.
      `apt`    — on this host `apt` is an rpm-ostree shim; a module must not hijack a name the shell owns.
      `e`      — explorer, Windows-only and useless on a Linux workstation.
#>

# --- aliases the module owns -----------------------------------------------------------------------------------

if (Get-Command lazygit -ErrorAction SilentlyContinue) {
    Set-Alias -Name gg -Value lazygit -Scope Global
}

# --- wrappers that should exist in every session ---------------------------------------------------------------
# Created only when the target actually exists, so `wrappers` never lists something that cannot run.

$python = @('python3', 'python') |
    Where-Object { Get-Command $_ -ErrorAction SilentlyContinue } |
    Select-Object -First 1

if ($python) {
    Set-Wrapper -Name 'create-virtual-env' -Path $python -DefaultArgs '-m', 'venv', '.venv'
    Set-Wrapper -Name 'upgrade-pip' -Path $python -DefaultArgs '-m', 'pip', 'install', '--upgrade', 'pip'
}

if (Get-Command dotnet -ErrorAction SilentlyContinue) {
    Set-Wrapper -Name 'dotnet-install-global-tool' -Path 'dotnet' `
        -DefaultArgs 'tool', 'install', '-g', '--source', 'https://api.nuget.org/v3/index.json'
}

if (Get-Command minikube -ErrorAction SilentlyContinue) {
    Set-Wrapper -Name 'kubectl' -Path 'minikube' -DefaultArgs 'kubectl', '--'
}

# --- optional: keep .env in step with the directory you are in --------------------------------------------------
# Off by default; set $env:SURMENE_AUTO_ENV = 'true' to import the applicable .env on every location change. The old
# module hooked this off a ValidateScript attribute on $PWD — reacting to the location-changed event is the supported
# way and costs nothing while the feature is off.

if ($env:SURMENE_AUTO_ENV -eq 'true') {
    $ExecutionContext.SessionState.InvokeCommand.LocationChangedAction = {
        $resolved = Resolve-EnvFilePath
        if ($resolved -and $resolved -ne $global:SurmeneEnvFile) {
            $global:SurmeneEnvFile = $resolved
            Import-Env -Path $resolved
        }
    }
}
