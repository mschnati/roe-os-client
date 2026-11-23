<# : batch part: opens the window below; its functions come from 6-console-only.cmd next to it
@echo off
setlocal DisableDelayedExpansion
set "ROE_JOIN_SELF=%~f0"
set "ROE_JOIN_ARGS=%*"
set "ROE_JOIN_WINDOW=1"
set "ROE_JOIN_CODE=%~dp06-console-only.cmd"
if not exist "%ROE_JOIN_CODE%" goto :no_console
rem PowerShell runs a script file only when it ends in .ps1: this file's text as one in
rem %APPDATA%\roe-join (type, not copy: copy would take a download's mark along, and PowerShell
rem would refuse it). The script removes older ones.
if not exist "%APPDATA%\roe-join\" mkdir "%APPDATA%\roe-join"
set "ROE_JOIN_PS1=%APPDATA%\roe-join\run-%RANDOM%%TIME:~-2%%RANDOM%.ps1"
type "%~f0" > "%ROE_JOIN_PS1%" || goto :no_script
start "" /min powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%ROE_JOIN_PS1%"
exit /b 0
:no_console
echo 6-console-only.cmd is missing next to 6-window-only.cmd ("%~dp0"): download both into one folder.
pause
exit /b 1
:no_script
echo join-roe-os.cmd could not write its script into "%APPDATA%\roe-join".
pause
exit /b 1
#>
# av-variants/6-window-only.cmd: made from join-roe-os.cmd by tools/make_av_variants.py (av-variants/README.md says how it differs).

# Join a Ring of Elysium 2022 server (roe_server) as a player.
#
# This one file is all a player needs besides the game. Double-click it: a window opens with the
# servers (on the first start roe-os.de, "Add server..." for another one) and who plays where on
# the selected one; the accounts on that server ("Create a new account" makes one); the game
# folder (the Ring of Elysium folder, with a DirectX 12 box for its XVersion folder); voice chat;
# and Play. Under "Advanced": the firewall rules (on, off, reset, show), the account backup
# (export, import) and the log; for an account with GM rights on the selected server (ROLE) also
# "Open the admin page" (for others it is not shown; the server checks the rights again).
#
# In a command prompt it is the console version: join-roe-os.cmd with the arguments below, or typed
# without any, works in the prompt. join-roe-os.cmd --console forces the console (for example from
# PowerShell, whose .\join-roe-os.cmd counts as a double-click), join-roe-os.cmd --window the window. Both run
# the same functions below and share the settings, accounts and keys (%APPDATA%\roe-join.json,
# %APPDATA%\roe-join\).
#
# The window asks join-roe-os.cmd's questions as dialogs and shows its messages in the status line. The
# network, the firewall step (with the Windows administrator prompt) and the wait for the game run
# in a background runspace, so the window never freezes. What happened is in
# %APPDATA%\roe-join\gui.log ("Open the log", or "Details"). Windows PowerShell 5.1 and .NET
# Framework (WPF) only, as on every Windows 10 and 11.
#
# The console asks for
#   - the game folder (the last one is the default),
#   - the server (arrow keys and Enter; the servers joined before by name and address, the most
#     recently used on top, on the first start roe-os.de; the last entry asks for another address),
#   - the account to play with (arrow keys and Enter; the most recently used on top, the last
#     entry creates a new one),
# then keeps the game from reaching anything but the servers joined so far and the addresses
# each server names for its matches (Windows Firewall, asks for administrator approval only
# when the allowed addresses change), logs in to the server and starts the game. Answers are remembered in %APPDATA%\roe-join.json (the servers with their name and last use
# in "servers"). join-roe-os.cmd -Server <address> joins that server without the menu.
#
# Accounts: a new account gets a secret key from the server. The keys are kept with each
# account's current name in %APPDATA%\roe-join\<server>\accounts.json; copy that folder to play
# with the same accounts on another computer. With first-login on, the server names a new
# account (newaccount and 4 digits, for example newaccount1234) and the game asks for the real
# name; otherwise join-roe-os.cmd asks for it. join-roe-os.cmd -Name <name> picks the saved account of that
# name, or claims the name for a new one, without the menu. The server's certificate is
# remembered on first contact (server.pin there) and a different one is refused.
#
# The firewall rules are optional (asked once). From a command prompt:
#   join-roe-os.cmd firewall          shows the rules, the trusted servers, whether Windows applies them
#                              and where a running game is connected
#   join-roe-os.cmd firewall on|off   rules from the next join on, or none (removes this folder's rules)
#   join-roe-os.cmd firewall reset    removes the rules of every game folder and forgets the servers;
#                              the next join trusts only its own server
# After the step join-roe-os.cmd checks that the rules apply and that no block rule of another program
# names the game (those are removed with the step). When something is wrong (the prompt declined
# or never shown, the step failed, a policy rule) it says what to do and asks before the game
# starts. Run as administrator, it sets the rules without a prompt.
#
# Voice chat (on by default, asked once; join-roe-os.cmd voice on|off changes it): our GCloudVoice.dll
# replaces the game's while the game runs. It comes from voice\ next to this file, or from the
# folder the player gave (asked when it is missing and by join-roe-os.cmd voice on; saved as voice_dll,
# then used without asking). The original is kept with its hash in
# %APPDATA%\roe-join\voice-backup\ and put back when the game exits, or at the next start after a
# crash or a closed window.
#
# Game files: before a join, join-roe-os.cmd checks the files other launchers and lobby patchers change
# (the .sfc archives they append to, the lobby caches, GCloudVoice.dll) against the Steam install
# and looks for files a clean install does not have (proxy DLLs such as dinput8.dll, data_exp.vfs).
# When one differs it says which and how to repair it (Steam's Verify integrity of game files),
# and starts the game only when the player chooses to start anyway. The hashes are kept by size
# and write time in %APPDATA%\roe-join\file-check.json, so only the first start hashes the files.
# join-roe-os.cmd --skip-file-check leaves the check out.
#
# The server can name the oldest version of this script it takes (VERSION); an older one stops
# before the game starts and says where to get the new one.
#
# GM accounts: join-roe-os.cmd admin (with -Server and -Name as for a join) opens the server's admin page in
# the browser with a one-time login link (ROLE, then WEB; the server sends the page's address or
# it is https://admin.<the server's domain>). Other accounts are told they have no GM rights.
#
# Account backup: join-roe-os.cmd export [FILE] writes every server's accounts (their keys), certificate
# pin and name into one file (default roe-join-accounts.json here); join-roe-os.cmd import FILE merges
# one into this computer. join-roe-os.py reads and writes the same file (--export, --import).
#
# Nothing else in the game folder is changed.

# The administrator step of the firewall rules: join-roe-os.cmd starts this file (a .ps1 copy of it) as
# administrator with -FirewallStep and a file that names the rules to create and remove.
# === The window ===============================================================================
# join-roe-os.cmd without arguments (a double-click) or with --window. The functions above do the work;
# the ones below add only the window.

# The code both runspaces of the window load: this file's settings, constants and functions
# (without its main part), then Write-GuiHost and Read-GuiAnswer as Write-Host and Ask, so the
# console's output and questions go to the window.
function Get-JoinCode([string]$Path) {
    $tokens = $null; $errors = $null
    $ast = [Management.Automation.Language.Parser]::ParseInput([IO.File]::ReadAllText($Path), [ref]$tokens, [ref]$errors)
    if ($errors.Count) { throw "$(Split-Path -Leaf $Path) is damaged (line $($errors[0].Extent.StartLineNumber): $($errors[0].Message)). Download it again." }
    $parts = @()
    foreach ($statement in $ast.EndBlock.Statements) {
        if ($statement -is [Management.Automation.Language.FunctionDefinitionAst] -or $statement -is [Management.Automation.Language.AssignmentStatementAst]) { $parts += $statement.Extent.Text }
    }
    $parts += "function Write-Host {$(${function:Write-GuiHost})}"
    $parts += "function Ask {$(${function:Read-GuiAnswer})}"
    return $parts -join "`n"
}

# --- Between the worker and the window -------------------------------------------------------
# The worker never touches the window: it puts events into $sync.Events (line, ask, stats, game,
# done) and the window takes them out ten times a second.
function Send-GuiEvent([string]$Kind, $Data) { $sync.Events.Enqueue([pscustomobject]@{ Kind = $Kind; Data = $Data }) }
# Write-Host in the window: a line in the status, the details and the log (yellow and red ones as warnings).
function Write-GuiHost {
    param([Parameter(Position = 0, ValueFromRemainingArguments = $true)][object[]]$Object, [object]$ForegroundColor, [object]$BackgroundColor, [switch]$NoNewline, [object]$Separator)
    $text = "$(@($Object) -join ' ')".Trim()
    if (-not $text) { return }
    $level = if ("$ForegroundColor" -in @('Red', 'Yellow')) { 'warn' } else { 'info' }
    Send-GuiEvent 'line' ([pscustomobject]@{ Text = $text; Level = $level })
}
# Ask in the window: a dialog, which the worker waits for. Cancel stops the step.
function Read-GuiAnswer {
    param([string]$Question, [string]$Default)
    $request = [pscustomobject]@{ Question = $Question; Default = $Default; Answer = $null; Cancelled = $false; Done = (New-Object Threading.ManualResetEventSlim $false) }
    Send-GuiEvent 'ask' $request
    $request.Done.Wait()
    if ($request.Cancelled) { throw 'Cancelled.' }
    $answer = "$($request.Answer)".Trim().Trim('"')
    if (-not $answer) { return $Default }
    return $answer
}
function Get-ErrorMessage($Record) {
    $exception = if ($Record -is [Management.Automation.ErrorRecord]) { $Record.Exception } else { $Record }
    while ($exception -is [Management.Automation.MethodInvocationException] -and $exception.InnerException) { $exception = $exception.InnerException }
    return "$($exception.Message)"
}
# Runs one piece of work in the worker and reports it (done: Ok, Result, Message, Details).
# Event: 'done' for the worker, 'side-done' for the side worker (the admin page).
function Invoke-Work([string]$Command, [hashtable]$Arguments, [string]$Event = 'done') {
    $done = [pscustomobject]@{ Ok = $true; Result = $null; Message = ''; Details = '' }
    try { $done.Result = & $Command @Arguments }
    catch { $done.Ok = $false; $done.Message = Get-ErrorMessage $_; $done.Details = "$($_ | Out-String)$($_.ScriptStackTrace)".Trim() }
    Send-GuiEvent $Event $done
}

