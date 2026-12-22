@echo off
rem Removes IT Toolkit. Settings and reports are kept unless you type DELETE
start "" /d "%SystemRoot%" powershell.exe -NoProfile -ExecutionPolicy Bypass -NoExit -File "%~dp0Uninstall.ps1"
