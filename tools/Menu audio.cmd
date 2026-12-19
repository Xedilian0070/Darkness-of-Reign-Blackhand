@echo off
powershell.exe -NoProfile -STA -File "%~dp0Menu.ps1"
if errorlevel 1 pause
