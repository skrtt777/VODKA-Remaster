@echo off
cd /d "%~dp0"
python Empacotar.py
if errorlevel 1 goto fim
start "" explorer.exe "%~dp0Enviar"
:fim
pause
