<# : batch part (probe firewall): the launch of the av-friendly join.cmd, the PowerShell part holds the pattern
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
# join.cmd's firewall step: block rules for the game's programs, other programs' block rules removed.
function Set-Rules([string]$Program, [string[]]$Ranges, [string[]]$Old) {
    New-NetFirewallRule -Name 'ROE2022-join-probe-0' -DisplayName 'ROE2022-join-probe-0' -Group 'ROE2022-join-probe' -Description 'servers 192.0.2.1' `
        -Direction Outbound -Action Block -Program $Program -RemoteAddress $Ranges -Profile Any -Enabled True | Out-Null
    foreach ($name in $Old) { Remove-NetFirewallRule -Name $name -ErrorAction SilentlyContinue }
    Get-NetFirewallRule -Group 'ROE2022-*' -PolicyStore ActiveStore -ErrorAction SilentlyContinue | Out-Null
    Get-NetTCPConnection -OwningProcess $PID -ErrorAction SilentlyContinue | Out-Null
}
Write-Output 'probe-firewall'
