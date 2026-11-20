<# : batch part (probe elevation-plain): the launch of the av-friendly join.cmd, the PowerShell part holds the pattern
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
# The av-friendly join.cmd: a .ps1 copy of itself run as administrator with RemoteSigned and a data file.
function Invoke-Elevated($Plan) {
    $folder = Join-Path $env:APPDATA 'roe-join'
    $id = [Guid]::NewGuid().ToString('N')
    $step = Join-Path $folder "firewall-step-$id.json"
    $script = Join-Path $folder "firewall-step-$id.ps1"
    Set-Content -LiteralPath $step -Value (ConvertTo-Json -InputObject $Plan -Depth 5) -Encoding UTF8
    [IO.File]::WriteAllBytes($script, [IO.File]::ReadAllBytes($env:ROE_JOIN_SELF))
    $code = (Start-Process powershell.exe -Verb RunAs -Wait -PassThru -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'RemoteSigned', '-File', "`"$script`"", '-FirewallStep', "`"$step`"")).ExitCode
    Remove-Item -LiteralPath $script, $step
    return $code
}
Write-Output 'probe-elevation-plain'
