param([switch]$ReleaseBuild)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

function Invoke-Checked([string]$Description, [scriptblock]$Command) {
  Write-Host "`n== $Description ==" -ForegroundColor Cyan
  & $Command
  if ($LASTEXITCODE -ne 0) { throw "$Description failed (exit $LASTEXITCODE)." }
}

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw 'Flutter was not found. Install or select the approved Flutter 3.47.0+ SDK.'
}
Invoke-Checked 'Flutter version' { flutter --version }
Invoke-Checked 'Resolve and lock dependencies' { flutter pub get }
Invoke-Checked 'Format changed Dart files' {
  dart format --output=none --set-exit-if-changed `
    lib/core/storage/member_session_identity.dart `
    lib/core/storage/session_store.dart `
    lib/features/ads/data/ads_cache_state.dart `
    lib/features/ads/data/ads_repository.dart `
    test/ads_repository_identity_regression_test.dart
}
Invoke-Checked 'Analyze all application source' { flutter analyze }
Invoke-Checked 'Ads identity and retry regression tests' {
  flutter test test/ads_repository_identity_regression_test.dart
}
Invoke-Checked 'Complete Flutter test suite' { flutter test }
if ($ReleaseBuild) {
  Invoke-Checked 'Approved release gate and Android build' {
    & (Join-Path $root 'RELEASE_GATE_WINDOWS.ps1')
  }
}
Write-Host "`nAll requested checks passed." -ForegroundColor Green
