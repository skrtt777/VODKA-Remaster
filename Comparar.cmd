@echo off
cd /d "%~dp0"
python relatorio.py
if errorlevel 1 (pause) else (start "" "Comparacao.html")
