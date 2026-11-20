# Virus scanner probes

Only for the test branch `av-friendly`: this folder never goes to main.

Kaspersky flagged join.cmd as `HEUR:Trojan.PowerShell.Agent.c`, a guess from patterns, not a
known virus. Each file here holds one pattern of join.cmd and nothing else, so a scan shows which
one the scanner reacts to. None does anything real: the PowerShell of each probe is a function
that is never called and a line that prints the probe's name.

## How to scan

1. Download this branch (or copy the folder) to a Windows PC with Kaspersky.
2. Right-click the folder `av-probes` > Kaspersky > Scan for viruses. Also scan `join.cmd` of
   this branch on its own.
3. Report which files it flags (the name and the verdict).

## The probes

Launch of PowerShell (from the batch part, with an empty PowerShell part):

| File | Pattern |
|---|---|
| probe-original-launch.cmd | join.cmd's launch on main: ScriptBlock::Create of its own text with `-ExecutionPolicy Bypass -STA -WindowStyle Hidden -NoProfile` |
| probe-bypass-hidden.cmd | only `-ExecutionPolicy Bypass -WindowStyle Hidden -NoProfile -STA`, no own text |
| probe-scriptblock.cmd | only ScriptBlock::Create of its own text, no Bypass, no Hidden |
| probe-baseline.cmd | the av-friendly launch alone: its text as a .ps1 copy in `%APPDATA%\roe-join`, `-File` with `-ExecutionPolicy RemoteSigned` |
| two-file/ | the two-file alternative: a plain join.cmd that runs join.ps1 next to it with `-File` |

The patterns in the PowerShell part (each with the av-friendly launch of probe-baseline.cmd, so
compare with that one):

| File | Pattern | In join.cmd |
|---|---|---|
| probe-gui-scriptblock.cmd | its own text parsed and run again with ScriptBlock::Create | main only |
| probe-runspace.cmd | a runspace loads its own text with AddScript | both |
| probe-elevation-generated.cmd | generated script text in `%TEMP%`, run as administrator (`-Verb RunAs`) with Bypass | main only |
| probe-elevation-plain.cmd | a .ps1 copy of itself run as administrator with RemoteSigned and a JSON file | av-friendly |
| probe-dllimport.cmd | Add-Type with DllImport: GetConsoleWindow, ShowWindow (hides the console) | both |
| probe-dll-copy.cmd | a GCloudVoice.dll into the game folder, the original backed up | both |
| probe-firewall.cmd | New-NetFirewallRule, Remove-NetFirewallRule, Get-NetTCPConnection | both |
| probe-steam-config.cmd | `steam.exe -shutdown`, writing Steam's localconfig.vdf, the Steam registry key | both |
| probe-tls-pin.cmd | TcpClient and SslStream with its own certificate check | both |
| probe-security-center.cmd | the firewall products of Windows Security Center (SecurityCenter2) | both |
| probe-admin-check.cmd | the administrator check and opening a link with Start-Process | both |

## What the result means

- Only `probe-original-launch.cmd` (or `probe-bypass-hidden.cmd`, `probe-scriptblock.cmd`) flagged
  and the av-friendly join.cmd clean: the new launch fixed it.
- `probe-baseline.cmd` flagged: the single-file polyglot itself is the trigger; `two-file/` clean
  means join.cmd plus a join.ps1 next to it would pass.
- A pattern probe flagged and `probe-baseline.cmd` clean: that pattern is the trigger; it can be
  written differently or reported to Kaspersky as a false positive.
- Nothing flagged but join.cmd is: the mix counts, not one pattern; report join.cmd as a false
  positive (Kaspersky's form at opentip.kaspersky.com).

Running a probe is harmless (it prints its name; probe-baseline.cmd and the others with its launch
leave a `run-*.ps1` copy in `%APPDATA%\roe-join`, which join.cmd removes later), but a scan does not
need it.