# --- Work in the background --------------------------------------------------------------------
# The selected server: its name, version and who plays where; refreshes the names of its saved
# accounts (renamed in the game) and their roles (Roles: key -> admin, gm or player, ROLE).
function Invoke-ServerJob([string]$Server) {
    $ips = Resolve-ServerIps (Get-ServerHost $Server)
    $folder = Get-AccountFolder $Server
    $contact = Connect-Server $ips[0] $folder $ips $false
    $roles = @{}
    if ($contact.Info -match '^OK ' -and -not $contact.TooOld) {
        $accounts = Read-Accounts $folder
        if ($accounts.Count -and (Update-AccountNames $ips[0] $folder $accounts)) { Save-Accounts $folder $accounts | Out-Null }
        foreach ($a in @($accounts | Where-Object { $_.token })) {
            $role = ''
            try { $role = Get-AccountRole (Invoke-Account $ips[0] $folder "ROLE $($a.token)") } catch { }
            if ($role) { $roles[$a.token] = $role }
        }
    }
    return [pscustomobject]@{ Server = $Server; Contact = $contact; Roles = $roles }
}
# The region table again (Update-GuiStats): the server's STATS as Format-Stats shows it.
function Invoke-StatsJob([string]$Server) {
    $ip = (Resolve-ServerIps (Get-ServerHost $Server))[0]
    return [pscustomobject]@{ Server = $Server; Regions = (Format-Stats (Get-ServerStats $ip (Get-AccountFolder $Server))) }
}
# Advanced > Open the admin page: the login link of the account (Token) in the browser.
function Invoke-AdminJob([string]$Server, [string]$Token) {
    $hostName = Get-ServerHost $Server
    $ip = (Resolve-ServerIps $hostName)[0]
    $folder = Get-AccountFolder $Server
    $link = Request-AdminLink $ip $folder $hostName ([pscustomobject]@{ token = $Token })
    if ($link.Problem) { throw $link.Problem }
    Start-Process $link.Url
    return $link.Url
}
# A game folder as the window shows it: the Ring of Elysium folder (Base) and whether it is its
# XVersion folder (Dx12). A saved or picked XVersion folder is its parent with DirectX 12.
function Split-GameFolder([string]$Folder) {
    $trimmed = "$Folder".TrimEnd('\', '/')
    if ($trimmed -and [IO.Path]::GetFileName($trimmed) -eq 'XVersion') {
        $parent = Split-Path -Parent $trimmed
        if ($parent) { return [pscustomobject]@{ Base = $parent; Dx12 = $true } }
    }
    return [pscustomobject]@{ Base = $trimmed; Dx12 = $false }
}
# The folder the game starts from (Folder, '' when it has no Europa_Client.exe) and what is
# missing (Problem): the XVersion folder with DirectX 12, the folder itself without.
function Get-GameFolderChoice([string]$Base, [bool]$Dx12) {
    $result = [pscustomobject]@{ Folder = ''; Problem = '' }
    if (-not $Base) { $result.Problem = 'Choose the Ring of Elysium folder with Browse...'; return $result }
    $folder = if ($Dx12) { Join-Path $Base 'XVersion' } else { $Base }
    if (Test-Client $folder) { $result.Folder = $folder; return $result }
    if ($Dx12) {
        $result.Problem = "No DirectX 12 version found in ${Base} (no XVersion\Europa_Client.exe): uncheck DirectX 12."
    } elseif (Test-Client (Join-Path $Base 'XVersion')) {
        $result.Problem = "No DirectX 11 version found in ${Base} (no Europa_Client.exe): tick DirectX 12 to play its XVersion folder."
    } else {
        $result.Problem = "No Europa_Client.exe in ${Base}: choose the Ring of Elysium folder (usually C:\Program Files (x86)\Steam\steamapps\common\Ring of Elysium)."
    }
    return $result
}
# Whether the admin page's part shows for an account (Entry) of the server: only with GM rights
# there, as a GM or an admin (Roles from Invoke-ServerJob of that server).
function Test-ShowAdmin($Roles, $Entry) {
    return [bool]($Roles -and $Entry -and $Entry.token -and ($Roles[$Entry.token] -eq 'gm' -or $Roles[$Entry.token] -eq 'admin'))
}
# Play: the same steps as the console's main part, with the window's answers. Token and AccountName:
# the saved account (New: a new one); UseVoice false: no voice chat this time. Returns once the
# game has exited and the original voice DLL is back.
function Invoke-PlayJob([string]$Client, [string]$Server, [string]$Token, [string]$AccountName, [bool]$New, [bool]$UseVoice) {
    $settings = Read-Settings
    $client = Get-GameFolder $Client
    Confirm-GameFiles $client $false
    $hostName = Get-ServerHost $Server
    $firewall = $settings.firewall
    $voice = $settings.voice
    $voiceDll = $settings.voice_dll
    $serverList = Add-ServerUse @(Get-OfferedServers $settings) $Server
    $save = { Save-JoinSettings $client $firewall $voice $voiceDll $serverList }
    $voicePick = $null
    if ($UseVoice) {
        $choice = Get-VoiceChoice $true $voiceDll $client ''
        $voiceDll = $choice.Dll
        $voicePick = $choice.Pick
    }
    & $save
    $serverIps = Resolve-ServerIps $hostName
    $serverIp = $serverIps[0]
    Write-Host "Contacting $serverIp ..."
    $folder = Get-AccountFolder $Server
    $contact = Connect-Server $serverIp $folder $serverIps $true
    if ($contact.Info -match '^OK ' -and (Set-ServerName $serverList $Server $contact.Name)) { & $save }
    if ($contact.TooOld) { throw $contact.TooOld }
    if ($contact.Notice) { Write-Host $contact.Notice -ForegroundColor Yellow }
    if ($contact.Regions) { Send-GuiEvent 'stats' ($contact.Regions -replace ' \| ', "`n") }
    $rules = Update-Firewall $client $serverList $Server $serverIps $contact.Listed ([bool]$firewall)
    if ($rules.Check) { Confirm-GuiFirewall $client $rules }
    & $save
    $accounts = Read-Accounts $folder
    $entry = $null
    if (-not $New) {
        $entry = @($accounts | Where-Object { if ($Token) { $_.token -ceq $Token } else { -not $_.token -and $_.name -eq $AccountName } })[0]
        if (-not $entry) { throw "The account $AccountName is no longer saved for this server. Pick another one or create a new account." }
    }
    $login = Connect-Account $serverIp $folder $accounts $entry ''
    & $save
    if ($login.Accounts) {
        $info = $null
        try { $info = Invoke-Account $serverIp $folder 'INFO' } catch { }
        $stats = $null
        try { $stats = Get-ServerStats $serverIp $folder } catch { }
        if ($info -match '^OK ') { Send-GuiEvent 'stats' ((Format-ServerNow $info $stats) -replace ' \| ', "`n") }
    }
    $game = Start-Game $client $login.Uid $serverIp $voicePick
    Send-GuiEvent 'game' $game.VoiceOn
    try {
        # While the game runs: the server's numbers every 30 s.
        while (-not $game.Process.WaitForExit(30000)) {
            if (-not $login.Accounts) { continue }
            $info = $null
            try { $info = Invoke-Account $serverIp $folder 'INFO' } catch { }
            $stats = $null
            try { $stats = Get-ServerStats $serverIp $folder } catch { }
            if ($info -match '^OK ') { Send-GuiEvent 'stats' ("[{0:HH:mm}] {1}" -f (Get-Date), ((Format-ServerNow $info $stats) -replace ' \| ', "`n")) }
        }
    } finally {
        if ($game.VoiceOn) { Restore-Voice $client 15 | Out-Null }
    }
    return $login.Name
}
# What went wrong with the firewall rules and what to do, as lines for the window.
function Get-GuiFirewallText([string[]]$Problems, [string]$Note, $Blocking, [bool]$Admin) {
    $lines = @()
    if ($Note) { $lines += "The firewall rules could not be set. $Note" }
    else { $lines += 'The firewall rules are not as they should be, so the game may not reach the server.' }
    foreach ($problem in @($Problems | Select-Object -First 5)) { $lines += "- $problem" }
    if ($Problems.Count -gt 5) { $lines += "- and $($Problems.Count - 5) more (Advanced > Show the rules)" }
    if (@($Blocking | Where-Object { $_ -and -not $_.Local }).Count) {
        $lines += 'Remove or turn off the rules of the policy or security product where they come from (or ask who manages this PC).'
    }
    if ($Admin) { $lines += 'join-roe-os.cmd already runs as administrator: the details show the error.' }
    else { $lines += 'Right-click join-roe-os.cmd > Run as administrator (on a standard Windows account this needs an administrator''s password).' }
    $lines += 'Or turn the firewall rules off under Advanced (then the game can reach the internet).'
    return $lines
}
# After the firewall step: when the rules are not right, says so and asks whether to start anyway.
function Confirm-GuiFirewall([string]$Client, $Rules) {
    $check = Get-FirewallCheck $Client $Rules.Programs $Rules.Check.Wanted $Rules.Check.RulesOn
    $problems = @($check.Problems)
    if (-not $problems.Count) { return }
    foreach ($line in (Get-GuiFirewallText $problems (Get-ElevationNote $Rules.Check.Step) $check.Blocking (Test-Administrator))) { Write-Host $line -ForegroundColor Yellow }
    if ((Ask 'Start the game anyway? (y/n)' 'n') -notmatch '^[yY]') { throw 'Cancelled: the firewall rules are not in place.' }
}
# The server line under the server list: Text and Level (info, warn, error).
function Get-ServerInfoText($Contact) {
    if (-not $Contact.Info) { return [pscustomobject]@{ Text = 'No answer from the account service: the server may be down, or it has no accounts (then it takes a plain name).'; Level = 'warn' } }
    if ($Contact.TooOld) { return [pscustomobject]@{ Text = $Contact.TooOld; Level = 'error' } }
    if ("$($Contact.Info)" -notmatch '^OK ') { return [pscustomobject]@{ Text = "The account service answered: $($Contact.Info)"; Level = 'warn' } }
    $lines = @()
    if ($Contact.Notice) { $lines += $Contact.Notice }
    if ($Contact.Regions) { $lines += $Contact.Regions -replace ' \| ', "`n" } else { $lines += Format-ServerInfo $Contact.Info }
    $level = if ($Contact.Notice) { 'warn' } else { 'info' }
    return [pscustomobject]@{ Text = $lines -join "`n"; Level = $level }
}
# roe-join.json with some values changed (client, firewall, voice, voice_dll, servers).
function Update-Settings([hashtable]$Values) {
    $settings = Read-Settings
    $all = @{ client = "$($settings.client)"; firewall = $settings.firewall; voice = $settings.voice; voice_dll = $settings.voice_dll; servers = @(Read-Servers $settings) }
    foreach ($key in @($Values.Keys)) { $all[$key] = $Values[$key] }
    Save-JoinSettings $all.client $all.firewall $all.voice $all.voice_dll $all.servers
}
# Our voice DLL: the saved one while it exists, else the one next to the scripts.
function Get-GuiVoiceDll {
    $saved = "$((Read-Settings).voice_dll)"
    if ($saved -and (Test-Path -LiteralPath $saved -PathType Leaf)) { return $saved }
    return Get-DefaultVoiceDll
}

# --- The window --------------------------------------------------------------------------------
# UI strings are loaded once, on the window thread. The catalog uses ASCII JSON escapes
# so the batch/PowerShell file also works with legacy Windows code pages.
function Get-GuiLanguages {
    return (ConvertFrom-Json @'
{
  "en": {
  "Native": "English",
  "Language": "Language",
  "Edition": "2022 edition",
  "Subtitle": "Multiplayer launcher",
  "Server": "Server",
  "AddServer": "Add server...",
  "Account": "Account",
  "NewAccount": "Create a new account",
  "GameFolder": "Game folder",
  "Browse": "Browse...",
  "Voice": "Voice chat",
  "ChooseFolder": "Choose folder...",
  "Advanced": "Advanced settings",
  "Details": "Details",
  "HideDetails": "Hide details",
  "Region": "Region",
  "Online": "Online",
  "Queued": "In queue",
  "Modes": "Queue by mode",
  "Games": "Matches",
  "Offline": "Offline",
  "ServerStatus": "Server status",
  "Play": "Play",
  "Running": "Game running",
  "Joining": "Joining...",
  "Ready": "Choose the server and the account, then Play.",
  "FwOn": "Enable firewall rules",
  "FwOff": "Disable firewall rules",
  "FwReset": "Reset all rules",
  "FwShow": "Show rules",
  "Export": "Export accounts...",
  "Import": "Import accounts...",
  "Log": "Open log",
  "Admin": "Open admin page",
  "BackupHelp": "Export your account keys to use them on another PC. Keep the backup private.",
  "AdminHelp": "This account can manage bots, matchmaking and server status in the browser.",
  "Cancel": "Cancel",
  "Ok": "OK",
  "Address": "Server address (IP or domain)",
  "AddressHelp": "Enter the address from the server host, for example play.example.org.",
  "PlayerName": "Your name (1 to 24 characters)",
  "VoiceOff": "Off",
  "VoiceFileMissing": "DLL missing",
  "VoiceFileInvalid": "DLL unavailable",
  "VoiceAvailable": "Ready",
  "VoiceActive": "Active in game",
  "VoiceSessionOff": "Off for this game",
  "VoiceMissing": "Choose the folder containing {0}, or download it from {1}.",
  "VoiceReady": "The game uses {0} while running. The original file is restored afterwards.",
  "VoiceProblem": "{0} Choose the folder containing the voice file.",
  "LocateGame": "Choose your Ring of Elysium folder in Steam. Select DirectX 12 to use the XVersion folder.",
  "Dx11": "DirectX 11 version.",
  "Dx12": "DirectX 12 \u00b7 {0}",
  "FirewallPending": "Firewall rules will be offered the first time you play.",
  "FirewallOn": "Firewall rules are on.",
  "FirewallOff": "Firewall rules are off.",
  "FirewallHelp": "These rules restrict the game to trusted servers. Changing the allowed addresses requires administrator approval.",
  "AskFirewall": "Restrict the game to this PC and the servers you join? The game also tries to contact the publisher's old servers. Updating these Windows Firewall rules requires administrator approval. You can change this setting in Advanced settings.",
  "ResetConfirm": "Remove the firewall rules created by this launcher and the server launcher for all game folders? If firewall rules are enabled, this launcher will request new rules the next time you join.",
  "WithoutVoice": "Play without voice chat this time?",
  "CloseConfirm": "The launcher is joining or waiting for the game to exit. Close it anyway? If needed, the original voice file will be restored next time.",
  "Contacting": "Contacting {0}...",
  "AddFirst": "Add a server using its IP address or domain.",
  "VoiceFolder": "Choose the folder containing {0}.",
  "AllFiles": "All files",
  "Backup": "Account backup",
  "Checking": "Checking the game in {0}...",
  "FolderVerified": "Game folder: {0} (verified).",
  "ConnectTo": "Joining {0}...",
  "GameExited": "The game has exited.",
  "JoinFailed": "Could not join: {0}",
  "BadAddress": "Invalid IP address or domain: {0}",
  "VoicePath": "Voice file: {0}",
  "NoServerInfo": "No response from the account service. The server may be offline or may accept just a player name."
},
  "da": {
  "Native": "Dansk",
  "Language": "Sprog",
  "Edition": "2022-udgave",
  "Subtitle": "Multiplayer-launcher",
  "Server": "Server",
  "AddServer": "Tilf\u00f8j server...",
  "Account": "Konto",
  "NewAccount": "Opret en ny konto",
  "GameFolder": "Spilmappe",
  "Browse": "Gennemse...",
  "Voice": "Stemmechat",
  "ChooseFolder": "V\u00e6lg mappe...",
  "Advanced": "Avancerede indstillinger",
  "Details": "Detaljer",
  "HideDetails": "Skjul detaljer",
  "Region": "Region",
  "Online": "Online",
  "Queued": "I k\u00f8",
  "Modes": "K\u00f8 pr. tilstand",
  "Games": "Kampe",
  "Offline": "Offline",
  "ServerStatus": "Serverstatus",
  "Play": "Spil",
  "Running": "Spillet k\u00f8rer",
  "Joining": "Tilslutter...",
  "Ready": "V\u00e6lg server og konto, og tryk p\u00e5 Spil.",
  "FwOn": "Aktiv\u00e9r firewallregler",
  "FwOff": "Deaktiv\u00e9r firewallregler",
  "FwReset": "Nulstil alle regler",
  "FwShow": "Vis regler",
  "Export": "Eksport\u00e9r konti...",
  "Import": "Import\u00e9r konti...",
  "Log": "\u00c5bn log",
  "Admin": "\u00c5bn adminsiden",
  "BackupHelp": "Eksport\u00e9r dine konton\u00f8gler for at bruge dem p\u00e5 en anden pc. Hold sikkerhedskopien privat.",
  "AdminHelp": "Denne konto kan administrere bots, matchmaking og serverstatus i browseren.",
  "Cancel": "Annuller",
  "Ok": "OK",
  "Address": "Serveradresse (IP eller dom\u00e6ne)",
  "AddressHelp": "Indtast adressen fra serverens v\u00e6rt, fx play.example.org.",
  "PlayerName": "Dit navn (1 til 24 tegn)",
  "VoiceOff": "Sl\u00e5et fra",
  "VoiceFileMissing": "DLL mangler",
  "VoiceFileInvalid": "DLL kan ikke bruges",
  "VoiceAvailable": "Klar",
  "VoiceActive": "Aktiv i spillet",
  "VoiceSessionOff": "Fra i dette spil",
  "VoiceMissing": "V\u00e6lg mappen med {0}, eller hent filen fra {1}.",
  "VoiceReady": "Spillet bruger {0}, mens det k\u00f8rer. Den originale fil gendannes bagefter.",
  "VoiceProblem": "{0} V\u00e6lg mappen med stemmechatfilen.",
  "LocateGame": "V\u00e6lg din Ring of Elysium-mappe i Steam. V\u00e6lg DirectX 12 for at bruge XVersion-mappen.",
  "Dx11": "DirectX 11-versionen.",
  "Dx12": "DirectX 12 \u00b7 {0}",
  "FirewallPending": "Du bliver spurgt om firewallregler f\u00f8rste gang, du spiller.",
  "FirewallOn": "Firewallregler er sl\u00e5et til.",
  "FirewallOff": "Firewallregler er sl\u00e5et fra.",
  "FirewallHelp": "Reglerne begr\u00e6nser spillets adgang til betroede servere. \u00c6ndring af de tilladte adresser kr\u00e6ver administratorgodkendelse.",
  "AskFirewall": "M\u00e5 spillet kun oprette forbindelse til denne pc og de servere, du spiller p\u00e5? Spillet fors\u00f8ger ogs\u00e5 at kontakte udgiverens gamle servere. \u00c6ndringer af reglerne i Windows Firewall kr\u00e6ver administratorgodkendelse. Du kan \u00e6ndre valget under Avancerede indstillinger.",
  "ResetConfirm": "Vil du fjerne de firewallregler, som denne launcher og serverlauncheren har oprettet for alle spilmapper? Hvis firewallregler er sl\u00e5et til, vil denne launcher anmode om nye regler, n\u00e6ste gang du forbinder til en server.",
  "WithoutVoice": "Vil du spille uden stemmechat denne gang?",
  "CloseConfirm": "Launcheren opretter forbindelse eller venter p\u00e5, at spillet lukker. Vil du lukke alligevel? Den originale stemmechatfil gendannes om n\u00f8dvendigt n\u00e6ste gang.",
  "Contacting": "Kontakter {0}...",
  "AddFirst": "Tilf\u00f8j en server med dens IP-adresse eller dom\u00e6ne.",
  "VoiceFolder": "V\u00e6lg mappen med {0}.",
  "AllFiles": "Alle filer",
  "Backup": "Kontosikkerhedskopi",
  "Checking": "Tjekker spillet i {0}...",
  "FolderVerified": "Spilmappe: {0} (kontrolleret).",
  "ConnectTo": "Opretter forbindelse til {0}...",
  "GameExited": "Spillet er lukket.",
  "JoinFailed": "Kunne ikke oprette forbindelse: {0}",
  "BadAddress": "Ugyldig IP-adresse eller dom\u00e6ne: {0}",
  "VoicePath": "Stemmechatfil: {0}",
  "NoServerInfo": "Intet svar fra kontotjenesten. Serveren kan v\u00e6re offline eller n\u00f8jes med et spillernavn."
},
  "de": {
  "Native": "Deutsch",
  "Language": "Sprache",
  "Edition": "Ausgabe 2022",
  "Subtitle": "Multiplayer-Launcher",
  "Server": "Server",
  "AddServer": "Server hinzuf\u00fcgen...",
  "Account": "Konto",
  "NewAccount": "Neues Konto erstellen",
  "GameFolder": "Spielordner",
  "Browse": "Durchsuchen...",
  "Voice": "Sprachchat",
  "ChooseFolder": "Ordner w\u00e4hlen...",
  "Advanced": "Erweiterte Einstellungen",
  "Details": "Details",
  "HideDetails": "Details ausblenden",
  "Region": "Region",
  "Online": "Online",
  "Queued": "In Warteschlange",
  "Modes": "Warteschlange je Modus",
  "Games": "Matches",
  "Offline": "Offline",
  "ServerStatus": "Serverstatus",
  "Play": "Spielen",
  "Running": "Spiel l\u00e4uft",
  "Joining": "Verbinden...",
  "Ready": "Server und Konto w\u00e4hlen, dann auf Spielen klicken.",
  "FwOn": "Firewallregeln aktivieren",
  "FwOff": "Firewallregeln deaktivieren",
  "FwReset": "Alle Regeln zur\u00fccksetzen",
  "FwShow": "Regeln anzeigen",
  "Export": "Konten exportieren...",
  "Import": "Konten importieren...",
  "Log": "Protokoll \u00f6ffnen",
  "Admin": "Adminseite \u00f6ffnen",
  "BackupHelp": "Exportiere deine Kontoschl\u00fcssel f\u00fcr einen anderen PC. Bewahre die Sicherung vertraulich auf.",
  "AdminHelp": "Mit diesem Konto kannst du Bots, Matchmaking und Serverstatus im Browser verwalten.",
  "Cancel": "Abbrechen",
  "Ok": "OK",
  "Address": "Serveradresse (IP oder Domain)",
  "AddressHelp": "Gib die Adresse des Serverbetreibers ein, z. B. play.example.org.",
  "PlayerName": "Dein Name (1 bis 24 Zeichen)",
  "VoiceOff": "Aus",
  "VoiceFileMissing": "DLL fehlt",
  "VoiceFileInvalid": "DLL nicht verwendbar",
  "VoiceAvailable": "Bereit",
  "VoiceActive": "Im Spiel aktiv",
  "VoiceSessionOff": "F\u00fcr dieses Spiel aus",
  "VoiceMissing": "W\u00e4hle den Ordner mit {0} oder lade die Datei hier herunter: {1}.",
  "VoiceReady": "Das Spiel nutzt {0}, solange es l\u00e4uft. Danach wird die Originaldatei wiederhergestellt.",
  "VoiceProblem": "{0} W\u00e4hle den Ordner mit der Sprachdatei.",
  "LocateGame": "W\u00e4hle den Ring-of-Elysium-Ordner in Steam. Aktiviere DirectX 12 f\u00fcr den XVersion-Ordner.",
  "Dx11": "DirectX-11-Version.",
  "Dx12": "DirectX 12 \u00b7 {0}",
  "FirewallPending": "Beim ersten Spielstart wirst du nach Firewallregeln gefragt.",
  "FirewallOn": "Firewallregeln sind aktiviert.",
  "FirewallOff": "Firewallregeln sind deaktiviert.",
  "FirewallHelp": "Die Regeln beschr\u00e4nken das Spiel auf vertrauensw\u00fcrdige Server. F\u00fcr \u00c4nderungen an den erlaubten Adressen sind Administratorrechte n\u00f6tig.",
  "AskFirewall": "Soll das Spiel nur diesen PC und die Server erreichen k\u00f6nnen, auf denen du spielst? Das Spiel versucht auch, die alten Server des Herausgebers zu kontaktieren. \u00c4nderungen an diesen Windows-Firewallregeln erfordern Administratorrechte. Du kannst die Option in den erweiterten Einstellungen \u00e4ndern.",
  "ResetConfirm": "Die Firewallregeln entfernen, die dieser Launcher und der Server-Launcher f\u00fcr alle Spielordner erstellt haben? Wenn die Firewallregeln aktiviert sind, fordert dieser Launcher beim n\u00e4chsten Verbindungsaufbau neue Regeln an.",
  "WithoutVoice": "Diesmal ohne Sprachchat spielen?",
  "CloseConfirm": "Der Launcher verbindet sich oder wartet auf das Spielende. Trotzdem schlie\u00dfen? Die urspr\u00fcngliche Sprachdatei wird bei Bedarf beim n\u00e4chsten Start wiederhergestellt.",
  "Contacting": "Verbinde mit {0}...",
  "AddFirst": "F\u00fcge einen Server \u00fcber seine IP-Adresse oder Domain hinzu.",
  "VoiceFolder": "W\u00e4hle den Ordner mit {0}.",
  "AllFiles": "Alle Dateien",
  "Backup": "Kontosicherung",
  "Checking": "Spiel in {0} wird gepr\u00fcft...",
  "FolderVerified": "Spielordner: {0} (gepr\u00fcft).",
  "ConnectTo": "Verbindung mit {0} wird hergestellt...",
  "GameExited": "Das Spiel wurde beendet.",
  "JoinFailed": "Verbindung fehlgeschlagen: {0}",
  "BadAddress": "Ung\u00fcltige IP-Adresse oder Domain: {0}",
  "VoicePath": "Sprachdatei: {0}",
  "NoServerInfo": "Keine Antwort vom Kontodienst. Der Server ist eventuell offline oder akzeptiert nur einen Spielernamen."
},
  "fr": {
  "Native": "Fran\u00e7ais",
  "Language": "Langue",
  "Edition": "\u00c9dition 2022",
  "Subtitle": "Lanceur multijoueur",
  "Server": "Serveur",
  "AddServer": "Ajouter un serveur...",
  "Account": "Compte",
  "NewAccount": "Cr\u00e9er un compte",
  "GameFolder": "Dossier du jeu",
  "Browse": "Parcourir...",
  "Voice": "Chat vocal",
  "ChooseFolder": "Choisir un dossier...",
  "Advanced": "Param\u00e8tres avanc\u00e9s",
  "Details": "D\u00e9tails",
  "HideDetails": "Masquer les d\u00e9tails",
  "Region": "R\u00e9gion",
  "Online": "En ligne",
  "Queued": "En attente",
  "Modes": "Attente par mode",
  "Games": "Parties",
  "Offline": "Hors ligne",
  "ServerStatus": "\u00c9tat du serveur",
  "Play": "Jouer",
  "Running": "Jeu en cours",
  "Joining": "Connexion...",
  "Ready": "Choisissez le serveur et le compte, puis cliquez sur Jouer.",
  "FwOn": "Activer les r\u00e8gles",
  "FwOff": "D\u00e9sactiver les r\u00e8gles",
  "FwReset": "R\u00e9initialiser les r\u00e8gles",
  "FwShow": "Afficher les r\u00e8gles",
  "Export": "Exporter les comptes...",
  "Import": "Importer les comptes...",
  "Log": "Ouvrir le journal",
  "Admin": "Ouvrir l\u2019administration",
  "BackupHelp": "Exportez les cl\u00e9s de vos comptes pour les utiliser sur un autre PC. Gardez cette sauvegarde priv\u00e9e.",
  "AdminHelp": "Ce compte peut g\u00e9rer les bots, le matchmaking et l\u2019\u00e9tat du serveur dans le navigateur.",
  "Cancel": "Annuler",
  "Ok": "OK",
  "Address": "Adresse du serveur (IP ou domaine)",
  "AddressHelp": "Saisissez l\u2019adresse fournie par l\u2019h\u00f4te, par exemple play.example.org.",
  "PlayerName": "Votre nom (1 \u00e0 24 caract\u00e8res)",
  "VoiceOff": "D\u00e9sactiv\u00e9",
  "VoiceFileMissing": "DLL introuvable",
  "VoiceFileInvalid": "DLL inutilisable",
  "VoiceAvailable": "Pr\u00eat",
  "VoiceActive": "Actif en jeu",
  "VoiceSessionOff": "D\u00e9sactiv\u00e9 pour cette partie",
  "VoiceMissing": "Choisissez le dossier contenant {0} ou t\u00e9l\u00e9chargez le fichier depuis {1}.",
  "VoiceReady": "Le jeu utilise {0} pendant la partie. Le fichier d\u2019origine est ensuite restaur\u00e9.",
  "VoiceProblem": "{0} Choisissez le dossier du fichier vocal.",
  "LocateGame": "Choisissez le dossier Ring of Elysium de Steam. Cochez DirectX 12 pour utiliser le dossier XVersion.",
  "Dx11": "Version DirectX 11.",
  "Dx12": "DirectX 12 \u00b7 {0}",
  "FirewallPending": "Les r\u00e8gles du pare-feu seront propos\u00e9es au premier lancement.",
  "FirewallOn": "Les r\u00e8gles du pare-feu sont activ\u00e9es.",
  "FirewallOff": "Les r\u00e8gles du pare-feu sont d\u00e9sactiv\u00e9es.",
  "FirewallHelp": "Ces r\u00e8gles limitent le jeu aux serveurs de confiance. Modifier les adresses autoris\u00e9es n\u00e9cessite des droits administrateur.",
  "AskFirewall": "Limiter les connexions du jeu \u00e0 ce PC et aux serveurs que vous rejoignez ? Le jeu tente aussi de contacter les anciens serveurs de l\u2019\u00e9diteur. La modification de ces r\u00e8gles du pare-feu Windows n\u00e9cessite des droits administrateur. Vous pouvez changer cette option dans les param\u00e8tres avanc\u00e9s.",
  "ResetConfirm": "Supprimer les r\u00e8gles de pare-feu cr\u00e9\u00e9es par ce lanceur et par le lanceur du serveur pour tous les dossiers du jeu ? Si les r\u00e8gles sont activ\u00e9es, ce lanceur demandera de nouvelles r\u00e8gles \u00e0 la prochaine connexion.",
  "WithoutVoice": "Jouer sans chat vocal cette fois-ci ?",
  "CloseConfirm": "Le lanceur se connecte ou attend la fermeture du jeu. Le fermer ? Le fichier vocal d\u2019origine sera restaur\u00e9 au prochain lancement si n\u00e9cessaire.",
  "Contacting": "Connexion \u00e0 {0}...",
  "AddFirst": "Ajoutez un serveur avec son adresse IP ou son domaine.",
  "VoiceFolder": "Choisissez le dossier contenant {0}.",
  "AllFiles": "Tous les fichiers",
  "Backup": "Sauvegarde des comptes",
  "Checking": "V\u00e9rification du jeu dans {0}...",
  "FolderVerified": "Dossier du jeu : {0} (v\u00e9rifi\u00e9).",
  "ConnectTo": "Connexion \u00e0 {0}...",
  "GameExited": "Le jeu est ferm\u00e9.",
  "JoinFailed": "\u00c9chec de la connexion : {0}",
  "BadAddress": "Adresse IP ou domaine non valide : {0}",
  "VoicePath": "Fichier vocal : {0}",
  "NoServerInfo": "Le service de comptes ne r\u00e9pond pas. Le serveur est peut-\u00eatre hors ligne ou accepte un simple nom de joueur."
},
  "es": {
  "Native": "Espa\u00f1ol",
  "Language": "Idioma",
  "Edition": "Edici\u00f3n 2022",
  "Subtitle": "Lanzador multijugador",
  "Server": "Servidor",
  "AddServer": "A\u00f1adir servidor...",
  "Account": "Cuenta",
  "NewAccount": "Crear una cuenta",
  "GameFolder": "Carpeta del juego",
  "Browse": "Examinar...",
  "Voice": "Chat de voz",
  "ChooseFolder": "Elegir carpeta...",
  "Advanced": "Ajustes avanzados",
  "Details": "Detalles",
  "HideDetails": "Ocultar detalles",
  "Region": "Regi\u00f3n",
  "Online": "En l\u00ednea",
  "Queued": "En cola",
  "Modes": "Cola por modo",
  "Games": "Partidas",
  "Offline": "Sin conexi\u00f3n",
  "ServerStatus": "Estado del servidor",
  "Play": "Jugar",
  "Running": "Juego en curso",
  "Joining": "Conectando...",
  "Ready": "Elige el servidor y la cuenta y pulsa Jugar.",
  "FwOn": "Activar reglas",
  "FwOff": "Desactivar reglas",
  "FwReset": "Restablecer reglas",
  "FwShow": "Ver reglas",
  "Export": "Exportar cuentas...",
  "Import": "Importar cuentas...",
  "Log": "Abrir registro",
  "Admin": "Abrir administraci\u00f3n",
  "BackupHelp": "Exporta las claves de tus cuentas para usarlas en otro PC. Guarda la copia en privado.",
  "AdminHelp": "Esta cuenta puede gestionar los bots, el emparejamiento y el estado del servidor desde el navegador.",
  "Cancel": "Cancelar",
  "Ok": "Aceptar",
  "Address": "Direcci\u00f3n del servidor (IP o dominio)",
  "AddressHelp": "Introduce la direcci\u00f3n del administrador, por ejemplo play.example.org.",
  "PlayerName": "Tu nombre (de 1 a 24 caracteres)",
  "VoiceOff": "Desactivado",
  "VoiceFileMissing": "Falta la DLL",
  "VoiceFileInvalid": "DLL no v\u00e1lida",
  "VoiceAvailable": "Listo",
  "VoiceActive": "Activo en el juego",
  "VoiceSessionOff": "Desactivado en esta partida",
  "VoiceMissing": "Elige la carpeta que contiene {0} o descarga el archivo desde {1}.",
  "VoiceReady": "El juego usa {0} mientras se ejecuta. Despu\u00e9s se restaura el archivo original.",
  "VoiceProblem": "{0} Elige la carpeta del archivo de voz.",
  "LocateGame": "Elige la carpeta de Ring of Elysium en Steam. Marca DirectX 12 para usar la carpeta XVersion.",
  "Dx11": "Versi\u00f3n de DirectX 11.",
  "Dx12": "DirectX 12 \u00b7 {0}",
  "FirewallPending": "Se te preguntar\u00e1 por las reglas del cortafuegos al jugar por primera vez.",
  "FirewallOn": "Las reglas del cortafuegos est\u00e1n activadas.",
  "FirewallOff": "Las reglas del cortafuegos est\u00e1n desactivadas.",
  "FirewallHelp": "Las reglas limitan el juego a servidores de confianza. Cambiar las direcciones permitidas requiere permisos de administrador.",
  "AskFirewall": "\u00bfLimitar las conexiones del juego a este PC y a los servidores en los que juegas? El juego tambi\u00e9n intenta conectarse a los antiguos servidores del editor. Cambiar estas reglas del Firewall de Windows requiere permisos de administrador. Puedes cambiar esta opci\u00f3n en Ajustes avanzados.",
  "ResetConfirm": "\u00bfEliminar las reglas del cortafuegos que han creado este lanzador y el del servidor para todas las carpetas del juego? Si las reglas est\u00e1n activadas, este lanzador solicitar\u00e1 nuevas reglas la pr\u00f3xima vez que te conectes.",
  "WithoutVoice": "\u00bfJugar sin chat de voz esta vez?",
  "CloseConfirm": "El lanzador se est\u00e1 conectando o espera a que termine el juego. \u00bfCerrarlo de todos modos? El archivo de voz original se restaurar\u00e1 la pr\u00f3xima vez si es necesario.",
  "Contacting": "Conectando con {0}...",
  "AddFirst": "A\u00f1ade un servidor con su direcci\u00f3n IP o dominio.",
  "VoiceFolder": "Elige la carpeta que contiene {0}.",
  "AllFiles": "Todos los archivos",
  "Backup": "Copia de cuentas",
  "Checking": "Comprobando el juego en {0}...",
  "FolderVerified": "Carpeta del juego: {0} (verificada).",
  "ConnectTo": "Conectando con {0}...",
  "GameExited": "El juego se ha cerrado.",
  "JoinFailed": "No se pudo conectar: {0}",
  "BadAddress": "Direcci\u00f3n IP o dominio no v\u00e1lido: {0}",
  "VoicePath": "Archivo de voz: {0}",
  "NoServerInfo": "El servicio de cuentas no responde. El servidor puede estar desconectado o aceptar solo un nombre de jugador."
}
}
'@
    )
}
function Set-GuiTextResources($Window) {
    foreach ($entry in $gui.Strings.PSObject.Properties) {
        $Window.Resources['Ui.' + $entry.Name] = [string]$entry.Value
    }
}
function Set-GuiNote($Control, [string]$Key, [string]$Level = 'info', [object[]]$Values = @()) {
    $format = $gui.Strings.$Key
    if ($Key -eq 'VoiceMissing') {
        # Keep the link at the position chosen by the translation.
        $parts = $format -split '\{1\}', 2
        $link = [Windows.Documents.Hyperlink]::new([Windows.Documents.Run]::new('GitHub'))
        $link.NavigateUri = [uri]$voiceDownload
        $link.ToolTip = $link.NavigateUri.AbsoluteUri
        $link.Foreground = $gui.Window.FindResource('Link')
        $link.Add_Click({
            try { Start-Process -FilePath $this.NavigateUri.AbsoluteUri }
            catch { Show-GuiError $_ }
        })
        $Control.Inlines.Clear()
        $Control.Inlines.Add([Windows.Documents.Run]::new(($parts[0] -f $Values)))
        $Control.Inlines.Add($link)
        $Control.Inlines.Add([Windows.Documents.Run]::new(($parts[1] -f $Values)))
        $Control.Foreground = Get-Brush $Level
    } else {
        Set-Text $Control ($format -f $Values) $Level
    }
    $Control.Tag = @{ Key = $Key; Level = $Level; Values = $Values }
}
function Set-GuiLanguage([string]$Code) {
    $gui.Strings = $gui.Languages.$Code
    Set-GuiTextResources $gui.Window

    $account = $gui.C.AccountBox
    if ($account.Items.Count) {
        # The last item creates an account. Keep the selected account and its server session.
        $selected = $account.SelectedIndex
        $updating = $gui.Updating
        $gui.Updating = $true
        try {
            $account.Items[$account.Items.Count - 1] = $gui.Strings.NewAccount
            $account.SelectedIndex = $selected
        } finally { $gui.Updating = $updating }
    }
    Update-Controls
    foreach ($control in @($gui.C.GameNote, $gui.C.VoiceStatus, $gui.C.VoiceNote, $gui.C.StatusText)) {
        $note = $control.Tag
        if ($note) { Set-GuiNote $control $note.Key $note.Level $note.Values }
    }
    if ($gui.LastStats) { Set-GuiServerStatus $gui.LastStats.Text $gui.LastStats.Level }
    if ($gui.FirewallState) { $gui.C.FirewallText.Text = $gui.Strings.($gui.FirewallState) + ' ' + $gui.Strings.FirewallHelp }
}
function Initialize-GuiLanguage {
    $gui.Languages = Get-GuiLanguages
    $gui.LanguageFile = Join-Path $joinRoot 'ui-language.txt'
    $preferred = [Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName
    if (Test-Path -LiteralPath $gui.LanguageFile -PathType Leaf) {
        try { $saved = [IO.File]::ReadAllText($gui.LanguageFile).Trim(); if ($gui.Languages.PSObject.Properties[$saved]) { $preferred = $saved } } catch { }
    }
    $codes = @($gui.Languages.PSObject.Properties.Name)
    if ($preferred -notin $codes) { $preferred = 'en' }
    $box = $gui.C.LanguageBox
    foreach ($code in $codes) { [void]$box.Items.Add($gui.Languages.$code.Native) }
    $box.SelectedIndex = [array]::IndexOf($codes, $preferred)
    Set-GuiLanguage $preferred
    $box.Add_SelectionChanged({
        $index = $gui.C.LanguageBox.SelectedIndex
        if ($index -lt 0) { return }
        $code = @($gui.Languages.PSObject.Properties.Name)[$index]
        Set-GuiLanguage $code
        try {
            [void][IO.Directory]::CreateDirectory($joinRoot)
            [IO.File]::WriteAllText($gui.LanguageFile, $code)
        } catch { Write-GuiLog "Could not save the launcher language: $_" }
    })
}

function New-GuiWindow([string]$Xaml) {
    $window = [Windows.Markup.XamlReader]::Parse($Xaml)
    $window.Icon = $window.FindResource('LauncherIcon')
    return $window
}
# Each role pairs the launcher's color with the user's Windows contrast color.
function Get-GuiPalette([bool]$HighContrast) {
    $colors = [ordered]@{
        Ink = '#F2F0EC', 'WindowText'
        Secondary = '#BCB9B2', 'WindowText'
        Canvas = '#141414', 'Window'
        Panel = '#282828', 'Window'
        Field = '#202020', 'Window'
        IconBackground = '#292724', 'Window'
        Line = '#494949', 'WindowText'
        Accent = '#EDC366', 'WindowText'
        OnAccent = '#211A0B', 'Window'
        Hover = '#363636', 'Window'
        Pressed = '#414141', 'Window'
        Action = '#FF983F', 'Highlight'
        ActionText = '#201307', 'HighlightText'
        ActionHover = '#FFB065', 'Highlight'
        ActionPressed = '#DD792B', 'Highlight'
        Focus = '#FFF0C8', 'WindowText'
        Selection = '#805B26', 'Highlight'
        SelectedRow = '#493B26', 'Highlight'
        HighlightedRow = '#51422A', 'Highlight'
        SelectedText = '#F2F0EC', 'HighlightText'
        HoverLine = '#A59A86', 'WindowText'
        CheckOutline = '#888888', 'WindowText'
        MastheadLine = '#514737', 'WindowText'
        Subtitle = '#D2CFC8', 'WindowText'
        Badge = '#3F3726', 'Window'
        BadgeText = '#E9CC8D', 'WindowText'
        Title = '#F4CD7A', 'WindowText'
        LanguageLabel = '#C1BDB6', 'WindowText'
        TableHeader = '#303030', 'Window'
        TableHeading = '#E9C67C', 'WindowText'
        TableRow = '#232323', 'Window'
        TableLine = '#363636', 'WindowText'
        Available = '#E6B954', 'WindowText'
        Unavailable = '#858585', 'GrayText'
        Divider = '#353535', 'WindowText'
        Footer = '#1D1D1D', 'Window'
        Warning = '#FFBB75', 'WindowText'
        Error = '#FFA58A', 'WindowText'
        Link = '#EDC366', 'HotTrack'
    }
    foreach ($role in $colors.Keys) {
        $theme, $system = $colors[$role]
        $color = if ($HighContrast) { "{x:Static SystemColors.${system}Color}" } else { $theme }
        '<SolidColorBrush x:Key="{0}" Color="{1}"/>' -f $role, $color
    }
}
function Get-GuiTheme([bool]$HighContrast) {
    return @"
$((Get-GuiPalette $HighContrast) -join "`n")
    <DrawingImage x:Key="LauncherIcon">
      <DrawingImage.Drawing>
        <DrawingGroup>
          <GeometryDrawing Brush="{StaticResource IconBackground}">
            <GeometryDrawing.Geometry><RectangleGeometry Rect="0,0,32,32" RadiusX="5" RadiusY="5"/></GeometryDrawing.Geometry>
          </GeometryDrawing>
          <GeometryDrawing Brush="{StaticResource Accent}" Geometry="F0 M6,6 L21,6 26,11 26,15 20,20 12,20 12,26 6,26 Z M12,11 L19,11 21,13 19,15 12,15 Z"/>
          <GeometryDrawing Brush="{StaticResource Action}" Geometry="M15,21 L22,21 27,26 20,26 Z"/>
        </DrawingGroup>
      </DrawingImage.Drawing>
    </DrawingImage>
    <Style x:Key="LauncherButton" TargetType="ButtonBase">
      <Setter Property="Background" Value="{StaticResource Panel}"/>
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="BorderBrush" Value="{StaticResource Line}"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Padding" Value="13,6"/>
      <Setter Property="MinHeight" Value="34"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ButtonBase">
            <Border CornerRadius="5" Background="{TemplateBinding Background}"
                    BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}"
                    Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" RecognizesAccessKey="True"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{StaticResource Hover}"/></Trigger>
        <Trigger Property="IsPressed" Value="True"><Setter Property="Background" Value="{StaticResource Pressed}"/></Trigger>
        <Trigger Property="IsKeyboardFocused" Value="True"><Setter Property="BorderBrush" Value="{StaticResource Accent}"/></Trigger>
        <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.5"/></Trigger>
      </Style.Triggers>
    </Style>
    <Style TargetType="Button" BasedOn="{StaticResource LauncherButton}"/>
    <Style x:Key="Primary" TargetType="Button" BasedOn="{StaticResource LauncherButton}">
      <Setter Property="Background" Value="{StaticResource Action}"/>
      <Setter Property="BorderBrush" Value="{StaticResource Action}"/>
      <Setter Property="Foreground" Value="{StaticResource ActionText}"/>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{StaticResource ActionHover}"/></Trigger>
        <Trigger Property="IsPressed" Value="True"><Setter Property="Background" Value="{StaticResource ActionPressed}"/></Trigger>
        <Trigger Property="IsKeyboardFocused" Value="True"><Setter Property="BorderBrush" Value="{StaticResource Focus}"/></Trigger>
      </Style.Triggers>
    </Style>
    <Style TargetType="TextBox">
          <Setter Property="Background" Value="{StaticResource Field}"/>
          <Setter Property="Foreground" Value="{StaticResource Ink}"/>
          <Setter Property="CaretBrush" Value="{StaticResource Accent}"/>
          <Setter Property="SelectionBrush" Value="{StaticResource Selection}"/>
          <Setter Property="SelectionTextBrush" Value="{StaticResource SelectedText}"/>
          <Setter Property="BorderBrush" Value="{StaticResource Line}"/>
          <Setter Property="BorderThickness" Value="1"/>
          <Setter Property="Padding" Value="10,6"/>
          <Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="TextBox">
          <Border x:Name="Shell" CornerRadius="5" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" Padding="{TemplateBinding Padding}">
            <ScrollViewer x:Name="PART_ContentHost" Focusable="False"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Shell" Property="BorderBrush" Value="{StaticResource Accent}"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
"@
}
function Get-GuiXaml([bool]$HighContrast = [Windows.SystemParameters]::HighContrast) {
    return @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Ring of Elysium Launcher" Width="680" SizeToContent="Height" ResizeMode="CanMinimize"
        WindowStartupLocation="CenterScreen"
        MaxHeight="{Binding Source={x:Static SystemParameters.WorkArea}, Path=Height}"
        MaxWidth="{Binding Source={x:Static SystemParameters.WorkArea}, Path=Width}"
        Background="{DynamicResource Canvas}" Foreground="{DynamicResource Ink}" FontFamily="Segoe UI" FontSize="13"
        UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
$(Get-GuiTheme $HighContrast)
    <Style x:Key="DetailsToggle" TargetType="ToggleButton" BasedOn="{StaticResource LauncherButton}">
      <Style.Triggers>
        <Trigger Property="IsChecked" Value="True"><Setter Property="BorderBrush" Value="{StaticResource Accent}"/></Trigger>
      </Style.Triggers>
    </Style>
    <Style TargetType="ComboBoxItem">
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="Padding" Value="10,7"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBoxItem">
        <Border x:Name="Row" Background="Transparent" Padding="{TemplateBinding Padding}" CornerRadius="3">
          <ContentPresenter/>
        </Border>
        <ControlTemplate.Triggers>
            <Trigger Property="IsSelected" Value="True"><Setter TargetName="Row" Property="Background" Value="{StaticResource SelectedRow}"/><Setter Property="Foreground" Value="{StaticResource SelectedText}"/></Trigger>
            <Trigger Property="IsHighlighted" Value="True"><Setter TargetName="Row" Property="Background" Value="{StaticResource HighlightedRow}"/><Setter Property="Foreground" Value="{StaticResource SelectedText}"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="ComboBox">
      <Setter Property="MinHeight" Value="36"/>
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="MaxDropDownHeight" Value="260"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBox">
        <Grid>
          <ToggleButton Focusable="False" ClickMode="Press" IsChecked="{Binding IsDropDownOpen, RelativeSource={RelativeSource TemplatedParent}, Mode=TwoWay}">
            <ToggleButton.Template><ControlTemplate TargetType="ToggleButton">
              <Border x:Name="Field" Background="{StaticResource Field}" BorderBrush="{StaticResource Line}" BorderThickness="1" CornerRadius="5"/>
              <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Field" Property="BorderBrush" Value="{StaticResource HoverLine}"/></Trigger>
            <Trigger Property="IsChecked" Value="True"><Setter TargetName="Field" Property="BorderBrush" Value="{StaticResource Accent}"/></Trigger>
              </ControlTemplate.Triggers>
            </ControlTemplate></ToggleButton.Template>
          </ToggleButton>
          <TextBlock Margin="11,0,30,0" VerticalAlignment="Center" Text="{TemplateBinding SelectionBoxItem}" TextTrimming="CharacterEllipsis" IsHitTestVisible="False"/>
          <Path Margin="0,0,12,0" VerticalAlignment="Center" HorizontalAlignment="Right" Stroke="{StaticResource Secondary}" StrokeThickness="1.4" Data="M0,0 L4,4 8,0" IsHitTestVisible="False"/>
          <Border x:Name="FocusRing" BorderThickness="1" CornerRadius="5" IsHitTestVisible="False"/>
          <Popup x:Name="PART_Popup" IsOpen="{TemplateBinding IsDropDownOpen}" Placement="Bottom" AllowsTransparency="True" Focusable="False">
            <Border Background="{StaticResource Panel}" MinWidth="{Binding ActualWidth, RelativeSource={RelativeSource TemplatedParent}}" MaxWidth="{Binding Source={x:Static SystemParameters.WorkArea}, Path=Width}"
                    MaxHeight="{TemplateBinding MaxDropDownHeight}" BorderThickness="1" BorderBrush="{StaticResource Line}" CornerRadius="5" Margin="0,3,0,0" Padding="3">
              <ScrollViewer VerticalScrollBarVisibility="Auto" CanContentScroll="True"><ItemsPresenter KeyboardNavigation.DirectionalNavigation="Contained"/></ScrollViewer>
            </Border>
          </Popup>
        </Grid>
        <ControlTemplate.Triggers>
            <Trigger Property="IsKeyboardFocusWithin" Value="True"><Setter TargetName="FocusRing" Property="BorderBrush" Value="{StaticResource Accent}"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.50"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="CheckBox">
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
        <DockPanel Background="Transparent">
          <Border x:Name="Box" Height="16" Width="16" CornerRadius="3" Background="{StaticResource Field}" BorderBrush="{StaticResource CheckOutline}" BorderThickness="1" VerticalAlignment="Center">
            <Path x:Name="Tick" Visibility="Hidden" Data="M0,4 L3,7 9,0" StrokeThickness="1.7" Stroke="{StaticResource OnAccent}" HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ContentPresenter Margin="{TemplateBinding Padding}" VerticalAlignment="Center"/>
        </DockPanel>
        <ControlTemplate.Triggers>
            <Trigger Property="IsChecked" Value="True"><Setter TargetName="Tick" Property="Visibility" Value="Visible"/></Trigger>
            <Trigger Property="IsChecked" Value="True"><Setter TargetName="Box" Property="Background" Value="{StaticResource Accent}"/></Trigger>
            <Trigger Property="IsChecked" Value="True"><Setter TargetName="Box" Property="BorderBrush" Value="{StaticResource Accent}"/></Trigger>
            <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Box" Property="BorderBrush" Value="{StaticResource Focus}"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.50"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="Expander">
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Expander">
        <StackPanel>
          <ToggleButton HorizontalAlignment="Left" Content="{TemplateBinding Header}" IsChecked="{Binding IsExpanded, RelativeSource={RelativeSource TemplatedParent}, Mode=TwoWay}" FontWeight="SemiBold" Foreground="{StaticResource Secondary}">
            <ToggleButton.FocusVisualStyle>
              <Style TargetType="Control">
                <Setter Property="Template"><Setter.Value>
                  <ControlTemplate TargetType="Control">
                    <Border Height="1" Margin="16,0,8,3" VerticalAlignment="Bottom" Background="{StaticResource Accent}"/>
                  </ControlTemplate>
                </Setter.Value></Setter>
              </Style>
            </ToggleButton.FocusVisualStyle>
            <ToggleButton.Template><ControlTemplate TargetType="ToggleButton">
              <Border Padding="0,6,8,6" Background="Transparent">
                <StackPanel Orientation="Horizontal">
                  <Path x:Name="Arrow" Data="M0,0 L4,4 0,8" Stroke="{StaticResource Accent}" StrokeThickness="1.5" Margin="2,0,10,0" VerticalAlignment="Center" RenderTransformOrigin="0.5,0.5"/>
                  <ContentPresenter x:Name="Caption"/>
                </StackPanel>
              </Border>
              <ControlTemplate.Triggers>
                <Trigger Property="IsChecked" Value="True"><Setter TargetName="Arrow" Property="RenderTransform"><Setter.Value><RotateTransform Angle="90"/></Setter.Value></Setter></Trigger>
              </ControlTemplate.Triggers>
            </ControlTemplate></ToggleButton.Template>
          </ToggleButton>
          <ContentPresenter x:Name="Body" Visibility="Collapsed"/>
        </StackPanel>
        <ControlTemplate.Triggers>
            <Trigger Property="IsExpanded" Value="True"><Setter TargetName="Body" Property="Visibility" Value="Visible"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Label" TargetType="TextBlock">
      <Setter Property="Foreground" Value="{StaticResource Ink}"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Margin" Value="0,0,0,7"/>
    </Style>
  </Window.Resources>
  <ScrollViewer Background="{StaticResource Canvas}" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Focusable="False">
    <StackPanel>
      <Border Background="{StaticResource Field}" BorderBrush="{StaticResource MastheadLine}" BorderThickness="0,0,0,1" Padding="24,18">
        <Grid>
          <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
          <StackPanel Margin="0,0,16,0" VerticalAlignment="Center">
            <WrapPanel VerticalAlignment="Center">
              <TextBlock Text="{DynamicResource Ui.Subtitle}" FontWeight="SemiBold" FontSize="12" Foreground="{StaticResource Subtitle}" VerticalAlignment="Center"/>
              <Border Background="{StaticResource Badge}" CornerRadius="3" Padding="6,1" Margin="9,0,0,0" VerticalAlignment="Center">
                <TextBlock Text="{DynamicResource Ui.Edition}" FontSize="11" Foreground="{StaticResource BadgeText}"/>
              </Border>
            </WrapPanel>
            <TextBlock Text="Ring of Elysium" FontFamily="Bahnschrift, Segoe UI" FontSize="36" FontWeight="SemiBold"
                       Foreground="{StaticResource Title}" TextWrapping="Wrap" Margin="-1,2,0,-2"/>
          </StackPanel>
          <StackPanel Grid.Column="1" VerticalAlignment="Center" Width="138">
            <TextBlock x:Name="LanguageLabel" Text="{DynamicResource Ui.Language}" FontSize="12" Margin="0,0,0,4" Foreground="{StaticResource LanguageLabel}"/>
            <ComboBox x:Name="LanguageBox" MinHeight="30" AutomationProperties.LabeledBy="{Binding ElementName=LanguageLabel}"/>
          </StackPanel>
        </Grid>
      </Border>
      <StackPanel Margin="24,15,24,11">
        <Border Padding="0,0,0,12">
          <StackPanel>
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="1.3*"/><ColumnDefinition Width="18"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <StackPanel>
                <TextBlock Text="{DynamicResource Ui.Server}" Style="{StaticResource Label}"/>
                <DockPanel>
                  <Button x:Name="AddServerButton" DockPanel.Dock="Right" Margin="6,0,0,0" Content="{DynamicResource Ui.AddServer}"/>
                  <ComboBox x:Name="ServerBox" AutomationProperties.Name="{DynamicResource Ui.Server}" ToolTip="{Binding SelectedItem, RelativeSource={RelativeSource Self}}"/>
                </DockPanel>
              </StackPanel>
              <StackPanel Grid.Column="2">
                <TextBlock Text="{DynamicResource Ui.Account}" Style="{StaticResource Label}"/>
                <ComboBox x:Name="AccountBox" AutomationProperties.Name="{DynamicResource Ui.Account}" ToolTip="{Binding SelectedItem, RelativeSource={RelativeSource Self}}"/>
              </StackPanel>
            </Grid>
            <ItemsControl x:Name="RegionTable" Margin="0,10,0,0" Focusable="False" IsTabStop="False"
                         AutomationProperties.Name="{DynamicResource Ui.ServerStatus}">
              <ItemsControl.Resources>
                <Style x:Key="StatCell" TargetType="TextBlock">
                  <Setter Property="Margin" Value="8,0"/>
                  <Setter Property="VerticalAlignment" Value="Center"/>
                  <Setter Property="TextTrimming" Value="CharacterEllipsis"/>
                  <Setter Property="ToolTip" Value="{Binding Text, RelativeSource={RelativeSource Self}}"/>
                </Style>
              </ItemsControl.Resources>
              <ItemsControl.Style>
                <Style TargetType="ItemsControl"><Style.Triggers>
                  <Trigger Property="HasItems" Value="False"><Setter Property="Visibility" Value="Collapsed"/></Trigger>
                </Style.Triggers></Style>
              </ItemsControl.Style>
              <ItemsControl.Template>
                <ControlTemplate TargetType="ItemsControl">
                  <StackPanel>
                    <Grid Height="26" Background="{StaticResource TableHeader}" TextElement.Foreground="{StaticResource TableHeading}"
                          TextElement.FontWeight="SemiBold">
                      <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="2*"/><ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="*"/><ColumnDefinition Width="3*"/><ColumnDefinition Width="*"/>
                      </Grid.ColumnDefinitions>
                      <TextBlock Grid.Column="0" Style="{StaticResource StatCell}" Text="{DynamicResource Ui.Region}"/>
                      <TextBlock Grid.Column="1" Style="{StaticResource StatCell}" Text="{DynamicResource Ui.Online}"/>
                      <TextBlock Grid.Column="2" Style="{StaticResource StatCell}" Text="{DynamicResource Ui.Queued}"/>
                      <TextBlock Grid.Column="3" Style="{StaticResource StatCell}" Text="{DynamicResource Ui.Modes}"/>
                      <TextBlock Grid.Column="4" Style="{StaticResource StatCell}" Text="{DynamicResource Ui.Games}"/>
                    </Grid>
                    <ItemsPresenter/>
                  </StackPanel>
                </ControlTemplate>
              </ItemsControl.Template>
              <ItemsControl.ItemTemplate>
                <DataTemplate>
                  <Border Height="27" Background="{StaticResource TableRow}" BorderBrush="{StaticResource TableLine}" BorderThickness="0,0,0,1">
                    <Grid x:Name="Row">
                      <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="2*"/><ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="*"/><ColumnDefinition Width="3*"/><ColumnDefinition Width="*"/>
                      </Grid.ColumnDefinitions>
                      <DockPanel>
                        <Ellipse x:Name="Availability" Width="7" Height="7" Margin="9,0,0,0" VerticalAlignment="Center" Fill="{StaticResource Available}" IsHitTestVisible="False"/>
                        <TextBlock Style="{StaticResource StatCell}" Text="{Binding Region}"/>
                      </DockPanel>
                      <TextBlock Grid.Column="1" Style="{StaticResource StatCell}" Text="{Binding Online}"/>
                      <TextBlock Grid.Column="2" Style="{StaticResource StatCell}" Text="{Binding Queued}"/>
                      <TextBlock Grid.Column="3" Style="{StaticResource StatCell}" Text="{Binding Modes}"/>
                      <TextBlock Grid.Column="4" Style="{StaticResource StatCell}" Text="{Binding Games}"/>
                    </Grid>
                  </Border>
                  <DataTemplate.Triggers>
                    <DataTrigger Binding="{Binding Offline}" Value="True">
                      <Setter TargetName="Row" Property="TextElement.Foreground" Value="{StaticResource Secondary}"/>
                      <Setter TargetName="Availability" Property="Fill" Value="{StaticResource Unavailable}"/>
                    </DataTrigger>
                  </DataTemplate.Triggers>
                </DataTemplate>
              </ItemsControl.ItemTemplate>
            </ItemsControl>
            <TextBlock x:Name="ServerStats" Margin="0,6,0,0" TextWrapping="Wrap">
              <TextBlock.Style>
                <Style TargetType="TextBlock"><Style.Triggers>
                  <Trigger Property="Text" Value=""><Setter Property="Visibility" Value="Collapsed"/></Trigger>
                </Style.Triggers></Style>
              </TextBlock.Style>
            </TextBlock>
            <Border BorderBrush="{StaticResource Divider}" BorderThickness="0,1,0,0" Margin="0,14,0,0" Padding="0,13,0,0">
              <StackPanel>
                <DockPanel Margin="0,0,0,7">
                  <CheckBox x:Name="Dx12Box" DockPanel.Dock="Right" Padding="7,0,0,0" VerticalAlignment="Center" Content="DirectX 12"/>
                  <TextBlock Text="{DynamicResource Ui.GameFolder}" FontWeight="SemiBold"/>
                </DockPanel>
                <DockPanel>
                  <Button x:Name="BrowseButton" DockPanel.Dock="Right" MinWidth="94" Margin="7,0,0,0" Content="{DynamicResource Ui.Browse}"/>
                  <TextBox x:Name="GameBox" IsReadOnly="True" MinHeight="35" AutomationProperties.Name="{DynamicResource Ui.GameFolder}"/>
                </DockPanel>
                <TextBlock x:Name="GameNote" TextWrapping="Wrap" Margin="0,5,0,0"/>
              </StackPanel>
            </Border>
            <Border BorderBrush="{StaticResource Divider}" BorderThickness="0,1,0,0" Margin="0,13,0,0" Padding="0,12,0,0">
              <StackPanel>
                <DockPanel>
                  <Button x:Name="VoiceButton" DockPanel.Dock="Right" Margin="16,0,0,0" VerticalAlignment="Center" Content="{DynamicResource Ui.ChooseFolder}"/>
                  <DockPanel VerticalAlignment="Center">
                    <CheckBox x:Name="VoiceBox" VerticalAlignment="Center" Padding="0" AutomationProperties.Name="{DynamicResource Ui.Voice}"/>
                    <TextBlock x:Name="VoiceLabel" Margin="8,0,0,0" Text="{DynamicResource Ui.Voice}" FontWeight="SemiBold" IsEnabled="{Binding IsEnabled, ElementName=VoiceBox}">
                      <TextBlock.Style><Style TargetType="TextBlock"><Style.Triggers>
                        <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.5"/></Trigger>
                      </Style.Triggers></Style></TextBlock.Style>
                    </TextBlock>
                    <TextBlock x:Name="VoiceStatus" Margin="12,0,0,0" TextWrapping="Wrap" VerticalAlignment="Center"/>
                  </DockPanel>
                </DockPanel>
                <TextBlock x:Name="VoiceNote" Margin="0,4,0,0" TextWrapping="Wrap">
                  <TextBlock.Style><Style TargetType="TextBlock"><Style.Triggers>
                    <Trigger Property="Tag" Value="{x:Null}"><Setter Property="Visibility" Value="Collapsed"/></Trigger>
                  </Style.Triggers></Style></TextBlock.Style>
                </TextBlock>
              </StackPanel>
            </Border>
          </StackPanel>
        </Border>
        <Expander x:Name="AdvancedBox" Header="{DynamicResource Ui.Advanced}">
      <StackPanel Margin="0,6,0,0">
        <TextBlock x:Name="FirewallText" TextWrapping="Wrap"/>
        <WrapPanel Margin="0,6,0,0">
          <Button x:Name="FirewallOnButton" Margin="0,0,6,6" Content="{DynamicResource Ui.FwOn}"/>
          <Button x:Name="FirewallOffButton" Margin="0,0,6,6" Content="{DynamicResource Ui.FwOff}"/>
          <Button x:Name="FirewallResetButton" Margin="0,0,6,6" Content="{DynamicResource Ui.FwReset}"/>
          <Button x:Name="FirewallShowButton" Margin="0,0,6,6" Content="{DynamicResource Ui.FwShow}"/>
        </WrapPanel>
        <TextBlock Margin="0,6,0,0" TextWrapping="Wrap" Text="{DynamicResource Ui.BackupHelp}"/>
        <WrapPanel Margin="0,6,0,0">
          <Button x:Name="ExportButton" Margin="0,0,6,6" Content="{DynamicResource Ui.Export}"/>
          <Button x:Name="ImportButton" Margin="0,0,6,6" Content="{DynamicResource Ui.Import}"/>
          <Button x:Name="LogButton" Margin="0,0,6,6" Content="{DynamicResource Ui.Log}"/>
        </WrapPanel>
        <StackPanel x:Name="AdminPanel" Margin="0,6,0,0" Visibility="Collapsed">
          <TextBlock TextWrapping="Wrap" Text="{DynamicResource Ui.AdminHelp}"/>
          <WrapPanel Margin="0,6,0,0">
            <Button x:Name="AdminButton" Margin="0,0,6,6" Content="{DynamicResource Ui.Admin}"/>
          </WrapPanel>
        </StackPanel>
      </StackPanel>
        </Expander>
      </StackPanel>
      <Border BorderBrush="{StaticResource Divider}" BorderThickness="0,1,0,0" Background="{StaticResource Footer}" Padding="24,12">
        <StackPanel>
        <DockPanel>
          <Button x:Name="PlayButton" Style="{StaticResource Primary}" DockPanel.Dock="Right" MinWidth="124" MinHeight="38" FontSize="15" Content="{DynamicResource Ui.Play}"/>
          <ToggleButton x:Name="DetailsButton" DockPanel.Dock="Right" Margin="0,0,10,0" VerticalAlignment="Center" Padding="10,4" MinHeight="30">
            <ToggleButton.Style>
              <Style TargetType="ToggleButton" BasedOn="{StaticResource DetailsToggle}">
                <Setter Property="Content" Value="{DynamicResource Ui.Details}"/>
                <Style.Triggers>
                  <Trigger Property="IsChecked" Value="True"><Setter Property="Content" Value="{DynamicResource Ui.HideDetails}"/></Trigger>
                </Style.Triggers>
              </Style>
            </ToggleButton.Style>
          </ToggleButton>
                    <TextBlock x:Name="StatusText" VerticalAlignment="Center" Margin="0,0,20,0" TextWrapping="Wrap"/>
        </DockPanel>
        <TextBox x:Name="DetailsBox" Height="134" Margin="0,9,0,0" VerticalContentAlignment="Top"
                 AutomationProperties.Name="{DynamicResource Ui.Details}" IsReadOnly="True" TextWrapping="Wrap"
                 VerticalScrollBarVisibility="Auto" FontFamily="Consolas">
          <TextBox.Style>
            <Style TargetType="TextBox" BasedOn="{StaticResource {x:Type TextBox}}">
              <Setter Property="Visibility" Value="Collapsed"/>
              <Style.Triggers>
                <DataTrigger Binding="{Binding IsChecked, ElementName=DetailsButton}" Value="True">
                  <Setter Property="Visibility" Value="Visible"/>
                </DataTrigger>
              </Style.Triggers>
            </Style>
          </TextBox.Style>
        </TextBox>
        </StackPanel>
      </Border>
    </StackPanel>
  </ScrollViewer>
</Window>
"@
}
function Get-GuiControlNames {
    return @('LanguageBox', 'ServerBox', 'AddServerButton', 'RegionTable', 'ServerStats', 'AccountBox', 'GameBox', 'BrowseButton', 'Dx12Box', 'GameNote', 'VoiceBox', 'VoiceButton', 'VoiceNote',
        'PlayButton', 'StatusText', 'DetailsButton', 'DetailsBox', 'AdvancedBox', 'FirewallText', 'FirewallOnButton', 'FirewallOffButton', 'FirewallResetButton',
        'FirewallShowButton', 'ExportButton', 'ImportButton', 'LogButton', 'AdminPanel', 'AdminButton', 'VoiceLabel', 'VoiceStatus')
}
function Get-InputXaml([bool]$HighContrast = [Windows.SystemParameters]::HighContrast) {
    return @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Ring of Elysium Launcher" Width="465" SizeToContent="Height" ResizeMode="NoResize"
        WindowStartupLocation="CenterOwner" ShowInTaskbar="False"
        MaxHeight="{Binding Source={x:Static SystemParameters.WorkArea}, Path=Height}"
        MaxWidth="{Binding Source={x:Static SystemParameters.WorkArea}, Path=Width}"
        Background="{DynamicResource Canvas}" Foreground="{DynamicResource Ink}" FontFamily="Segoe UI" FontSize="13"
        UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
$(Get-GuiTheme $HighContrast)
  </Window.Resources>
  <ScrollViewer Background="{StaticResource Canvas}" VerticalScrollBarVisibility="Auto" Focusable="False">
    <StackPanel>
      <StackPanel Margin="20,19,20,0">
        <TextBlock x:Name="PromptText" FontWeight="SemiBold" FontSize="20" TextWrapping="Wrap"/>
      </StackPanel>
      <StackPanel Margin="20,8,20,18">
        <TextBlock x:Name="ContextText" Margin="0,0,0,7" Foreground="{StaticResource Secondary}" TextWrapping="Wrap"/>
        <TextBox x:Name="AnswerBox" Margin="0,7,0,0" MinHeight="36" AutomationProperties.LabeledBy="{Binding ElementName=PromptText}"/>
        <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,16,0,0">
          <Button x:Name="OkButton" Width="84" Style="{StaticResource Primary}" IsDefault="True" Content="{DynamicResource Ui.Ok}"/>
          <Button Width="84" Margin="8,0,0,0" IsCancel="True" Content="{DynamicResource Ui.Cancel}"/>
        </StackPanel>
      </StackPanel>
    </StackPanel>
  </ScrollViewer>
</Window>
"@
}
function Get-GuiLogPath { return Join-Path (Join-Path $env:APPDATA 'roe-join') 'gui.log' }
function Write-GuiLog([string]$Text) {
    try {
        $path = Get-GuiLogPath
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $path) | Out-Null
        [IO.File]::AppendAllText($path, ('{0:yyyy-MM-dd HH:mm:ss} {1}' -f (Get-Date), $Text) + "`r`n")
    } catch { }
}
function Get-Brush([string]$Level) {
    $role = switch ($Level) {
        'error' { 'Error' }
        'warn'  { 'Warning' }
        'muted' { 'Secondary' }
        default { 'Ink' }
    }
    return $gui.Window.FindResource($role)
}
function Set-Text($Control, [string]$Text, [string]$Level = 'info') {
    $Control.Tag = $null
    $Control.Text = $Text
    $Control.Foreground = Get-Brush $Level
}
# Render the worker's existing status text. Preserve notices and older servers' INFO replies.
function Set-GuiServerStatus([string]$Text, [string]$Level = 'info') {
    $gui.LastStats = @{ Text = $Text; Level = $Level }
    if ($Text -match '^Contacting (.+) \.\.\.$') { $Text = $gui.Strings.Contacting -f $Matches[1] }
    elseif ($Text -eq 'Add the server the host gave you: Add server... (its IP address or domain).') { $Text = $gui.Strings.AddFirst }
    elseif ($Text -eq 'No answer from the account service: the server may be down, or it has no accounts (then it takes a plain name).') { $Text = $gui.Strings.NoServerInfo }
    $notes = New-Object 'System.Collections.Generic.List[string]'
    $regionPattern = '^(?<region>.+ \([a-z]{1,12}\)): (?:offline|(?<online>\d+) online, (?<queued>\d+) searching(?: \((?<modes>[^)]*)\))?, (?<games>\d+) match(?:es)?)(?:\.(?: (?<notice>.*))?)?$'
    $rows = @(foreach ($line in ($Text -split "\r?\n")) {
        # Periodic game updates prefix the first region with a timestamp and "On the server now:".
        $prefix = [regex]::Match($line, '^(?:\[(?<time>\d{2}:\d{2})\] )?On the server now: ')
        $region = [regex]::Match($line.Substring($prefix.Length), $regionPattern)
        if (-not $region.Success) {
            $notes.Add($line)
            continue
        }
        if ($prefix.Groups['time'].Success) { $notes.Add('[' + $prefix.Groups['time'].Value + ']') }
        if ($region.Groups['notice'].Success) { $notes.Add($region.Groups['notice'].Value) }
        $offline = -not $region.Groups['online'].Success
        [pscustomobject]@{
            Region  = $region.Groups['region'].Value
            Online  = if ($offline) { $gui.Strings.Offline } else { $region.Groups['online'].Value }
            Queued  = if ($offline) { '-' } else { $region.Groups['queued'].Value }
            Modes   = if ($offline) { '-' } else { $region.Groups['modes'].Value }
            Games   = if ($offline) { '-' } else { $region.Groups['games'].Value }
            Offline = $offline
        }
    })
    $gui.C.RegionTable.ItemsSource = $rows
    Set-Text $gui.C.ServerStats ($notes -join "`n") $Level
}
# A line for the player: the status, the details and the log.
function Add-Line([string]$Text, [string]$Level = 'info', [string]$DisplayKey = '', [object[]]$Values = @()) {
    if ($Level -ne 'info') { Write-GuiLog "[$Level] $Text" } else { Write-GuiLog $Text }
    $gui.C.DetailsBox.AppendText("$Text`r`n")
    $gui.C.DetailsBox.ScrollToEnd()
    [void]$gui.Recent.Add($Text)
    while ($gui.Recent.Count -gt 12) { $gui.Recent.RemoveAt(0) }
    if ($DisplayKey) { Set-GuiNote $gui.C.StatusText $DisplayKey $Level $Values }
    else { Set-Text $gui.C.StatusText $Text $Level }
}
function Show-GuiError($Record, [string]$Prefix = '') {
    Write-GuiLog "$($Record | Out-String)$($Record.ScriptStackTrace)".Trim()
    Add-Line ($Prefix + (Get-ErrorMessage $Record)) 'error'
}
function Show-Message([string]$Text, [string]$Buttons = 'OK', [string]$Icon = 'Information', [string]$Default = 'OK') {
    return "$([Windows.MessageBox]::Show($gui.Window, $Text, 'Ring of Elysium Launcher', $Buttons, $Icon, $Default))"
}
# A question with a text field; $null when cancelled.
function Show-InputDialog([string]$Prompt, [string]$Context, [string]$Default) {
    $dialog = New-GuiWindow (Get-InputXaml)
    Set-GuiTextResources $dialog
    if ($Prompt -eq 'Your name (1 to 24 characters)') { $Prompt = $gui.Strings.PlayerName }
    if ($gui.Window -and $gui.Window.IsLoaded) { $dialog.Owner = $gui.Window } else { $dialog.WindowStartupLocation = 'CenterScreen' }
    $contextText = $dialog.FindName('ContextText')
    $contextText.Text = $Context
    if (-not $Context) { $contextText.Visibility = 'Collapsed' }
    $dialog.FindName('PromptText').Text = "${Prompt}:"
    $box = $dialog.FindName('AnswerBox')
    $box.Text = $Default
    $dialog.FindName('OkButton').Add_Click({ [Windows.Window]::GetWindow($this).DialogResult = $true })
    $dialog.Add_ContentRendered({ $box = $this.FindName('AnswerBox'); [void]$box.Focus(); $box.SelectAll() })
    if (-not $dialog.ShowDialog()) { return $null }
    return $box.Text
}
# A question of the worker (join-roe-os.cmd's Ask): yes/no ones as a message box, others with a text field.
function Show-Question($Request) {
    try {
        $context = (@($gui.Recent) | Select-Object -Last 8) -join "`n"
        $gui.Recent.Clear()
        if ($Request.Question -match '^(.*?)\s*\(y/n\)$') {
            $text = (@($context, $Matches[1]) | Where-Object { $_ }) -join "`n`n"
            $default = if ($Request.Default -match '^[yY]') { 'Yes' } else { 'No' }
            $Request.Answer = if ((Show-Message $text 'YesNo' 'Question' $default) -eq 'Yes') { 'y' } else { 'n' }
        } else {
            $answer = Show-InputDialog $Request.Question $context $Request.Default
            if ($null -eq $answer) { $Request.Cancelled = $true } else { $Request.Answer = $answer }
        }
    } catch {
        $Request.Cancelled = $true
        Show-GuiError $_
    } finally {
        $Request.Done.Set()
    }
}
# The events of the worker, on the window's thread.
function Receive-GuiEvents {
    if ($gui.Draining) { return }
    $gui.Draining = $true
    try {
        $item = $null
        while ($sync.Events.TryDequeue([ref]$item)) {
            switch ($item.Kind) {
                'line' { Add-Line $item.Data.Text $item.Data.Level }
                'ask' { Show-Question $item.Data }
                'front' {
                    if ($gui.Window.WindowState -eq 'Minimized') { $gui.Window.WindowState = 'Normal' }
                    [void]$gui.Window.Activate()
                }
                'stats' { Set-GuiServerStatus $item.Data }
                'game' {
                    $gui.GameRunning = $true
                    Update-Controls
                    if ($item.Data) {
                        Set-GuiNote $gui.C.VoiceStatus VoiceActive
                        Add-Line 'Game running. This window puts the original voice DLL back when the game exits.'
                    } else {
                        Set-GuiNote $gui.C.VoiceStatus VoiceSessionOff muted
                        Add-Line 'Game running.'
                    }
                    Set-Text $gui.C.VoiceNote ''
                }
                'done' { Complete-Work $item.Data }
                'side-done' { Complete-SideWork $item.Data }
            }
        }
    } catch {
        Show-GuiError $_
    } finally {
        $gui.Draining = $false
    }
}
# The worker: a runspace with join-roe-os.cmd and this file's functions, for one piece of work at a time.
function New-Worker([string]$Code) {
    $runspace = [runspacefactory]::CreateRunspace()
    $runspace.ApartmentState = 'MTA'
    $runspace.ThreadOptions = 'ReuseThread'
    $runspace.Open()
    $runspace.SessionStateProxy.SetVariable('sync', $sync)
    $worker = [powershell]::Create()
    $worker.Runspace = $runspace
    [void]$worker.AddScript($Code).Invoke()
    if ($worker.Streams.Error.Count) { throw "The background part could not load join-roe-os.cmd: $($worker.Streams.Error[0])" }
    $worker.Commands.Clear()
    return $worker
}
# Queues work for the worker; OnDone gets its done event on the window's thread. A newer request
# for the server line replaces one still waiting.
function Start-Work([string]$Command, [hashtable]$Arguments, [scriptblock]$OnDone) {
    if ($Command -eq 'Invoke-ServerJob') { foreach ($queued in @($gui.Queue | Where-Object { $_.Command -eq $Command })) { $gui.Queue.Remove($queued) } }
    [void]$gui.Queue.Add([pscustomobject]@{ Command = $Command; Arguments = $Arguments; OnDone = $OnDone })
    Start-NextWork
}
# Work next to the worker's (which waits for the game while it runs): the admin page. One at a
# time, in a second runspace made at its first use.
function Start-SideWork([string]$Command, [hashtable]$Arguments, [scriptblock]$OnDone) {
    if ($gui.SideJob) { return }
    if (-not $gui.SideWorker) { $gui.SideWorker = New-Worker $gui.Code }
    $gui.SideJob = $Command
    $gui.SideOnDone = $OnDone
    $gui.SideWorker.Commands.Clear()
    [void]$gui.SideWorker.AddCommand('Invoke-Work').AddParameter('Command', $Command).AddParameter('Arguments', $Arguments).AddParameter('Event', 'side-done')
    $gui.SideHandle = $gui.SideWorker.BeginInvoke()
    Update-Controls
}
function Complete-SideWork($Done) {
    try { [void]$gui.SideWorker.EndInvoke($gui.SideHandle) } catch { }
    $gui.SideWorker.Streams.ClearStreams()
    $onDone = $gui.SideOnDone
    $gui.SideJob = $null
    $gui.SideOnDone = $null
    if (-not $Done.Ok -and $Done.Details) { Write-GuiLog $Done.Details }
    try {
        if ($onDone) { & $onDone $Done } elseif (-not $Done.Ok) { Add-Line $Done.Message 'error' }
    } catch { Show-GuiError $_ }
    Update-Controls
}
function Start-NextWork {
    if (-not $gui.Job -and $gui.Queue.Count) {
        $next = $gui.Queue[0]
        $gui.Queue.RemoveAt(0)
        $gui.Job = $next.Command
        $gui.OnDone = $next.OnDone
        $gui.Worker.Commands.Clear()
        [void]$gui.Worker.AddCommand('Invoke-Work').AddParameter('Command', $next.Command).AddParameter('Arguments', $next.Arguments)
        $gui.Handle = $gui.Worker.BeginInvoke()
    }
    Update-Controls
}
function Complete-Work($Done) {
    try { [void]$gui.Worker.EndInvoke($gui.Handle) } catch { }
    $gui.Worker.Streams.ClearStreams()
    $onDone = $gui.OnDone
    $gui.Job = $null
    $gui.OnDone = $null
    if (-not $Done.Ok -and $Done.Details) { Write-GuiLog $Done.Details }
    try {
        if ($onDone) { & $onDone $Done } elseif (-not $Done.Ok) { Add-Line $Done.Message 'error' }
    } catch { Show-GuiError $_ }
    Start-NextWork
}
function Update-Controls {
    $playing = [bool]$gui.Playing
    foreach ($name in @('ServerBox', 'AddServerButton', 'AccountBox', 'BrowseButton', 'Dx12Box', 'VoiceBox', 'VoiceButton', 'FirewallOnButton', 'FirewallOffButton',
            'FirewallResetButton', 'FirewallShowButton', 'ExportButton', 'ImportButton')) { $gui.C[$name].IsEnabled = -not $playing }
    # The admin page also while the game runs: it has a worker of its own (Start-SideWork).
    $gui.C.AdminButton.IsEnabled = -not $gui.SideJob
    $gui.C.PlayButton.IsEnabled = -not $playing
    $gui.C.PlayButton.Content = if ($gui.GameRunning) { $gui.Strings.Running } elseif ($playing) { $gui.Strings.Joining } else { $gui.Strings.Play }
}
function Get-SelectedServer {
    $index = $gui.C.ServerBox.SelectedIndex
    if ($index -ge 0 -and $index -lt @($gui.Servers).Count) { return $gui.Servers[$index].address }
    return ''
}
# The server list from roe-join.json, Select (an address) selected, else the most recent one.
function Update-ServerList([string]$Select) {
    $gui.Updating = $true
    try {
        $gui.Servers = @(Get-OfferedServers (Read-Settings))
        $box = $gui.C.ServerBox
        $box.Items.Clear()
        $index = 0
        for ($i = 0; $i -lt $gui.Servers.Count; $i++) {
            [void]$box.Items.Add((Get-ServerLabel $gui.Servers[$i]))
            if ($Select -and (Get-ServerFolderName $gui.Servers[$i].address) -eq (Get-ServerFolderName $Select)) { $index = $i }
        }
        if ($gui.Servers.Count) { $box.SelectedIndex = $index }
    } finally {
        $gui.Updating = $false
    }
    Update-AccountList
}
# The accounts of the selected server, the most recent first, and "Create a new account".
function Update-AccountList {
    $gui.Updating = $true
    try {
        $server = Get-SelectedServer
        $gui.Accounts = if ($server) { Read-Accounts (Get-AccountFolder $server) } else { New-Object Collections.ArrayList }
        $box = $gui.C.AccountBox
        $box.Items.Clear()
        foreach ($account in $gui.Accounts) { [void]$box.Items.Add($account.name) }
        [void]$box.Items.Add($gui.Strings.NewAccount)
        $box.SelectedIndex = 0
    } finally {
        $gui.Updating = $false
    }
    Update-AdminPanel
}
# The selected account's saved entry, or $null for "Create a new account".
function Get-SelectedAccount {
    $index = $gui.C.AccountBox.SelectedIndex
    if ($index -ge 0 -and $index -lt @($gui.Accounts).Count) { return $gui.Accounts[$index] }
    return $null
}
# The admin page's part under Advanced: there only for an account with GM rights on the selected server.
function Update-AdminPanel {
    $roles = if ($gui.RolesServer -and $gui.RolesServer -eq (Get-SelectedServer)) { $gui.Roles } else { $null }
    $gui.C.AdminPanel.Visibility = if (Test-ShowAdmin $roles (Get-SelectedAccount)) { 'Visible' } else { 'Collapsed' }
}
function Open-GuiAdmin {
    $server = Get-SelectedServer
    $entry = Get-SelectedAccount
    if (-not $server -or -not $entry -or -not $entry.token -or $gui.SideJob) { return }
    Add-Line "Opening the admin page for $($entry.name) ..."
    Start-SideWork 'Invoke-AdminJob' @{ Server = $server; Token = "$($entry.token)" } {
        param($done)
        if ($done.Ok) { Add-Line 'The admin page is open in your browser (its login link works once, for one minute).' } else { Add-Line "Could not open the admin page: $($done.Message)" 'error' }
    }
}
function Request-ServerInfo {
    $server = Get-SelectedServer
    if (-not $server) { Set-GuiServerStatus 'Add the server the host gave you: Add server... (its IP address or domain).' 'muted'; return }
    Set-GuiServerStatus "Contacting $server ..." 'muted'
    Start-Work 'Invoke-ServerJob' @{ Server = $server } { param($done) Show-ServerInfo $done }
}
function Show-ServerInfo($Done) {
    if (-not $Done.Ok) { Set-GuiServerStatus $Done.Message 'error'; return }
    $server = $Done.Result.Server
    if ((Get-SelectedServer) -ne $server) { return }  # another one was selected meanwhile; its request follows
    $contact = $Done.Result.Contact
    $gui.Contact = $contact
    $gui.ContactServer = $server
    $gui.Roles = $Done.Result.Roles
    $gui.RolesServer = $server
    if ($contact.Name -and -not $gui.Playing) {
        $servers = @(Get-OfferedServers (Read-Settings))
        if (Set-ServerName $servers $server $contact.Name) { Update-Settings @{ servers = $servers }; Update-ServerList $server }
    }
    $line = Get-ServerInfoText $contact
    Set-GuiServerStatus $line.Text $line.Level
    if (-not $gui.Playing) {
        $index = $gui.C.AccountBox.SelectedIndex
        Update-AccountList
        if ($index -lt $gui.C.AccountBox.Items.Count) { $gui.C.AccountBox.SelectedIndex = $index }
    }
    Update-AdminPanel
}
# While the window is open (Start-Gui's timer): the region table of the selected server again, from a
# server that answered STATS, only while the worker has nothing else to do and no game is joined or
# runs (the play step sends the numbers itself then). Get-ServerStats asks at most every 10 s.
function Update-GuiStats {
    $server = Get-SelectedServer
    if (-not $server -or -not $gui.Contact -or -not $gui.Contact.Regions -or $gui.ContactServer -ne $server) { return }
    if ($gui.Playing -or $gui.Job -or $gui.Queue.Count) { return }
    Start-Work 'Invoke-StatsJob' @{ Server = $server } { param($done) Show-GuiStats $done }
}
# The refreshed table, with the server line's notices (Get-ServerInfoText); a failed or empty answer
# keeps the table as it is.
function Show-GuiStats($Done) {
    if (-not $Done.Ok -or -not $Done.Result.Regions -or $gui.Playing) { return }
    if ($Done.Result.Server -ne (Get-SelectedServer) -or $Done.Result.Server -ne $gui.ContactServer) { return }
    $gui.Contact.Regions = $Done.Result.Regions
    $line = Get-ServerInfoText $gui.Contact
    Set-GuiServerStatus $line.Text $line.Level
}
# The game folder: the Ring of Elysium folder (GameBase) and the DirectX 12 box (Dx12: its XVersion
# folder). Client is the resulting folder when it has Europa_Client.exe, else ''.
function Update-GameFolder {
    $gui.Updating = $true
    try { $gui.C.Dx12Box.IsChecked = [bool]$gui.Dx12 } finally { $gui.Updating = $false }
    $gui.C.GameBox.Text = $gui.GameBase
    $choice = Get-GameFolderChoice $gui.GameBase ([bool]$gui.Dx12)
    $gui.Client = $choice.Folder
    if (-not $gui.GameBase) {
        Set-GuiNote $gui.C.GameNote LocateGame warn
    } elseif ($choice.Problem) {
        Set-Text $gui.C.GameNote $choice.Problem 'warn'
    } else {
        if ($gui.Dx12) { Set-GuiNote $gui.C.GameNote Dx12 muted @($choice.Folder) }
        else { Set-GuiNote $gui.C.GameNote Dx11 muted }
    }
}
# Checks the game build of the chosen folder in the background and saves it (roe-join.json
# "client": the full folder, as join-roe-os.cmd keeps it).
function Save-GuiGameFolder {
    if (-not $gui.Client) { Add-Line (Get-GameFolderChoice $gui.GameBase ([bool]$gui.Dx12)).Problem 'error'; return }
    $folder = $gui.Client
    Add-Line "Checking the game in $folder ..." info Checking @($folder)
    Start-Work 'Get-GameFolder' @{ Folder = $folder } {
        param($done)
        if (-not $done.Ok) { Add-Line $done.Message 'error'; return }
        $split = Split-GameFolder $done.Result
        $gui.GameBase = $split.Base
        $gui.Dx12 = $split.Dx12
        Update-Settings @{ client = $done.Result }
        Update-GameFolder
        Update-Voice
        Add-Line "Game folder: $($done.Result) (the tested version)." info FolderVerified @($done.Result)
    }
}
function Update-Voice {
    $gui.Updating = $true
    try { $gui.C.VoiceBox.IsChecked = (Read-Settings).voice -ne $false } finally { $gui.Updating = $false }
    if (-not $gui.C.VoiceBox.IsChecked) {
        Set-GuiNote $gui.C.VoiceStatus VoiceOff muted
        Set-Text $gui.C.VoiceNote ''
        $gui.C.VoiceButton.Visibility = 'Collapsed'
        return
    }
    $gui.C.VoiceButton.Visibility = 'Visible'
    $dll = Get-GuiVoiceDll
    if (-not (Test-Path -LiteralPath $dll -PathType Leaf)) {
        Set-GuiNote $gui.C.VoiceStatus VoiceFileMissing warn
        Set-GuiNote $gui.C.VoiceNote VoiceMissing warn @($voiceFile)
        return
    }
    $problem = Get-VoiceDllProblem $dll $(if (Test-Client $gui.Client) { $gui.Client } else { '' })
    if ($problem) {
        Set-GuiNote $gui.C.VoiceStatus VoiceFileInvalid warn
        Set-GuiNote $gui.C.VoiceNote VoiceProblem warn @($problem)
    } else {
        Set-GuiNote $gui.C.VoiceStatus VoiceAvailable
        Set-GuiNote $gui.C.VoiceNote VoiceReady muted @($dll)
    }
}
function Update-FirewallText {
    $firewall = (Read-Settings).firewall
    $gui.FirewallState = if ($null -eq $firewall) { 'FirewallPending' } elseif ($firewall) { 'FirewallOn' } else { 'FirewallOff' }
    $gui.C.FirewallText.Text = $gui.Strings.($gui.FirewallState) + ' ' + $gui.Strings.FirewallHelp
}
# A folder picker; '' when cancelled.
function Select-Folder([string]$Description, [string]$Start) {
    $owner = [Windows.Interop.WindowInteropHelper]::new($gui.Window).EnsureHandle()
    $dialog = [Windows.Forms.FolderBrowserDialog]::new()
    $dialogOwner = [Windows.Forms.NativeWindow]::new()
    try {
        $dialogOwner.AssignHandle($owner)
        $dialog.Description = $Description
        $dialog.ShowNewFolderButton = $false
        if ([IO.Directory]::Exists($Start)) { $dialog.SelectedPath = $Start }
        if ($dialog.ShowDialog($dialogOwner) -eq [Windows.Forms.DialogResult]::OK) { return $dialog.SelectedPath }
        return ''
    } finally {
        $dialogOwner.ReleaseHandle()
        $dialog.Dispose()
    }
}
function Select-GameFolder {
    $path = Select-Folder $gui.Strings.LocateGame $gui.GameBase
    if (-not $path) { return }
    # An XVersion folder picked directly: the folder above it, with DirectX 12.
    $split = Split-GameFolder $path
    $gui.GameBase = $split.Base
    if ($split.Dx12) { $gui.Dx12 = $true }
    Update-GameFolder
    Save-GuiGameFolder
}
function Set-GuiDx12 {
    $gui.Dx12 = [bool]$gui.C.Dx12Box.IsChecked
    Update-GameFolder
    if ($gui.GameBase) { Save-GuiGameFolder }
}
function Select-VoiceFolder {
    $start = Split-Path -Parent (Get-GuiVoiceDll)
    $path = Select-Folder ($gui.Strings.VoiceFolder -f $voiceFile) $start
    if (-not $path) { return }
    $dll = Resolve-VoiceDll $path
    $problem = Get-VoiceDllProblem $dll $(if (Test-Client $gui.Client) { $gui.Client } else { '' })
    if ($problem) { Add-Line "Voice chat: $problem." 'error'; return }
    Update-Settings @{ voice_dll = [IO.Path]::GetFullPath($dll); voice = $true }
    Update-Voice
    Add-Line "Voice chat: our $voiceFile is $dll." info VoicePath @($dll)
}
function Add-GuiServer {
    $address = Show-InputDialog $gui.Strings.Address $gui.Strings.AddressHelp ''
    if ($null -eq $address) { return }
    $address = $address.Trim()
    if (-not $address) { return }
    if (-not (Test-BackupAddress $address)) { Add-Line "That is no IP address or domain: $address" error BadAddress @($address); return }
    try { [void](Get-ServerHost $address) } catch { Show-GuiError $_; return }
    Update-Settings @{ servers = @(Add-ServerUse @(Get-OfferedServers (Read-Settings)) $address) }
    Update-ServerList $address
    Request-ServerInfo
}
function Start-Play {
    $server = Get-SelectedServer
    if (-not $server) { Add-Line 'Add the server first: Add server...' 'error'; return }
    if (-not (Test-Client $gui.Client)) {
        $problem = if ($gui.GameBase) { (Get-GameFolderChoice $gui.GameBase ([bool]$gui.Dx12)).Problem } else { '' }
        Add-Line $(if ($problem) { $problem } else { 'Choose the game folder first: Browse...' }) 'error'
        return
    }
    if ($null -eq (Read-Settings).firewall) {
        $answer = Show-Message $gui.Strings.AskFirewall 'YesNo' 'Question' 'Yes'
        Update-Settings @{ firewall = $answer -eq 'Yes' }
        Update-FirewallText
    }
    $voiceOn = [bool]$gui.C.VoiceBox.IsChecked
    $useVoice = $voiceOn
    if ($voiceOn) {
        $problem = Get-VoiceDllProblem (Get-GuiVoiceDll) $gui.Client
        if ($problem) {
            if ((Show-Message ("$problem`n`n" + $gui.Strings.WithoutVoice) 'YesNo' 'Question' 'Yes') -ne 'Yes') { return }
            $useVoice = $false
        }
    }
    Update-Settings @{ voice = $voiceOn }
    $entry = Get-SelectedAccount
    $gui.Playing = $true
    Add-Line "Joining $server ..." info ConnectTo @($server)
    Start-Work 'Invoke-PlayJob' @{ Client = $gui.Client; Server = $server; Token = "$($entry.token)"; AccountName = "$($entry.name)"; New = ($null -eq $entry); UseVoice = $useVoice } {
        param($done)
        $gui.Playing = $false
        $gui.GameRunning = $false
        if ($done.Ok) { Add-Line 'The game has exited.' info GameExited } else { Add-Line "Could not join: $($done.Message)" error JoinFailed @($done.Message) }
        Update-ServerList (Get-SelectedServer)
        Update-FirewallText
        Update-Voice
    }
}
function Set-GuiFirewall([string]$Action) {
    $client = if (Test-Client $gui.Client) { $gui.Client } else { '' }
    switch ($Action) {
        'on' {
            Update-Settings @{ firewall = $true }
            Add-Line 'Firewall rules on: the next Play sets them.'
        }
        'off' {
            Update-Settings @{ firewall = $false }
            Start-Work 'Remove-FolderRules' @{ Client = $client } {
                param($done)
                if ($done.Ok) { Add-Line 'Firewall rules off: join-roe-os.cmd no longer sets them (the game can reach the internet).' } else { Add-Line $done.Message 'error' }
            }
        }
        'reset' {
            if ((Show-Message $gui.Strings.ResetConfirm 'YesNo' 'Question' 'No') -ne 'Yes') { return }
            Start-Work 'Reset-AllRules' @{} $null
        }
        'show' {
            $gui.C.DetailsButton.IsChecked = $true
            Start-Work 'Show-Firewall' @{ Client = $client; Firewall = (Read-Settings).firewall } $null
        }
    }
    Update-FirewallText
}
function Export-GuiAccounts {
    $dialog = New-Object Microsoft.Win32.SaveFileDialog
    $dialog.FileName = 'roe-join-accounts.json'
    $dialog.Filter = "$($gui.Strings.Backup) (*.json)|*.json|$($gui.Strings.AllFiles) (*.*)|*.*"
    if ($dialog.ShowDialog($gui.Window) -ne $true) { return }
    $done = Export-Accounts $joinRoot (Read-Settings) $dialog.FileName
    Add-Line "Saved $($done.Accounts) accounts of $($done.Servers) servers in $($dialog.FileName). On the other PC: Import accounts... (or join-roe-os.cmd import <file>)."
    Add-Line $backupWarning 'warn'
}
function Import-GuiAccounts {
    $dialog = New-Object Microsoft.Win32.OpenFileDialog
    $dialog.Filter = "$($gui.Strings.Backup) (*.json)|*.json|$($gui.Strings.AllFiles) (*.*)|*.*"
    if ($dialog.ShowDialog($gui.Window) -ne $true) { return }
    Add-Line $backupWarning 'warn'
    Start-Work 'Import-Accounts' @{ Root = $joinRoot; Settings = (Read-Settings); File = $dialog.FileName } {
        param($done)
        if (-not $done.Ok) { Add-Line "Could not import: $($done.Message)" 'error'; return }
        Update-Settings @{ servers = @($done.Result.Servers) }
        $line = "Imported: $($done.Result.Added) new accounts, $($done.Result.Updated) updated (used more recently in the backup)."
        if (@($done.Result.Skipped).Count) { $line += " Skipped (another certificate): $($done.Result.Skipped -join ', ')." }
        Add-Line "$line You may delete the backup file now."
        Update-ServerList (Get-SelectedServer)
        Request-ServerInfo
    }
}
function Show-GuiDetails {
    $box = $gui.C.DetailsBox
    $path = Get-GuiLogPath
    try {
        if (Test-Path -LiteralPath $path -PathType Leaf) {
            $lines = @(Get-Content -LiteralPath $path -Encoding UTF8 -Tail 80 -ErrorAction Stop)
            if ($lines.Count) { $box.Text = ($lines -join "`r`n") + "`r`n" }
        }
    } catch { } # The current session's in-memory lines are still available.
    if (-not $box.Text.Trim()) { $box.Text = $gui.C.StatusText.Text + "`r`n" }
    $gui.Window.UpdateLayout()
    $box.BringIntoView()
    $box.ScrollToEnd()
}
function Open-GuiLog {
    $path = Get-GuiLogPath
    if (-not (Test-Path -LiteralPath $path)) { Write-GuiLog 'Log opened.' }
    Start-Process -FilePath 'notepad.exe' -ArgumentList "`"$path`""
}
# Control.Event runs Action; an error there becomes a line, never a crash.
function Add-Handler($Control, [string]$Event, [scriptblock]$Action) {
    $Control."Add_$Event"({ try { & $Action } catch { Show-GuiError $_ } }.GetNewClosure())
}
function Start-Gui([string]$Code) {
    $log = Get-GuiLogPath
    if ((Test-Path -LiteralPath $log) -and (Get-Item -LiteralPath $log).Length -gt 1MB) { Move-Item -LiteralPath $log -Destination ($log -replace '\.log$', '.old.log') -Force }
    Write-GuiLog "join-roe-os.cmd $joinVersion opens its window ($env:ROE_JOIN_SELF)."
    $window = New-GuiWindow (Get-GuiXaml)
    $gui.Window = $window
    # The administrator prompt belongs to this window (Get-PromptOwner).
    $window.Add_SourceInitialized({ $sync.Owner = (New-Object Windows.Interop.WindowInteropHelper $this).Handle })
    $gui.C = @{}
    foreach ($name in (Get-GuiControlNames)) { $gui.C[$name] = $window.FindName($name) }
    $gui.Recent = New-Object Collections.ArrayList
    $gui.Queue = New-Object Collections.ArrayList
    $gui.Job = $null; $gui.Playing = $false; $gui.GameRunning = $false; $gui.Updating = $false; $gui.Draining = $false
    $gui.SideJob = $null; $gui.SideWorker = $null; $gui.Code = $Code
    $gui.Roles = $null; $gui.RolesServer = ''

    Initialize-GuiLanguage
    $gui.Worker = New-Worker $Code

    $settings = Read-Settings
    $saved = "$($settings.client)"
    if (-not (Test-Client $saved)) {
        $guess = 'C:\Program Files (x86)\Steam\steamapps\common\Ring of Elysium'
        $saved = if (Test-Client $guess) { $guess } else { '' }
    }
    $split = Split-GameFolder $saved
    $gui.GameBase = $split.Base
    $gui.Dx12 = $split.Dx12
    Update-GameFolder
    Update-ServerList ''
    Update-Voice
    Update-FirewallText
    Update-Controls
    Set-GuiNote $gui.C.StatusText Ready muted

    Add-Handler $gui.C.ServerBox 'SelectionChanged' { if (-not $gui.Updating) { $gui.Roles = $null; $gui.RolesServer = ''; Update-AccountList; Request-ServerInfo } }
    Add-Handler $gui.C.AccountBox 'SelectionChanged' { if (-not $gui.Updating) { Update-AdminPanel } }
    Add-Handler $gui.C.AdminButton 'Click' { Open-GuiAdmin }
    Add-Handler $gui.C.AddServerButton 'Click' { Add-GuiServer }
    Add-Handler $gui.C.BrowseButton 'Click' { Select-GameFolder }
    Add-Handler $gui.C.Dx12Box 'Click' { if (-not $gui.Updating) { Set-GuiDx12 } }
    Add-Handler $gui.C.VoiceBox 'Click' { Update-Settings @{ voice = [bool]$gui.C.VoiceBox.IsChecked }; Update-Voice }
    Add-Handler $gui.C.VoiceButton 'Click' { Select-VoiceFolder }
    # Refresh after the player returns from downloading or moving the DLL.
    Add-Handler $window 'Activated' { if ($gui.Window.IsLoaded -and -not $gui.Playing) { Update-Voice } }
    Add-Handler $gui.C.PlayButton 'Click' { Start-Play }
    Add-Handler $gui.C.DetailsButton 'Checked' { Show-GuiDetails }
    Add-Handler $gui.C.FirewallOnButton 'Click' { Set-GuiFirewall 'on' }
    Add-Handler $gui.C.FirewallOffButton 'Click' { Set-GuiFirewall 'off' }
    Add-Handler $gui.C.FirewallResetButton 'Click' { Set-GuiFirewall 'reset' }
    Add-Handler $gui.C.FirewallShowButton 'Click' { Set-GuiFirewall 'show' }
    Add-Handler $gui.C.ExportButton 'Click' { Export-GuiAccounts }
    Add-Handler $gui.C.ImportButton 'Click' { Import-GuiAccounts }
    Add-Handler $gui.C.LogButton 'Click' { Open-GuiLog }
    $window.Add_Closing({
        param($sender, $e)
        if (-not $gui.Playing) { return }
        $answer = Show-Message $gui.Strings.CloseConfirm 'YesNo' 'Warning' 'No'
        if ($answer -ne 'Yes') { $e.Cancel = $true }
    })
    $timer = New-Object Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(100)
    $timer.Add_Tick({ Receive-GuiEvents })
    $timer.Start()
    # Who plays and searches where, while the window is open.
    $statsTimer = New-Object Windows.Threading.DispatcherTimer
    $statsTimer.Interval = [TimeSpan]::FromSeconds(15)
    Add-Handler $statsTimer 'Tick' { Update-GuiStats }
    $statsTimer.Start()
    # Our voice DLL left by a crash or a closed window: the original back first.
    Start-Work 'Restore-AllVoice' @{} $null
    Request-ServerInfo
    [void]$window.ShowDialog()
    $timer.Stop()
    $statsTimer.Stop()
    Write-GuiLog 'join-roe-os.cmd closed its window.'
}

# === Main part ================================================================================
# The code of the window: 6-console-only.cmd's (ROE_JOIN_CODE: settings, constants and functions)
# and this file's, as Get-JoinCode makes it for the worker.
function Get-WindowCode { return (Get-JoinCode $env:ROE_JOIN_CODE) + "`n" + (Get-JoinCode $env:ROE_JOIN_SELF) }
# The .ps1 copies the batch part writes (run-*.ps1), once PowerShell has read them.
Get-ChildItem -LiteralPath (Join-Path $env:APPDATA 'roe-join') -Filter 'run-*.ps1' -ErrorAction SilentlyContinue |
    Where-Object { $_.CreationTimeUtc -lt [DateTime]::UtcNow.AddMinutes(-10) } | Remove-Item -ErrorAction SilentlyContinue
try {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms
    if (-not $env:ROE_JOIN_SELF -or -not $env:ROE_JOIN_CODE) { throw 'Start 6-window-only.cmd by double-clicking it.' }
    $sync = [hashtable]::Synchronized(@{ Events = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]' })
    $gui = @{}
    $joinCode = Get-WindowCode
    # This thread: 6-console-only.cmd's functions, then Write-Host and Ask become the window's.
    . ([ScriptBlock]::Create((Get-JoinCode $env:ROE_JOIN_CODE)))
    Set-Item -Path function:Write-Host -Value ${function:Write-GuiHost}
    Set-Item -Path function:Ask -Value ${function:Read-GuiAnswer}
    Start-Gui $joinCode
} catch {
    $message = Get-ErrorMessage $_
    Write-GuiLog "6-window-only.cmd could not start its window: $message`r`n$($_ | Out-String)$($_.ScriptStackTrace)"
    try { [void][Windows.MessageBox]::Show("6-window-only.cmd could not start its window: $message`n`nDetails: $(Get-GuiLogPath)", 'Ring of Elysium 2022', 'OK', 'Error') } catch { }
}
[Environment]::Exit(0)
