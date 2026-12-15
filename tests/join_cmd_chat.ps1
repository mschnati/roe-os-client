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
Check 'removed' ((Remove-ChatMarker $game 0 @($game)) -and -not (Test-Path -LiteralPath $marker) -and (Records) -eq 0 -and (Test-Path -LiteralPath (Join-Path $game 'FileDriven')))

# One there before (the old local launcher's) is not ours: it stays.
[IO.File]::WriteAllText($marker, '')
Check 'there before: not ours' (-not (Add-ChatMarker $game) -and (Records) -eq 0)
Remove-AllChatMarkers
Check 'there before: stays' (Test-Path -LiteralPath $marker)
Remove-Item -LiteralPath $marker

# A crash: the next start takes it as ours again and removes it.
Check 'crash: made' ([bool](Add-ChatMarker $game))
Check 'crash: ours at the next start' ([bool](Add-ChatMarker $game))
Remove-AllChatMarkers
Check 'crash: removed at start' (-not (Test-Path -LiteralPath $marker) -and (Records) -eq 0)

# No FileDriven folder: made.
Remove-Item -LiteralPath (Join-Path $game 'FileDriven') -Recurse
Check 'folder made' ((Add-ChatMarker $game) -and (Test-Path -LiteralPath $marker -PathType Leaf))
Remove-ChatMarker $game 0 @($game) | Out-Null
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
Check 'start: no marker for a player' (-not $g.ChatOn -and -not $global:SawMarker -and -not (Test-Path -LiteralPath $marker) -and (Records) -eq 0)
[IO.File]::WriteAllText($marker, '')
$said = (Start-Game $game '7' '127.0.0.1' $null 6>&1 | Out-String)
Check 'start: a player''s marker removed first' (-not $global:SawMarker -and -not (Test-Path -LiteralPath $marker) -and $said -like "*In-game chat: removed $marker*" -and (Records) -eq 0)
# Clear-ChatMarker: the main folder's and XVersion's, whoever made them, started from either; ours: the record too.
$xversion = Join-Path $game 'XVersion'
$other = Join-Path $xversion 'FileDriven\_GM_CONTROL_'
[void](New-Item -ItemType Directory -Force -Path (Split-Path -Parent $other))
foreach ($client in @($game, $xversion)) {
    [IO.File]::WriteAllText($marker, ''); [IO.File]::WriteAllText($other, '')
    $said = (Clear-ChatMarker $client 6>&1 | Out-String)
    Check "clear from $(Split-Path -Leaf $client): both" (-not (Test-Path -LiteralPath $marker) -and -not (Test-Path -LiteralPath $other) -and ([regex]::Matches($said, 'In-game chat: removed')).Count -eq 2)
}
[void](Add-ChatMarker $game)
Clear-ChatMarker $game 6>$null
Check 'clear: ours and its record' (-not (Test-Path -LiteralPath $marker) -and (Records) -eq 0)
Check 'clear: none there, nothing said' (-not (Clear-ChatMarker $game 6>&1 | Out-String).Trim())
# In use (cannot be removed): a warning, it stays, the game starts.
[IO.File]::WriteAllText($marker, '')
$held = [IO.File]::Open($marker, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::None)
try { $said = (Clear-ChatMarker $game 6>&1 | Out-String) } finally { $held.Dispose() }
Check 'clear: in use, warned' ($said -like '*In-game chat: could not remove*' -and (Test-Path -LiteralPath $marker))
Remove-Item -LiteralPath $marker
# Started from XVersion: the game reads the main folder's marker, so ours goes there and into XVersion;
# both removed after the game, one there before in the main folder stays.
[IO.File]::WriteAllText((Join-Path $xversion 'Europa_Client.exe'), 'not the game')
$ours = @(Add-ChatMarker $xversion)
Check 'xversion: both made' ($ours.Count -eq 2 -and (Test-Path -LiteralPath $marker -PathType Leaf) -and (Test-Path -LiteralPath $other -PathType Leaf) -and (Records) -eq 2)
Check 'xversion: both removed' ((Remove-ChatMarker $xversion 0 $ours) -and -not (Test-Path -LiteralPath $marker) -and -not (Test-Path -LiteralPath $other) -and (Records) -eq 0)
[IO.File]::WriteAllText($marker, '')
$ours = @(Add-ChatMarker $xversion)
Check 'xversion: main there before stays' ($ours.Count -eq 1 -and $ours[0] -eq $xversion -and (Remove-ChatMarker $xversion 0 $ours) -and (Test-Path -LiteralPath $marker) -and -not (Test-Path -LiteralPath $other))
Remove-Item -LiteralPath $marker
[void](Add-ChatMarker $xversion)
Remove-AllChatMarkers
Check 'xversion: crash removed at start' (-not (Test-Path -LiteralPath $marker) -and -not (Test-Path -LiteralPath $other) -and (Records) -eq 0)
# A record of the version before (XVersion only): its marker removed at start.
[IO.File]::WriteAllText($other, '')
[void](New-Item -ItemType Directory -Force -Path $chatMarkers)
[IO.File]::WriteAllText((Get-ChatMarkerRecord $xversion), $xversion)
Remove-AllChatMarkers
Check 'xversion: old record removed' (-not (Test-Path -LiteralPath $other) -and (Records) -eq 0)
$x = Start-Game $xversion '7' '127.0.0.1' $null -Chat $true 6>$null
Check 'xversion start: main marker while the game runs' (@($x.ChatOn).Count -eq 2 -and $global:SawMarker)
Remove-ChatMarker $xversion 15 $x.ChatOn | Out-Null
Check 'xversion start: removed after the game' (-not (Test-Path -LiteralPath $marker) -and -not (Test-Path -LiteralPath $other) -and (Records) -eq 0)
Remove-Item -LiteralPath $xversion -Recurse
$g = Start-Game $game '7' '127.0.0.1' $null -Chat $true 6>$null
Check 'start: marker while the game runs' ($g.ChatOn -and $global:SawMarker -and -not $g.VoiceOn)
Remove-ChatMarker $game 15 $g.ChatOn | Out-Null
Check 'start: removed after the game' (-not (Test-Path -LiteralPath $marker) -and (Records) -eq 0)
$global:StartFails = $true
$stop = ''
try { Start-Game $game '7' '127.0.0.1' $null -Chat $true 6>$null | Out-Null } catch { $stop = $_.Exception.Message }
Check 'start fails: removed' ($stop -eq 'no game' -and -not (Test-Path -LiteralPath $marker) -and (Records) -eq 0)

