# Builds Tilawa in release mode and packs it into an installer.
#   powershell -ExecutionPolicy Bypass -File installer\build.ps1
# Needs Flutter and Inno Setup 6 (winget install JRSoftware.InnoSetup).

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

flutter build windows --release
if ($LASTEXITCODE -ne 0) { throw 'flutter build failed' }

$iscc = @(
  "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
  "$env:ProgramFiles\Inno Setup 6\ISCC.exe",
  "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) { throw 'Inno Setup 6 not found: winget install JRSoftware.InnoSetup' }

& $iscc "$PSScriptRoot\tilawa.iss"
if ($LASTEXITCODE -ne 0) { throw 'installer build failed' }
Get-ChildItem "$PSScriptRoot\Output\*.exe" | Sort-Object LastWriteTime | Select-Object -Last 1
