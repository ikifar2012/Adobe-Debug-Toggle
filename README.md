# Adobe Debug Toggle (PlayerDebugMode)

Quickly enable or disable `PlayerDebugMode` for all `CSXS*` Adobe registry keys under your current Windows user.

## Quick Start

1. Open PowerShell.
2. Run:

```powershell
irm https://raw.githubusercontent.com/ikifar2012/Adobe-Debug-Toggle/main/ToggleAdobeDebug.ps1 | iex
```

3. Enter the number for the action you want.
4. Restart Premiere Pro.

## Run instantly with `| iex`

Open **PowerShell** and run:

```powershell
irm https://raw.githubusercontent.com/ikifar2012/Adobe-Debug-Toggle/main/ToggleAdobeDebug.ps1 | iex
```

That command:
1. Downloads the script from this repo.
2. Runs it immediately in your current PowerShell session.
3. Shows a numbered action menu:
   - `1` = Enable debug mode
   - `2` = Disable debug mode
   - `3` = Select a CEP extension and create its `.debug` file
   - `4` = Select a CEP extension and remove its `.debug` file
   - `5` = Cancel

The extension picker uses a scrolling TUI: use the Up/Down arrow keys to move, Page Up/Page Down to scroll through long lists, Enter to select, and Esc to cancel. Other prompts use regular text input.

## Create a `.debug` file

Choose option `3` to scan `%APPDATA%\Adobe\CEP\extensions` for the current user's CEP extensions. Select a discovered extension, or enter its top-level folder manually. The script reads `CSXS\manifest.xml` and creates the required hidden `.debug` file with the manifest's extension IDs and host names.

The default remote-debugging port is `8088`; you can enter a different port when prompted. After opening the panel in its Adobe application, visit `http://localhost:8088/` (or your chosen port) in Chrome.

When you are finished debugging, choose option `4`, select the extension, and confirm removal. The script removes only the `.debug` file at the top level of that selected extension.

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
