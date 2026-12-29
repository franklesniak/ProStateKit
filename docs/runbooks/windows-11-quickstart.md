<!-- markdownlint-disable MD013 -->
# Windows 11 Quickstart

## Metadata

- **Status:** Draft
- **Owner:** Repository Maintainers
- **Last Updated:** 2026-12-29
- **Scope:** Fresh Windows 11 VM setup for validating the ProStateKit repository and reaching the expected fail-closed DSC preview checkpoint. This runbook does not replace the pinned-runtime review workflow or claim production readiness.
- **Related:** [README](../../README.md), [Demo Runbook](demo-runbook.md), [Runtime Distribution](../runtime-distribution.md), [Packaging](../packaging.md), [Troubleshooting](../troubleshooting.md)

## Goal

This runbook gets a brand new Windows 11 VM from nothing installed to a validated ProStateKit checkout.

The clean-checkout success condition is:

- Repository validation passes.
- The local DSC run fails closed because `runtime/dsc/dsc.exe` and `bundle.manifest.json` are intentionally missing.
- Evidence is written so you can see the failure was expected and controlled.

Do not treat the missing-runtime failure as a broken VM. The repository does not ship a pinned DSC runtime yet.

## Step 1 - Open PowerShell

Open **Windows Terminal** or **PowerShell** as Administrator for tool installation.

Run:

```powershell
$PSVersionTable.PSVersion
winget --version
```

Expected result:

- PowerShell prints a version table.
- `winget` prints a version.

If `winget` is missing, finish Windows Update and update **App Installer** from the Microsoft Store before continuing.

## Step 2 - Install Base Tools

Run these from the Administrator shell:

```powershell
winget install --exact --id Microsoft.PowerShell --source winget --accept-package-agreements --accept-source-agreements
winget install --exact --id Git.Git --source winget --accept-package-agreements --accept-source-agreements
winget install --exact --id OpenJS.NodeJS.LTS --source winget --accept-package-agreements --accept-source-agreements
winget install --exact --id Python.Python.3.14 --source winget --accept-package-agreements --accept-source-agreements
```

Close the shell and open a new **PowerShell 7** window. The title or prompt should say `PowerShell 7`, or `pwsh` should be available.

Run:

```powershell
pwsh --version
git --version
node --version
npm --version
py -3.14 --version
```

Expected result:

- `pwsh` is version 7.4 or later for Pester 6.2.0.
- `node` is version 24 or later for development.
- `git` and `npm` print versions.
- `py -3.14 --version` reports Python 3.14.

## Step 3 - Install Validation Tools

From a non-elevated PowerShell 7.4 or later window, install the validation modules for your account. Confirm the PSGallery source before accepting any installation prompt.

```powershell
Install-Module -Name Pester -RequiredVersion 6.2.0 -Repository PSGallery -Scope CurrentUser
Install-Module -Name PSScriptAnalyzer -Repository PSGallery -Scope CurrentUser
Import-Module -Name Pester -RequiredVersion 6.2.0
Get-Module -Name Pester
```

Confirm that the loaded Pester version is 6.2.0. Install the Python tools after cloning so the runner version comes from the checkout.

## Step 4 - Clone The Repository

Replace `REPLACE_WITH_REPOSITORY_URL` before running this block.

```powershell
$RepositoryRoot = Join-Path -Path $HOME -ChildPath 'GitHub\ProStateKit'
$RepositoryParent = Split-Path -Path $RepositoryRoot -Parent
New-Item -Path $RepositoryParent -ItemType Directory -Force
git clone 'REPLACE_WITH_REPOSITORY_URL' $RepositoryRoot
Set-Location $RepositoryRoot
```

If you already cloned the repository another way, just go to the repository root:

```powershell
Set-Location (Join-Path -Path $HOME -ChildPath 'GitHub\ProStateKit')
```

## Step 5 - Install Repo Packages

From the repository root, create an isolated Python environment outside the checkout and activate it. Install the locked Node.js dependencies and validation tools listed in [CONTRIBUTING.md](../../CONTRIBUTING.md).

```powershell
py -3.14 -m venv "$HOME\.venvs\ProStateKit"
& "$HOME\.venvs\ProStateKit\Scripts\Activate.ps1"
python --version
npm ci --ignore-scripts
python -m pip install -r requirements-pre-commit.txt
python -m pip install PyYAML==6.0.5 jsonschema==4.26.0 check-jsonschema==0.40.0 pytest==9.0.3
pre-commit --version
pre-commit install
```

Expect Python 3.14, a local `node_modules` directory and the pre-commit version in [requirements-pre-commit.txt](../../requirements-pre-commit.txt). Stop if any command fails. Keep the environment active for validation. Do not commit `node_modules`.

## Step 6 - Run Validation

Run the full repository validation wrapper:

```powershell
npm run validate
```

Expected result:

- Markdown lint passes.
- Schema lint passes.
- PowerShell parse checks pass.
- PSScriptAnalyzer passes.
- Pester tests pass.
- `pre-commit run --all-files` passes. A skipped check does not count as a pass.

