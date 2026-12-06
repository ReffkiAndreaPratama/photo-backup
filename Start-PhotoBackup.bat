@echo off
rem Launcher Photo Backup - double-click file ini
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Start-PhotoBackup.ps1" %*
pause
