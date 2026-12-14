@echo off
chcp 65001 >nul
cd /d %~dp0
powershell -NoProfile -ExecutionPolicy Bypass -File launcher.ps1
rem Solo se pausa si algo ha fallado, para poder leer el error
if errorlevel 1 pause
