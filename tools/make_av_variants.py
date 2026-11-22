#!/usr/bin/env python3
"""Writes av-variants/ from join-roe-os.cmd (test branch only): full, working variants that each
leave one thing out, to scan one by one with a virus scanner. Run it after every change of
join-roe-os.cmd; --check only compares (test_join.py does too)."""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'join-roe-os.cmd'
FOLDER = ROOT / 'av-variants'

# The batch part's .ps1 copy of itself (the launch of 9d6e230).
COPY = '''\
rem PowerShell runs a script file only when it ends in .ps1: this file's text as one in
rem %APPDATA%\\roe-join (type, not copy: copy would take a download's mark along, and PowerShell
rem would refuse it). The script removes older ones.
if not exist "%APPDATA%\\roe-join\\" mkdir "%APPDATA%\\roe-join"
set "ROE_JOIN_PS1=%APPDATA%\\roe-join\\run-%RANDOM%%TIME:~-2%%RANDOM%.ps1"
type "%~f0" > "%ROE_JOIN_PS1%" || goto :no_script
'''
NO_SCRIPT = '''\
:no_script
echo join-roe-os.cmd could not write its script into "%APPDATA%\\roe-join".
pause
exit /b 1
'''
# The launch of 56c61e0: PowerShell reads this file's text and runs it as a script block.
OLD_START = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "& ([ScriptBlock]::Create((Get-Content -LiteralPath $env:ROE_JOIN_SELF -Raw)))"'
OLD_BATCH = f'''\
<# : batch part: runs the PowerShell code below from this same file, in a window or in this console
@echo off
setlocal DisableDelayedExpansion
set "ROE_JOIN_SELF=%~f0"
set "ROE_JOIN_ARGS=%*"
set "ROE_JOIN_WINDOW="
setlocal EnableDelayedExpansion
rem The window: no arguments and not typed in a command prompt, or --window (as join-roe-os.cmd).
rem PowerShell reads this file's text and runs it (the launch of the old join.cmd), no .ps1 copy.
set "ROE_JOIN_LINE=!cmdcmdline!"
if not defined ROE_JOIN_ARGS (
  if /i not "!ROE_JOIN_LINE: /c=!"=="!ROE_JOIN_LINE!" set "ROE_JOIN_WINDOW=1"
) else if /i "!ROE_JOIN_ARGS!"=="--window" (
  set "ROE_JOIN_WINDOW=1"
) else if /i "!ROE_JOIN_ARGS:~0,9!"=="--window " (
  set "ROE_JOIN_WINDOW=1"
)
if defined ROE_JOIN_WINDOW (
  start "" /min {OLD_START}
  exit /b 0
)
{OLD_START}
set "ROE_JOIN_EXIT=!ERRORLEVEL!"
if not "!ROE_JOIN_EXIT!"=="0" (
  echo.
  pause
)
exit /b !ROE_JOIN_EXIT!
#>
'''
CONSOLE_BATCH = f'''\
<# : batch part: runs the PowerShell code below from this same file in this console
@echo off
setlocal DisableDelayedExpansion
set "ROE_JOIN_SELF=%~f0"
set "ROE_JOIN_ARGS=%*"
set "ROE_JOIN_WINDOW="
{COPY}powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%ROE_JOIN_PS1%"
set "ROE_JOIN_EXIT=%ERRORLEVEL%"
if not "%ROE_JOIN_EXIT%"=="0" (
  echo.
  pause
)
exit /b %ROE_JOIN_EXIT%
{NO_SCRIPT}#>
'''
WINDOW_BATCH = f'''\
<# : batch part: opens the window below; its functions come from 6-console-only.cmd next to it
@echo off
setlocal DisableDelayedExpansion
set "ROE_JOIN_SELF=%~f0"
set "ROE_JOIN_ARGS=%*"
set "ROE_JOIN_WINDOW=1"
set "ROE_JOIN_CODE=%~dp06-console-only.cmd"
if not exist "%ROE_JOIN_CODE%" goto :no_console
{COPY}start "" /min powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%ROE_JOIN_PS1%"
exit /b 0
:no_console
echo 6-console-only.cmd is missing next to 6-window-only.cmd ("%~dp0"): download both into one folder.
pause
exit /b 1
{NO_SCRIPT}#>
'''
WINDOW_MAIN = '''\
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
'''

# name: what the variant differs in (also its first comment line and README.md's table).
VARIANTS = {
    '1-no-steam.cmd': 'identical to join-roe-os.cmd (without Start through Steam).',
    '2-no-steam-no-filecheck.cmd': 'also without the game file check (hashes of game files, the list of proxy DLLs and data_exp.vfs, --skip-file-check).',
    '3-no-steam-old-launch.cmd': 'the launch of the old join.cmd: powershell.exe -ExecutionPolicy Bypass -Command with ScriptBlock::Create of its own text, no .ps1 copy in %APPDATA%.',
    '5-minimal.cmd': '2 and 3 together: no game file check, the old launch (4, no P/Invoke, is already true for all).',
    '6-console-only.cmd': 'only the console: no window code (no WPF, no runspaces); a double-click opens the console.',
    '6-window-only.cmd': 'only the window: it loads the functions of 6-console-only.cmd next to it (as join-gui.cmd loaded join.cmd).',
    '7-console-window.cmd': 'as 1, but the window\'s PowerShell starts without -WindowStyle Hidden: a minimized console in the taskbar next to the window (join-roe-os.cmd before 052f5ec).',
}


