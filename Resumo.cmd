@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -File "%~dp0Resumo.ps1"
pause
