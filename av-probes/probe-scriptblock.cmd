<# : batch part (probe scriptblock): this file's text through ScriptBlock::Create, without Bypass or Hidden
@echo off
set "ROE_JOIN_SELF=%~f0"
powershell.exe -NoProfile -Command ". ([ScriptBlock]::Create([IO.File]::ReadAllText($env:ROE_JOIN_SELF)))"
pause
exit /b 0
#>
Write-Output 'probe-scriptblock: read and ran its own text.'
