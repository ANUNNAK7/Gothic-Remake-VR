@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Prepare-PlayerAssets.ps1" %*
set "prepare_rc=%ERRORLEVEL%"
if "%~1"=="" pause
exit /b %prepare_rc%
