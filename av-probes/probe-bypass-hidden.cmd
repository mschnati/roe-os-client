@echo off
rem probe bypass-hidden: PowerShell with -ExecutionPolicy Bypass, -WindowStyle Hidden, -NoProfile and -STA, no script of its own
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -Command "Write-Output 'probe-bypass-hidden'"
pause
