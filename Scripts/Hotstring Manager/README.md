# Hotstring Manager

Create, edit, organize, search, save, and load AutoHotkey hotstrings in a GUI. Replacements can be plain text, HTML, or executable AutoHotkey v2 code, and can be restricted to a context.

## Getting started

1. Install AutoHotkey v2.0.2 or newer.
2. Keep the [Lib](../../Lib/README.md) folder and [library loader](Hotstring%20Manager%20-%20Load%20-%20Library.ahk) in their current relative locations.
3. Run [Hotstring Manager.ahk](Hotstring%20Manager.ahk), then press **Win+H** to open the list. Use **Add** to create a hotstring.

Press the Help button in the list window for detailed instructions.

## Hotkeys

| Hotkey | Action |
| --- | --- |
| Win+H | Show the list. |
| Win+Alt+H | Show the list and reset window positions. |
| Win+Space | Type a space without expanding a hotstring. |
| Ctrl+Win+Space | Toggle hotstrings on or off. |
| Ctrl+F | Find in the list window. |

## Data

By default, hotstrings are loaded from and saved to `Hotstring Manager.sav`; settings are stored in `Hotstring Manager.ini`. These relative paths use the script's working directory. Review saved hotstrings and settings for private information before publishing them. Execute hotstrings run AutoHotkey code; only load hotstring files from trusted sources.
