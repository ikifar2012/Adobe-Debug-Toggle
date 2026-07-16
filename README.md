# Adobe Debug Toggle (PlayerDebugMode)

Quickly enable or disable `PlayerDebugMode` for all `CSXS*` Adobe registry keys under your current Windows user.

## Quick Start

1. Open PowerShell.
2. Run:

```powershell
irm https://raw.githubusercontent.com/ikifar2012/Adobe-Debug-Toggle/main/ToggleAdobeDebug.ps1 | iex
```

3. Pick `1` (enable) or `2` (disable).
4. Restart Premiere Pro.

## Run instantly with `| iex`

Open **PowerShell** and run:

```powershell
irm https://raw.githubusercontent.com/ikifar2012/Adobe-Debug-Toggle/main/ToggleAdobeDebug.ps1 | iex
```

That command:
1. Downloads the script from this repo.
2. Runs it immediately in your current PowerShell session.
3. Shows a menu:
   - `1` = Enable debug mode
   - `2` = Disable debug mode
   - `3` = Cancel

## What this changes

The script updates `PlayerDebugMode` in all matching registry paths:

- `HKCU:\Software\Adobe\CSXS*`

It writes:
- `"1"` when enabling
- `"0"` when disabling

## After running

Restart Premiere Pro (or other Adobe app using CSXS extensions) for changes to take effect.

## Optional: run local file

If you cloned/downloaded this repo, run:

```powershell
.\ToggleAdobeDebug.ps1
```

## Safety note

`iex` executes code directly from the downloaded content. If you prefer, open the script URL first, review it, then run it locally.
