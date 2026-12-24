@echo off
start "" /min powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "%ProgramW6432%\StreamDeckWindowsUpdates\scripts\Start-UpdateButton.ps1" -Action Install
