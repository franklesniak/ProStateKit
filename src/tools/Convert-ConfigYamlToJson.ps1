# .SYNOPSIS
# Converts a YAML configuration to JSON.
#
# .DESCRIPTION
# Uses Node.js and the project's js-yaml parser to read a YAML file.
# Creates the destination directory if needed and overwrites the JSON
# file. Use distinct paths for the source and destination.
#
# .PARAMETER SourcePath
# YAML file to read. Defaults to configs/baseline.dsc.yaml.
#
# .PARAMETER DestinationPath
# JSON file to write. Defaults to configs/generated/baseline.dsc.json.
#
# .PARAMETER DependencyRoot
# Directory containing node_modules/js-yaml. Defaults to the current
# directory. Relative paths start in the current directory.
#
# .EXAMPLE
# ./src/tools/Convert-ConfigYamlToJson.ps1
#
# # From the checkout root, regenerates the baseline JSON file and
# # returns its full path.
#
# .EXAMPLE
# ./src/tools/Convert-ConfigYamlToJson.ps1 -DestinationPath ./dist/lab.json
#
# # From the checkout root, writes the baseline data to dist/lab.json
# # and returns its full path.
#
# .INPUTS
# None. This script does not accept pipeline input.
#
# .OUTPUTS
# System.String. The full path to the JSON file on success.
#
# .NOTES
# This script supports positional parameters:
#
#   Position 0: SourcePath
#   Position 1: DestinationPath
#   Position 2: DependencyRoot
#
# Version: 1.0.20261229.0

[CmdletBinding()]
param(
    [string] $SourcePath = 'configs/baseline.dsc.yaml',

    [string] $DestinationPath = 'configs/generated/baseline.dsc.json',

    [string] $DependencyRoot = (Get-Location).Path
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$sourcePathFull = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($SourcePath)
$destinationPathFull = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($DestinationPath)
$dependencyRootFull = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($DependencyRoot)
$yamlModulePath = Join-Path -Path $dependencyRootFull -ChildPath 'node_modules/js-yaml/index.js'

if (-not (Test-Path -LiteralPath $sourcePathFull -PathType Leaf)) {
    throw [System.IO.FileNotFoundException]::new('Source YAML config was not found.', $sourcePathFull)
}

if (-not (Test-Path -LiteralPath $yamlModulePath -PathType Leaf)) {
    throw [System.IO.FileNotFoundException]::new(
        (
            (
                'js-yaml parser dependency was not found. ' +
                'For a development checkout, run npm ci --ignore-scripts at the repository root. ' +
                'For an extracted bundle, obtain a complete bundle instead. Missing path: {0}'
            ) -f $yamlModulePath
        ),
        $yamlModulePath
    )
}

[void] (New-Item -Path (Split-Path -Path $destinationPathFull -Parent) -ItemType Directory -Force)
$nodeScript = @'
const fs = require('fs');
const yaml = require(process.argv[1]);
const sourcePath = process.argv[2];
const destinationPath = process.argv[3];
const parsed = yaml.load(fs.readFileSync(sourcePath, 'utf8'), { filename: sourcePath });
fs.writeFileSync(destinationPath, JSON.stringify(parsed, null, 2) + '\n', 'utf8');
'@

& node -e $nodeScript $yamlModulePath $sourcePathFull $destinationPathFull
if ($LASTEXITCODE -ne 0) {
    throw [System.InvalidOperationException]::new('YAML to JSON conversion failed.')
}

Write-Output $destinationPathFull
