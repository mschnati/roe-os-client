# Virus scanner variants

Only for the test branch `av-friendly`: this folder never goes to main.

Full, working copies of join-roe-os.cmd without Start through Steam, each leaving one more thing
out, to scan one by one with Kaspersky. Unlike `av-probes/` (one pattern per file, nothing
real), each variant here is the real script and plays the same as join-roe-os.cmd minus the named
part. Made by `python3 tools/make_av_variants.py` from join-roe-os.cmd (never edit them by hand;
`--check` only compares, the tests check it too).

## The variants

| File | Differs from join-roe-os.cmd of this branch in |
|---|---|
| 1-no-steam.cmd | nothing: the same bytes as join-roe-os.cmd (Start through Steam removed: no Steam settings edits, no `steam.exe -shutdown`, no console hiding with DllImport) |
| 2-no-steam-no-filecheck.cmd | no game file check: no SHA-256 of game files, no list of proxy DLLs (`dinput8.dll`, `version.dll`, ...) and `data_exp.vfs`, no `--skip-file-check` |
| 3-no-steam-old-launch.cmd | the launch of the old join.cmd (56c61e0): `powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "& ([ScriptBlock]::Create((Get-Content -LiteralPath $env:ROE_JOIN_SELF -Raw)))"`, no `.ps1` copy of itself in `%APPDATA%\roe-join`, no `-ExecutionPolicy RemoteSigned -File` (the firewall step as administrator stays a `.ps1` copy with a JSON file) |
| 5-minimal.cmd | 2 and 3 together |
| 6-console-only.cmd | only the console (like the old join.cmd): no window code (no WPF, no runspaces, no `AddScript`); a double-click opens the console |
| 6-window-only.cmd | only the window (like the old join-gui.cmd): needs 6-console-only.cmd next to it and loads its functions (one `ScriptBlock::Create` of that file's functions, and a runspace with both files' code); always the window |
| 7-console-window.cmd | as 1, but the window's PowerShell starts without `-WindowStyle Hidden` (join-roe-os.cmd before 052f5ec, which now starts it hidden as the old join-gui.cmd): a minimized PowerShell console in the taskbar next to the window. The console form (arguments, a prompt) is unchanged |

There is no `4-no-steam-no-pinvoke.cmd`: without the Steam start, join-roe-os.cmd has no Add-Type
with DllImport or any other P/Invoke left (its only Add-Type loads the WPF assemblies), so every
variant here is already without it.

## How to scan

1. Copy the folder to a Windows PC with Kaspersky.
2. Right-click each file > Kaspersky > Scan for viruses (one at a time, so a verdict names one
   file). Scan `6-console-only.cmd` and `6-window-only.cmd` separately too.
3. Report which files it flags (name and verdict).

## What the result means

- 1 flagged, 2 clean: the game file check (hashing game files, the list of proxy DLL names) is
  the trigger.
- 1 flagged, 3 clean: the `.ps1` copy of itself with `-File` is the trigger; the old launch passes.
- 2 and 3 flagged, 5 clean: the two together; keep both changes.
- 5 flagged: neither; look at 6.
- 6-console-only clean, 6-window-only or 1 flagged: the window part (WPF, runspaces, loading its
  own code) is the trigger; two files as in 56c61e0 would pass.
- 6-console-only flagged: the trigger is in the shared part (firewall rules and the elevated
  step, the voice DLL copy, the TLS pin, the admin check); `av-probes/` narrows it down.
- All flagged: the mix counts, not one part; report the file as a false positive
  (opentip.kaspersky.com) or use separate-files/.

To play with a variant: put it where join-roe-os.cmd would be and double-click it (6-window-only.cmd
needs 6-console-only.cmd next to it). It shares the settings, accounts and keys with
join-roe-os.cmd.
