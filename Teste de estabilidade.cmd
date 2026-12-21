@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -STA -File "%~dp0Menu.ps1" -Estabilidade
if errorlevel 1 pause

