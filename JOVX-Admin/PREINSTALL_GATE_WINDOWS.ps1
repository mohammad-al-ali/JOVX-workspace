param(
  [switch]$Release
)

$ErrorActionPreference = "Stop"
$ExpectedVersion = "0.12.74+195"
$ExpectedPackage = "com.jovx.admin"
$MinFlutter = [version]"3.47.0"

function Step([string]$Message) {
  Write-Host "`n== $Message ==" -ForegroundColor Cyan
}

function Invoke-Checked([string]$Label, [scriptblock]$Command) {
  & $Command
  $ExitCode = $LASTEXITCODE
  if ($ExitCode -ne 0) {
    throw "$Label failed with exit code $ExitCode."
  }
}

Step "Toolchain"
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw "Flutter was not found in PATH. Install/use Flutter 3.47.0 or newer first."
}
$FlutterText = (flutter --version | Out-String)
Write-Host $FlutterText
$Match = [regex]::Match($FlutterText, 'Flutter\s+(\d+\.\d+\.\d+)')
if (-not $Match.Success) { throw "Could not read Flutter version." }
$FlutterVersion = [version]$Match.Groups[1].Value
if ($FlutterVersion -lt $MinFlutter) { throw "Flutter $FlutterVersion is too old. Need 3.47.0+." }

$Pubspec = Get-Content "pubspec.yaml" -Raw
if ($Pubspec -notmatch [regex]::Escape("version: $ExpectedVersion")) {
  throw "Unexpected app version. Expected $ExpectedVersion."
}
$Gradle = Get-Content "android/app/build.gradle.kts" -Raw
if ($Gradle -notmatch [regex]::Escape("applicationId = `"$ExpectedPackage`"")) {
  throw "Unexpected Android package. Expected $ExpectedPackage."
}
$Google = Get-Content "android/app/google-services.json" -Raw
if ($Google -notmatch [regex]::Escape("`"package_name`": `"$ExpectedPackage`"")) {
  throw "google-services.json does not contain $ExpectedPackage."
}

Step "Dependencies"
Invoke-Checked "flutter clean" { flutter clean }
Invoke-Checked "flutter pub get" { flutter pub get }

Step "Static analysis"
Invoke-Checked "flutter analyze" { flutter analyze --no-fatal-infos --no-fatal-warnings }

Step "Tests"
Invoke-Checked "flutter test" { flutter test }

Step "Profile APK"
Invoke-Checked "flutter build apk --profile" { flutter build apk --profile }
$ProfileApk = "build\app\outputs\flutter-apk\app-profile.apk"
if (-not (Test-Path $ProfileApk)) {
  throw "Profile APK was not created at $ProfileApk."
}
Write-Host "Profile APK: build\app\outputs\flutter-apk\app-profile.apk" -ForegroundColor Green

if ($Release) {
  Step "Release signing + APK"
  $HasKeyFile = Test-Path "android/key.properties"
  $HasEnv = -not [string]::IsNullOrWhiteSpace($env:JOVX_ADMIN_KEYSTORE_PATH) -and
            -not [string]::IsNullOrWhiteSpace($env:JOVX_ADMIN_KEYSTORE_PASSWORD) -and
            -not [string]::IsNullOrWhiteSpace($env:JOVX_ADMIN_KEY_ALIAS) -and
            -not [string]::IsNullOrWhiteSpace($env:JOVX_ADMIN_KEY_PASSWORD)
  if (-not $HasKeyFile -and -not $HasEnv) {
    throw "Release signing is not configured. Use android/key.properties or the documented JOVX signing environment variables."
  }
  Invoke-Checked "flutter build apk --release" { flutter build apk --release }
  if (-not (Test-Path "build\app\outputs\flutter-apk\app-release.apk")) {
    throw "Release APK was not created."
  }
  Write-Host "Release APK: build\app\outputs\flutter-apk\app-release.apk" -ForegroundColor Green
}

Write-Host "`nPREINSTALL GATE PASSED for JOVX Admin $ExpectedVersion" -ForegroundColor Green
