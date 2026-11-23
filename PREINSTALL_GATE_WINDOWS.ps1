param(
  [switch]$Release
)

$ErrorActionPreference = "Stop"
$ExpectedVersion = "0.17.67+1767"
$ExpectedPackage = "com.jovx.app"
$MinFlutter = [version]"3.47.0"

function Step([string]$Message) {
  Write-Host "`n== $Message ==" -ForegroundColor Cyan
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
$BuildInfo = Get-Content "lib/core/diagnostics/jovx_build_info.dart" -Raw
$Config = Get-Content "lib/core/config/jovx_config.dart" -Raw
& (Join-Path $PSScriptRoot 'tooling/Assert-ReleaseIdentity.ps1') -ProjectRoot $PSScriptRoot -ExpectedVersion $ExpectedVersion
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
flutter clean
if ($LASTEXITCODE -ne 0) { throw 'flutter clean failed.' }
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed.' }
if (-not (Test-Path "pubspec.lock")) { throw "pubspec.lock was not generated." }

Step "Static analysis"
flutter analyze --fatal-infos --fatal-warnings
if ($LASTEXITCODE -ne 0) { throw 'flutter analyze failed.' }

Step "Tests"
flutter test
if ($LASTEXITCODE -ne 0) { throw 'flutter test failed.' }

Step "Profile APK"
flutter build apk --profile
if ($LASTEXITCODE -ne 0) { throw 'Profile APK build failed.' }
Write-Host "Profile APK: build\app\outputs\flutter-apk\app-profile.apk" -ForegroundColor Green

if ($Release) {
  Step "Release signing + APK"
  $HasKeyFile = Test-Path "android/key.properties"
  $HasEnv = -not [string]::IsNullOrWhiteSpace($env:JOVX_KEYSTORE_PATH) -and
            -not [string]::IsNullOrWhiteSpace($env:JOVX_KEYSTORE_PASSWORD) -and
            -not [string]::IsNullOrWhiteSpace($env:JOVX_KEY_ALIAS) -and
            -not [string]::IsNullOrWhiteSpace($env:JOVX_KEY_PASSWORD)
  if (-not $HasKeyFile -and -not $HasEnv) {
    throw "Release signing is not configured. Use android/key.properties or the documented JOVX signing environment variables."
  }
  flutter build apk --release
  if ($LASTEXITCODE -ne 0) { throw 'Release APK build failed.' }
  Write-Host "Release APK: build\app\outputs\flutter-apk\app-release.apk" -ForegroundColor Green
}

Write-Host "`nPREINSTALL GATE PASSED for JOVX $ExpectedVersion" -ForegroundColor Green
