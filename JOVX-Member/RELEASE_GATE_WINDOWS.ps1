$ErrorActionPreference = "Stop"
function Fail([string]$m) { Write-Error $m; exit 1 }
function Need([bool]$ok,[string]$m) { if (-not $ok) { Fail $m } }

$ExpectedVersion = "0.17.67+1767"
$ExpectedPackage = "com.jovx.app"
$MinFlutter = [version]"3.47.0"
$LegacyFirebaseAppId = "1:590190391452:android:322df30227b886834dbd59"

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

Need ($null -ne (Get-Command flutter -ErrorAction SilentlyContinue)) "Flutter is not installed or not on PATH."
$versionText = (& flutter --version) -join "`n"
$flutterMatch = [regex]::Match($versionText, 'Flutter\s+(\d+\.\d+\.\d+)')
Need ($flutterMatch.Success) "Cannot read Flutter version."
$flutterVersion = [version]$flutterMatch.Groups[1].Value
Need ($flutterVersion -ge $MinFlutter) "Flutter $flutterVersion is too old. Flutter 3.47.0+ is required."

$pubspec = Get-Content "pubspec.yaml" -Raw
$buildInfo = Get-Content "lib/core/diagnostics/jovx_build_info.dart" -Raw
$config = Get-Content "lib/core/config/jovx_config.dart" -Raw
& (Join-Path $PSScriptRoot 'tooling/Assert-ReleaseIdentity.ps1') -ProjectRoot $PSScriptRoot -ExpectedVersion $ExpectedVersion
Need ($pubspec -match [regex]::Escape("version: $ExpectedVersion")) "Unexpected pubspec version. Expected $ExpectedVersion."

$gradle = Get-Content "android/app/build.gradle.kts" -Raw
Need ($gradle.Contains("applicationId = `"$ExpectedPackage`"")) "Application ID mismatch. Expected $ExpectedPackage."
Need ($gradle.Contains("targetSdk = 36")) "targetSdk 36 is required."
$releaseBlock = [regex]::Match($gradle, '(?s)getByName\("release"\)\s*\{(.*?)\}').Groups[1].Value
Need ($releaseBlock.Contains('signingConfigs.getByName("release")')) "Release signing configuration is missing."
Need (-not $releaseBlock.Contains('signingConfigs.getByName("debug")')) "Debug signing fallback detected in Release."

$firebase = Get-Content "android/app/google-services.json" -Raw | ConvertFrom-Json
$currentClient = @($firebase.client) | Where-Object {
  $_.client_info.android_client_info.package_name -eq $ExpectedPackage
} | Select-Object -First 1
Need ($null -ne $currentClient) "google-services.json has no Firebase Android client for $ExpectedPackage."
$currentFirebaseAppId = [string]$currentClient.client_info.mobilesdk_app_id
Need (-not [string]::IsNullOrWhiteSpace($currentFirebaseAppId)) "Firebase mobilesdk_app_id is missing for $ExpectedPackage."
Need ($currentFirebaseAppId -ne $LegacyFirebaseAppId) "The $ExpectedPackage Firebase client still uses the known legacy mobilesdk_app_id."
Write-Host "Firebase client OK: $ExpectedPackage -> $currentFirebaseAppId" -ForegroundColor Green

$hasKeyFile = Test-Path "android/key.properties"
$hasEnv = -not [string]::IsNullOrWhiteSpace($env:JOVX_KEYSTORE_PATH) -and
          -not [string]::IsNullOrWhiteSpace($env:JOVX_KEYSTORE_PASSWORD) -and
          -not [string]::IsNullOrWhiteSpace($env:JOVX_KEY_ALIAS) -and
          -not [string]::IsNullOrWhiteSpace($env:JOVX_KEY_PASSWORD)
Need ($hasKeyFile -or $hasEnv) "Production upload signing is not configured."

$dartFiles = Get-ChildItem "lib" -Recurse -Filter *.dart
foreach ($f in $dartFiles) {
  $raw = Get-Content $f.FullName -Raw
  Need (-not ($raw -match 'http://')) "Cleartext HTTP found: $($f.FullName)"
  Need (-not ($raw -match 'BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY')) "Private key material found: $($f.FullName)"
}

& flutter doctor -v
if ($LASTEXITCODE -ne 0) { Fail "flutter doctor failed." }
& flutter clean
if ($LASTEXITCODE -ne 0) { Fail "flutter clean failed." }
& flutter pub get
if ($LASTEXITCODE -ne 0) { Fail "flutter pub get failed." }
Need (Test-Path "pubspec.lock") "pubspec.lock was not generated."
& flutter analyze --fatal-infos --fatal-warnings
if ($LASTEXITCODE -ne 0) { Fail "flutter analyze failed." }
& flutter test
if ($LASTEXITCODE -ne 0) { Fail "flutter test failed." }
& flutter build appbundle --release
if ($LASTEXITCODE -ne 0) { Fail "Release AAB build failed." }

$aab = "build/app/outputs/bundle/release/app-release.aab"
Need (Test-Path $aab) "Release AAB not found."
Need ($null -ne (Get-Command jarsigner -ErrorAction SilentlyContinue)) "jarsigner is required to verify the AAB."
& jarsigner -verify $aab | Out-Host
if ($LASTEXITCODE -ne 0) { Fail "AAB signature verification failed." }

New-Item -ItemType Directory -Force "release-output" | Out-Null
$out = "release-output/JOVX-Member-v$ExpectedVersion-release.aab"
Copy-Item $aab $out -Force
$hash = (Get-FileHash $out -Algorithm SHA256).Hash.ToLower()
@(
  "artifact=$out",
  "sha256=$hash",
  "flutter=$($versionText -replace "`r?`n",' | ')",
  "firebase_package=$ExpectedPackage",
  "firebase_app_id=$currentFirebaseAppId",
  "built_at_utc=$([DateTime]::UtcNow.ToString('o'))"
) | Set-Content "release-output/release-environment.txt"

Write-Host "RELEASE GATE PASSED: $out" -ForegroundColor Green
Write-Host "SHA-256: $hash" -ForegroundColor Green


