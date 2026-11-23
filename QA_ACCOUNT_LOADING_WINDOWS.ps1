$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'pub get failed' }
dart format lib/core/app/jovx_controller.dart lib/features/profile/presentation/profile_screen.dart test/member_profile_loading_recovery_test.dart
if ($LASTEXITCODE -ne 0) { throw 'Dart formatting check failed' }
flutter analyze --fatal-infos --fatal-warnings
if ($LASTEXITCODE -ne 0) { throw 'Flutter analysis failed' }
flutter test test/member_profile_loading_recovery_test.dart
if ($LASTEXITCODE -ne 0) { throw 'Account recovery tests failed' }
Write-Host 'Account recovery checks passed.' -ForegroundColor Green
