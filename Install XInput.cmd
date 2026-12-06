@echo off
setlocal
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0Installer.ps1"
if errorlevel 1 (
    echo.
    echo The installer could not start. See the error above.
    pause
)
