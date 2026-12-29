# .SYNOPSIS
# Checks PowerShell source files in a ProStateKit checkout.
#
# .DESCRIPTION
# Uses PSScriptAnalyzer and the repository settings to check
# files ending in .ps1 or .psm1 under .github/scripts, src, planes,
# tests and tools.
# Reports severity, rule, line and path for each finding in a file.
# Information is advisory. Other severities and analyzer failures stop
# the check. Run this developer tool from a trusted checkout.
#
# .PARAMETER RepositoryRoot
# Checkout root containing the analyzer settings and source directories.
# Defaults to the root above src/tools.
#
# .EXAMPLE
# ./src/tools/Invoke-PSScriptAnalyzer.ps1
#
# # From the checkout root, checks the default directories and reports
# # findings without printing analyzer messages or source excerpts.
#
# .EXAMPLE
# ./src/tools/Invoke-PSScriptAnalyzer.ps1 -RepositoryRoot $PWD.Path
#
# # Checks the current checkout. For a reported violation, use the rule
# # name and line number to inspect the original file locally. The path
# # in the report is escaped for display. Check the rule against the
# # repository settings in .github/linting/PSScriptAnalyzerSettings.psd1.
# # Keep source excerpts private.
#
# .INPUTS
# None. This script does not accept pipeline input.
#
# .OUTPUTS
# None on the success stream. Findings use the information stream.
#
# .NOTES
# This script supports positional parameters:
#
#   Position 0: RepositoryRoot
#
# Version: 1.0.20261229.0

[CmdletBinding()]
param(
    [string] $RepositoryRoot = (Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent)
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$strSettingsPath = Join-Path -Path $RepositoryRoot -ChildPath '.github/linting/PSScriptAnalyzerSettings.psd1'
if (-not (Get-Command -Name Invoke-ScriptAnalyzer -ErrorAction SilentlyContinue)) {
    throw [System.NotImplementedException]::new('PSScriptAnalyzer is not available; install it before this wrapper can run.')
}

foreach ($path in @('.github/scripts', 'src', 'planes', 'tests', 'tools')) {
    $analysisPath = Join-Path -Path $RepositoryRoot -ChildPath $path
    if (Test-Path -LiteralPath $analysisPath) {
        foreach ($scriptPath in Get-ChildItem -LiteralPath $analysisPath -Include '*.ps1', '*.psm1' -Recurse -File) {
            if ([IO.Path]::DirectorySeparatorChar -eq '/' -and $scriptPath.FullName.Contains('\')) {
                throw 'Cannot safely analyze a path containing a literal backslash on this platform.'
            }
            $strAnalyzerPath = $scriptPath.FullName -replace '([`*?\[\]])', '`$1'
            $analyzerParameters = @{
                Path = $strAnalyzerPath
                Settings = $strSettingsPath
            }
            # Keep plain diagnostics on one line even with workflow command syntax in filenames.
            $strDisplayPath = $scriptPath.FullName.Replace('\', '\\').Replace('#', '\x23').Replace('::', '\x3a\x3a')
            $strDisplayPath = $strDisplayPath -replace '[\p{Cc}\p{Zl}\p{Zp}]', '?'
            try {
                $arrResolved = @(Resolve-Path -Path $strAnalyzerPath -ErrorAction Stop)
                if ($arrResolved.Count -ne 1 -or $arrResolved[0].ProviderPath -cne $scriptPath.FullName) {
                    throw 'The analyzer path does not identify exactly the requested file.'
                }
                $results = @(Invoke-ScriptAnalyzer @analyzerParameters -ErrorAction Stop)
            } catch {
                throw [System.InvalidOperationException]::new(
                    ('PSScriptAnalyzer failed while analyzing {0}: {1}' -f $strDisplayPath, $_.Exception.GetType().Name),
                    $_.Exception
                )
            }

            $boolBlocking = $false
            foreach ($objFinding in $results) {
                # Never echo source excerpts or arbitrary messages into the workflow log.
                $strSeverity = [string]$objFinding.Severity
                if ($strSeverity -cne 'Information') {
                    $boolBlocking = $true
                }
                $strSeverity = $strSeverity -creplace '[^A-Za-z]', '?'
                $strRule = [string]$objFinding.RuleName -creplace '[^A-Za-z0-9._-]', '?'
                Write-Information -MessageData ('Analyzer severity={0} rule={1} line={2} path={3}' -f
                    $strSeverity, $strRule, [int]$objFinding.Line, $strDisplayPath) -InformationAction Continue
            }
            if ($boolBlocking) {
                throw [System.InvalidOperationException]::new('PSScriptAnalyzer found violations in {0}.' -f $strDisplayPath)
            }
        }
    }
}
