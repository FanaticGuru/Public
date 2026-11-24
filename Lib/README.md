# Libraries

Reusable AutoHotkey v2 GUI helpers by Fanatic Guru. The source headers specify AutoHotkey v2.0.2 or newer and document parameters and options.

- [GuiButtonIcon.ahk](GuiButtonIcon.ahk) assigns an icon to a GUI button.
- [GuiReSizer.ahk](GuiReSizer.ahk) resizes and positions GUI controls when a window changes size.

To include either file directly, use a path relative to the file containing the directive:

```ahk
#Include ..\..\Lib\GuiButtonIcon.ahk
#Include ..\..\Lib\GuiReSizer.ahk
```

Adjust the paths to match your script's location. Hotstring Manager uses a separate loader to set its library directory.