If you want the individual checks while troubleshooting, run:

```powershell
npm run lint:md
npm run lint:md:nested
npm run lint:md:links
pwsh -NoProfile -File .\src\tools\Invoke-SchemaLint.ps1
pwsh -NoProfile -File .\src\tools\Invoke-PSScriptAnalyzer.ps1
Invoke-Pester -Path tests\PowerShell -Output Detailed
pre-commit run --all-files
```

If `pre-commit` is missing from `Path` in a new shell, reactivate the environment before running validation again.

```powershell
& "$HOME\.venvs\ProStateKit\Scripts\Activate.ps1"
pre-commit --version
```

If Windows blocks a script, verify its source and follow your organization's script execution policy.

## Step 7 - Confirm The Expected Preview Failure

Use a temp evidence root so this works without writing to `C:\ProgramData`:

```powershell
$EvidenceRoot = Join-Path -Path $env:TEMP -ChildPath 'ProStateKit\Evidence'
pwsh -File .\src\Invoke-ProStateKit.ps1 `
    -Mode Detect `
    -Plane Local `
    -ConfigPath .\configs\baseline.dsc.yaml `
    -RuntimeMode PinnedBundle `
    -BundleRoot . `
    -EvidenceRoot $EvidenceRoot
$LASTEXITCODE
```

Expected result on a clean checkout:

- The command exits `1`.
- Evidence under `$EvidenceRoot\Runs\...` explains a runtime failure.
- The normalized Runner decision in `wrapper.result.json` is runtime failure, not compliant.

Open the newest evidence folder:

```powershell
Get-ChildItem -Path (Join-Path -Path $EvidenceRoot -ChildPath 'Runs') -Directory |
    Sort-Object -Property LastWriteTime -Descending |
    Select-Object -First 1 |
    ForEach-Object {
        Get-Content -LiteralPath (Join-Path -Path $_.FullName -ChildPath 'summary.txt')
        Get-Content -LiteralPath (Join-Path -Path $_.FullName -ChildPath 'wrapper.result.json') -Raw
    }
```

## Step 8 - Confirm Bundle Build Is Still Blocked

Run:

```powershell
pwsh -File .\tools\Build-Bundle.ps1
$LASTEXITCODE
```

Expected preview result:

- The command fails before creating release artifacts.
- The error says the reviewed pinned DSC runtime must be placed under `runtime/dsc/`.

This is correct until the runtime review workflow is complete.

## Step 9 - Stop Or Move To Runtime Review

Stop here if your goal is to work on repo docs, tests, wrapper code, schemas, or sample evidence.

Move to runtime review only if you are the build owner or are working with the build owner. The production path MUST use a reviewed runtime, not a live endpoint download.

Runtime review checklist:

1. Select the official PowerShell/DSC release asset for the target platform.
2. Record the release URL and source archive SHA-256.
3. Use [.github/scripts/Save-DscRuntimeCandidate.ps1](../../.github/scripts/Save-DscRuntimeCandidate.ps1) in a disposable temp directory.
4. Review the extracted payload.
5. Copy the full reviewed archive payload into `runtime/dsc/`; do not copy only `dsc.exe`.
6. Run `pwsh -File .\tools\Build-Bundle.ps1`.
7. Extract the bundle ZIP into the staged bundle root:

   ```powershell
   Expand-Archive -Path .\dist\ProStateKit-0.1.0.zip -DestinationPath .\dist\ProStateKit-0.1.0 -Force
   ```

8. Validate the staged bundle:

   ```powershell
   $StagedBundleRoot = '.\dist\ProStateKit-0.1.0'
   Push-Location -LiteralPath $StagedBundleRoot
   try {
       & '.\tools\Test-Bundle.ps1' -BundleRoot '.'
   } finally {
       Pop-Location
   }
   ```

9. Follow [Runtime Distribution](../runtime-distribution.md) before committing runtime files.

## Common Fresh-VM Problems

| Symptom | What To Do |
| --- | --- |
| `winget` is not recognized. | Finish Windows Update, update App Installer, and reopen PowerShell. |
| `node` or `git` is not recognized after installation. | Close the shell and open a new PowerShell 7 window. |
| `pre-commit` is not recognized. | Reactivate the environment from Step 5 and check `pre-commit --version`. |
| `PSScriptAnalyzer is not available`. | Check the installation in Step 3 from the same user account. |
| `Invoke-Pester` is not available. | Confirm PowerShell 7.4 or later and repeat the module checks in Step 3. |
| Build or Detect says the DSC runtime is missing. | This is expected before pinned runtime review and placement. |
| Detect says `ConfigPath must resolve inside BundleRoot`. | Run commands from the repository root and keep `-ConfigPath` under `.\configs\`. |

## Done Check

The fresh Windows 11 VM is ready for ProStateKit development when:

- `npm run validate` passes.
- `pre-commit run --all-files` passes.
- The Detect command in this runbook exits `1` with runtime-failure evidence.
- You can explain that the runtime failure is expected until `runtime/dsc/` contains a reviewed pinned DSC runtime and the bundle manifest exists.
