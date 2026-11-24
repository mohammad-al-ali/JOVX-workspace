@echo off
setlocal
pushd "%~dp0"
if errorlevel 1 (
    echo Cannot open the project folder. Extract the ZIP to a local folder first.
    pause
    exit /b 1
)
set "JOVX_BUILD_LOG=%CD%\BUILD-LOG.txt"
>"%JOVX_BUILD_LOG%" echo JOVX Member 1781 - DEBUG build
if not exist "pubspec.yaml" (
    >>"%JOVX_BUILD_LOG%" echo ERROR: pubspec.yaml is missing. Extract the entire ZIP first.
    goto failed
)
where flutter >nul 2>&1
if errorlevel 1 (
    >>"%JOVX_BUILD_LOG%" echo ERROR: Flutter is not on PATH. Add your Flutter SDK bin folder to PATH and reopen this file.
    goto failed
)
echo Checking Flutter...
call flutter --version >>"%JOVX_BUILD_LOG%" 2>&1
if errorlevel 1 goto failed
echo Downloading project packages...
call flutter pub get >>"%JOVX_BUILD_LOG%" 2>&1
if errorlevel 1 goto failed
echo Building the DEBUG APK. The first build can take several minutes...
call flutter build apk --debug --no-pub >>"%JOVX_BUILD_LOG%" 2>&1
if errorlevel 1 goto failed
if not exist "build\app\outputs\flutter-apk\app-debug.apk" (
    >>"%JOVX_BUILD_LOG%" echo ERROR: Build finished without the expected APK.
    goto failed
)
echo.
echo SUCCESS. Your test APK is here:
echo "%CD%\build\app\outputs\flutter-apk\app-debug.apk"
echo.
pause
popd
exit /b 0

:failed
echo.
type "%JOVX_BUILD_LOG%"
echo.
echo BUILD FAILED. Send BUILD-LOG.txt from this folder for diagnosis.
pause
popd
exit /b 1
