<#
.SYNOPSIS
Tests the CI Pester installer against an isolated module directory.

.DESCRIPTION
Exercises Gallery, deployment, manifest, and loaded module checks without
downloading packages or modifying the current user's installation.

.EXAMPLE
Invoke-Pester -Path tests/PowerShell/Install-CiPester.Tests.ps1

.INPUTS
None. Run this file through Pester.

.OUTPUTS
Pester test results.

.NOTES
Version: 1.0.20261229.0
#>

Describe -Name 'Project CI Pester provenance' -Skip:($PSVersionTable.PSEdition -ne 'Core' -or -not $IsLinux) -Fixture {
    BeforeAll {
        $script:installer = Join-Path -Path $PSScriptRoot -ChildPath '../../tools/Install-CiPester.ps1'
        $script:fixtureScript = Join-Path -Path $TestDrive -ChildPath 'Test-CiPesterFixture.ps1'
        $objCurrentModule = (Get-Command -Name Invoke-Pester -ErrorAction Stop).Module
        $script:fixtureVersion = $objCurrentModule.Version.ToString()
        $script:engine = (Get-Process -Id $PID).Path

        $strModuleRoot = Join-Path -Path $TestDrive -ChildPath 'powershell/Modules/Pester'
        $strPackagePath = Join-Path -Path $strModuleRoot -ChildPath $script:fixtureVersion
        $strAlternatePackagePath = "$strPackagePath-alternate"
        $null = New-Item -Path $strModuleRoot, $strAlternatePackagePath -ItemType Directory -Force
        Copy-Item -LiteralPath $objCurrentModule.ModuleBase -Destination $strPackagePath -Recurse
        Copy-Item -LiteralPath ('PesterConfiguration' -as [type]).Assembly.Location -Destination $strAlternatePackagePath

        $strHarness = @'
param([string]$Installer, [string]$Version, [string]$Scenario)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$strGalleryUrl = 'https://www.powershellgallery.com/api/v2'
$strModuleBase = Join-Path -Path $env:XDG_DATA_HOME -ChildPath "powershell/Modules/Pester/$Version"

function Get-PSRepository {
    [CmdletBinding()]
    param([string]$Name)
    if ($Name -cne 'PSGallery') {
        throw 'Unexpected repository lookup.'
    }
    $strSource = if ($Scenario -eq 'Gallery') { 'https://example.invalid/gallery' } else { $strGalleryUrl }
    [pscustomobject]@{ SourceLocation = $strSource }
}

function Install-Module {
    [CmdletBinding()]
    param([string]$Name, [string]$RequiredVersion, [string]$Repository, [string]$Scope, [switch]$Force)
    if ($Scenario -eq 'Gallery' -or $Name -cne 'Pester' -or $RequiredVersion -cne $Version -or
        $Repository -cne 'PSGallery' -or $Scope -cne 'CurrentUser' -or -not $Force) {
        throw 'Unexpected Pester install request.'
    }
}

function Get-InstalledModule {
    [CmdletBinding()]
    param([string]$Name, [string]$RequiredVersion)
    if ($Name -cne 'Pester' -or $RequiredVersion -cne $Version) {
        throw 'Unexpected deployment lookup.'
    }
    [pscustomobject]@{
        Name = $Name
        Version = [version]$Version
        Repository = if ($Scenario -eq 'Repository') { 'OtherGallery' } else { 'PSGallery' }
        RepositorySourceLocation = if ($Scenario -eq 'Source') { 'https://example.invalid/gallery' } else { $strGalleryUrl }
        InstalledLocation = if ($Scenario -eq 'Location') { "$strModuleBase-unreviewed" } else { $strModuleBase }
    }
}

if ($Scenario -eq 'Prerelease') {
    function Import-PowerShellDataFile {
        [CmdletBinding()]
        param([string]$LiteralPath)
        $hashManifest = Microsoft.PowerShell.Utility\Import-PowerShellDataFile -LiteralPath $LiteralPath
        $hashManifest.PrivateData.PSData['Prerelease'] = 'preview'
        $hashManifest
    }
}

if ($Scenario -eq 'LoadedVersion') {
    function Import-Module {
        [CmdletBinding()]
        param([string]$Name, [version]$RequiredVersion, [switch]$Global, [switch]$PassThru)
        $objModule = Microsoft.PowerShell.Core\Import-Module -Name $Name -RequiredVersion $RequiredVersion -Global -PassThru
        [pscustomobject]@{ Name = $objModule.Name; Version = [version]'0.0.0'; ModuleBase = $objModule.ModuleBase; Path = $objModule.Path }
    }
}

if ($Scenario -eq 'AssemblyLocation') {
    Add-Type -Path (Join-Path -Path "$strModuleBase-alternate" -ChildPath 'Pester.dll')
}

try {
    & $Installer -RequiredVersion $Version
    (Get-Command -Name Invoke-Pester -ErrorAction Stop).Version.ToString()
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 1
}
'@
        Set-Content -LiteralPath $script:fixtureScript -Value $strHarness -Encoding utf8
    }

    It -Name 'Validates the <Scenario> installation scenario' -ForEach @(
        @{ Scenario = 'Correct'; ExitCode = 0; Message = 'loaded from PSGallery' }
        @{ Scenario = 'Gallery'; ExitCode = 1; Message = 'official HTTPS PowerShell Gallery source' }
        @{ Scenario = 'Repository'; ExitCode = 1; Message = 'Gallery installation could not be verified' }
        @{ Scenario = 'Source'; ExitCode = 1; Message = 'Gallery installation could not be verified' }
        @{ Scenario = 'Location'; ExitCode = 1; Message = 'Gallery installation could not be verified' }
        @{ Scenario = 'Prerelease'; ExitCode = 1; Message = 'does not identify the stable' }
        @{ Scenario = 'LoadedVersion'; ExitCode = 1; Message = 'validation process did not load the CurrentUser Pester' }
        @{ Scenario = 'AssemblyLocation'; ExitCode = 1; Message = 'validation process did not load the CurrentUser Pester' }
    ) -Test {
        $objStart = [System.Diagnostics.ProcessStartInfo]::new()
        $objStart.FileName = $script:engine
        $objStart.UseShellExecute = $false
        $objStart.RedirectStandardOutput = $true
        $objStart.RedirectStandardError = $true
        $objStart.Environment['XDG_DATA_HOME'] = $TestDrive
        foreach ($strArgument in @(
                '-NoLogo', '-NoProfile', '-NonInteractive', '-File', $script:fixtureScript,
                '-Installer', $script:installer, '-Version', $script:fixtureVersion, '-Scenario', $Scenario
            )) {
            $objStart.ArgumentList.Add($strArgument)
        }
        $objProcess = [System.Diagnostics.Process]::Start($objStart)
        try {
            $objOutput = $objProcess.StandardOutput.ReadToEndAsync()
            $objError = $objProcess.StandardError.ReadToEndAsync()
            if (-not $objProcess.WaitForExit(30000)) {
                $objProcess.Kill($true)
                throw 'Pester installer fixture timed out.'
            }
            $strOutput = $objOutput.GetAwaiter().GetResult() + $objError.GetAwaiter().GetResult()
            $objProcess.ExitCode | Should -Be $ExitCode -Because $strOutput
            $strOutput | Should -Match ([regex]::Escape($Message))
            if ($ExitCode -eq 0) {
                $strOutput.TrimEnd() -split '\r?\n' | Select-Object -Last 1 | Should -BeExactly $script:fixtureVersion
            }
        } finally {
            $objProcess.Dispose()
        }
    }
}
