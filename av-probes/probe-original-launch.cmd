<# : batch part (probe original-launch): the launch of join.cmd on main, the PowerShell part does nothing
@echo off
setlocal DisableDelayedExpansion
set "ROE_JOIN_SELF=%~f0"
set "ROE_JOIN_ARGS=%*"
setlocal EnableDelayedExpansion
if /i "!ROE_JOIN_ARGS!"=="--wait" (
  powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -Command ". ([ScriptBlock]::Create([IO.File]::ReadAllText($env:ROE_JOIN_SELF)))"
  exit /b 0
)
if /i "!ROE_JOIN_ARGS!"=="--window" (
  start "" /min powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -Command ". ([ScriptBlock]::Create([IO.File]::ReadAllText($env:ROE_JOIN_SELF)))"
  exit /b 0
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "& ([ScriptBlock]::Create((Get-Content -LiteralPath $env:ROE_JOIN_SELF -Raw)))"
pause
exit /b 0
#>
Write-Output 'probe-original-launch: nothing but the launch of join.cmd on main.'
