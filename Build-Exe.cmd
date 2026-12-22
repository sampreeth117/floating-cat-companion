@echo off
cd /d "%~dp0"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0Build-Exe.ps1"
if errorlevel 1 (pause & exit /b 1)
start "" "%~dp0FloatingCat.exe"
