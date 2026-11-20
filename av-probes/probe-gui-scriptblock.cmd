<# : batch part (probe gui-scriptblock): the launch of the av-friendly join.cmd, the PowerShell part holds the pattern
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
# join.cmd's window on main: its own text read, parsed and run again with ScriptBlock::Create.
function Import-OwnCode([string]$Path) {
    $ast = [Management.Automation.Language.Parser]::ParseInput([IO.File]::ReadAllText($Path), [ref]$null, [ref]$null)
    $code = @($ast.EndBlock.Statements | ForEach-Object { $_.Extent.Text }) -join "`n"
    . ([ScriptBlock]::Create($code))
}
Write-Output 'probe-gui-scriptblock'
