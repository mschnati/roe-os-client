# join-roe-os.cmd's chat marker (FileDriven\_GM_CONTROL_, the client's chat gate) against fake folders
# test_join.py made in Base: parses Source (a join-roe-os.cmd copied to a .ps1), loads its top-level
# functions and prints OK or FAIL lines.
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
$chatMarkers = Join-Path $Base 'config\chat-marker'
$lobbyPort = 1
$game = Join-Path $Base 'game'
$marker = Join-Path $game 'FileDriven\_GM_CONTROL_'
function Check([string]$Name, [bool]$Ok) { if ($Ok) { "OK $Name" } else { "FAIL $Name" } }
function Records { return @(Get-ChildItem -LiteralPath $chatMarkers -File -ErrorAction SilentlyContinue).Count }

Check 'made' ((Add-ChatMarker $game) -and (Test-Path -LiteralPath $marker -PathType Leaf) -and (Get-Item -LiteralPath $marker).Length -eq 0 -and (Records) -eq 1)
Check 'removed' ((Remove-ChatMarker $game 0 $true) -and -not (Test-Path -LiteralPath $marker) -and (Records) -eq 0 -and (Test-Path -LiteralPath (Join-Path $game 'FileDriven')))

# One there before (the old local launcher's) is not ours: it stays.
[IO.File]::WriteAllText($marker, '')
Check 'there before: not ours' (-not (Add-ChatMarker $game) -and (Records) -eq 0)
Remove-AllChatMarkers
Check 'there before: stays' (Test-Path -LiteralPath $marker)
Remove-Item -LiteralPath $marker

# A crash: the next start takes it as ours again and removes it.
Check 'crash: made' (Add-ChatMarker $game)
Check 'crash: ours at the next start' (Add-ChatMarker $game)
Remove-AllChatMarkers
Check 'crash: removed at start' (-not (Test-Path -LiteralPath $marker) -and (Records) -eq 0)

# No FileDriven folder: made.
Remove-Item -LiteralPath (Join-Path $game 'FileDriven') -Recurse
Check 'folder made' ((Add-ChatMarker $game) -and (Test-Path -LiteralPath $marker -PathType Leaf))
Remove-ChatMarker $game 0 $true | Out-Null
Remove-Item -LiteralPath (Join-Path $game 'FileDriven') -Recurse

# Cannot be made (FileDriven a file here): a line, no record, the game starts anyway.
[IO.File]::WriteAllText((Join-Path $game 'FileDriven'), 'x')
$said = (Add-ChatMarker $game 6>&1 | Out-String)
Check 'cannot make: false' ($said -like '*In-game chat: could not create*' -and (Records) -eq 0)
Remove-Item -LiteralPath (Join-Path $game 'FileDriven')
[void](New-Item -ItemType Directory -Path (Join-Path $game 'FileDriven'))

# Start-Game with the game replaced: the marker in, ChatOn; a failed start removes it again.
function Start-Process { param($FilePath, $WorkingDirectory, [switch]$PassThru, $ArgumentList)
    if ($global:StartFails) { throw 'no game' }
    $global:SawMarker = Test-Path -LiteralPath $marker
    return [pscustomobject]@{ Id = 1 }
}
$global:StartFails = $false
$g = Start-Game $game '7' '127.0.0.1' $null 6>$null
Check 'start: marker while the game runs' ($g.ChatOn -and $global:SawMarker -and -not $g.VoiceOn)
Remove-ChatMarker $game 15 $g.ChatOn | Out-Null
Check 'start: removed after the game' (-not (Test-Path -LiteralPath $marker) -and (Records) -eq 0)
$global:StartFails = $true
$stop = ''
try { Start-Game $game '7' '127.0.0.1' $null 6>$null | Out-Null } catch { $stop = $_.Exception.Message }
Check 'start fails: removed' ($stop -eq 'no game' -and -not (Test-Path -LiteralPath $marker) -and (Records) -eq 0)
