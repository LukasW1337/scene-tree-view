param(
  [string]$BuildDir = "build",
  [string]$OutDir = "dist"
)

$ErrorActionPreference = 'Stop'

# Staging layout (OBS 33 plugin layout, unzip into C:\ProgramData\obs-studio\plugins)
$stage = Join-Path $OutDir 'obs-scene-tree-view-windows-x64'
$binDir = Join-Path $stage 'obs_scene_tree_view'
$locDir = Join-Path $stage 'obs_scene_tree_view/data/locale'

if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $binDir | Out-Null
New-Item -ItemType Directory -Force -Path $locDir | Out-Null

# Locate built DLL & PDB
$dll = Get-ChildItem -Path $BuildDir -Recurse -Filter 'obs_scene_tree_view.dll' | Select-Object -First 1
$pdb = Get-ChildItem -Path $BuildDir -Recurse -Filter 'obs_scene_tree_view.pdb' | Select-Object -First 1
if (-not $dll) { throw "obs_scene_tree_view.dll not found under $BuildDir" }
if (-not $pdb) { Write-Warning "obs_scene_tree_view.pdb not found under $BuildDir (continuing without PDB)" }

Copy-Item $dll.FullName $binDir -Force
if ($pdb) { Copy-Item $pdb.FullName $binDir -Force }

# Locales
Copy-Item -Path 'data/locale/*.ini' -Destination $locDir -Force

# INSTALL instructions
$installTxt = @"
Installation Instructions for Windows
=====================================

1) Close OBS Studio completely (ensure obs64.exe is not running).
2) Extract this archive into C:\ProgramData\obs-studio\plugins
   - You should end up with:
     C:\ProgramData\obs-studio\plugins\obs_scene_tree_view\obs_scene_tree_view.dll
     C:\ProgramData\obs-studio\plugins\obs_scene_tree_view\data\locale\*.ini
3) Start OBS Studio.
4) Enable the dock via: Docks -> Scene Tree View (Reset UI if needed).

Notes:
- Built for OBS 33. This is the plugin layout OBS 33 uses; the old
  C:\Program Files\obs-studio\obs-plugins\64bit location is legacy and
  OBS 34 is expected to stop loading plugins from it.
- If an older copy exists in C:\Program Files\obs-studio\obs-plugins\64bit,
  delete it so only one version is loaded.
"@
$installPath = Join-Path $stage 'INSTALL.txt'
Set-Content -Path $installPath -Value $installTxt -Encoding UTF8

# Create ZIP
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$zipPath = Join-Path $OutDir 'obs-scene-tree-view-windows-x64.zip'
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }
Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zipPath -Force

# Generate SHA256 checksum alongside the ZIP (for release integrity verification)
# Uses scripts/checksums.ps1 to emit "<hash>  <filename>" format
& (Join-Path $PSScriptRoot 'checksums.ps1') -Path $zipPath

Write-Host "Packaged: $zipPath"
