# av-variants/6-window-only.cmd (Source, copied to a .ps1) with 6-console-only.cmd in Base: the window's
# code is both files' functions, this thread gets the console file's, the window parses, the worker
# runs work from both files. No window shown. Prints OK or FAIL lines.
param([string]$Source, [string]$Base)
$ErrorActionPreference = 'Stop'
$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($Source, [ref]$tokens, [ref]$errors)
if ($errors.Count) { foreach ($e in $errors) { "FAIL parse: $e" }; exit 2 }
'OK parse'
foreach ($f in @($ast.EndBlock.Statements | Where-Object { $_ -is [System.Management.Automation.Language.FunctionDefinitionAst] })) {
    . ([ScriptBlock]::Create($f.Extent.Text))
}
function Check([string]$Name, [bool]$Ok) { if ($Ok) { "OK $Name" } else { "FAIL $Name" } }
$env:ROE_JOIN_SELF = $Source
$env:ROE_JOIN_CODE = Join-Path $Base '6-console-only.cmd'
$env:APPDATA = $Base
Check 'own part only' (-not (Get-Command Read-Settings -ErrorAction SilentlyContinue) -and (Get-Command Start-Gui) -and (Get-Command Get-WindowCode))
$code = Get-WindowCode
Check 'window code' ($code -match 'function Invoke-Login' -and $code -match 'function Start-Gui' -and $code -match '\$expectedSha = ' -and
    $code -notmatch 'Ring of Elysium 2022: join a server''' -and $code.LastIndexOf('function Write-Host {') -gt $code.IndexOf('function Start-Gui'))
. ([ScriptBlock]::Create((Get-JoinCode $env:ROE_JOIN_CODE)))
Check 'console functions here' ((Get-Command Read-Settings) -and (Get-Command Connect-Server) -and (Get-Command Invoke-Elevated) -and $joinVersion -and
    (Get-JoinCodePath) -eq $env:ROE_JOIN_CODE)
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
$window = [Windows.Markup.XamlReader]::Parse((Get-GuiXaml))
$missing = @(Get-GuiControlNames | Where-Object { $null -eq $window.FindName($_) })
Check 'window parses' (-not $missing.Count)
$sync = [hashtable]::Synchronized(@{ Events = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]' })
$worker = New-Worker $code
function Invoke-InWorker([string]$Command, [hashtable]$Arguments) {
    $worker.Commands.Clear()
    [void]$worker.AddCommand('Invoke-Work').AddParameter('Command', $Command).AddParameter('Arguments', $Arguments).Invoke()
    $item = $null
    $deadline = (Get-Date).AddSeconds(20)
    while ((Get-Date) -lt $deadline) {
        if ($sync.Events.TryDequeue([ref]$item) -and $item.Kind -eq 'done') { return $item.Data }
        Start-Sleep -Milliseconds 20
    }
    return $null
}
$done = Invoke-InWorker 'Get-Command' @{ Name = @('Invoke-PlayJob', 'Invoke-ServerJob', 'Connect-Server', 'Install-Voice', 'Update-Firewall') }
Check 'worker has both' ($done.Ok -and @($done.Result).Count -eq 5)
$done = Invoke-InWorker 'Get-JoinCodePath' @{}
Check 'worker: firewall step from the console file' ($done.Ok -and $done.Result -eq $env:ROE_JOIN_CODE)
$done = Invoke-InWorker 'Save-JoinSettings' @{ Client = 'C:\Game'; Firewall = $false; Voice = $true; VoiceDll = $null; Servers = @() }
Check 'worker: settings' ($done.Ok -and (Read-Settings).client -eq 'C:\Game')
