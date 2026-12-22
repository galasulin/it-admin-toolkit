@echo off
rem Installs IT Toolkit to Program Files (asks for administrator approval)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install.ps1" %*
pause
