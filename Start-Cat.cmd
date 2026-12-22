@echo off
cd /d "%~dp0"
start "" /min powershell.exe -NoLogo -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0CatCompanion.ps1"
