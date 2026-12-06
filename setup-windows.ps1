param(
  [string]$InstallDir = "$env:LOCALAPPDATA\Pawd",
  [switch]$SkipAdb,
  [switch]$SkipFlutter,
  [switch]$NoShortcut
)

$ErrorActionPreference = 'Stop'
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path

function Write-Step($msg) { Write-Host "[Pawd setup] $msg" -ForegroundColor Cyan }

New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null

$exe = Join-Path $Here 'pawd.exe'
if (Test-Path $exe) {
  Write-Step "Installing Pawd to $InstallDir"
  Copy-Item $exe (Join-Path $InstallDir 'pawd.exe') -Force
  if (Test-Path (Join-Path $Here '_internal')) {
    if (Test-Path (Join-Path $InstallDir '_internal')) {
      Remove-Item (Join-Path $InstallDir '_internal') -Recurse -Force
    }
    Copy-Item (Join-Path $Here '_internal') (Join-Path $InstallDir '_internal') -Recurse -Force
  }
} else {
  Write-Step "pawd.exe not found next to setup script. This script can still install Flutter/ADB."
}

$apk = Get-ChildItem $Here -Filter 'pawd-android-*.apk' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $apk) { $apk = Get-ChildItem $Here -Filter 'pawd-selftest.apk' -File -ErrorAction SilentlyContinue | Select-Object -First 1 }
if ($apk) {
  Copy-Item $apk.FullName (Join-Path $InstallDir $apk.Name) -Force
  Write-Step "Copied Android APK: $($apk.Name)"
}

$tools = Join-Path $InstallDir 'tools'
New-Item -ItemType Directory -Force -Path $tools | Out-Null

if (-not $SkipAdb) {
  $adb = Join-Path $tools 'platform-tools\adb.exe'
  if (Test-Path $adb) {
    Write-Step "ADB already installed: $adb"
  } else {
    Write-Step "Installing Android Platform Tools (ADB)..."
    $zip = Join-Path $tools 'platform-tools.zip'
    Invoke-WebRequest -Uri 'https://dl.google.com/android/repository/platform-tools-latest-windows.zip' -OutFile $zip
    Expand-Archive -Path $zip -DestinationPath $tools -Force
    Remove-Item $zip -Force -ErrorAction SilentlyContinue
    Write-Step "ADB installed to $(Join-Path $tools 'platform-tools')"
  }
}

if (-not $SkipFlutter) {
  $flutterBat = Join-Path $tools 'flutter\bin\flutter.bat'
  if (Test-Path $flutterBat) {
    Write-Step "Flutter SDK already installed: $flutterBat"
  } else {
    Write-Step "Installing Flutter SDK (stable)... this can take a while."
    $release = Invoke-RestMethod -Uri 'https://storage.googleapis.com/flutter_infra_release/releases/releases_windows.json'
    $base = $release.base_url.TrimEnd('/')
    $stable = $release.releases | Where-Object { $_.channel -eq 'stable' -and $_.archive } | Select-Object -First 1
    if (-not $stable) { throw 'No stable Flutter release found.' }
    $url = "$base/$($stable.archive)"
    $zip = Join-Path $tools (Split-Path $stable.archive -Leaf)
    Invoke-WebRequest -Uri $url -OutFile $zip
    Expand-Archive -Path $zip -DestinationPath $tools -Force
    Remove-Item $zip -Force -ErrorAction SilentlyContinue
    if (Test-Path $flutterBat) {
      Write-Step "Flutter $($stable.version) installed to $(Join-Path $tools 'flutter')"
      Write-Step "Add to PATH if needed: $(Join-Path $tools 'flutter\bin')"
    } else {
      throw "Flutter install finished but flutter.bat was not found at $flutterBat"
    }
  }
}

if (-not $NoShortcut) {
  $target = Join-Path $InstallDir 'pawd.exe'
  if (Test-Path $target) {
    $desktop = [Environment]::GetFolderPath('Desktop')
    $lnk = Join-Path $desktop 'Pawd.lnk'
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($lnk)
    $shortcut.TargetPath = $target
    $shortcut.WorkingDirectory = $InstallDir
    $shortcut.Description = 'Pawd - Device Test App'
    $shortcut.Save()
    Write-Step "Desktop shortcut created: $lnk"
  }
}

Write-Step "Setup complete."
if (Test-Path (Join-Path $InstallDir 'pawd.exe')) {
  Write-Host "Run: $(Join-Path $InstallDir 'pawd.exe')" -ForegroundColor Green
}
Write-Host "Flutter: $(Join-Path $tools 'flutter\bin\flutter.bat')" -ForegroundColor DarkGray
Write-Host "ADB: $(Join-Path $tools 'platform-tools\adb.exe')" -ForegroundColor DarkGray
