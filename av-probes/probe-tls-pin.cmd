<# : batch part (probe tls-pin): the launch of the av-friendly join.cmd, the PowerShell part holds the pattern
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
# join.cmd's account service: TCP and TLS with its own certificate check (the remembered pin).
function Send-Line([string]$Ip, [int]$Port, [string]$Line, [string]$Pin) {
    $tcp = New-Object Net.Sockets.TcpClient
    $tcp.Connect($Ip, $Port)
    $check = { param($sender, $certificate, $chain, $errors) return $certificate.GetCertHashString() -eq $Pin }
    $ssl = New-Object Net.Security.SslStream($tcp.GetStream(), $false, [Net.Security.RemoteCertificateValidationCallback]$check)
    $ssl.AuthenticateAsClient('roe')
    $writer = New-Object IO.StreamWriter($ssl)
    $writer.WriteLine($Line)
    $writer.Flush()
    return (New-Object IO.StreamReader($ssl)).ReadLine()
}
Write-Output 'probe-tls-pin'
