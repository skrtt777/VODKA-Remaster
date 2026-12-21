@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -STA -File "%~dp0Instalar.ps1"
pause
