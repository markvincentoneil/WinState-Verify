@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0WinState-Verify.ps1"
echo Exit code: %errorlevel%
pause
