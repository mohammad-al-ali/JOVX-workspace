$ErrorActionPreference = "Stop"
function Fail([string]$m) { Write-Error $m; exit 1 }
function Need([bool]$ok,[string]$m) { if (-not $ok) { Fail $m } }
function Run([string]$label,[scriptblock]$command) {
  & $command
  $code=$LASTEXITCODE
  if ($code -ne 0) { Fail "$label failed with exit code $code." }
}
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root
Need (Get-Command flutter -ErrorAction SilentlyContinue) "Flutter is not installed or not on PATH."
$versionText = (& flutter --version) -join "`n"
$pubspec=Get-Content pubspec.yaml -Raw
Need ($pubspec -match 'version:\s*0\.12\.74\+195') "Unexpected Admin version."
$config=Get-Content lib/core/config/admin_config.dart -Raw
Need ($config -match "appVersion\s*=\s*'0\.12\.74'") "AdminConfig.appVersion mismatch."
Need ($config -match 'buildNumber\s*=\s*195') "AdminConfig.buildNumber mismatch."
$gradle=Get-Content android/app/build.gradle.kts -Raw
Need ($gradle.Contains('applicationId = "com.jovx.admin"')) "Admin application ID mismatch."
Need ($gradle.Contains('targetSdk = 36')) "targetSdk 36 is required."
Need (-not $gradle.Contains('signingConfigs.getByName("debug")')) "Debug signing fallback detected."
$hasKeyFile=Test-Path android/key.properties
$hasEnv=$env:JOVX_ADMIN_KEYSTORE_PATH -and $env:JOVX_ADMIN_KEYSTORE_PASSWORD -and $env:JOVX_ADMIN_KEY_ALIAS -and $env:JOVX_ADMIN_KEY_PASSWORD
Need ($hasKeyFile -or $hasEnv) "Admin production upload signing is not configured."
Run "flutter doctor" { flutter doctor -v }
Run "flutter clean" { flutter clean }
Run "flutter pub get" { flutter pub get }
Need (Test-Path pubspec.lock) "pubspec.lock was not generated."
Run "flutter analyze" { flutter analyze --fatal-infos --fatal-warnings }
Run "flutter test" { flutter test }
Run "flutter build appbundle --release" { flutter build appbundle --release }
$aab='build/app/outputs/bundle/release/app-release.aab'
Need (Test-Path $aab) "Admin Release AAB not found."
Need (Get-Command jarsigner -ErrorAction SilentlyContinue) "jarsigner is required."
& jarsigner -verify $aab | Out-Host
if ($LASTEXITCODE -ne 0) { Fail "AAB signature verification failed." }
New-Item -ItemType Directory -Force release-output | Out-Null
$out='release-output/JOVX-Admin-v0.12.74+195-release.aab'
Copy-Item $aab $out -Force
$hash=(Get-FileHash $out -Algorithm SHA256).Hash.ToLower()
@("artifact=$out","sha256=$hash","flutter=$($versionText -replace "`r?`n",' | ')","built_at_utc=$([DateTime]::UtcNow.ToString('o'))") | Set-Content release-output/release-environment.txt
Write-Host "ADMIN RELEASE GATE PASSED: $out"
Write-Host "SHA-256: $hash"
