@echo off
setlocal
title Leonida Properties 0.5.1 - Viztay
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Instalar.ps1"
set "rc=%ERRORLEVEL%"
echo.
pause
exit /b %rc%
