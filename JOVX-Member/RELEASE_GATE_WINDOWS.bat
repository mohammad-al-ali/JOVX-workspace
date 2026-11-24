@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0RELEASE_GATE_WINDOWS.ps1"
exit /b %errorlevel%
