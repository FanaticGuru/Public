# Snipper

Capture a screen region as a movable snip window, copy it to the clipboard, or save it as an image. Snip windows support cropping, cascading, tiling, and optional output extensions.

## Getting started

Install AutoHotkey v2 and run [Snipper.ahk](Snipper.ahk).

| Hotkey | Action |
| --- | --- |
| Win+left mouse button | Select a region and create a snip window. |
| Ctrl+Win+left mouse button | Create a snip window and copy the image. |
| Alt+Win+left mouse button | Copy a selected region without creating a window. |
| Shift+Print Screen | Show or hide all snips. |
| Ctrl+Print Screen | Cascade snips. |
| Alt+Print Screen | Tile snips. |

Right-click a snip for its menu, or press **F1** while a snip is active for detailed help. **Esc** closes the active snip.

## Extensions and output

The optional [extension loader](Snipper%20-%20Load%20-%20Extensions.ahk) includes Acrobat, Word, and Outlook integrations. Edit its `#Include` lines to choose extensions; see the [extensions README](Snipper%20-%20Extensions/README.md) for details.

By default, images are saved under `Snipper - Images` relative to the script's working directory. Settings are stored in `Snipper.ini`.

## Credits

Snipper's source credits the AutoHotkey community's [screen-clipping](https://www.autohotkey.com/boards/viewtopic.php?f=6&t=12088) and [GDI+](https://www.autohotkey.com/boards/viewtopic.php?t=72011) work.
