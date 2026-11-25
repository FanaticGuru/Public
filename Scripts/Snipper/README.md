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

New snips are always shown and activated, even when existing snips are hidden. Creating a snip does not change the global visibility state; use Show All to reveal the existing hidden snips.

For precise adjustment, hold **Shift** during the initial drag to enter advanced selection. Use the arrow keys to move the selection, **Ctrl+arrow** to move its top or left edge, or **Alt+arrow** to move its bottom or right edge. Each press changes one captured pixel; hold **Shift** for five. These keys also work while cropping and magnifying. Existing minimum sizes, crop bounds, and ratio locking still apply.

## Layout

Snips have individual layout membership and share one Cascade or Tile mode. A POSITION menu command toggles the selected snip's membership in that mode; choosing a different mode joins the snip and rearranges the visible members. Ctrl+Print Screen and Alt+Print Screen flag all snips, including hidden ones, but arrange only visible members.

Cascade orders members by their largest dimension; Tile initially orders them by height before packing. Both sorts are descending and preserve existing order for ties. Closing a member rearranges the remaining visible members; closing a nonmember leaves the layout unchanged.

## Cropping

Choose **EDIT: Crop** from a snip's menu. The source must be at least 68 x 38 pixels. Move or resize the selection, and roll the mouse wheel over it to zoom around its center or back out to 1x. The selection box stays the same size when zooming; its dimensions show the source pixels that will be captured. When zoomed, everything inside the magnify border is captured and the border itself is not. Right-click the dimensions for exact sizes or to lock the ratio. If a size cannot fit the frame at the current zoom, change the zoom first. The frame can shift when zooming out near an edge to keep the crop within the source.

Press **Enter** to capture the selected pixels at their original size, or **Esc** to cancel. The original snip is unchanged. Like other screen captures, the source must be visible and unobstructed.

The dimensions label and magnified preview use the same source-pixel rectangle as the final capture. Magnification enlarges those pixels for viewing; it does not resample the resulting snip. Frame/source conversions share the same border, rounding, and centering calculations.

Set `CropZoomFactor` near the top of the script to control wheel sensitivity. Each step multiplies or divides the magnification by this factor. The default is `1.25`; use a value closer to 1 for finer control. It must be greater than 1.

Set `CropBorderColorOut` and `CropBorderColorIn` (a color name such as `'Red'` or a `0xRRGGBB` number) and `CropBorderSizeOut` and `CropBorderSizeIn` (ring widths in pixels) to change the magnify border. The border draws outer, inner, outer rings; `2 * CropBorderSizeOut + CropBorderSizeIn` must not exceed 10.

## Extensions and output

The optional [extension loader](Snipper%20-%20Load%20-%20Extensions.ahk) includes Acrobat, Word, and Outlook integrations. Edit its `#Include` lines to choose extensions; see the [extensions README](Snipper%20-%20Extensions/README.md) for details.

By default, images are saved under `Snipper - Images` relative to the script's working directory. Settings are stored in `Snipper.ini`.

Clipboard operations report errors instead of silently leaving old clipboard content. If another application is using the clipboard, release it and retry. Copying an existing snip does not consume or delete its image.

Clipboard and file output use the same image acquisition: the stored image without borders, or a capture of the snip window with borders. Generated filenames retain the timestamp and image dimensions, including six extra pixels per dimension for bordered output. The embedded encoder supports file output only; JPEG quality remains configurable.

## Crop regression tests

Run `.\Tests\Run-CropGeometry.ps1` from this directory with the installed 32-bit and 64-bit AutoHotkey v2 interpreters. The runner extracts the production functions and tests geometry, label dimensions, keyboard anchoring, exact sizes, zoom cycles, and actual capture/preview pixels using offscreen images. It does not launch Snipper, use the live clipboard, or change the desktop UI.

## Credits

Snipper's source credits the AutoHotkey community's [screen-clipping](https://www.autohotkey.com/boards/viewtopic.php?f=6&t=12088) and [GDI+](https://www.autohotkey.com/boards/viewtopic.php?t=72011) work.