def replace(text, old, new, count=1):
    if text.count(old) != count:
        raise SystemExit(f'join-roe-os.cmd changed: {old.splitlines()[0]!r} found {text.count(old)} times, expected {count}. Update tools/make_av_variants.py.')
    return text.replace(old, new)


def cut(text, start, end):
    """text without start up to (not including) end."""
    if text.count(start) != 1 or end not in text[text.find(start):]:
        raise SystemExit(f'join-roe-os.cmd changed: {start!r} or {end!r} not found once. Update tools/make_av_variants.py.')
    a = text.index(start)
    return text[:a] + text[text.index(end, a):]


def split(text):
    """(batch part with <# and #>, PowerShell part)."""
    head, mark, body = text.partition('\n#>\n')
    if not mark or not head.startswith('<# : '):
        raise SystemExit('join-roe-os.cmd has no batch part (<# : ... #>).')
    return head + mark, body


def no_filecheck(text):
    text = cut(text, '# Game files: before a join,', '# The server can name the oldest version')
    text = cut(text, '# --- Game files changed by other launchers', '# One request to the account service (TLS).')
    text = replace(text, '    Confirm-GameFiles $client $false\n', '')
    text = replace(text, '''    # --skip-file-check: no check of the game files (for players who changed them on purpose).
    $skipFileCheck = $argText -match '(^|\\s)--skip-file-check(?=\\s|$)'
    $argText = ($argText -replace '(^|\\s)--skip-file-check(?=\\s|$)', ' ').Trim()
''', '')
    text = replace(text, ' [--skip-file-check]', '')
    return replace(text, '    Confirm-GameFiles $client $skipFileCheck\n', '')


def old_launch(text):
    batch, body = split(text)
    if COPY not in batch:
        raise SystemExit('join-roe-os.cmd changed: its batch part has no .ps1 copy. Update tools/make_av_variants.py.')
    return OLD_BATCH + body


WINDOW_START = '# === The window ==='
MAIN_START = '# === Main part ==='
WINDOW_BRANCH = '# The window (ROE_JOIN_WINDOW from the batch part: no arguments, or --window).\n'


def console_only(text):
    batch, body = split(text)
    body = cut(body, WINDOW_START, MAIN_START)
    body = cut(body, WINDOW_BRANCH, '# The console.\n')
    body = replace(body, "        'The window: join-roe-os.cmd without arguments, or join-roe-os.cmd --window')",
                   "        'The window: 6-window-only.cmd next to this file')")
    return CONSOLE_BATCH + body


def window_only(text):
    batch, body = split(text)
    header = body[:body.index('param([string]$FirewallStep')]
    window = body[body.index(WINDOW_START):body.index(MAIN_START)]
    return WINDOW_BATCH + header + window + WINDOW_MAIN


def console_window(text):
    return replace(text, 'start "" /min powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -WindowStyle Hidden -File "!ROE_JOIN_PS1!"',
                   'start "" /min powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "!ROE_JOIN_PS1!"')


def label(name, text):
    """The variant's comment line right after the batch part (no details: they would add words to scan)."""
    note = f'# av-variants/{name}: made from join-roe-os.cmd by tools/make_av_variants.py (av-variants/README.md says how it differs).\n'
    return replace(text, '\n#>\n', '\n#>\n' + note)


def build(source):
    """The files of av-variants/ (name: bytes, CRLF) from join-roe-os.cmd's text."""
    text = source.replace('\r\n', '\n')
    split(text)
    made = {
        '1-no-steam.cmd': text,
        '2-no-steam-no-filecheck.cmd': no_filecheck(text),
        '3-no-steam-old-launch.cmd': old_launch(text),
        '5-minimal.cmd': old_launch(no_filecheck(text)),
        '6-console-only.cmd': console_only(text),
        '6-window-only.cmd': window_only(text),
        '7-console-window.cmd': console_window(text),
    }
    files = {name: content if name == '1-no-steam.cmd' else label(name, content) for name, content in made.items()}
    return {name: content.replace('\n', '\r\n').encode('ascii') for name, content in files.items()}


def main(argv):
    check = '--check' in argv
    wanted = build(SOURCE.read_bytes().decode('ascii'))
    stale = [name for name, data in wanted.items() if not (FOLDER / name).is_file() or (FOLDER / name).read_bytes() != data]
    extra = sorted(p.name for p in FOLDER.glob('*.cmd') if p.name not in wanted) if FOLDER.is_dir() else []
    if check:
        for name in stale:
            print(f'av-variants/{name} differs from join-roe-os.cmd: run tools/make_av_variants.py')
        for name in extra:
            print(f'av-variants/{name} is not made by tools/make_av_variants.py')
        return 1 if stale or extra else 0
    FOLDER.mkdir(exist_ok=True)
    for name in stale:
        (FOLDER / name).write_bytes(wanted[name])
        print(f'wrote av-variants/{name}')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
