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

After completing an action, the script returns to the main menu so you can perform another action. Choose option `5` to exit.

When enabling or disabling `PlayerDebugMode`, you can apply the change to every detected CSXS registry version or select one version. The version list also shows each version's current state.

The main menu displays every detected CSXS version and reports `PlayerDebugMode` as enabled, disabled, or not set. This status refreshes after every action.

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

If the selected extension already has a `.debug` file, the script displays its extension IDs, hosts, and ports. You can continue with those settings, change and replace them, or cancel.

When you are finished debugging, choose option `4`, select the extension, and confirm removal. Removal defaults to yes when you press Enter. The script removes only the `.debug` file at the top level of that selected extension.

After creating a `.debug` file, the script offers to enable `PlayerDebugMode` for the extension's required CSXS version only when it is not already enabled. After removing a `.debug` file, it offers to disable `PlayerDebugMode` only when it is currently enabled.

The disable offer is still shown when you decline `.debug` removal or when the selected extension has no `.debug` file, provided that version's `PlayerDebugMode` is currently enabled.

These `PlayerDebugMode` suggestions default to yes, so pressing Enter applies the suggested change.

## What this changes

The script updates `PlayerDebugMode` in either all matching registry paths or the single CSXS version you select:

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
