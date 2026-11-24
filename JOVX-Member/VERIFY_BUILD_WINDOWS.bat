@echo off
setlocal
where flutter >nul 2>nul || (echo [FAIL] Flutter is not in PATH & exit /b 1)
echo === Flutter ===
flutter --version || exit /b 1
echo === Clean ===
flutter clean || exit /b 1
echo === Pub Get ===
flutter pub get || exit /b 1
echo === Analyze ===
flutter analyze || exit /b 1
echo === Tests ===
flutter test || exit /b 1
echo === Debug APK ===
flutter build apk --debug || exit /b 1
echo [OK] Member build verification passed.
endlocal
