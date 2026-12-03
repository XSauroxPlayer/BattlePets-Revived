# Builds the playable release: the full-version game files plus our ddraw.dll, settings and readme.
# Usage: pwsh -File tools/make_dist.ps1 [-Zip "path\to\BattlePets.zip"]
# Writes dist\BattlePets\ and dist\BattlePets-Revived.zip.
# Needs Python 3, 7-Zip and Visual Studio 2022 (C++).
param([string]$Zip = "")
$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $root "dist"
$game = Join-Path $dist "BattlePets"
$out = Join-Path $dist "BattlePets-Revived.zip"
$sevenZip = "$env:ProgramFiles\7-Zip\7z.exe"
if (-not (Test-Path $sevenZip)) { throw "7-Zip not found: $sevenZip" }

& (Join-Path $root "build.bat")
if ($LASTEXITCODE) { throw "build failed" }

Remove-Item $dist -Recurse -Force -ErrorAction SilentlyContinue
$zipArgs = @()
if ($Zip) { $zipArgs += "--zip", $Zip }
python (Join-Path $root "tools\build.py") @zipArgs --out $game
if ($LASTEXITCODE) { throw "tools\build.py failed" }
Copy-Item (Join-Path $root "docs\README-Revived.txt") $game

& $sevenZip a -tzip -mx=7 $out $game | Out-Null
if ($LASTEXITCODE) { throw "zip failed" }
Write-Output "$out ($([math]::Round((Get-Item $out).Length / 1MB, 1)) MB)"
