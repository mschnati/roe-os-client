<# : batch part (probe steam-config): the launch of the av-friendly join.cmd, the PowerShell part holds the pattern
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
# join.cmd's Start through Steam: Steam closed, LaunchOptions written into localconfig.vdf.
function Set-SteamLaunch([string]$Steam, [string]$Line) {
    $exe = Join-Path $Steam 'steam.exe'
    Start-Process -FilePath $exe -ArgumentList '-shutdown'
    $path = Join-Path $Steam 'userdata\1\config\localconfig.vdf'
    $text = [IO.File]::ReadAllText($path)
    Copy-Item -LiteralPath $path -Destination "$path.roe-join.bak"
    $text = $text.Replace('"755790"', "`"755790`"`n{`n`"LaunchOptions`"`t`t`"$Line`"")
    [IO.File]::WriteAllText($path, $text)
    $steamPath = (Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -Name SteamPath -ErrorAction SilentlyContinue).SteamPath
    Start-Process -FilePath 'steam://open/main'
}
Write-Output 'probe-steam-config'