# GMCHAT (Test-GameChat): only OK on gives the marker; OK off, an older server's INVALID, no answer, an error: none.
function Invoke-Account([string]$Ip, [string]$Folder, [string]$Line) {
    $global:Asked = $Line
    if ($global:Reply -eq 'throw') { throw 'gone' }
    return $global:Reply
}
$global:Reply = 'OK on'
Check 'gmchat: on' ((Test-GameChat '127.0.0.1' $Base ('a' * 64)) -and $global:Asked -ceq ('GMCHAT ' + ('a' * 64)))
$off = $true
foreach ($r in @('OK off', 'INVALID', 'DENIED', $null, 'throw', 'ok on')) { $global:Reply = $r; if (Test-GameChat '127.0.0.1' $Base ('a' * 64)) { $off = $false } }
Check 'gmchat: anything else off' $off
$global:Asked = ''
Check 'gmchat: no key, not asked' (-not (Test-GameChat '127.0.0.1' $Base '') -and -not $global:Asked)
# Connect-Account: Chat from GMCHAT with the logged in account's key; none without an account service.
function Invoke-Login { return [pscustomobject]@{ Uid = '9'; Name = 'Anna'; Token = ('b' * 64) } }
$global:Reply = 'OK on'
$c = Connect-Account '127.0.0.1' $Base $null $null ''
Check 'connect: a GM gets the chat' ($c.Chat -and $c.Uid -eq '9' -and $global:Asked -ceq ('GMCHAT ' + ('b' * 64)))
$global:Reply = 'OK off'
Check 'connect: a player does not' (-not (Connect-Account '127.0.0.1' $Base $null $null '').Chat)
