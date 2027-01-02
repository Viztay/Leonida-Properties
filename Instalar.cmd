@echo off
setlocal
title Leonida Properties 0.7.3+mando - Viztay
if /i "%~1"=="console" goto console
start "" /wait powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0Launcher.ps1"
if not errorlevel 1 exit /b 0
:console
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Instalar.ps1"
set "rc=%ERRORLEVEL%"
echo.
pause
exit /b %rc%
