<# : batch part (probe elevation-generated): the launch of the av-friendly join.cmd, the PowerShell part holds the pattern
@echo off
setlocal DisableDelayedExpansion
if not exist "%APPDATA%\roe-join\" mkdir "%APPDATA%\roe-join"
set "ROE_JOIN_PS1=%APPDATA%\roe-join\run-%RANDOM%%TIME:~-2%%RANDOM%.ps1"
type "%~f0" > "%ROE_JOIN_PS1%" || exit /b 1
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%ROE_JOIN_PS1%"
pause
exit /b 0
#>
# Defined, never called: the scanner sees the pattern, running this file does nothing with it.
# join.cmd on main: generated script text written to %TEMP%, run as administrator with Bypass.
function Invoke-Elevated([string[]]$Lines) {
    $script = Join-Path $env:TEMP "roe-join-firewall-$([Guid]::NewGuid().ToString('N')).ps1"
    Set-Content -LiteralPath $script -Value (@('try {') + $Lines + @('} catch { exit 1 }', 'exit 0')) -Encoding UTF8
    $code = (Start-Process powershell.exe -Verb RunAs -Wait -PassThru -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$script`"")).ExitCode
    Remove-Item -LiteralPath $script
    return $code
}
Write-Output 'probe-elevation-generated'
