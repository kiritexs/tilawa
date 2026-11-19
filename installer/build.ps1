# Builds Tilawa in release mode and packs it into an installer.
#   powershell -ExecutionPolicy Bypass -File installer\build.ps1
# Needs Flutter and Inno Setup 6 (winget install JRSoftware.InnoSetup).

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

# Obfuscated: class and function names in the compiled Dart code are
# replaced. The map back to them goes to Output\symbols-<version>, kept
# out of the installer; stack traces from this build need it to be read
# (flutter symbolize). Keep it for every version you hand out.
$version = (Select-String -Path pubspec.yaml -Pattern '^version:\s*(\S+)').Matches[0].Groups[1].Value
$symbols = "$PSScriptRoot\Output\symbols-$version"
flutter build windows --release --obfuscate "--split-debug-info=$symbols"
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
