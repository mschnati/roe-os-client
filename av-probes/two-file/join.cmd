@echo off
rem probe two-file: the launcher of a two-file join (join.cmd and join.ps1 next to it), no polyglot
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0join.ps1" %*
pause
