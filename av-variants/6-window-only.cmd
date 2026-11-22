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
    Send-GuiEvent 'game' $true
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
function Get-GuiXaml {
    return @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Ring of Elysium 2022: join a server" Width="560" SizeToContent="Height"
        ResizeMode="CanMinimize" WindowStartupLocation="CenterScreen">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Padding" Value="10,3"/>
      <Setter Property="MinWidth" Value="90"/>
    </Style>
    <Style TargetType="TextBlock" x:Key="Heading">
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="Margin" Value="0,12,0,4"/>
    </Style>
    <!-- The text next to a check box: only the box itself toggles it. -->
    <Style TargetType="TextBlock" x:Key="CheckLabel">
      <Setter Property="Margin" Value="5,0,0,0"/>
      <Setter Property="VerticalAlignment" Value="Center"/>
      <Setter Property="TextWrapping" Value="Wrap"/>
      <Style.Triggers>
        <Trigger Property="IsEnabled" Value="False">
          <Setter Property="Foreground" Value="{x:Static SystemColors.GrayTextBrush}"/>
        </Trigger>
      </Style.Triggers>
    </Style>
  </Window.Resources>
  <StackPanel Margin="14,4,14,14">
    <TextBlock Style="{StaticResource Heading}" Text="Server"/>
    <DockPanel>
      <Button x:Name="AddServerButton" DockPanel.Dock="Right" Margin="6,0,0,0" Content="Add server..."/>
      <ComboBox x:Name="ServerBox"/>
    </DockPanel>
    <TextBlock x:Name="ServerStats" Margin="0,4,0,0" TextWrapping="Wrap"/>
    <TextBlock Style="{StaticResource Heading}" Text="Account"/>
    <ComboBox x:Name="AccountBox"/>
    <TextBlock Style="{StaticResource Heading}" Text="Game folder"/>
    <DockPanel>
      <Button x:Name="BrowseButton" DockPanel.Dock="Right" Margin="6,0,0,0" Content="Browse..."/>
      <CheckBox x:Name="Dx12Box" DockPanel.Dock="Right" Margin="8,0,2,0" VerticalAlignment="Center" Content="DirectX 12"/>
      <TextBox x:Name="GameBox" IsReadOnly="True" VerticalContentAlignment="Center"/>
    </DockPanel>
    <TextBlock x:Name="GameNote" Margin="0,4,0,0" TextWrapping="Wrap"/>
    <DockPanel Margin="0,14,0,0">
      <Button x:Name="VoiceButton" DockPanel.Dock="Right" Margin="6,0,0,0" Content="Choose folder..."/>
      <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
        <CheckBox x:Name="VoiceBox" VerticalAlignment="Center" AutomationProperties.Name="Voice chat"/>
        <TextBlock x:Name="VoiceLabel" Style="{StaticResource CheckLabel}" FontWeight="Bold" Text="Voice chat"
                   IsEnabled="{Binding IsEnabled, ElementName=VoiceBox}"/>
      </StackPanel>
    </DockPanel>
    <TextBlock x:Name="VoiceNote" Margin="0,4,0,0" TextWrapping="Wrap"/>
    <Button x:Name="PlayButton" Margin="0,16,0,0" Height="50" FontSize="20" FontWeight="Bold" Content="Play"/>
    <TextBlock x:Name="StatusText" Margin="0,10,0,0" TextWrapping="Wrap" MinHeight="20"/>
    <ToggleButton x:Name="DetailsButton" Margin="0,6,0,0" HorizontalAlignment="Left" Padding="10,2" Content="Details"/>
    <TextBox x:Name="DetailsBox" Margin="0,6,0,0" Height="170" IsReadOnly="True" TextWrapping="Wrap"
             VerticalScrollBarVisibility="Auto" FontFamily="Consolas" Visibility="Collapsed"/>
    <Expander x:Name="AdvancedBox" Margin="0,12,0,0" Header="Advanced">
      <StackPanel Margin="0,6,0,0">
        <TextBlock x:Name="FirewallText" TextWrapping="Wrap"/>
        <WrapPanel Margin="0,6,0,0">
          <Button x:Name="FirewallOnButton" Margin="0,0,6,6" Content="Firewall rules on"/>
          <Button x:Name="FirewallOffButton" Margin="0,0,6,6" Content="Firewall rules off"/>
          <Button x:Name="FirewallResetButton" Margin="0,0,6,6" Content="Reset all rules"/>
          <Button x:Name="FirewallShowButton" Margin="0,0,6,6" Content="Show the rules"/>
        </WrapPanel>
        <TextBlock Margin="0,6,0,0" TextWrapping="Wrap" Text="Account backup: one file with the keys of every account, to play with them on another PC (join-roe-os.cmd and join-roe-os.py read it too). Keep it private."/>
        <WrapPanel Margin="0,6,0,0">
          <Button x:Name="ExportButton" Margin="0,0,6,6" Content="Export accounts..."/>
          <Button x:Name="ImportButton" Margin="0,0,6,6" Content="Import accounts..."/>
          <Button x:Name="LogButton" Margin="0,0,6,6" Content="Open the log"/>
        </WrapPanel>
        <StackPanel x:Name="AdminPanel" Margin="0,6,0,0" Visibility="Collapsed">
          <TextBlock TextWrapping="Wrap" Text="This account is a GM on this server: the admin page has its settings (bots, matchmaking) and status, in your browser."/>
          <WrapPanel Margin="0,6,0,0">
            <Button x:Name="AdminButton" Margin="0,0,6,6" Content="Open the admin page"/>
          </WrapPanel>
        </StackPanel>
      </StackPanel>
    </Expander>
  </StackPanel>
</Window>
'@
}
function Get-GuiControlNames {
    return @('ServerBox', 'AddServerButton', 'ServerStats', 'AccountBox', 'GameBox', 'BrowseButton', 'Dx12Box', 'GameNote', 'VoiceBox', 'VoiceButton', 'VoiceNote',
        'PlayButton', 'StatusText', 'DetailsButton', 'DetailsBox', 'AdvancedBox', 'FirewallText', 'FirewallOnButton', 'FirewallOffButton', 'FirewallResetButton',
        'FirewallShowButton', 'ExportButton', 'ImportButton', 'LogButton', 'AdminPanel', 'AdminButton', 'VoiceLabel')
}
function Get-InputXaml {
    return @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Ring of Elysium 2022" Width="440" SizeToContent="Height" ResizeMode="NoResize"
        WindowStartupLocation="CenterOwner" ShowInTaskbar="False">
  <StackPanel Margin="14">
    <TextBlock x:Name="ContextText" Margin="0,0,0,10" TextWrapping="Wrap"/>
    <TextBlock x:Name="PromptText" TextWrapping="Wrap"/>
    <TextBox x:Name="AnswerBox" Margin="0,4,0,0"/>
    <StackPanel Margin="0,14,0,0" Orientation="Horizontal" HorizontalAlignment="Right">
      <Button x:Name="OkButton" Width="86" Padding="0,3" IsDefault="True" Content="OK"/>
      <Button Width="86" Margin="6,0,0,0" Padding="0,3" IsCancel="True" Content="Cancel"/>
    </StackPanel>
  </StackPanel>
</Window>
'@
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
    switch ($Level) {
        'error' { return [Windows.Media.Brushes]::Firebrick }
        'warn' { return New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(0xA0, 0x50, 0x00)) }
        'muted' { return [Windows.SystemColors]::GrayTextBrush }
    }
    return [Windows.SystemColors]::ControlTextBrush
}
function Set-Text($Control, [string]$Text, [string]$Level = 'info') {
    $Control.Text = $Text
    $Control.Foreground = Get-Brush $Level
}
# The server line: one region per line, an offline one (Format-Stats) greyed.
function Set-StatsText($Control, [string]$Text, [string]$Level = 'info') {
    Set-Text $Control '' $Level
    $lines = @($Text -split "`n")
    for ($i = 0; $i -lt $lines.Count; ++$i) {
        if ($i) { $Control.Inlines.Add((New-Object Windows.Documents.LineBreak)) }
        $run = New-Object Windows.Documents.Run $lines[$i]
        if ($lines[$i] -match '\): offline\.?$') { $run.Foreground = Get-Brush 'muted' }
        $Control.Inlines.Add($run)
    }
}
# A line for the player: the status, the details and the log.
function Add-Line([string]$Text, [string]$Level = 'info') {
    if ($Level -ne 'info') { Write-GuiLog "[$Level] $Text" } else { Write-GuiLog $Text }
    $gui.C.DetailsBox.AppendText("$Text`r`n")
    $gui.C.DetailsBox.ScrollToEnd()
    [void]$gui.Recent.Add($Text)
    while ($gui.Recent.Count -gt 12) { $gui.Recent.RemoveAt(0) }
    Set-Text $gui.C.StatusText $Text $Level
}
function Show-GuiError($Record, [string]$Prefix = '') {
    Write-GuiLog "$($Record | Out-String)$($Record.ScriptStackTrace)".Trim()
    Add-Line ($Prefix + (Get-ErrorMessage $Record)) 'error'
}
function Show-Message([string]$Text, [string]$Buttons = 'OK', [string]$Icon = 'Information', [string]$Default = 'OK') {
    return "$([Windows.MessageBox]::Show($gui.Window, $Text, 'Ring of Elysium 2022', $Buttons, $Icon, $Default))"
}
# A question with a text field; $null when cancelled.
function Show-InputDialog([string]$Prompt, [string]$Context, [string]$Default) {
    $dialog = [Windows.Markup.XamlReader]::Parse((Get-InputXaml))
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
                'stats' { Set-StatsText $gui.C.ServerStats $item.Data }
                'game' {
                    $gui.GameRunning = $true
                    Update-Controls
                    Add-Line 'Game running. This window puts the original voice DLL back when the game exits.'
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
    $gui.C.PlayButton.Content = if ($gui.GameRunning) { 'Game running' } elseif ($playing) { 'Joining...' } else { 'Play' }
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
        [void]$box.Items.Add('Create a new account')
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
    if (-not $server) { Set-Text $gui.C.ServerStats 'Add the server the host gave you: Add server... (its IP address or domain).' 'muted'; return }
    Set-Text $gui.C.ServerStats "Contacting $server ..." 'muted'
    Start-Work 'Invoke-ServerJob' @{ Server = $server } { param($done) Show-ServerInfo $done }
}
function Show-ServerInfo($Done) {
    if (-not $Done.Ok) { Set-Text $gui.C.ServerStats $Done.Message 'error'; return }
    $server = $Done.Result.Server
    if ((Get-SelectedServer) -ne $server) { return }  # another one was selected meanwhile; its request follows
    $contact = $Done.Result.Contact
    $gui.Roles = $Done.Result.Roles
    $gui.RolesServer = $server
    if ($contact.Name -and -not $gui.Playing) {
        $servers = @(Get-OfferedServers (Read-Settings))
        if (Set-ServerName $servers $server $contact.Name) { Update-Settings @{ servers = $servers }; Update-ServerList $server }
    }
    $line = Get-ServerInfoText $contact
    Set-StatsText $gui.C.ServerStats $line.Text $line.Level
    if (-not $gui.Playing) {
        $index = $gui.C.AccountBox.SelectedIndex
        Update-AccountList
        if ($index -lt $gui.C.AccountBox.Items.Count) { $gui.C.AccountBox.SelectedIndex = $index }
    }
    Update-AdminPanel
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
        Set-Text $gui.C.GameNote ('Choose the Ring of Elysium folder with Browse...: usually C:\Program Files (x86)\Steam\steamapps\common\Ring of Elysium. ' +
            'Tick DirectX 12 for the DX12 version.') 'warn'
    } elseif ($choice.Problem) {
        Set-Text $gui.C.GameNote $choice.Problem 'warn'
    } else {
        Set-Text $gui.C.GameNote $(if ($gui.Dx12) { "The DirectX 12 version: $($choice.Folder)" } else { 'The DirectX 11 version.' }) 'muted'
    }
}
# Checks the game build of the chosen folder in the background and saves it (roe-join.json
# "client": the full folder, as join-roe-os.cmd keeps it).
function Save-GuiGameFolder {
    if (-not $gui.Client) { Add-Line (Get-GameFolderChoice $gui.GameBase ([bool]$gui.Dx12)).Problem 'error'; return }
    $folder = $gui.Client
    Add-Line "Checking the game in $folder ..."
    Start-Work 'Get-GameFolder' @{ Folder = $folder } {
        param($done)
        if (-not $done.Ok) { Add-Line $done.Message 'error'; return }
        $split = Split-GameFolder $done.Result
        $gui.GameBase = $split.Base
        $gui.Dx12 = $split.Dx12
        Update-Settings @{ client = $done.Result }
        Update-GameFolder
        Update-Voice
        Add-Line "Game folder: $($done.Result) (the tested version)."
    }
}
function Update-Voice {
    $gui.Updating = $true
    try { $gui.C.VoiceBox.IsChecked = (Read-Settings).voice -ne $false } finally { $gui.Updating = $false }
    if (-not $gui.C.VoiceBox.IsChecked) {
        Set-Text $gui.C.VoiceNote 'Voice chat is off.' 'muted'
        $gui.C.VoiceButton.Visibility = 'Collapsed'
        return
    }
    $gui.C.VoiceButton.Visibility = 'Visible'
    $dll = Get-GuiVoiceDll
    $problem = Get-VoiceDllProblem $dll $(if (Test-Client $gui.Client) { $gui.Client } else { '' })
    if (-not (Test-Path -LiteralPath $dll -PathType Leaf)) {
        Set-Text $gui.C.VoiceNote ("Our $voiceFile is not next to join-roe-os.cmd or in its voice folder. Choose the folder that has it (the voice folder of the server package), " +
            "or download it from $voiceDownload.") 'warn'
    } elseif ($problem) {
        Set-Text $gui.C.VoiceNote "Voice chat: $problem. Choose the folder with ours." 'warn'
    } else {
        Set-Text $gui.C.VoiceNote "Our $voiceFile ($dll) goes into the game folder while the game runs; the original is put back afterwards." 'muted'
    }
}
function Update-FirewallText {
    $firewall = (Read-Settings).firewall
    $state = if ($null -eq $firewall) { 'not chosen yet (asked at the first Play)' } elseif ($firewall) { 'on' } else { 'off' }
    $gui.C.FirewallText.Text = "Firewall rules: $state. When on, the game can reach only the servers you join, nothing else on the internet (setting them needs administrator approval when the allowed addresses change)."
}
# A folder picker; '' when cancelled.
function Select-Folder([string]$Description, [string]$Start) {
    $dialog = New-Object Windows.Forms.FolderBrowserDialog
    $dialog.Description = $Description
    $dialog.ShowNewFolderButton = $false
    if ($Start -and (Test-Path -LiteralPath $Start -PathType Container)) { $dialog.SelectedPath = $Start }
    try { if ("$($dialog.ShowDialog())" -ne 'OK') { return '' }; return $dialog.SelectedPath } finally { $dialog.Dispose() }
}
function Select-GameFolder {
    $path = Select-Folder 'The Ring of Elysium folder (usually ...\steamapps\common\Ring of Elysium). Tick DirectX 12 for the DX12 version.' $gui.GameBase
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
    $path = Select-Folder "The folder with our $voiceFile (the voice folder of the server package)." $start
    if (-not $path) { return }
    $dll = Resolve-VoiceDll $path
    $problem = Get-VoiceDllProblem $dll $(if (Test-Client $gui.Client) { $gui.Client } else { '' })
    if ($problem) { Add-Line "Voice chat: $problem." 'error'; return }
    Update-Settings @{ voice_dll = [IO.Path]::GetFullPath($dll); voice = $true }
    Update-Voice
    Add-Line "Voice chat: our $voiceFile is $dll."
}
function Add-GuiServer {
    $address = Show-InputDialog 'Server address (IP or domain)' 'The host of the server gives you its address, for example 203.0.113.5 or play.example.org.' ''
    if ($null -eq $address) { return }
    $address = $address.Trim()
    if (-not $address) { return }
    if (-not (Test-BackupAddress $address)) { Add-Line "That is no IP address or domain: $address" 'error'; return }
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
        $answer = Show-Message ('join-roe-os.cmd can add Windows Firewall rules so the game reaches only the servers you join (it also tries the ' +
            "publisher's old servers). That needs administrator approval (a Windows prompt) when the allowed addresses change.`n`n" +
            'Add the firewall rules? (Change it later under Advanced.)') 'YesNo' 'Question' 'Yes'
        Update-Settings @{ firewall = $answer -eq 'Yes' }
        Update-FirewallText
    }
    $voiceOn = [bool]$gui.C.VoiceBox.IsChecked
    $useVoice = $voiceOn
    if ($voiceOn) {
        $problem = Get-VoiceDllProblem (Get-GuiVoiceDll) $gui.Client
        if ($problem) {
            if ((Show-Message "Voice chat: $problem.`n`nPlay without voice chat this time?" 'YesNo' 'Question' 'Yes') -ne 'Yes') { return }
            $useVoice = $false
        }
    }
    Update-Settings @{ voice = $voiceOn }
    $entry = Get-SelectedAccount
    $gui.Playing = $true
    Add-Line "Joining $server ..."
    Start-Work 'Invoke-PlayJob' @{ Client = $gui.Client; Server = $server; Token = "$($entry.token)"; AccountName = "$($entry.name)"; New = ($null -eq $entry); UseVoice = $useVoice } {
        param($done)
        $gui.Playing = $false
        $gui.GameRunning = $false
        if ($done.Ok) { Add-Line 'The game has exited.' } else { Add-Line "Could not join: $($done.Message)" 'error' }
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
            if ((Show-Message "Remove the firewall rules of every game folder (join-roe-os.cmd's and the server launcher's)? The next Play allows only its own server." 'YesNo' 'Question' 'No') -ne 'Yes') { return }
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
    $dialog.Filter = 'Account backup (*.json)|*.json|All files (*.*)|*.*'
    if ($dialog.ShowDialog($gui.Window) -ne $true) { return }
    $done = Export-Accounts $joinRoot (Read-Settings) $dialog.FileName
    Add-Line "Saved $($done.Accounts) accounts of $($done.Servers) servers in $($dialog.FileName). On the other PC: Import accounts... (or join-roe-os.cmd import <file>)."
    Add-Line $backupWarning 'warn'
}
function Import-GuiAccounts {
    $dialog = New-Object Microsoft.Win32.OpenFileDialog
    $dialog.Filter = 'Account backup (*.json)|*.json|All files (*.*)|*.*'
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
    $window = [Windows.Markup.XamlReader]::Parse((Get-GuiXaml))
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
    Set-Text $gui.C.StatusText 'Choose the server and the account, then Play.' 'muted'

    Add-Handler $gui.C.ServerBox 'SelectionChanged' { if (-not $gui.Updating) { $gui.Roles = $null; $gui.RolesServer = ''; Update-AccountList; Request-ServerInfo } }
    Add-Handler $gui.C.AccountBox 'SelectionChanged' { if (-not $gui.Updating) { Update-AdminPanel } }
    Add-Handler $gui.C.AdminButton 'Click' { Open-GuiAdmin }
    Add-Handler $gui.C.AddServerButton 'Click' { Add-GuiServer }
    Add-Handler $gui.C.BrowseButton 'Click' { Select-GameFolder }
    Add-Handler $gui.C.Dx12Box 'Click' { if (-not $gui.Updating) { Set-GuiDx12 } }
    Add-Handler $gui.C.VoiceBox 'Click' { Update-Settings @{ voice = [bool]$gui.C.VoiceBox.IsChecked }; Update-Voice }
    Add-Handler $gui.C.VoiceButton 'Click' { Select-VoiceFolder }
    Add-Handler $gui.C.PlayButton 'Click' { Start-Play }
    Add-Handler $gui.C.DetailsButton 'Checked' { $gui.C.DetailsBox.Visibility = 'Visible' }
    Add-Handler $gui.C.DetailsButton 'Unchecked' { $gui.C.DetailsBox.Visibility = 'Collapsed' }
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
        $answer = Show-Message ("join-roe-os.cmd is still joining or waits for the game to exit, to put the game's original $voiceFile back. " +
            'Close it anyway? Then the next start of join-roe-os.cmd puts it back.') 'YesNo' 'Warning' 'No'
        if ($answer -ne 'Yes') { $e.Cancel = $true }
    })
    $timer = New-Object Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(100)
    $timer.Add_Tick({ Receive-GuiEvents })
    $timer.Start()
    # Our voice DLL left by a crash or a closed window: the original back first.
    Start-Work 'Restore-AllVoice' @{} $null
    Request-ServerInfo
    [void]$window.ShowDialog()
    $timer.Stop()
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
