#Requires -Version 7.4
<#
.SYNOPSIS
Installs and imports the exact Gallery Pester release in the validation process.

.DESCRIPTION
Checks the official Gallery repository, installs the requested stable release
for the current user, and verifies the installation and loaded module before
the caller runs tests.

.PARAMETER RequiredVersion
The exact stable Pester version selected by the CI job.

.EXAMPLE
./tools/Install-CiPester.ps1 -RequiredVersion 6.2.0

.INPUTS
None. This script does not accept pipeline input.

.OUTPUTS
None. Writes version evidence to the information stream.

.NOTES
Version: 1.0.20261229.0
#>
[CmdletBinding(PositionalBinding = $false)]
param(
    [Parameter(Mandatory)]
    [version]$RequiredVersion
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$strGallerySource = 'https://www.powershellgallery.com/api/v2'
$objGallery = Get-PSRepository -Name PSGallery -ErrorAction Stop
if ($objGallery.SourceLocation.TrimEnd('/') -cne $strGallerySource) {
    throw 'PSGallery must use the official HTTPS PowerShell Gallery source.'
}

Install-Module -Name Pester -RequiredVersion $RequiredVersion.ToString() -Repository PSGallery -Scope CurrentUser -Force -ErrorAction Stop

if ($IsWindows) {
    $strDocuments = [Environment]::GetFolderPath('MyDocuments')
    if (-not $strDocuments) {
        $strDocuments = Join-Path -Path ([Environment]::GetFolderPath('UserProfile')) -ChildPath 'Documents'
    }
    $strUserModules = Join-Path -Path $strDocuments -ChildPath 'PowerShell/Modules'
    $objComparison = [StringComparison]::OrdinalIgnoreCase
} else {
    $strUserModules = [System.Management.Automation.Platform]::SelectProductNameForDirectory('USER_MODULES')
    $objComparison = [StringComparison]::Ordinal
}

$strPesterLocation = Join-Path -Path (Join-Path -Path $strUserModules -ChildPath 'Pester') -ChildPath $RequiredVersion.ToString()
$arrInstallations = @(
    Get-InstalledModule -Name Pester -RequiredVersion $RequiredVersion.ToString() -ErrorAction Stop |
        Where-Object -FilterScript { [string]::Equals($_.InstalledLocation, $strPesterLocation, $objComparison) }
)
if ($arrInstallations.Count -ne 1 -or $arrInstallations[0].Name -ne 'Pester' -or
    $arrInstallations[0].Version -ne $RequiredVersion -or $arrInstallations[0].Repository -ne 'PSGallery' -or
    $arrInstallations[0].RepositorySourceLocation.TrimEnd('/') -cne $strGallerySource) {
    throw "The expected CurrentUser Pester $RequiredVersion Gallery installation could not be verified."
}

$strManifest = Join-Path -Path $strPesterLocation -ChildPath 'Pester.psd1'
$hashManifest = Import-PowerShellDataFile -LiteralPath $strManifest -ErrorAction Stop
if ([version]$hashManifest.ModuleVersion -ne $RequiredVersion -or $hashManifest.PrivateData.PSData['Prerelease']) {
    throw "The CurrentUser Pester manifest does not identify the stable $RequiredVersion release."
}

$objModule = Import-Module -Name $strManifest -RequiredVersion $RequiredVersion -Global -PassThru -ErrorAction Stop
$objInvoke = Get-Command -Name Invoke-Pester -ErrorAction Stop
$objConfigurationType = 'PesterConfiguration' -as [type]
$strPesterPrefix = $strPesterLocation + [IO.Path]::DirectorySeparatorChar
if ($objModule.Name -ne 'Pester' -or $objModule.Version -ne $RequiredVersion -or
    -not [string]::Equals($objModule.ModuleBase, $strPesterLocation, $objComparison) -or
    -not [string]::Equals($objInvoke.Module.Path, $objModule.Path, $objComparison) -or
    $null -eq $objConfigurationType -or
    -not $objConfigurationType.Assembly.Location.StartsWith($strPesterPrefix, $objComparison)) {
    throw "The validation process did not load the CurrentUser Pester $RequiredVersion package."
}

Write-Information -InformationAction Continue -MessageData "Pester version $($objModule.Version) loaded from $($arrInstallations[0].Repository) (PowerShell $($PSVersionTable.PSVersion), process $PID)."
