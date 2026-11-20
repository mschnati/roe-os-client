<# : batch part (probe dllimport): the launch of the av-friendly join.cmd, the PowerShell part holds the pattern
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
# join.cmd's window (main and av-friendly): Add-Type with DllImport to hide the console window.
function Hide-ConsoleWindow {
    Add-Type -Namespace RoeJoin -Name ConsoleWindow -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr window, int command);
[DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr window, uint relation);
'@
    [void][RoeJoin.ConsoleWindow]::ShowWindow([RoeJoin.ConsoleWindow]::GetConsoleWindow(), 0)
}
Write-Output 'probe-dllimport'
