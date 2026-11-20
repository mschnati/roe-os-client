<# : batch part (probe dll-copy): the launch of the av-friendly join.cmd, the PowerShell part holds the pattern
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
# join.cmd's voice chat: a GCloudVoice.dll into the game folder, the original kept and put back.
function Copy-VoiceDll([string]$Source, [string]$Client) {
    $target = Join-Path $Client 'GCloudVoice.dll'
    $backup = Join-Path $Client 'roe-join-backup'
    New-Item -ItemType Directory -Force -Path $backup | Out-Null
    $temp = "$target.roe-join-tmp"
    [IO.File]::Copy($Source, $temp, $true)
    [IO.File]::Replace($temp, $target, (Join-Path $backup 'GCloudVoice.dll'))
}
$client = 'C:\Program Files (x86)\Steam\steamapps\common\Ring of Elysium'
Write-Output "probe-dll-copy ($client)"
