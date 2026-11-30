; Snipper
; Fanatic Guru
;
; Version: 2024 10 29
; Version: 2026 11 12 - Added Crop to context menu for snips.
; Version: 2026 11 13 - Cascade and Tile Auto-Position for snips.
; Version: 2026 11 16 - Mcode and other speed optimizations
; Version: 2026 11 16 - Added F1 help for snip windows.
; Version: 2026 11 23 - Cascade display order and focus
; Version: 2026 11 24 - Minimum Advanced Selection dimensions
; Version: 2026 11 25 - Directional keys for precision Advanced Selection
; Version: 2026 11 25 - Refactored to improve baseline handling for crop geometry functions and clipboard operations
; Version: 2026 11 25 - Reversible thumbnail placeholders for snips
; Version: 2026 11 26 - Configurable corner arrows to identify cached thumbnails
; Version: 2026 11 26 - Double-click snip/thumbnail toggle preserving auto-position membership
;
; #Requires AutoHotkey v2
;
; Copy Area of Screen
;
;{-----------------------------------------------
;
; AutoHotkey alternate to Windows Snipping Tool with additional features
; Creates Gui of Snip that can be manipulated onscreen
;
;	Credits:
;	The work of dozens of people inspired this script.
;	Many of them listed in the threads below:
;
;	Screen Clipping		https://www.autohotkey.com/boards/viewtopic.php?f=6&t=12088
;	Gdip				https://www.autohotkey.com/boards/viewtopic.php?t=72011
;
;}

;; INITIALIZATION - ENVIROMENT
;{-----------------------------------------------
;
#Requires AutoHotkey v2
#Warn All, Off
#SingleInstance force
DetectHiddenWindows true
SetWinDelay(0)
;}

;; INITIALIZATION - FUNCTIONS
;{-----------------------------------------------
;
ObjectAutoProperty()
ObjectAutoProperty() => Object.Prototype.DefineProp('__Get', { Call: (this, Name, Params) => this.%Name% := {} })
;}

;; INITIALIZATION - VARIABLES
;{-----------------------------------------------
;
guiSnips := Map(), SnipVisible := true, Extensions := Array(), CropSelecting := false
CropWheelAction := false, CropSelectionHwnd := 0, SelectionKeyAction := false
MinResizeWidth := 68, MinResizeHeight := 38
;}

;; DEFAULT SETTING - VARIABLES
;{-----------------------------------------------
;
Settings_SavePath_Image := GetFullPathName('.\Snipper - Images\')
Settings_SavePath_Image_Ext := 'PNG' 	; BMP|DIB|RLE|JPG|JPEG|JPE|JFIF|GIF|TIF|TIFF|PNG
Settings_Image_Quality := 75			; JPG|JPEG|JPE|JFIF
Settings_ToolWindow := false			; True to Hide Snips from taskbar
ThumbWidth := 150, ThumbHeight := 150	; Thumbnail image dimensions in pixels
ThumbArrowSize := 30					; Corner arrow width/height in pixels; 0 disables
ThumbArrowBold := 3						; Thickness of each Out/In/Out layer; total is 3 * Bold
ThumbArrowColorOut := 'Black'			; Arrow colors: a name or 0xRRGGBB number
ThumbArrowColorIn := 'White'
CropZoomFactor := 1.25					; Zoom multiplier per mouse-wheel step; must be greater than 1
CropBorderColorOut := 'Black'			; Magnified crop border colors: a name or 0xRRGGBB number
CropBorderColorIn := 'White'
CropBorderSizeOut := 3					; Magnified crop border ring widths; 2 * Out + In must not exceed 10
CropBorderSizeIn := 3

MarginTop := 20, MarginBottom := 80, MarginRight := 20, MarginLeft := 20
AutoPositionLocation := 'TopRight'	; TopLeft, TopRight, BottomRight, or BottomLeft
Cascade_X_Step := 40				; Positive distance away from the selected corner
Cascade_Y_Step := 40				; Positive distance away from the selected corner
AutoPositionMethod := 'Cascade'		; 'Cascade' or 'Tile'
AutoPositionDrag := true			; True to enable auto-positioning after dragging snip
;}

;; #INCLUDE EXTENSION
;{-----------------------------------------------
;
; The Loader contains path information for extensions that are not in the same folder as this script. As a seperate file it makes updating this script simplier.
; If the extensions are in the same folder as script, they can be #Include below directly then the loader is not needed.
#Include *i Snipper - Load - Extensions.ahk
;}

;; INITIALIZATION - GUI
;{-----------------------------------------------
;
; Data for Context Menu Gui
ContextSnipMenuData := [], PrevApp := ''
ContextSnipMenuData.Push('SETTINGS  |  SNIP INFO', '', '', 'VIEW:  Hide', 'VIEW:  Hide All', 'VIEW:  Show All', 'VIEW:  Thumbnail', '', 'POSITION:  Cascade', 'POSITION:  Tile', '', 'EDIT:  Crop', '', 'COPY:  Clipboard', '', 'SAVE:  ' Settings_SavePath_Image_Ext ' File',)
For Index, Item in Extensions
	For App, AppObj in Item.OwnProps()
	{
		If App != PrevApp
			ContextSnipMenuData.Push('')
		PrevApp := App
		ContextSnipMenuData.Push({ Text: AppObj.Text, Func: AppObj.Func })
	}
ContextSnipMenuData.Push('', '', 'CLOSE:      SNIP IMAGE')
; Create Context Menu Gui
ContextSnipMenu := Menu()
For Index, Item in ContextSnipMenuData
{
	IsObject(Item) ? MenuText := Item.Text : MenuText := Item
	MenuText ? ContextSnipMenu.Add(MenuText, ContextSnipMenu_Handler) : ContextSnipMenu.Add('')
}
ContextSnipMenu.SetIcon('1&', A_WinDir '\system32\shell32.dll', 260, 32)
ContextSnipMenu.SetIcon(ContextSnipMenuData.Length '&', A_WinDir '\system32\shell32.dll', 220)
; Settings Gui
guiSettings := Gui('+AlwaysOnTop -MinimizeBox'), guiSettings.Check := {}
guiSettings.SetFont('s10 bold underline')
guiSettings.Text.Heading := guiSettings.Add('Text', 'x40', 'Snip Settings')
guiSettings.SetFont()
guiSettings.Add('Text', 'x20 yp+10')
For ItemPos, Item in RangeArray(ContextSnipMenuData, 2, ContextSnipMenuData.Length - 1)
{
	If ItemPos = 2 or (!IsObject(Item) and Item = 'VIEW:  Thumbnail')
		Continue
	IsObject(Item) ? ItemName := Item.Text : ItemName := Item
	(ItemName && guiSettings.Check.%ItemPos% := guiSettings.Add('CheckBox', ' yp+20', ' Border with ' ItemName))
}
(guiSettings.ButtonOK := guiSettings.Add('Button', 'yp+40 x50 w100 Default', 'Ok')).OnEvent('Click', guiSettings_Click)
(guiSettings.ButtonCancel := guiSettings.Add('Button', 'yp xp+125 w100', 'Cancel')).OnEvent('Click', guiSettings_Click)
guiSettings.OnEvent('Close', guiSettings_Close)
guiSettings.ButtonOK.Focus
;}

;; AUTO-EXECUTE
;{-----------------------------------------------
;
Settings_Load
TraySetIcon(A_WinDir '\system32\shell32.dll', 260) ; Scissors
Try DllCall("SetThreadDpiAwarenessContext", "ptr", -3, "ptr")
;}

;; HOTKEYS
;{-----------------------------------------------
;
#Lbutton::		;	<-- Snip Image Only
{
	Global guiSnips
	Area := SelectScreenRegion('LButton')
	If (Area.W > 8 and Area.H > 8)
		SnipArea(Area, false, true, &guiSnips)
}

#^Lbutton::	;	<-- Snip Image and Copy to Clipboard
{
	Global guiSnips
	Area := SelectScreenRegion('LButton')
	If (Area.W > 8 and Area.H > 8)
		SnipArea(Area, true, true, &guiSnips)
}

#!Lbutton::	;	<-- Copy to Clipboard Only
{
	Area := SelectScreenRegion('LButton')
	If (Area.W > 8 and Area.H > 8)
		SnipArea(Area, true, false)
}

+PrintScreen:: ;	<-- Toggle Show/Hide of All Snips
{
	SetSnipsVisible(!SnipVisible)
}

^+PrintScreen:: ;	<-- Toggle Thumbnail/Restore of All Snips
{
	If CropSelecting
	{
		MsgBox('Finish or cancel cropping before changing thumbnails.', 'Thumbnail', 0x40000)
		Return
	}
	Thumbnail := false
	For Hwnd, guiSnip in guiSnips
		If !guiSnip.Thumbnail
		{
			Thumbnail := true
			Break
		}
	Reposition := Thumbnail
	For Hwnd, guiSnip in guiSnips
	{
		SetSnipThumbnail(Hwnd, Thumbnail)
		If !Thumbnail and guiSnip.Auto_Position
			Reposition := true
	}
	If Reposition
		RepositionFlaggedSnips()
}

SetSnipsVisible(Visible)
{
	Global SnipVisible
	SnipVisible := Visible
	For Hwnd, guiSnip in guiSnips
		If Visible
			guiSnip.GuiObj.Show('NA')
		Else
			guiSnip.GuiObj.Hide
	If Visible
		RepositionFlaggedSnips()
}

^PrintScreen:: ;	<-- Cascade All Snips
{
	PositionSnips('Cascade')
}

!PrintScreen:: ;	<-- Tile All Snips
{
	PositionSnips('Tile')
}

~RButton::	;	<-- @@ Click for Context Menu
{
	CoordMode('Mouse', 'Screen')
	MouseGetPos(&MenuX, &MenuY, &OutputVarWin)
	If WinGetTitle('ahk_id' OutputVarWin) = 'SnipperWindow'
	{
		WinActivate('ahk_id ' OutputVarWin)
		Area := guiSnips[OutputVarWin].Area
		ContextSnipMenu.Rename('1&', ContextSnipMenuData[1] ':    ' Area.W ' Width by ' Area.H ' Height')
		ContextSnipMenu.Parent.Hwnd := OutputVarWin
		ContextSnipMenu.Position := { X: MenuX, Y: MenuY }
		UpdateContextMenuCheckmarks(OutputVarWin)
		CoordMode('Menu', 'Screen')
		ContextSnipMenu.Show(MenuX, MenuY)
	}
}

#HotIf WinActive('SnipperWindow ahk_class AutoHotkeyGUI') and !CropSelecting
Esc:: CloseSnip()	;	<-- @@ Close Active Snip
F1:: ShowSnipperHelp()	;	<-- @@ Snipper Help
#HotIf

#HotIf CropSelecting and CropWheelAction and (MouseGetPos(, , &MouseHwnd), MouseHwnd = CropSelectionHwnd)
WheelUp:: CropWheelAction(1)		;	<-- Crop selection @@ Zoom in
WheelDown:: CropWheelAction(-1)		;	<-- Crop selection @@ Zoom out
#HotIf

#HotIf SelectionKeyAction and WinActive('ahk_id ' A_ScriptHwnd)
!Up:: SelectionKeyAction('Up', 'BottomRight', 1)			;	<-- Selection @@ Resize bottom edge up 1 px
!Down:: SelectionKeyAction('Down', 'BottomRight', 1)		;	<-- Selection @@ Resize bottom edge down 1 px
!Left:: SelectionKeyAction('Left', 'BottomRight', 1)		;	<-- Selection @@ Resize right edge left 1 px
!Right:: SelectionKeyAction('Right', 'BottomRight', 1)		;	<-- Selection @@ Resize right edge right 1 px
+!Up:: SelectionKeyAction('Up', 'BottomRight', 5)			;	<-- Selection @@ Resize bottom edge up 5 px
+!Down:: SelectionKeyAction('Down', 'BottomRight', 5)		;	<-- Selection @@ Resize bottom edge down 5 px
+!Left:: SelectionKeyAction('Left', 'BottomRight', 5)		;	<-- Selection @@ Resize right edge left 5 px
+!Right:: SelectionKeyAction('Right', 'BottomRight', 5)		;	<-- Selection @@ Resize right edge right 5 px
^Up:: SelectionKeyAction('Up', 'TopLeft', 1)				;	<-- Selection @@ Resize top edge up 1 px
^Down:: SelectionKeyAction('Down', 'TopLeft', 1)			;	<-- Selection @@ Resize top edge down 1 px
^Left:: SelectionKeyAction('Left', 'TopLeft', 1)			;	<-- Selection @@ Resize left edge left 1 px
^Right:: SelectionKeyAction('Right', 'TopLeft', 1)			;	<-- Selection @@ Resize left edge right 1 px
+^Up:: SelectionKeyAction('Up', 'TopLeft', 5)				;	<-- Selection @@ Resize top edge up 5 px
+^Down:: SelectionKeyAction('Down', 'TopLeft', 5)			;	<-- Selection @@ Resize top edge down 5 px
+^Left:: SelectionKeyAction('Left', 'TopLeft', 5)			;	<-- Selection @@ Resize left edge left 5 px
+^Right:: SelectionKeyAction('Right', 'TopLeft', 5)			;	<-- Selection @@ Resize left edge right 5 px
Up:: SelectionKeyAction('Up', 'Move', 1)					;	<-- Selection @@ Move up 1 px
Down:: SelectionKeyAction('Down', 'Move', 1)				;	<-- Selection @@ Move down 1 px
Left:: SelectionKeyAction('Left', 'Move', 1)				;	<-- Selection @@ Move left 1 px
Right:: SelectionKeyAction('Right', 'Move', 1)				;	<-- Selection @@ Move right 1 px
+Up:: SelectionKeyAction('Up', 'Move', 5)					;	<-- Selection @@ Move up 5 px
+Down:: SelectionKeyAction('Down', 'Move', 5)				;	<-- Selection @@ Move down 5 px
+Left:: SelectionKeyAction('Left', 'Move', 5)				;	<-- Selection @@ Move left 5 px
+Right:: SelectionKeyAction('Right', 'Move', 5)				;	<-- Selection @@ Move right 5 px
#HotIf

;}

;; CLASSES & FUNCTIONS - GUI
;{------------------------------------------------
;
;{ Snipper Help
ShowSnipperHelp()
{
	Static guiHelp
	If IsSet(guiHelp)
	{
		guiHelp.Show()
		Return
	}
	HelpHtml := "
	(LTrim
		<html>
		<head>
		<meta http-equiv='X-UA-Compatible' content='IE=edge'>
		<title>Snipper - Help</title>
		<style>
		body { font-family: 'Segoe UI', Tahoma, sans-serif; font-size: 10pt; color: #222; background: #f4f6f9; margin: 0; padding: 0; }
		.banner { background: #1f4e79; color: #fff; padding: 18px 28px; }
		.banner h1 { margin: 0; font-size: 22pt; font-weight: normal; }
		.banner p { margin: 4px 0 0 0; color: #cfe2f3; }
		.page { padding: 8px 28px 28px 28px; }
		h2 { color: #1f4e79; font-size: 14pt; border-bottom: 2px solid #9fc5e8; padding-bottom: 3px; margin: 26px 0 10px 0; }
		h3 { color: #2e75b6; font-size: 11pt; margin: 16px 0 4px 0; }
		p { margin: 6px 0; line-height: 1.4; }
		ul, ol { margin: 6px 0 6px 0; padding-left: 26px; line-height: 1.5; }
		table { border-collapse: collapse; width: 100%; margin: 6px 0; background: #fff; }
		th { background: #2e75b6; color: #fff; text-align: left; padding: 5px 10px; }
		td { padding: 5px 10px; border-bottom: 1px solid #dde5ee; vertical-align: top; line-height: 1.35; }
		td.f { width: 31%; font-weight: bold; color: #1f4e79; background: #eef4fb; }
		kbd { font-family: Consolas, monospace; background: #fff; border: 1px solid #9aa9b8; border-bottom: 2px solid #9aa9b8; padding: 0 5px; color: #000; }
		code, pre { font-family: Consolas, monospace; background: #fff4d6; color: #7a3e00; }
		code { padding: 0 3px; }
		pre { padding: 8px 12px; border-left: 4px solid #e0a800; margin: 8px 0; }
		.note { background: #e7f4e4; border-left: 4px solid #5cb85c; padding: 7px 12px; margin: 10px 0; }
		.warn { background: #fdeaea; border-left: 4px solid #d9534f; padding: 7px 12px; margin: 10px 0; }
		.toc { background: #fff; border: 1px solid #c9d6e4; padding: 8px 16px; margin: 14px 0; }
		.toc a { display: inline-block; margin: 3px 14px 3px 0; color: #1f4e79; text-decoration: none; }
		.toc a:hover { text-decoration: underline; }
		a { color: #1f4e79; }
		</style>
		</head>
		<body>
		<div class='banner'>
		<h1>Snipper</h1>
		<p>Capture screen regions, keep image references on top, and arrange, crop, copy or save your snips.</p>
		</div>
		<div class='page'>
		<div class='toc'><b>Contents:</b><br>
		<a href='#quick'>Quick start</a> <a href='#keys'>Hotkeys</a> <a href='#capture'>Creating a snip</a>
		<a href='#selection'>Shift-drag / selection options</a> <a href='#windows'>Snip windows</a>
		<a href='#menu'>Snip context menu</a> <a href='#crop'>Cropping</a> <a href='#position'>Auto-positioning</a>
		<a href='#settings'>Settings and borders</a> <a href='#files'>Copying and saving</a>
		<a href='#defaults'>Default variables</a> <a href='#extensions'>Extensions</a> <a href='#tips'>Tips and limitations</a>
		</div>
		
		<a name='quick'></a><h2>Quick start</h2>
		<ol>
		<li>Hold <kbd>Win</kbd>, press and hold the <b>left mouse button</b>, and drag around the screen region you want.</li>
		<li>Release the left button to create an always-on-top image window.</li>
		<li>Drag the snip to move it. Double-click to switch between the full image and a thumbnail. Right-click it for its context menu.</li>
		<li>Press <kbd>F1</kbd> with a snip focused to open this help. Press <kbd>Esc</kbd> with a snip focused to close that snip.</li>
		</ol>
		<div class='note'>For precise selection, hold <kbd>Shift</kbd> when releasing the initial drag. Adjust the selection before pressing <kbd>Enter</kbd> to capture it.</div>
		
		<a name='keys'></a><h2>Hotkeys</h2>
		<table>
		<tr><th>Hotkey / gesture</th><th>What it does</th></tr>
		<tr><td class='f'><kbd>Win</kbd> + left-drag</td><td>Capture a region into a snip window. Does not change the clipboard.</td></tr>
		<tr><td class='f'><kbd>Win</kbd>+<kbd>Ctrl</kbd> + left-drag</td><td>Create a snip window and copy the captured image to the clipboard.</td></tr>
		<tr><td class='f'><kbd>Win</kbd>+<kbd>Alt</kbd> + left-drag</td><td>Copy the captured image to the clipboard without creating a snip window.</td></tr>
		<tr><td class='f'><kbd>Shift</kbd> at drag release</td><td>Keep the selection open for precise adjustment. Works with all three capture gestures.</td></tr>
		<tr><td class='f'><kbd>Shift</kbd>+<kbd>PrintScreen</kbd></td><td>Toggle showing or hiding all snips.</td></tr>
		<tr><td class='f'><kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>PrintScreen</kbd></td><td>Thumbnail all snips, or restore all when every snip is already a thumbnail.</td></tr>
		<tr><td class='f'><kbd>Ctrl</kbd>+<kbd>PrintScreen</kbd></td><td>Select Cascade mode, flag all snips for auto-positioning, and arrange the visible ones.</td></tr>
		<tr><td class='f'><kbd>Alt</kbd>+<kbd>PrintScreen</kbd></td><td>Select Tile mode, flag all snips for auto-positioning, and arrange the visible ones.</td></tr>
		<tr><td class='f'>Right-click a snip</td><td>Open that snip's context menu.</td></tr>
		<tr><td class='f'>Double-click a snip / thumbnail</td><td>Toggle that image between full size and thumbnail, just like VIEW: Thumbnail. Retains auto-position membership and rearranges the flagged group when applicable. Disabled during crop selection.</td></tr>
		<tr><td class='f'><kbd>F1</kbd> / <kbd>Esc</kbd> on a snip</td><td>Open this help / close the focused snip. These shortcuts are disabled during crop selection.</td></tr>
		<tr><td class='f'><kbd>Enter</kbd> in advanced selection</td><td>Finish adjusting the selection and capture it. Return focus to the selection if needed.</td></tr>
		<tr><td class='f'>Arrows / <kbd>Ctrl</kbd>+arrows / <kbd>Alt</kbd>+arrows</td><td>Move the selection / resize its top-left edge / resize its bottom-right edge. Hold Shift for 5 pixels instead of 1. Works in advanced and crop selection, including magnification; increments are captured pixels.</td></tr>
		<tr><td class='f'><kbd>Esc</kbd> in crop selection</td><td>Cancel cropping; keep the original snip.</td></tr>
		<tr><td class='f'><kbd>Shift</kbd> when choosing an output command</td><td>Temporarily invert its saved border-inclusion preference; does not change the saved setting.</td></tr>
		</table>
		
		<a name='capture'></a><h2>Creating a snip</h2>
		<p>Start any capture gesture at one corner of the desired region, drag in any direction, then release the left mouse button. The colored overlay outlines the area; the width-by-height label reports its dimensions in pixels.</p>
		<p>A normal capture completes immediately on release. Both dimensions must exceed 8 pixels. The initial capture contains screen pixels, not Snipper's decorative window border. Existing windows covering the target area can appear in the capture.</p>
		<p>The dimension label is normally shown when the selection is larger than 60 by 35 pixels. Holding <kbd>Shift</kbd> requests the label even for smaller selections.</p>
		
		<a name='selection'></a><h2>Shift-drag and the selection options dialog</h2>
		<p><b>Hold Shift during the initial drag</b> to enter advanced selection. While Shift is held, the selection stays at least __MIN_RESIZE_WIDTH__ pixels wide by __MIN_RESIZE_HEIGHT__ pixels high. Release the mouse button to enter adjustment mode, then release Shift, drag an edge or corner to resize the selection, drag the center dimensions to move the entire area, and press <kbd>Enter</kbd> to finish. Cropping remains limited by its source.</p>
		<p>While adjusting, <b>right-click directly on the width-by-height label</b> to open the selection options dialog. This is the creation-time context action; it is different from the context menu on an existing snip.</p>
		<table>
		<tr><th>Option</th><th>How to use it</th></tr>
		<tr><td class='f'>Width / Height</td><td>Enter the desired dimensions in pixels. Fill in both values before choosing Apply or Ok.</td></tr>
		<tr><td class='f'>Lock Ratio</td><td>Lock the current width-to-height ratio while resizing. Applying new dimensions with this checked sets the ratio to those dimensions. Square brackets around the dimension label indicate a locked ratio.</td></tr>
		<tr><td class='f'>Display W x H</td><td>Choose whether to display the dimension label normally. Shift can still request the label. This choice is remembered for the current script session.</td></tr>
		<tr><td class='f'>Apply</td><td>Apply the entered size and leave the dialog open.</td></tr>
		<tr><td class='f'>Ok</td><td>Apply the size and hide the dialog. This does not finish capturing: return to the selection and press Enter.</td></tr>
		<tr><td class='f'>Cancel</td><td>Hide the options dialog without applying the current edits. Previously applied sizes are not undone, and the selection remains open.</td></tr>
		</table>
		<p>The overlay is normally lime while active and red while inactive. If Enter does not finish selection after using the dialog or another application, move the mouse over the selection to return keyboard focus, then press Enter again.</p>
		<div class='note'>Only crop selection has an Escape-to-cancel action. In ordinary Shift-assisted selection, finish with Enter; you can then close an unwanted snip with Esc.</div>
		
		<a name='windows'></a><h2>Working with snip windows</h2>
		<ul>
		<li>Snips are borderless, always-on-top image windows. Drag the image with the left button to move it; dragging does not resize or recapture its contents.</li>
		<li>The thin outer border is green for the active snip and blue for an inactive snip, with an inner white border. The decorative border adds 3 pixels on each side.</li>
		<li>Clicking to drag a snip removes it from the auto-positioned group. Dropping it at the configured auto-position corner can add it back (see Auto-positioning). A stationary double-click instead toggles its thumbnail and retains the membership it had before the first click.</li>
		<li>Hiding a snip retains it in memory. Closing a snip destroys that window; save or copy it first if you need to keep the image.</li>
		</ul>
		
		<a name='menu'></a><h2>Context menu on an existing snip</h2>
		<p>Right-click the desired snip. The top item shows its image width and height, excluding the decorative border.</p>
		<table>
		<tr><th>Command</th><th>What it does</th></tr>
		<tr><td class='f'>SETTINGS | SNIP INFO</td><td>Show the image dimensions in the menu heading; choose it to open the border-preference settings dialog.</td></tr>
		<tr><td class='f'>VIEW: Hide</td><td>Hide only this snip and rearrange the remaining auto-positioned snips. Does not change the global visibility flag.</td></tr>
		<tr><td class='f'>VIEW: Hide All</td><td>Hide every snip and set the global visibility state to hidden. Repeating the command keeps them hidden.</td></tr>
		<tr><td class='f'>VIEW: Show All</td><td>Show every snip, including individually hidden ones, and rearrange the auto-positioned group. Repeating the command keeps them shown.</td></tr>
		<tr><td class='f'>VIEW: Thumbnail</td><td>Toggle this snip's thumbnail. A checkmark indicates that the thumbnail is displayed.</td></tr>
		<tr><td class='f'>POSITION: Cascade</td><td>Include this snip in the cascading group and select Cascade mode. If it is already participating in that mode, remove it from the group.</td></tr>
		<tr><td class='f'>POSITION: Tile</td><td>Include this snip in the tiled group and select Tile mode. If it is already participating in that mode, remove it from the group.</td></tr>
		<tr><td class='f'>EDIT: Crop</td><td>Select a subregion of this image and create a new snip from it, leaving the original intact.</td></tr>
		<tr><td class='f'>COPY: Clipboard</td><td>Copy the image, including or excluding its border according to the saved preference (inverted while Shift is held).</td></tr>
		<tr><td class='f'>SAVE: image file</td><td>Save an image file using the configured folder, format and quality. The menu caption shows the configured format.</td></tr>
		<tr><td class='f'>Extension commands</td><td>Additional actions supplied by enabled extension scripts. Available commands depend on which extensions are included.</td></tr>
		<tr><td class='f'>CLOSE: SNIP IMAGE</td><td>Close this snip. Esc with the snip focused does the same.</td></tr>
		</table>
		<p>Double-click a snip or thumbnail to toggle between the full image and its thumbnail, just like VIEW: Thumbnail. Thumbnails use a centered, scaled crop at the configured size, including when the original is smaller. Four outward-pointing corner arrows identify thumbnails, with a white center and black outline by default for visibility on light and dark backgrounds. Set <code>ThumbArrowSize := 0</code> to disable them. They are created on demand and cached until the snip closes. They can be moved, hidden, tiled or cascaded, but cannot be cropped. Copy and save use the original image without thumbnail arrows. Thumbnail toggling is unavailable during crop selection.</p>
		<p>If a thumbnail would extend off-screen, it moves inside the nearest monitor's configured margins, fitting entirely when possible. A thumbnail fully visible across monitors stays in place. Restoring centers the original on the thumbnail; if the center is off-screen, it moves inside the nearest monitor's margins. Layout membership is retained: toggling a flagged snip rearranges the visible auto-positioned group, so its final position follows the current layout. Hidden snips retain their membership but are not arranged until shown.</p>
		
		<a name='crop'></a><h2>Cropping an existing snip</h2>
		<ol>
		<li>Right-click the source snip and choose <b>EDIT: Crop</b>. Its image must be at least __MIN_RESIZE_WIDTH__ pixels wide by __MIN_RESIZE_HEIGHT__ pixels high.</li>
		<li>The selection initially covers the source image, without its decorative border. Drag the selection edges or corners inward to choose the crop.</li>
		<li>Use the mouse wheel over the selection to zoom in or back out to 1x. The selection stays movable and resizable; the label shows the selected source pixels. Everything inside the magnify border is captured; the border itself is not. Adjust <code>CropZoomFactor</code> in the script to change wheel sensitivity.</li>
		<li>Use the width-by-height label's right-click options for exact source dimensions or Lock Ratio. Zoom out if a requested size cannot fit the selection frame at the current zoom.</li>
		<li>Press <kbd>Enter</kbd> to create the cropped snip at its original pixel size, or <kbd>Esc</kbd> to cancel.</li>
		</ol>
		<p>The original snip stays unchanged and is held in place while cropping. Cropping creates another snip; it does not automatically copy to the clipboard or save a file.</p>
		
		<a name='position'></a><h2>Auto-positioning, cascading and tiling</h2>
		<p>Snips have individual auto-position membership, but share one layout mode: <b>Cascade</b> or <b>Tile</b>. Changing the mode for one member rearranges all visible members. A new snip starts outside the group, at its captured location.</p>
		<h3>Joining and leaving the group</h3>
		<ul>
		<li>Use a POSITION menu command for one snip, or Ctrl+PrintScreen / Alt+PrintScreen to flag all snips and arrange the visible ones.</li>
		<li>A POSITION checkmark indicates that the selected snip is participating in the current mode. Choosing the checked mode removes it from the group.</li>
		<li>Left-dragging a snip first removes its membership. With <code>AutoPositionDrag := true</code>, dropping its relevant corner at or beyond <b>both</b> configured corner thresholds adds it back.  Basically a snip can be snapped to the configured corner to add it's flag for auto positioning.</li>
		<li>The target is the configured corner of the primary screen, inset by the corresponding margins. For example, at the top-right corner, move the snip's right edge to the right margin or farther right, and its top edge to the top margin or higher.</li>
		<li>Hidden snips do not consume layout space and are not moved by layout. Their membership is retained; showing all snips brings flagged ones back into the layout.</li>
		<li>Closing a group member rearranges the remaining visible members. Closing a snip outside the group leaves the layout unchanged.</li>
		</ul>
		<h3>Cascade</h3>
		<p>Visible members are ordered by their largest single dimension, <code>Max(width, height)</code>, descending. Larger-dimension snips are placed first, behind later snips, and successive windows are offset by the configured X and Y steps. Equal-size ties keep their existing order.</p>
		<h3>Tile</h3>
		<p>MaxRects packing arranges snips without overlapping their rectangles or scaling their images. Candidate layouts are ranked by <b>least area outside the available screen bounds</b> first, then <b>smallest square-bound side</b> (<code>Max(layout width, layout height)</code>), then smallest rectangular area.</p>
		<p>This keeps a candidate within the margins ahead of an overflowing one, even if the overflowing one is more square. The search is heuristic, not a guarantee of the mathematically optimal packing. It uses fast MCode when available and an AutoHotkey fallback otherwise.</p>
		<div class='warn'>Automatic layouts use the primary screen dimensions and configured margins, not the taskbar work area. Cascade and Tile warn if snips extend beyond the margins; images are not automatically shrunk. Manual dragging and new snip creation are not confined to the margins, though dragging to the configured corner can enable auto-positioning.</div>
		
		<a name='settings'></a><h2>Settings and border preferences</h2>
		<p>Choose <b>SETTINGS | SNIP INFO</b> in a snip's context menu to open Snip Settings. The <b>Border with ...</b> checkboxes set border inclusion for image-output actions such as copying, saving and extension output.</p>
		<ul>
		<li><b>Ok</b> accepts the checkbox choices and saves them in <code>Snipper.ini</code>. Existing settings are backed up to <code>Snipper.ini.bak</code>.</li>
		<li><b>Cancel</b> or the settings window's close button restores the choices from when the dialog was opened.</li>
		<li>Hold <kbd>Shift</kbd> while choosing an output command to invert its preference just for that operation.</li>
		<li>The dialog also lists other menu commands. Border checkboxes do not affect viewing, positioning, cropping or closing; those actions do not export an image.</li>
		</ul>
		<p>These saved checkbox preferences are distinct from the source-code default variables below.</p>
		
		<a name='files'></a><h2>Copying and saving images</h2>
		<p>Clipboard capture gestures and COPY replace the clipboard image; they do not paste it automatically. Use the destination application's Paste command afterward. Output without borders uses the snip's stored image; bordered output includes the decorative window frame.</p>
		<p>Clipboard failures display an error. If another application is using the clipboard, release it and retry. Copying an existing snip leaves its image intact.</p>
		<p>SAVE creates the output folder if needed. Automatic filenames contain a timestamp and pixel dimensions, for example <code>2026_11_16 @ 19_30_45 (640x480).PNG</code>. Including borders adds 6 pixels to both dimensions.</p>
		<div class='warn'>Snips are not automatically saved to disk or restored after the script exits or reloads. Save important images first. Automatic filenames have one-second precision; saving matching dimensions repeatedly within one second can reuse the same filename.</div>
		<p>New snips are always shown and activated, even when existing snips are hidden. Creating a snip does not change the global visibility state; use Show All to reveal the existing hidden snips.</p>
		
		<a name='defaults'></a><h2>Default setting variables</h2>
		<p>Edit the <b>DEFAULT SETTING - VARIABLES</b> section near the top of the script, then restart or reload it to apply changes. Save needed snips before restarting. The values below are the shipped defaults, not a live settings display.</p>
		<table>
		<tr><th>Variable / default</th><th>Meaning</th></tr>
		<tr><td class='f'><code>Settings_SavePath_Image</code><br><code>.\Snipper - Images\</code></td><td>Image output folder, resolved to a full path. Keep a trailing backslash; the script concatenates the folder and filename. Relative paths use the script's current working directory.</td></tr>
		<tr><td class='f'><code>Settings_SavePath_Image_Ext := 'PNG'</code></td><td>Output image format. Supported extensions: BMP, DIB, RLE, JPG, JPEG, JPE, JFIF, GIF, TIF, TIFF and PNG. Changing this also changes the SAVE caption.</td></tr>
		<tr><td class='f'><code>Settings_Image_Quality := 75</code></td><td>JPEG-family quality (JPG / JPEG / JPE / JFIF), from 0 to 100. Does not set PNG quality.</td></tr>
		<tr><td class='f'><code>Settings_ToolWindow := false</code></td><td>Set true to make new snips tool windows, hiding their normal taskbar entries.</td></tr>
		<tr><td class='f'><code>ThumbWidth := 100, ThumbHeight := 200</code></td><td>Thumbnail image width and height in pixels; both must be positive integers.</td></tr>
		<tr><td class='f'><code>ThumbArrowSize := 30</code><br><code>ThumbArrowBold := 2</code></td><td>Corner arrow width/height and thickness of each Out/In/Out layer in pixels. Total thickness is 3 x Bold (Bold 2 gives 6 pixels). Size must be a nonnegative integer; 0 disables arrows. When enabled, Bold must be positive, Size must exceed 3 x Bold + 2, and twice Size must fit within both thumbnail dimensions. Arrows are inset to avoid clipped strokes and are cached with the thumbnail.</td></tr>
		<tr><td class='f'><code>ThumbArrowColorOut := 'Black'</code><br><code>ThumbArrowColorIn := 'White'</code></td><td>Arrow outline and center colors: a color name such as Red or Navy, or a 0xRRGGBB number. Unknown values use the corresponding default, matching crop-border color handling.</td></tr>
		<tr><td class='f'><code>CropZoomFactor := 1.25</code></td><td>Crop zoom multiplier per wheel step. Use a value greater than 1; values closer to 1 make zooming less sensitive.</td></tr>
		<tr><td class='f'><code>CropBorderColorOut := 'Black'</code><br><code>CropBorderColorIn := 'White'</code></td><td>Magnified crop border colors: a color name such as Red or Navy, or a 0xRRGGBB number. Unknown values use the default.</td></tr>
		<tr><td class='f'><code>CropBorderSizeOut := 3</code><br><code>CropBorderSizeIn := 3</code></td><td>Magnified crop border ring widths in pixels (outer, inner, outer). 2 x Out + In must not exceed 10.</td></tr>
		<tr><td class='f'><code>MarginTop := 20, MarginBottom := 80</code><br><code>MarginRight := 20, MarginLeft := 20</code></td><td>Insets in pixels used by automatic positioning. Margins must be nonnegative integers and leave a nonempty area on the relevant screen.</td></tr>
		<tr><td class='f'><code>AutoPositionLocation := 'TopRight'</code></td><td>Corner used for Cascade, Tile and drag-to-position: 'TopLeft', 'TopRight', 'BottomRight' or 'BottomLeft'.</td></tr>
		<tr><td class='f'><code>Cascade_X_Step := 40</code><br><code>Cascade_Y_Step := 40</code></td><td>Horizontal and vertical distances in pixels between successive cascaded snips, measured away from the selected corner. Both must be positive integers.</td></tr>
		<tr><td class='f'><code>AutoPositionMethod := 'Cascade'</code></td><td>Starting layout mode: 'Cascade' or 'Tile'. Menu commands and layout hotkeys can change it during the session.</td></tr>
		<tr><td class='f'><code>AutoPositionDrag := true</code></td><td>Enable joining the layout group by dropping a snip at the configured corner. False disables this drag-end behavior; explicit POSITION commands and layout hotkeys still work.</td></tr>
		</table>
		
		<a name='extensions'></a><h2>Extensions</h2>
		<p>Snipper supports additional actions through extension scripts loaded in its <code>#Include</code> section. Extensions register context-menu entries and can use the selected snip for additional output or workflows. Their output commands can receive the border preference, including the temporary Shift inversion.</p>
		<p>Enable, disable or add the appropriate includes in the script and reload to change the available commands. Included extension files must be present. This guide describes the extension mechanism only; individual extension behavior is outside its scope.</p>
		
		<a name='tips'></a><h2>Tips and limitations</h2>
		<ul>
		<li>Use Shift-assisted selection for precision; use Ctrl+Win+left-drag when you need both a floating reference and a clipboard copy.</li>
		<li>Hide is reversible; Close is not. Use Shift+PrintScreen to recover hidden snips when none is available to right-click.</li>
		<li>The show/hide hotkey follows one global flag, not the visibility of each snip. If you hid individual snips while the flag was still shown, the next toggle hides all; the following toggle shows all.</li>
		<li>When all snips are hidden, use the global hotkeys; F1 requires a focused snip. Help can be resized, scrolled and navigated with the Contents links. Esc or its close button hides help without closing a snip.</li>
		<li>Snips are static image references, not live views or an annotation editor. Moving the original application does not update an existing snip.</li>
		</ul>
		</div>
		</body>
		</html>
	)"
	HelpHtml := StrReplace(HelpHtml, '__MIN_RESIZE_WIDTH__', MinResizeWidth)
	HelpHtml := StrReplace(HelpHtml, '__MIN_RESIZE_HEIGHT__', MinResizeHeight)
	HelpGui := Gui('+AlwaysOnTop +Resize +MinSize800x400', 'Snipper - Help')
	Try
	{
		HelpGui.MarginX := HelpGui.MarginY := 0
		HelpGui.Ctrl := HelpGui.Add('ActiveX', 'x0 y0 w900 h700', 'Shell.Explorer')
		HelpGui.OnEvent('Size', HelpSize)
		HelpGui.OnEvent('Escape', HelpHide)
		HelpGui.OnEvent('Close', HelpHide)
		Browser := HelpGui.Ctrl.Value
		Browser.Navigate('about:blank')
		Started := A_TickCount
		While Browser.ReadyState != 4
		{
			If A_TickCount - Started > 5000
				Throw TimeoutError('The Snipper help browser did not initialize.')
			Sleep 10
		}
		Browser.Document.Write(HelpHtml)
		Browser.Document.Close()
	}
	Catch Error as Err
	{
		HelpGui.Destroy()
		Throw Err
	}
	guiHelp := HelpGui
	guiHelp.Show()

	HelpSize(GuiObj, MinMax, Width, Height)
	{
		If MinMax != -1
			GuiObj.Ctrl.Move(0, 0, Width, Height)
	}

	HelpHide(GuiObj, *)
	{
		GuiObj.Hide()
	}
}
;}
;{ Tile and Cascade Snips Functions
PositionBounds(Left, Top, Right, Bottom)
{
	For Margin in [MarginTop, MarginBottom, MarginRight, MarginLeft]
		If !IsInteger(Margin) or Margin < 0
			Throw ValueError('The positioning margins must be nonnegative integers.')
	If !IsInteger(Cascade_X_Step) or Cascade_X_Step <= 0 or !IsInteger(Cascade_Y_Step) or Cascade_Y_Step <= 0
		Throw ValueError('Cascade_X_Step and Cascade_Y_Step must be positive integers.')
	If AutoPositionLocation != 'TopLeft' and AutoPositionLocation != 'TopRight'
		and AutoPositionLocation != 'BottomRight' and AutoPositionLocation != 'BottomLeft'
		Throw ValueError('AutoPositionLocation must be TopLeft, TopRight, BottomRight, or BottomLeft.')
	Left += MarginLeft, Top += MarginTop, Right -= MarginRight, Bottom -= MarginBottom
	If Left >= Right or Top >= Bottom
		Throw ValueError('The positioning margins leave no available space on the selected screen.')
	Return { L: Left, T: Top, R: Right, B: Bottom
		, FromRight: AutoPositionLocation = 'TopRight' or AutoPositionLocation = 'BottomRight'
		, FromBottom: AutoPositionLocation = 'BottomLeft' or AutoPositionLocation = 'BottomRight' }
}

PositionSnips(Method, Snip?)
{
	Global AutoPositionMethod
	If IsSet(Snip)
	{
		If Snip.Auto_Position and AutoPositionMethod = Method
			Snip.Auto_Position := false
		Else
			AutoPositionMethod := Method, Snip.Auto_Position := true
	}
	Else
	{
		AutoPositionMethod := Method
		For Hwnd, guiSnip in guiSnips
			guiSnip.Auto_Position := true
	}
	RepositionFlaggedSnips()
}

CollectFlaggedSnips(Method)
{
	Snips := []
	For Hwnd, guiSnip in guiSnips
	{
		If !guiSnip.HasProp('Auto_Position') or !guiSnip.Auto_Position or !DllCall('IsWindowVisible', 'ptr', Hwnd)
			Continue
		guiSnip.GuiObj.GetPos(, , &W, &H)
		Snip := { Hwnd: Hwnd, W: W, H: H, Order: Method = 'Cascade' ? Max(W, H) : H }
		InsertAt := 1
		While InsertAt <= Snips.Length and Snips[InsertAt].Order >= Snip.Order
			InsertAt++
		Snips.InsertAt(InsertAt, Snip)
	}
	Return Snips
}

CascadeFlaggedSnips(KeepActive := 0)
{
	Snips := CollectFlaggedSnips('Cascade')
	Bounds := PositionBounds(0, 0, A_ScreenWidth, A_ScreenHeight)
	Cascade_X := 0, Cascade_Y := 0, Overflow := false, Moves := []
	For Snip in Snips
	{
		X := Bounds.FromRight ? Bounds.R - Snip.W - Cascade_X : Bounds.L + Cascade_X
		Y := Bounds.FromBottom ? Bounds.B - Snip.H - Cascade_Y : Bounds.T + Cascade_Y
		Overflow := Overflow or X < Bounds.L or Y < Bounds.T or X + Snip.W > Bounds.R or Y + Snip.H > Bounds.B
		Moves.Push({ Hwnd: Snip.Hwnd, X: X, Y: Y })
		Cascade_X += Cascade_X_Step
		Cascade_Y += Cascade_Y_Step
	}
	MoveSnips(Moves, KeepActive)
	If Overflow
		MsgBox('Some snips extend beyond the configured margins.', 'Cascade Snips', 0x40000)
}

TileFlaggedSnips(KeepActive := 0)
{
	Snips := CollectFlaggedSnips('Tile')
	If !Snips.Length
	{
		If KeepActive
			WinActivate('ahk_id ' KeepActive)
		Return
	}

	Bounds := PositionBounds(0, 0, A_ScreenWidth, A_ScreenHeight)
	AvailableW := Bounds.R - Bounds.L, AvailableH := Bounds.B - Bounds.T
	Layout := TileSnipsMaxRects(Snips, AvailableW, AvailableH)
	Moves := []
	For Snip in Layout.Snips
	{
		X := Bounds.FromRight ? Bounds.R - Snip.X - Snip.W : Bounds.L + Snip.X
		Y := Bounds.FromBottom ? Bounds.B - Snip.Y - Snip.H : Bounds.T + Snip.Y
		Moves.Push({ Hwnd: Snip.Hwnd, X: X, Y: Y })
	}
	MoveSnips(Moves, KeepActive)
	If Layout.W > AvailableW or Layout.H > AvailableH
		MsgBox('Some snips extend beyond the configured margins.', 'Tile Snips', 0x40000)
}

RepositionFlaggedSnips(KeepActive := 0)
{
	If AutoPositionMethod = 'Cascade'
		CascadeFlaggedSnips(KeepActive)
	Else If AutoPositionMethod = 'Tile'
		TileFlaggedSnips(KeepActive)
	Else If KeepActive
		WinActivate('ahk_id ' KeepActive)
}

; Moves snips in one batch for speed (Moves ordered bottom to top); activates KeepActive if given, otherwise only the last snip
MoveSnips(Moves, KeepActive := 0)
{
	If Moves.Length
	{
		; SWP_NOSIZE | SWP_NOACTIVATE | SWP_NOOWNERZORDER
		Flags := 0x1 | 0x10 | 0x200
		hDWP := DllCall('BeginDeferWindowPos', 'Int', Moves.Length, 'Ptr')
		Index := Moves.Length
		While hDWP and Index >= 1
		{
			InsertAfter := Index = Moves.Length ? 0 : Moves[Index + 1].Hwnd
			hDWP := DllCall('DeferWindowPos', 'Ptr', hDWP, 'Ptr', Moves[Index].Hwnd, 'Ptr', InsertAfter
				, 'Int', Moves[Index].X, 'Int', Moves[Index].Y, 'Int', 0, 'Int', 0, 'UInt', Flags, 'Ptr')
			Index--
		}
		If !hDWP or !DllCall('EndDeferWindowPos', 'Ptr', hDWP)
			For Move in Moves
				WinMove(Move.X, Move.Y, , , 'ahk_id ' Move.Hwnd)
	}
	If KeepActive
		WinActivate('ahk_id ' KeepActive)
	Else If Moves.Length
		WinActivate('ahk_id ' Moves[Moves.Length].Hwnd)
}
;{ TileSnipsMaxRects
; MaxRects tiling using machine code (MCode); falls back to the AHK implementation if unavailable
TileSnipsMaxRects(Snips, AvailableW, AvailableH)
{
	Static pCode := MCode_MaxRects()
	n := Snips.Length
	If pCode and n
	{
		SW := Buffer(n * 4), SH := Buffer(n * 4), Out := Buffer(n * 8 + 8)
		For Index, Snip in Snips
			NumPut('Int', Snip.W, SW, (Index - 1) * 4), NumPut('Int', Snip.H, SH, (Index - 1) * 4)
		Cap := Max(256, n * 64)
		Loop 3
		{
			Work := Buffer(Cap * 32 + n * 16)
			Result := DllCall(pCode, 'Ptr', SW, 'Ptr', SH, 'Int', n, 'Int', AvailableW, 'Int', AvailableH, 'Ptr', Work, 'Int', Cap, 'Ptr', Out, 'Cdecl Int')
			If Result != -1
				Break
			Cap *= 4
		}
		If Result = 1
		{
			Placed := []
			For Index, Snip in Snips
				Placed.Push({ Hwnd: Snip.Hwnd, X: NumGet(Out, (Index - 1) * 8, 'Int'), Y: NumGet(Out, (Index - 1) * 8 + 4, 'Int'), W: Snip.W, H: Snip.H })
			Return { Snips: Placed, W: NumGet(Out, n * 8, 'Int'), H: NumGet(Out, n * 8 + 4, 'Int') }
		}
		If Result = 0
			Throw Error('Could not tile the snips using MaxRects.')
	}
	Return TileSnipsMaxRects_AHK(Snips, AvailableW, AvailableH)
}
;{ MaxRects MCode Loader
; Loads the MaxRects MCode into executable memory; returns the function pointer or 0 on failure
MCode_MaxRects()
{
	Static Code := Map(8, ''
		. 'QVdBVkFVQVRWV1VTSIHs4AAAAExjlCRYAQAATInQSMHgBEHB4gNJY9pDjSwARTH2RYnCTIlUJFBBvQAAAAC+AAAAAEG/AAAAAEWF'
		. 'wEiJTCQwD46KAAAAQYP4AXUMMf9FMf8x9kUx7etcTItcJFBBgeP+//9/Mf9FMf8x9kUx7ZBBifSLNLlEOf5ED0/+SItMJDBEi1S5'
		. 'BEEB9ESJ5kQDLLpFOfpFD0/6RAHWSItMJDBEA2y6BEiDxwJJOft1wvZEJFABdBxIi0wkMESLFLlFOfpFD0/6RAHWSItMJDBEAyy6'
		. 'SImUJKgAAABMi5QkUAEAAEmNFAJIiVQkOE2NHJqJbCRsSGPVSImUJIgAAABEOc5EiUwkcEEPTfFEOf5BD073MdJBg/hRD5LCweIE'
		. 'g8IRQYP4Kb9BAAAAD036RIuMJEgBAABFOelEiepBD0zRiZQkhAAAAESJbCQkRImsJIAAAABEKf5IibwkyAAAAESNb/9JjVIMSImU'
		. 'JLgAAABJjUQCDEiJhCTQAAAAQbr/////TImcJMAAAABMiVwkYEjHRCRIAAAAAEUxyTH/ifIx9sdEJAQAAAAASMdEJBAAAAAAiVQk'
		. 'eESJ8A+vwjHSQff1RAH4iUQkREQ50HUWQf/GRDu0JMgAAACLVCR4ddjpvwUAALIBTI2UJIQAAABMiYQkmAAAAEyJtCSQAAAARIl8'
		. 'JEBEiWwkdIlUJHxIi0QkEIlEJByLRCQEiUQkIIl0JAxIiXwkWEyJTCQoQYsCSIuUJFABAABIxwIAAAAARItMJEREiUoIiUIMRYXA'
		. 'D47SAwAASMdEJBAAAAAAQbkBAAAAMdLHRCQEAAAAAEiLhCSoAAAATImUJKAAAABFhckPjo0EAABEiwSRSImUJLAAAACLNJBEic9F'
		. 'MclBuv////9Ii4wkuAAAAEUx9jHS6yKJwkGJ3kWJymZmZmZmLg8fhAAAAAAASf/BSIPBEEw5z3RUi2n8RCnFfOyLASnwfOY5xYnD'
		. 'D0zdD0/FRYXSeMFEOfN8vHXQOdB8tnXKRYnUScHkBEyLnCRQAQAAT408I0OLbCMEOWn4fJd1q4tp9EE7L3yN66GQRYXSD4gJBAAA'
		. 'RInQSMHgBEiLjCRQAQAARIsMAUSLVAEERQHIRAHWSItEJBBBOcBBD0/ASIlEJBBIi0QkYEiLlCSwAAAARIkM0ItMJAQ5zg9PzolM'
		. 'JAREiVQkCESJVNAESMHnBEUx0kUx/+tBDx9AAEQ7lCRYAQAAD43oAwAASWPaQf/CSMHjBEyLXCQ4QYkUG0GJRBsEQYlMGwhFiWwb'
		. 'DEmDxxBMOf8PhAMBAABMi5wkuAAAAEOLVDv0Q4tEO/hDi0w7/EeLLDtEjSQRRTnhfZ9BOdB+mkKNHCg5XCQIfZA5xn6MQY1qBDus'
		. 'JFgBAAAPj3EDAABEic0p1X4iTWPyScHmBEyLXCQ4Q4kUM0OJRDMEQ4lsMwhHiWwzDEH/wkUpxH4lTWPSTYnWScHmBEyLXCQ4R4kE'
		. 'M0OJRDMER4lkMwhHiWwzDEH/wotsJAgpxX4lTWPSTYnWScHmBEyLXCQ4Q4kUM0OJRDMEQ4lMMwhDiWwzDEH/winzD44j////TWPS'
		. 'TInQSMHgBEyLXCQ4QYkUA0GJdAMEQYlMAwhBiVwDDEH/wun5/v//Zg8fhAAAAAAARYXSD477AAAARYnQRTHSRTHJZmZmZmYuDx+E'
		. 'AAAAAABEiUwkCEyJ0EjB4ARMi0wkOEmNDAFIiYwk2AAAAEGLDAFBi1QBBEGLdAEIjTwOQYtcAQxEjTQTTIu8JNAAAABFMe3rGGZm'
		. 'Zi4PH4QAAAAAAEn/xUmDxxBNOeh0VE056nTvRYtn9EQ54XzmQYtv+DnqfN5Fi0/8Q40EITnHf9JBiwdEjRwoRTnef8ZEOeF1Ejnq'
		. 'dQ5EOc51CTnDdQVNOdVzr0SLTCQI6y4PH4QAAAAAAESLTCQISWPBQf/BSMHgBEiLjCTYAAAADxABSIuMJFABAAAPEQQBSf/CTTnC'
		. 'D4Ue////6wNFMclIi5QksAAAAEj/wkg7VCRQTIuEJJgAAABIi4QkqAAAAEiLTCQwTIu0JJAAAABEi3wkQESLbCR0TIuUJKAAAAAP'
		. 'hVv8///rE2aQx0QkBAAAAABIx0QkEAAAAABMidNMi1QkEESJ0It0JARBifFMD6/Ii0QkcEE5wkEPTMJImIuUJEgBAAA51g9M1khj'
		. '0kgPr9BMic9IKddBOfJBD0/ySIN8JEgAi1QkJEyLVCRYdBtMOdd8FnVCO3QkDHwOdTpMO0wkKH0zDx9EAABMi5QkwAAAAEyLXCRg'
		. 'TTnTuAAAAABID0SEJIgAAABMiVwkSEmNBIJIiUQkYOsdi0QkHEiJRCQQi0QkIIlEJASLdCQMTInXTItMJChJidpBORIPlcBMjZQk'
		. 'gAAAAIREJHy6AAAAAA+F+fr//+tvi0QkHEiJRCQQi0QkIIlEJASLdCQMSIt8JFhMi0wkKItUJCTrvItEJBxIiUQkEItEJCCJRCQE'
		. 'i3QkDEiLfCRYTItMJChMi4QkmAAAAEiLTCQwTIu0JJAAAABEi3wkQItUJCRMi5QkoAAAAOly////RItUJETpRPr//7j/////SIHE'
		. '4AAAAFtdX15BXEFdQV5BX8NMi0wkSE2FyXRYRYXATIuEJGABAAB+KotMJGyD+QK4AQAAAA9NwTHJZg8fhAAAAAAAQYsUiUGJFIhI'
		. '/8FIOch18EiLhCSIAAAASItMJBBBiQyAi0wkBEGJTIAEuAEAAADrijHA64Y='
		, 4, ''
		. 'VVNXVoHsmAAAAIuMJMQAAACLnCS0AAAAicjB4ASJRCQEic3B5QXHRCRkAAAAAL8AAAAAuAAAAAC+AAAAAIXbD46MAAAAMfa5AAAA'
		. 'AIP7AXRliWwkTIHj/v//f4kcJDH2McAx7THJi5wkrAAAAIuUJLAAAABmZmYuDx+EAAAAAACLPIs59w9P9wH4i3yLBAMsijn3D0/3'
		. 'AfgDbIoEg8ECOQwkddyLnCS0AAAA9sMBie+LbCRMdBuLlCSsAAAAixSKOfIPT/IB0IuUJLAAAAADPIqJRCQIi5QkwAAAAAHVi4wk'
		. 'uAAAADlMJAiLRCQID03BiUQkCItUJASLhCTAAAAAAdCJRCQsOXQkCItEJAgPTsaJRCQIjQQbiUQkSDHJg/tRD5LBweEEg8ERg/sp'
		. 'uEEAAAAPTcGLnCS8AAAAOfuJ+Q9My4mMJJQAAACJfCR0ibwkkAAAACl0JAiJRCR4jXj/i4wkwAAAAI1BDIlEJHCNRBEMiYQkjAAA'
		. 'AItUJAi5/////4lsJEyJbCRYx0QkUAAAAAAxwMdEJGAAAAAAxwQkAAAAADHbx0QkBAAAAADHRCQQAAAAADHtiXQkfImEJIgAAAAP'
		. 'r8Ix0vf3AfCJRCRsOch1HotUJAiLhCSIAAAAQDtEJHiLdCR8ddLpRwYAAA8fALEBjYQklAAAAItUJAiJfCQgiYwkhAAAAImEJIAA'
		. 'AACLAIuMJMAAAADHAQAAAADHQQQAAAAAi3QkbIlxCIlBDIlsJDCLRCQQiUQkNItEJASJRCQcidmLBCSJRCRUg7wktAAAAAAPjkYE'
		. 'AAAx7bsBAAAAx0QkEAAAAADHRCQ8AAAAAIuEJKwAAACLtCSwAAAAiUwkaIXbD440BQAAiWwkXItMJDyLBIiLDI6JTCQYxwQkAAAA'
		. 'AL3/////i0wkcMdEJBQAAAAAMfaJRCQE6yOJRCQUiRQkifVmLg8fhAAAAAAARoPBEDnzi1QkCItEJAR0cIt5/CnHfOmLAStEJBh8'
		. '4TnHicIPTNcPT8eF7XjAOxQkfLt1zDtEJBR8s3XEiVwkDInrweMEi7wkwAAAAAHfiXwkKIu8JMAAAACLXB8EOVn4i1wkDHyHdZiL'
		. 'WfSLfCQoOx+LXCQMD4xy////64MPHwCF7Q+IhgQAAMHlBIuEJMAAAACLFCiLfCgEAVQkBIt0JBgB/otEJFiLTCQ8iVQkRIkUyIl8'
		. 'JECJfMgEi0QkXDlEJAQPT0QkBIlEJFyLRCQQOcYPT8aJRCQQi0QkBMcEJAAAAACLbCRwiXQkGOsRDx8Ai0QkBIPFEEsPhJIBAACJ'
		. 'XCQMi130i334i1X8i00AiUwkFInZiVQkOAHTOVwkRA+NfAAAADnIfniJTCQoi0wkFI0UOYtMJCg5VCRAfWM5/n5fiVQkJIsUJI1y'
		. 'BDu0JMQAAAAPj/wDAACLdCREKc4PjowAAACLFCTB4gSLRCQsiQwQiXwQBIl0EAiLNCSLTCQUiUwQDItMJCiLRCQERinDf2bphgAA'
		. 'AGYuDx+EAAAAAACLNCQ7tCTEAAAAD42kAwAAjVYBweYEifOLdCQsiQweiXweBItMJDiJTB4Ii0wkFIlMHgyLdCQYiRQki1wkDOkR'
		. '////ZmZmZi4PH4QAAAAAAIs0JCnDfiWJ8sHiBIk0JInGi0QkLIk0EIs0JIl8EASJXBAIi1wkFIlcEAxGi1wkDItEJEAp+Ik0JH4f'
		. 'ifLB4gSLdCQsiQwWiXwWBIt8JDiJfBYIiUQWDP8EJIt0JBiLVCQkKfIPjpb+//+LPCSJ+MHgBIlUJCSLVCQsiQwCiXQCBItMJDiJ'
		. 'TAIIi0wkJIlMAgxHiTwk6Wb+//9mDx9EAACDPCQAD47wAAAAMdsxwGaQiVwkDInBweEEi3QkLI0UDolUJESLFA6LfA4Ei1wOCIlc'
		. 'JCQB04lcJBSLTA4MizQkiXwkBIlMJEAB+YlMJCiLrCSMAAAAMcnrDw8fgAAAAABBg8UQOc50aDnIdPSLXfQ52nzti334OXwkBHzk'
		. 'i3X8iXQkGAHeOXQkFIs0JH/Si3UAiXQkOAH+OXQkKIs0JH/AOdp1Ijl8JASLXCQMdUGLfCQYOXwkJHU3i3wkODl8JEB1LTnBc5qL'
		. 'XCQM6yMPH0AAi3QkDI1eAcHmBItUJEQPEAKLlCTAAAAADxEEMos0JEA58A+FGP///+sCMduLRCQ8QIlEJDw7hCS0AAAAi7QksAAA'
		. 'AIuEJKwAAACLVCQIi3wkIItsJFyLTCRoD4Xz+///6xhmZmZmZi4PH4QAAAAAAMdEJBAAAAAAMe2J6It0JBD35onDideLhCS4AAAA'
		. 'OcUPTMWLlCS8AAAAOdYPTNb36olcJAwpw4nYiXwkFIn7GdM59Q9P9Yl0JASDfCRQAIt0JFSJBCR0STnwidgZyIsEJHw+MfCJ2jHK'
		. 'CcJ1ZYtEJAQ7RCQcfCqJ8g+F4QAAAItEJAw7RCRgi0QkFBtEJGQPjcsAAABmZmYuDx+EAAAAAACLVCRYi0wkTDnKuAAAAAAPREQk'
		. 'SIlUJFCNBIGLTCQMiUwkYItMJBSJTCRkiUQkWOsZi2wkMItEJDSJRCQQi0QkHIlEJASJNCSJy4tUJAiLfCQgi0QkdIuMJIAAAAA5'
		. 'AQ+VwI2MJJAAAACEhCSEAAAAici5AAAAAA+FRPr//+tci2wkMItEJDSJRCQQi0QkHIlEJASLRCRUiQQkicvrtItsJDCLTCQ0iUwk'
		. 'EItMJByJTCQEi0wkVIkMJItcJGjrj4tsJDCLRCQ0iUQkEItEJByJRCQEiRQk6W3///+LTCRs6bL5//+4/////4HEmAAAAF5fW13D'
		. 'i3wkUIX/dEWDvCS0AAAAAIu0JMgAAAB+HotMJEiD+QK4AQAAAA9NwTHJZpCLFI+JFI5BOch19YtEJEiJLIaLTCQQiUyGBLgBAAAA'
		. '66gxwOuk'
	)
	Try
	{
		B64 := Code[A_PtrSize]
		If !DllCall('Crypt32\CryptStringToBinaryW', 'Str', B64, 'UInt', 0, 'UInt', 1, 'Ptr', 0, 'UInt*', &Size := 0, 'Ptr', 0, 'Ptr', 0)
			Return 0
		If !pCode := DllCall('VirtualAlloc', 'Ptr', 0, 'UPtr', Size, 'UInt', 0x3000, 'UInt', 0x04, 'Ptr')
			Return 0
		If !DllCall('Crypt32\CryptStringToBinaryW', 'Str', B64, 'UInt', 0, 'UInt', 1, 'Ptr', pCode, 'UInt*', &Size, 'Ptr', 0, 'Ptr', 0)
			or !DllCall('VirtualProtect', 'Ptr', pCode, 'UPtr', Size, 'UInt', 0x20, 'UInt*', &OldProtect := 0)
		{
			DllCall('VirtualFree', 'Ptr', pCode, 'UPtr', 0, 'UInt', 0x8000)
			Return 0
		}
		Return pCode
	}
	Catch
		Return 0
}
;}
;{ MaxRects MCode Snippet
/* MaxRects MCode C source (for rebuilding)
Build (LLVM): clang --target=x86_64-pc-windows-gnu | i686-pc-windows-gnu -O2 -c -ffreestanding -fno-builtin -nostdlib
	-fno-jump-tables -fno-vectorize -fno-slp-vectorize -fno-stack-protector -fno-asynchronous-unwind-tables
	-fno-unwind-tables -mno-stack-arg-probe maxrects.c -o mr.o
Verify no relocations: llvm-objdump -r mr.o
Extract: llvm-objcopy --dump-section=.text=mr.bin mr.o NUL, then Base64 encode mr.bin

// MaxRects tiling for Snipper (MCode). Freestanding: no libc, no globals.
// Work: int buffer of (Cap * 8 + n * 4) ints. Out: n * 2 + 2 ints (X,Y per snip, then layout W,H).
// Returns 1 = success, 0 = no layout, -1 = free-rect capacity exceeded.

typedef struct { int X, Y, W, H; } Rect;

static inline __attribute__((always_inline)) int Pack(const int *SW, const int *SH, int n, int BinW, int BinH,
				Rect *Free, Rect *Split, int Cap, int *Pos, int *LayoutW, int *LayoutH)
{
	int FreeCount = 1, LW = 0, LH = 0;
	Free[0].X = 0, Free[0].Y = 0, Free[0].W = BinW, Free[0].H = BinH;
	for (int s = 0; s < n; s++)
	{
		int W = SW[s], H = SH[s], Best = -1, BestShort = 0, BestLong = 0;
		for (int r = 0; r < FreeCount; r++)
		{
			Rect *R = &Free[r];
			if (W > R->W || H > R->H)
				continue;
			int DW = R->W - W, DH = R->H - H;
			int Short = DW < DH ? DW : DH, Long = DW > DH ? DW : DH;
			if (Best < 0 || Short < BestShort
				|| (Short == BestShort && (Long < BestLong || (Long == BestLong
				&& (R->Y < Free[Best].Y || (R->Y == Free[Best].Y && R->X < Free[Best].X))))))
				Best = r, BestShort = Short, BestLong = Long;
		}
		if (Best < 0)
			return 0;
		int PX = Free[Best].X, PY = Free[Best].Y, PR = PX + W, PB = PY + H;
		Pos[s * 2] = PX, Pos[s * 2 + 1] = PY;
		if (PR > LW) LW = PR;
		if (PB > LH) LH = PB;

		int SplitCount = 0;
		for (int r = 0; r < FreeCount; r++)
		{
			Rect R = Free[r];
			int RR = R.X + R.W, RB = R.Y + R.H;
			if (PX >= RR || PR <= R.X || PY >= RB || PB <= R.Y)
			{
				if (SplitCount >= Cap) return -1;
				Split[SplitCount++] = R;
				continue;
			}
			if (SplitCount + 4 > Cap) return -1;
			if (PX > R.X)
				Split[SplitCount].X = R.X, Split[SplitCount].Y = R.Y, Split[SplitCount].W = PX - R.X, Split[SplitCount].H = R.H, SplitCount++;
			if (PR < RR)
				Split[SplitCount].X = PR, Split[SplitCount].Y = R.Y, Split[SplitCount].W = RR - PR, Split[SplitCount].H = R.H, SplitCount++;
			if (PY > R.Y)
				Split[SplitCount].X = R.X, Split[SplitCount].Y = R.Y, Split[SplitCount].W = R.W, Split[SplitCount].H = PY - R.Y, SplitCount++;
			if (PB < RB)
				Split[SplitCount].X = R.X, Split[SplitCount].Y = PB, Split[SplitCount].W = R.W, Split[SplitCount].H = RB - PB, SplitCount++;
		}

		FreeCount = 0;
		for (int i = 0; i < SplitCount; i++)
		{
			Rect *A = &Split[i];
			int AR = A->X + A->W, AB = A->Y + A->H, Contained = 0;
			for (int j = 0; j < SplitCount; j++)
			{
				if (j == i)
					continue;
				Rect *O = &Split[j];
				if (A->X >= O->X && A->Y >= O->Y && AR <= O->X + O->W && AB <= O->Y + O->H)
				{
					if (A->X != O->X || A->Y != O->Y || A->W != O->W || A->H != O->H || j < i)
					{
						Contained = 1;
						break;
					}
				}
			}
			if (!Contained)
				Free[FreeCount++] = *A;
		}
	}
	*LayoutW = LW, *LayoutH = LH;
	return 1;
}

int TileMaxRects(const int *SW, const int *SH, int n, int AvailW, int AvailH, int *Work, int Cap, int *Out)
{
	Rect *Free = (Rect *)Work, *Split = Free + Cap;
	int *PosA = Work + Cap * 8, *PosB = PosA + n * 2, *Cur = PosA, *Best = 0;
	int MinW = 0, TotalW = 0, TotalH = 0;
	for (int i = 0; i < n; i++)
	{
		if (SW[i] > MinW) MinW = SW[i];
		TotalW += SW[i], TotalH += SH[i];
	}
	int MaxW = TotalW < AvailW ? TotalW : AvailW;
	if (MaxW < MinW) MaxW = MinW;
	int Loops = n > 40 ? (n > 80 ? 17 : 33) : 65, PrevW = -1, BestW = 0, BestH = 0, BestSquareSide = 0;
	long long BestOverflow = 0, BestArea = 0;
	int Heights[2];
	Heights[0] = AvailH < TotalH ? AvailH : TotalH, Heights[1] = TotalH;

	for (int i = 0; i < Loops; i++)
	{
		int BinW = MinW + (int)((unsigned)(MaxW - MinW) * (unsigned)i / (unsigned)(Loops - 1));
		if (BinW == PrevW)
			continue;
		PrevW = BinW;
		for (int h = 0; h < 2; h++)
		{
			int LW, LH, Result = Pack(SW, SH, n, BinW, Heights[h], Free, Split, Cap, Cur, &LW, &LH);
			if (Result < 0)
				return -1;
			if (Result)
			{
				long long Area = (long long)LW * LH;
				long long Overflow = Area - (long long)(LW < AvailW ? LW : AvailW) * (LH < AvailH ? LH : AvailH);
				int SquareSide = LW > LH ? LW : LH;
				if (!Best || Overflow < BestOverflow
					|| (Overflow == BestOverflow && (SquareSide < BestSquareSide || (SquareSide == BestSquareSide && Area < BestArea))))
				{
					Best = Cur, Cur = (Cur == PosA) ? PosB : PosA;
					BestOverflow = Overflow, BestSquareSide = SquareSide, BestArea = Area, BestW = LW, BestH = LH;
				}
			}
			// A failed pack at TotalHeight would fail again, so skipping the repeat gives the same result.
			if (Heights[h] == TotalH)
				break;
		}
	}
	if (!Best)
		return 0;
	for (int i = 0; i < n * 2; i++)
	{
		Out[i] = Best[i];
		__asm__ volatile("" ::: "memory");
	}
	Out[n * 2] = BestW, Out[n * 2 + 1] = BestH;
	return 1;
}
*/
;}
;{ MaxRects AHK ImplementationA
; AHK implementation of the MaxRects tiling (fallback if MCode is unavailable)
TileSnipsMaxRects_AHK(Snips, AvailableW, AvailableH)
{
	MinWidth := 0, TotalWidth := 0, TotalHeight := 0
	For Snip in Snips
		MinWidth := Max(MinWidth, Snip.W), TotalWidth += Snip.W, TotalHeight += Snip.H
	MaxWidth := Max(MinWidth, Min(TotalWidth, AvailableW))
	PreviousWidth := -1, BestLayout := false

	; Try screen-height and full-height bins at several widths, preferring screen fit and then the smallest square bound.
	Loop LoopIterations := (Snips.Length > 20 ? (Snips.Length > 40 ? 17 : 33) : 65) ; Number of iterations based on number of snips (more loops is better packing but exponentially slower at high snip count)
	{
		BinWidth := MinWidth + Floor((MaxWidth - MinWidth) * (A_Index - 1) / (LoopIterations - 1))
		If BinWidth = PreviousWidth
			Continue
		PreviousWidth := BinWidth
		For BinHeight in [Min(AvailableH, TotalHeight), TotalHeight]
		{
			Layout := PackSnipsMaxRects_AHK(Snips, BinWidth, BinHeight)
			If !Layout
				Continue
			Area := Layout.W * Layout.H
			Overflow := Area - Min(Layout.W, AvailableW) * Min(Layout.H, AvailableH)
			SquareSide := Max(Layout.W, Layout.H)
			If !BestLayout or Overflow < BestOverflow
				or Overflow = BestOverflow and (SquareSide < BestSquareSide or SquareSide = BestSquareSide and Area < BestArea)
			{
				BestLayout := Layout
				BestOverflow := Overflow, BestSquareSide := SquareSide, BestArea := Area
			}
			If BinHeight = TotalHeight
				Break
		}
	}
	If !BestLayout
		Throw Error('Could not tile the snips using MaxRects.')
	Return BestLayout
}

PackSnipsMaxRects_AHK(Snips, BinWidth, BinHeight)
{
	FreeRects := [{ X: 0, Y: 0, W: BinWidth, H: BinHeight }]
	Placed := [], LayoutW := 0, LayoutH := 0
	For Snip in Snips
	{
		BestRect := false
		For Rect in FreeRects
		{
			If Snip.W > Rect.W or Snip.H > Rect.H
				Continue
			ShortSide := Min(Rect.W - Snip.W, Rect.H - Snip.H)
			LongSide := Max(Rect.W - Snip.W, Rect.H - Snip.H)
			If !BestRect or ShortSide < BestShort
				or ShortSide = BestShort and (LongSide < BestLong or LongSide = BestLong and (Rect.Y < BestRect.Y or Rect.Y = BestRect.Y and Rect.X < BestRect.X))
				BestRect := Rect, BestShort := ShortSide, BestLong := LongSide
		}
		If !BestRect
			Return false
		Position := { Hwnd: Snip.Hwnd, X: BestRect.X, Y: BestRect.Y, W: Snip.W, H: Snip.H }
		Placed.Push(Position)
		LayoutW := Max(LayoutW, Position.X + Position.W), LayoutH := Max(LayoutH, Position.Y + Position.H)

		SplitRects := []
		For Rect in FreeRects
		{
			If Position.X >= Rect.X + Rect.W or Position.X + Position.W <= Rect.X
				or Position.Y >= Rect.Y + Rect.H or Position.Y + Position.H <= Rect.Y
			{
				SplitRects.Push(Rect)
				Continue
			}
			If Position.X > Rect.X
				SplitRects.Push({ X: Rect.X, Y: Rect.Y, W: Position.X - Rect.X, H: Rect.H })
			If Position.X + Position.W < Rect.X + Rect.W
				SplitRects.Push({ X: Position.X + Position.W, Y: Rect.Y, W: Rect.X + Rect.W - Position.X - Position.W, H: Rect.H })
			If Position.Y > Rect.Y
				SplitRects.Push({ X: Rect.X, Y: Rect.Y, W: Rect.W, H: Position.Y - Rect.Y })
			If Position.Y + Position.H < Rect.Y + Rect.H
				SplitRects.Push({ X: Rect.X, Y: Position.Y + Position.H, W: Rect.W, H: Rect.Y + Rect.H - Position.Y - Position.H })
		}
		FreeRects := []
		For Index, Rect in SplitRects
		{
			Contained := false
			For OtherIndex, Other in SplitRects
			{
				If OtherIndex = Index
					Continue
				If Rect.X >= Other.X and Rect.Y >= Other.Y and Rect.X + Rect.W <= Other.X + Other.W and Rect.Y + Rect.H <= Other.Y + Other.H
				{
					If Rect.X != Other.X or Rect.Y != Other.Y or Rect.W != Other.W or Rect.H != Other.H or OtherIndex < Index
					{
						Contained := true
						Break
					}
				}
			}
			If !Contained
				FreeRects.Push(Rect)
		}
	}
	Return { Snips: Placed, W: LayoutW, H: LayoutH }
}
;}
;}
;}
;{ ContextSnipMenu_Handler
ContextSnipMenu_Handler(ItemName, ItemPos, MyMenu)
{
	(GetKeyState('Shift', 'p') ? Inverse := true : Inverse := false)
	CurrentHwnd := ContextSnipMenu.Parent.Hwnd

	; User Defined Extensions
	If ContextSnipMenuData[ItemPos].HasProp('Func')
		ContextSnipMenuData[ItemPos].Func.Call(Borders := Inverse ^ guiSettings.Check.%ItemPos%.Value)

	; Standard Actions
	Switch ItemPos
	{
		Case 1: WinGetPos(&X, &Y, &W, &H, 'A'), SettingsDialog({ X: X, Y: Y, W: W, H: H })																		; Settings
		; 2 ---------
		; 3 ---------
		; View
		Case 4: guiSnips[CurrentHwnd].GuiObj.Hide(), RepositionFlaggedSnips()																					; View: Hide
		Case 5: SetSnipsVisible(false)																															; View: Hide All
		Case 6: SetSnipsVisible(true)																															; View: Show All
		Case 7: ToggleSnipThumbnail(CurrentHwnd)
		; 8 ---------
		; Position
		Case 9: PositionSnips('Cascade', guiSnips[CurrentHwnd]) 																									; Position: Cascade
		Case 10: PositionSnips('Tile', guiSnips[CurrentHwnd]) 																									; Position: Tile
		; 11 ---------
		; Edit
		Case 12: CropSnip(CurrentHwnd)																															; Edit: Crop
		; 13 ---------
		; Copy
		Case 14: Snip2Clipboard(Borders := Inverse ^ guiSettings.Check.14.Value)																				; Copy: Clipboard
		; 15 ---------
		; Save
		Case 16: Snip2File(Borders := Inverse ^ guiSettings.Check.16.Value, Settings_SavePath_Image, , Settings_SavePath_Image_Ext, , Settings_Image_Quality)	; Save: File
		Case ContextSnipMenuData.Length: CloseSnip() 																											; Close
	}
}

UpdateContextMenuCheckmarks(Hwnd)
{
	If !guiSnips.Has(Hwnd)
		Return
	guiSnip := guiSnips[Hwnd]
	IsAutoPos := guiSnip.HasProp('Auto_Position') and guiSnip.Auto_Position
	If guiSnip.Thumbnail
		ContextSnipMenu.Check('VIEW:  Thumbnail'), ContextSnipMenu.Disable('EDIT:  Crop')
	Else
		ContextSnipMenu.Uncheck('VIEW:  Thumbnail'), ContextSnipMenu.Enable('EDIT:  Crop')

	If IsAutoPos and AutoPositionMethod = 'Cascade'
		ContextSnipMenu.Check('POSITION:  Cascade')
	Else
		ContextSnipMenu.Uncheck('POSITION:  Cascade')

	If IsAutoPos and AutoPositionMethod = 'Tile'
		ContextSnipMenu.Check('POSITION:  Tile')
	Else
		ContextSnipMenu.Uncheck('POSITION:  Tile')
}

;}
;{ Settings Dialog
SettingsDialog(Area)
{
	If !DllCall('IsWindowVisible', 'ptr', guiSettings.Hwnd)
	{
		guiSettings.MenuPosition := ContextSnipMenu.Position
		guiSettings.SavedCheck := Map()
		For ItemPos, GuiCtrlCheck in guiSettings.Check.OwnProps()
			guiSettings.SavedCheck[ItemPos] := GuiCtrlCheck.Value
	}
	guiSettings.Show('x' Area.X + (Area.W / 3) ' y' Area.Y + (Area.H / 3))
}

guiSettings_Restore()
{
	For ItemPos, GuiCtrlCheck in guiSettings.Check.OwnProps()
		GuiCtrlCheck.Value := guiSettings.SavedCheck[ItemPos]
}

guiSettings_Close(*)
{
	guiSettings_Restore()
	guiSettings.Hide()
}

guiSettings_Click(GuiCtrlObj, Info)
{
	If GuiCtrlObj = guiSettings.ButtonOK
	{
		For ItemPos, GuiCtrlCheck in guiSettings.Check.OwnProps()
			If GuiCtrlCheck.Value
				ContextSnipMenu.Check(ItemPos '&')
			Else
				ContextSnipMenu.Uncheck(ItemPos '&')
		Settings_Save
	}
	Else If GuiCtrlObj = guiSettings.ButtonCancel
		guiSettings_Restore()
	guiSettings.Hide
	WinActivate(ContextSnipMenu.Parent)
	CoordMode('Menu', 'Screen'), ContextSnipMenu.Show(guiSettings.MenuPosition.X, guiSettings.MenuPosition.Y)
}

;{ CloseSnip
CloseSnip(Hwnd?)
{
	If !IsSet(Hwnd)
		Hwnd := WinGetID('A')
	If CropSelecting
	{
		SelectionHwnd := WinExist('SnipperSelect ahk_pid ' DllCall('GetCurrentProcessId', 'uint'))
		If SelectionHwnd and DllCall('GetWindow', 'ptr', SelectionHwnd, 'uint', 4, 'ptr') = Hwnd
			GuiFromHwnd(SelectionHwnd).Opt('-Owner')
	}
	If guiSnips[Hwnd].Auto_Position
		guiSnips[Hwnd].Auto_Position := false, RepositionFlaggedSnips()
	guiSnips[Hwnd].GuiObj.Destroy()
	guiSnips.Delete(Hwnd)
}
;}
;}
;}

;; CLASSES & FUNCTIONS
;{-----------------------------------------------
;
;{ SelectScreenRegion-
SelectScreenRegion(Key, Color := 'Lime', Color_Inactive := 'Red', Transparent := 80, CropBounds?, OwnerHwnd?)
{
	Global CropWheelAction, CropSelectionHwnd, SelectionKeyAction
	; Initialize
	Static guiSSR, guiInfoDialog, DisplayWH := true, X, Y, W := 0, H := 0
	; Keep a clear center drag zone between the 10-pixel resize borders.
	If !IsSet(guiSSR)
	{
		Critical -1 ; disable message checks
		guiSSR := Gui('+AlwaysOnTop -Caption +Border +ToolWindow +LastFound -DPIScale +Resize', 'SnipperSelect')
		guiSSR.MarginX := 0, guiSSR.MarginY := 0
		guiSSR.BackColor := 1, WinSetTransColor(1, guiSSR)
		guiSSR.Preview := guiSSR.Add('Picture', 'x0 y0 w1 h1 Hidden +0xE +0x4000000 -0x100')
		guiSSR.Background := guiSSR.Add('Text', 'w' A_ScreenWidth ' h' A_ScreenHeight ' Background' Color)
		If InStr(A_OSVersion, '6.1') ; win 7
			WinSetTransparent(Transparent, guiSSR)
		Else
			WinSetTransparent(Transparent, guiSSR.Background)
		guiSSR.InfoWH := guiSSR.Add('Text', 'Background' Color ' w175 h75 Center', 'XXXX x YYYY')
		; Keep the preview behind the existing selection controls.
		If !DllCall('SetWindowPos', 'ptr', guiSSR.Preview.Hwnd, 'ptr', 1, 'int', 0, 'int', 0, 'int', 0, 'int', 0, 'uint', 0x13)
			Throw OSError()
		guiSSR.AspectRatio := false
		OnMessage(0x84, WM_NCHITTEST)
		OnMessage(0x83, WM_NCCALCSIZE)
		OnMessage(0x86, WM_NCACTIVATE)
		OnMessage(0x214, WM_SIZING)
		OnMessage(0x216, WM_MOVING)
		OnMessage(0x0232, WM_EXITSIZEMOVE)
		OnExit((*) => (OnMessage(0x83, WM_NCCALCSIZE, 0), OnMessage(0x86, WM_NCACTIVATE, 0))) ; WM_NCCALCSIZE will cause error if Gui exist while closing
	}
	If !IsSet(guiInfoDialog)
	{
		guiInfoDialog := Gui('+AlwaysOnTop -MinimizeBox')
		guiInfoDialog.TextW := guiInfoDialog.Add('Text', 'y20', 'Width')
		guiInfoDialog.EditW := guiInfoDialog.Add('Edit', 'r1 w40 x50 yp')
		guiInfoDialog.TextH := guiInfoDialog.Add('Text', 'xp+60 yp', 'Height')
		guiInfoDialog.EditH := guiInfoDialog.Add('Edit', 'r1 w40 xp+50 yp')
		(guiInfoDialog.CheckRatio := guiInfoDialog.Add('CheckBox', 'xp+60 yp-10', 'Lock Ratio')).OnEvent('Click', guiInfoDialog_CheckRatio)
		(guiInfoDialog.CheckWH := guiInfoDialog.Add('CheckBox', 'xp yp+20 Checked' DisplayWH, 'Display W x H')).OnEvent('Click', guiInfoDialog_CheckWH)
		(guiInfoDialog.ButtonApply := guiInfoDialog.Add('Button', 'Default xm yp+40 w80', 'Apply')).OnEvent('Click', guiInfoDialog_Click)
		(guiInfoDialog.ButtonOK := guiInfoDialog.Add('Button', 'yp xp+100 w80', 'Ok')).OnEvent('Click', guiInfoDialog_Click)
		(guiInfoDialog.ButtonCancel := guiInfoDialog.Add('Button', 'yp xp+100 w80', 'Cancel')).OnEvent('Click', guiInfoDialog_Click)
	}
	guiSSR.AdvanceSelectMode := false, guiSSR.AspectRatio := false
	guiSSR.CropBounds := IsSet(CropBounds) ? CropBounds : false
	guiSSR.CropZoom := 1
	PreviewFrame := '', PreviewVisible := false, CropTimerStarted := false, CropPreviewError := false
	ControlSetChecked(0, guiInfoDialog.CheckRatio)

	If IsSet(OwnerHwnd)
		guiSSR.Opt('+Owner' OwnerHwnd)

	Try
	{
		; Bind resize handling to this selection's preview state.
		guiSSR.OnEvent('Size', guiSSR_Size)
		; Drag Selection
		CoordMode('Mouse', 'Screen')
		Wprev := Hprev := FontPrev := 0, AdvancedSelect := false
		If guiSSR.CropBounds
		{
			If !IsNumber(CropZoomFactor) or CropZoomFactor <= 1
				Throw ValueError('CropZoomFactor must be a number greater than 1.')
			ZoomFactor := CropZoomFactor
			If !IsInteger(CropBorderSizeOut) or !IsInteger(CropBorderSizeIn) or CropBorderSizeOut < 0 or CropBorderSizeIn < 0
				or 2 * CropBorderSizeOut + CropBorderSizeIn > 10
				Throw ValueError('CropBorderSizeOut and CropBorderSizeIn must be whole numbers where 2 * Out + In is at most 10.')
			guiSSR.PreviewBorder := 2 * CropBorderSizeOut + CropBorderSizeIn
			SourceBitmap := SendMessage(0x173, 0, 0, guiSnips[OwnerHwnd].GuiObj.Pic)
			If !SourceBitmap
				Throw Error('Could not access the source snip image for the crop preview.')
			X := CropBounds.X, Y := CropBounds.Y, W := CropBounds.W, H := CropBounds.H
			guiSSR.Show('x' X ' y' Y ' w' W ' h' H)
			guiSSR.Move(X, Y, W, H)
			CropSelectionHwnd := guiSSR.Hwnd
			CropWheelAction := CropWheel
			SetTimer(CropRefresh, 30)
			CropTimerStarted := true
			Critical false
		}
		Else
		{
			; Keep the resize frame hidden until the initial drag ends.
			guiSSR.Opt('-Resize')
			MouseGetPos(&sX, &sY)
			guiSSR.Show('x' sX ' y' sY ' w10 h10')
			Critical false
			Loop
			{
				MouseGetPos(&eX, &eY)
				W := Abs(sX - eX), H := Abs(sY - eY)
				AdvancedSelect := AdvancedSelect or GetKeyState('Shift', 'P')
				If AdvancedSelect
				{
					W := Max(W, MinResizeWidth), H := Max(H, MinResizeHeight)
					X := MinMax(eX < sX ? sX - W : sX, 0, A_ScreenWidth - W)
					Y := MinMax(eY < sY ? sY - H : sY, 0, A_ScreenHeight - H)
				}
				Else
					X := Min(sX, eX), Y := Min(sY, eY)
				If A_Index < 50
					guiSSR.Background.Redraw()
				guiSSR.Move(X, Y, W, H)
				Display_WH(false)
				Sleep 10
			} Until !GetKeyState(Key, 'p')
		}

		; Advanced Selection
		If guiSSR.CropBounds or AdvancedSelect
		{
			guiSSR.AdvanceSelectMode := true, guiSSR_Active := true
			guiSSR.Opt('+Resize')
			WinActivate('SnipperSelect')
			WinActivate('ahk_id ' A_ScriptHwnd)
			SelectionKeyAction := SelectionKey
			Loop
			{
				If CropPreviewError
					Throw CropPreviewError
				Display_WH()
				If GetKeyState('RButton', 'P')
					InfoWH_RButton
				If WinActive('A') = A_ScriptHwnd and !guiSSR_Active
				{
					guiSSR.InfoWH.Opt('Background' Color)
					guiSSR.InfoWH.Redraw()
					guiSSR_Active := true
				}
				Else If WinActive('A') != A_ScriptHwnd and guiSSR_Active
				{
					guiSSR.InfoWH.Opt('Background' Color_Inactive)
					guiSSR.InfoWH.Redraw()
					guiSSR_Active := false
				}
				If guiSSR.CropBounds and GetKeyState('Escape', 'P')
				{
					guiInfoDialog.Hide()
					guiSSR.Hide()
					Return false
				}
				Sleep 10
			} Until GetKeyState('Enter', 'P') and WinActive('A') = A_ScriptHwnd
		}

		guiSSR.GetPos(&X, &Y, &W, &H)
		Area := guiSSR.CropBounds ? CropSelectionArea(guiSSR.CropBounds, X, Y, W, H, guiSSR.CropZoom, guiSSR.PreviewBorder)
			: { X: X, Y: Y, W: W, H: H, X2: X + W, Y2: Y + H }
		ControlFocus(A_ScriptHwnd)
		guiSSR.Hide()
		Return Area
	}
	Finally
	{
		SelectionKeyAction := false
		guiSSR.OnEvent('Size', guiSSR_Size, 0)
		CropWheelAction := false, CropSelectionHwnd := 0
		If CropTimerStarted
			SetTimer(CropRefresh, 0)
		If IsSet(CropBounds)
		{
			guiSSR.Hide()
			SetCropPreviewVisible(false)
		}
		OldBitmap := SendMessage(0x172, 0, 0, guiSSR.Preview)
		If OldBitmap
			GDIp.DeleteObject(OldBitmap)
		guiSSR.CropBounds := false
		If IsSet(OwnerHwnd)
			guiSSR.Opt('-Owner')
	}

	SelectionKey(Direction, Mode, Step)
	{
		Critical 'On'
		guiSSR.GetPos(&FrameX, &FrameY, &FrameW, &FrameH)
		Bounds := guiSSR.CropBounds, Zoom := guiSSR.CropZoom
		Area := Bounds ? CropSelectionArea(Bounds, FrameX, FrameY, FrameW, FrameH, Zoom, guiSSR.PreviewBorder)
			: { X: FrameX, Y: FrameY, W: FrameW, H: FrameH }
		Horizontal := Direction = 'Left' or Direction = 'Right'
		Delta := Direction = 'Left' or Direction = 'Up' ? -Step : Step
		If Mode = 'Move'
		{
			If Horizontal
				FrameX += Delta
			Else
				FrameY += Delta
			If Bounds
				CropFramePosition(Bounds, &FrameX, &FrameY, FrameW, FrameH, Zoom, guiSSR.PreviewBorder)
			guiSSR.Move(FrameX, FrameY, FrameW, FrameH)
			Return
		}

		MinW := Bounds ? Min(MinResizeWidth, Bounds.W) : MinResizeWidth
		MinH := Bounds ? Min(MinResizeHeight, Bounds.H) : MinResizeHeight
		MaxW := Bounds ? Bounds.W : 0x7FFFFFFF
		MaxH := Bounds ? Bounds.H : 0x7FFFFFFF
		; Try smaller increments at a limit, just as dragging stops at the limit.
		Loop Step
		{
			Change := (Mode = 'TopLeft' ? -1 : 1) * (Delta < 0 ? -1 : 1) * (Step - A_Index + 1)
			Target := (Horizontal ? Area.W : Area.H) + Change
			If Target < 1
				Continue
			NewW := FrameW, NewH := FrameH
			If Horizontal
			{
				NewW := MinMax(CropFrameDimension(Target, Zoom, Bounds ? guiSSR.PreviewBorder : 0), MinW, MaxW)
				If guiSSR.AspectRatio
					NewH := Round(NewW / guiSSR.AspectRatio)
			}
			Else
			{
				NewH := MinMax(CropFrameDimension(Target, Zoom, Bounds ? guiSSR.PreviewBorder : 0), MinH, MaxH)
				If guiSSR.AspectRatio
					NewW := Round(NewH * guiSSR.AspectRatio)
			}
			If NewW < MinW or NewH < MinH or NewW > MaxW or NewH > MaxH
				Continue
			If Bounds
			{
				Geometry := CropFrameGeometry(Bounds, NewW, NewH, Zoom, guiSSR.PreviewBorder)
				NewAreaW := Geometry.W, NewAreaH := Geometry.H
			}
			Else
				NewAreaW := NewW, NewAreaH := NewH
			If (Horizontal ? NewAreaW : NewAreaH) != Target
				Continue
			AreaX := Mode = 'TopLeft' ? Area.X + Area.W - NewAreaW : Area.X
			AreaY := Mode = 'TopLeft' ? Area.Y + Area.H - NewAreaH : Area.Y
			If Bounds and (AreaX < Bounds.X or AreaY < Bounds.Y or AreaX + NewAreaW > Bounds.X + Bounds.W or AreaY + NewAreaH > Bounds.Y + Bounds.H)
				Continue
			; Crop frames are centered around their source-pixel selection.
			NewX := Bounds ? AreaX - Geometry.OffsetX : AreaX
			NewY := Bounds ? AreaY - Geometry.OffsetY : AreaY
			guiSSR.Move(NewX, NewY, NewW, NewH)
			Return
		}
	}

	Display_WH(MarkAspectRatio := true)
	{
		Static ZoomPrev := 1
		If GetKeyState('Shift', 'P') or DisplayWH and (W > 60 and H > 35)
		{
			guiSSR.GetPos(&X, &Y, &W, &H)
			If W != Wprev or H != Hprev or guiSSR.CropZoom != ZoomPrev
			{
				Dimensions := guiSSR.CropBounds ? CropSelectionArea(guiSSR.CropBounds, X, Y, W, H, guiSSR.CropZoom, guiSSR.PreviewBorder) : { W: W, H: H }
				FontSize := MinMax(Min(W // 25, H // 5), 8, 20)
				PosWHx := Max(1, (W - FontSize * 6) // 2), PosWHy := Max(1, (H - FontSize * 2) // 2)
				If FontSize != FontPrev
					guiSSR.InfoWH.SetFont('s' FontSize), FontPrev := FontSize
				Label := guiSSR.AspectRatio && MarkAspectRatio ? '[' Dimensions.W 'x' Dimensions.H ']' : Dimensions.W 'x' Dimensions.H
				If guiSSR.InfoWH.Text != Label
					guiSSR.InfoWH.Text := Label
				guiSSR.InfoWH.Move(PosWHx, PosWHy, FontSize ** 1.7 + 15, FontSize * 2)
				guiSSR.InfoWH.Visible := true
				Wprev := W, Hprev := H, ZoomPrev := guiSSR.CropZoom
			}
		}
		Else
		{
			guiSSR.InfoWH.Visible := false
			Wprev := Hprev := 0
			guiSSR.Background.Redraw
		}
	}

	InfoWH_RButton()
	{
		MouseGetPos(, , , &OutputVarControl, 2)
		If OutputVarControl = guiSSR.InfoWH.Hwnd
			guiInfoDialog.Show('AutoSize')
	}

	guiInfoDialog_Click(GuiCtrlObj, Info)
	{
		If GuiCtrlObj.Text = 'Apply'
		{
			ApplySize()
			Return
		}
		If GuiCtrlObj.Text = 'Ok'
		{
			If !ApplySize()
				Return
		}
		guiInfoDialog.Hide
	}

	ApplySize()
	{
		Width := guiInfoDialog.EditW.Value, Height := guiInfoDialog.EditH.Value
		If guiSSR.CropBounds
		{
			guiSSR.GetPos(&X, &Y)
			Bounds := guiSSR.CropBounds
			Zoom := guiSSR.CropZoom
			Minimum := CropFrameGeometry(Bounds, MinResizeWidth, MinResizeHeight, Zoom, guiSSR.PreviewBorder)
			Maximum := CropFrameGeometry(Bounds, Bounds.W, Bounds.H, Zoom, guiSSR.PreviewBorder)
			MinWidth := Minimum.W, MinHeight := Minimum.H
			MaxWidth := Maximum.W, MaxHeight := Maximum.H
			If !RegExMatch(Width, '^\d+$') or !RegExMatch(Height, '^\d+$')
				or Width < MinWidth or Height < MinHeight or Width > MaxWidth or Height > MaxHeight
			{
				MsgBox('At the current zoom, enter whole-number dimensions from ' MinWidth ' to ' MaxWidth
					' pixels wide and ' MinHeight ' to ' MaxHeight ' pixels high.`nChange the zoom to enter other sizes.', 'Crop', 0x40000)
				Return false
			}
			Width := Min(Bounds.W, Max(MinResizeWidth, CropFrameDimension(Width, Zoom, guiSSR.PreviewBorder)))
			Height := Min(Bounds.H, Max(MinResizeHeight, CropFrameDimension(Height, Zoom, guiSSR.PreviewBorder)))
			CropFramePosition(Bounds, &X, &Y, Width, Height, Zoom, guiSSR.PreviewBorder)
		}
		Else If !Width or !Height
		{
			(!Width ? guiInfoDialog.EditW.Focus() : guiInfoDialog.EditH.Focus())
			Return false
		}
		Else If Width < MinResizeWidth or Height < MinResizeHeight
		{
			MsgBox('Enter dimensions of at least ' MinResizeWidth ' by ' MinResizeHeight ' pixels.', 'Selection', 0x40000)
			Return false
		}
		guiSSR.Move(X, Y, Width, Height)
		(guiInfoDialog.CheckRatio.Value && guiSSR.AspectRatio := Width / Height)
		Return true
	}

	guiInfoDialog_CheckWH(GuiCtrlObj, Info)
	{
		DisplayWH := GuiCtrlObj.Value
	}

	guiInfoDialog_CheckRatio(GuiCtrlObj, Info)
	{
		If GuiCtrlObj.Value
		{
			guiSSR.GetPos(, , &W, &H)
			guiSSR.AspectRatio := W / H
		}
		Else
			guiSSR.AspectRatio := false
		Wprev := Hprev := 0
		Display_WH()
	}

	CropWheel(Direction)
	{
		Critical 'On'
		guiSSR.GetPos(&FrameX, &FrameY, &FrameW, &FrameH)
		Zoom := guiSSR.CropZoom
		NewZoom := Direction > 0 ? Min(Max(Zoom, FrameW, FrameH), Zoom * ZoomFactor) : Max(1, Zoom / ZoomFactor)
		If Direction < 0 and NewZoom < 1.000000001
			NewZoom := 1
		If Zoom = NewZoom
			Return
		guiSSR.CropZoom := NewZoom
		CropFramePosition(guiSSR.CropBounds, &FrameX, &FrameY, FrameW, FrameH, NewZoom, guiSSR.PreviewBorder)
		guiSSR.Move(FrameX, FrameY, FrameW, FrameH)
		CropRefresh()
		Display_WH()
	}

	CropRefresh()
	{
		Critical 'On'
		Try CropRender()
		Catch Error as Err
		{
			CropPreviewError := Err
			CropWheelAction := false
			SetTimer(CropRefresh, 0)
			guiSSR.Hide()
		}
	}

	CropRender()
	{
		If !guiSnips.Has(OwnerHwnd)
			Throw Error('The selected snip is no longer available.')
		If guiSSR.CropZoom = 1
		{
			If PreviewVisible
				SetCropPreviewVisible(false)
			Return
		}
		guiSSR.GetPos(&FrameX, &FrameY, &FrameW, &FrameH)
		Display_WH()
		Frame := FrameX ',' FrameY ',' FrameW ',' FrameH ',' guiSSR.CropZoom
		If Frame = PreviewFrame
			Return
		Area := CropSelectionArea(guiSSR.CropBounds, FrameX, FrameY, FrameW, FrameH, guiSSR.CropZoom, guiSSR.PreviewBorder)
		Border := guiSSR.PreviewBorder
		SourceDC := 0, DestDC := 0, Bitmap := 0, OldSource := 0, OldDest := 0
		Try
		{
			SourceDC := GDIp.CreateCompatibleDC(), DestDC := GDIp.CreateCompatibleDC()
			If !SourceDC or !DestDC
				Throw Error('Could not create the crop preview device context.')
			; 24-bit avoids alpha, because GDI border pixels would otherwise render transparent.
			Bitmap := GDIp.CreateDIBSection(FrameW, FrameH, DestDC, 24)
			If !Bitmap
				Throw Error('Could not create the crop preview bitmap.')
			OldSource := GDIp.SelectObject(SourceDC, SourceBitmap), OldDest := GDIp.SelectObject(DestDC, Bitmap)
			If !OldSource or !OldDest or OldSource = -1 or OldDest = -1
				Throw Error('Could not select the crop preview bitmap.')
			If !GDIp.SetStretchBltMode(DestDC, 3)
				Throw Error('Could not set the crop preview scaling mode.')
			; Stretch the source area into the space inside the border, so every visible pixel is captured.
			If !GDIp.StretchBlt(DestDC, Border, Border, FrameW - 2 * Border, FrameH - 2 * Border
				, SourceDC, Area.X - CropBounds.X, Area.Y - CropBounds.Y, Area.W, Area.H)
				Throw Error('Could not draw the crop preview.')
			DrawCropPreviewBorder(DestDC, FrameW, FrameH, CropBorderColorOut, CropBorderColorIn, CropBorderSizeOut, CropBorderSizeIn)
			GDIp.SelectObject(DestDC, OldDest), OldDest := 0
			OldBitmap := SendMessage(0x172, 0, Bitmap, guiSSR.Preview)
			If SendMessage(0x173, 0, 0, guiSSR.Preview) != Bitmap
				GDIp.DeleteObject(Bitmap)
			Bitmap := 0
			If OldBitmap
				GDIp.DeleteObject(OldBitmap)
			If !PreviewVisible
				SetCropPreviewVisible(true)
			PreviewFrame := Frame
		}
		Finally
		{
			If OldSource and OldSource != -1
				GDIp.SelectObject(SourceDC, OldSource)
			If OldDest and OldDest != -1
				GDIp.SelectObject(DestDC, OldDest)
			If Bitmap
				GDIp.DeleteObject(Bitmap)
			If SourceDC
				GDIp.DeleteDC(SourceDC)
			If DestDC
				GDIp.DeleteDC(DestDC)
		}
	}

	SetCropPreviewVisible(Visible)
	{
		If Visible
		{
			guiSSR.Background.Visible := false
			WinSetTransColor('Off', guiSSR)
			guiSSR.Opt('+E0x02000000')
			guiSSR.Preview.Visible := true
			If !DllCall('SetWindowPos', 'ptr', guiSSR.InfoWH.Hwnd, 'ptr', 0, 'int', 0, 'int', 0, 'int', 0, 'int', 0, 'uint', 0x13)
				Throw OSError()
		}
		Else
		{
			guiSSR.Preview.Visible := false
			guiSSR.Background.Visible := true
			guiSSR.Opt('-E0x02000000')
			WinSetTransColor(1, guiSSR)
			If InStr(A_OSVersion, '6.1')
				WinSetTransparent(Transparent, guiSSR)
			; Restore the normal selection frame suppressed while magnified.
			DllCall('RedrawWindow', 'ptr', guiSSR.Hwnd, 'ptr', 0, 'ptr', 0, 'uint', 0x0181)
			SendMessage(0x86, WinActive('A') = guiSSR.Hwnd, 0, guiSSR)
			PreviewFrame := ''
		}
		PreviewVisible := Visible
	}

	guiSSR_Size(guiSSR, WindowMinMax, Width, Height)
	{
		If guiSSR.AdvanceSelectMode
		{
			; Resizing from the left or top leaves child controls at their old screen position, so re-anchor both.
			guiSSR.Preview.Move(0, 0), guiSSR.Background.Move(0, 0)
			If guiSSR.CropBounds and guiSSR.CropZoom > 1
				CropRefresh()
			Else
				guiSSR.Background.Redraw()
			Display_WH()
		}
	}

	;{ WM Event Functions - Selection
	WM_SIZING(wParam, lParam, msg, hwnd)
	{
		If hwnd != guiSSR.Hwnd
			Return
		If guiSSR.AspectRatio
		{
			L := NumGet(lParam, 0, "Int"), T := NumGet(lParam, 4, "Int")
			R := NumGet(lParam, 8, "Int"), B := NumGet(lParam, 12, "Int")
			Switch wParam
			{
				Case 1, 2, 7, 8: NumPut('int', T + ((R - L) / guiSSR.AspectRatio), lParam, 12)	; L, R, BL, BR = adjust B
				Case 3, 6: NumPut('int', L + ((B - T) * guiSSR.AspectRatio), lParam, 8)			; T, B = adjust R
				Case 4, 5: NumPut('int', B - ((R - L) / guiSSR.AspectRatio), lParam, 4)			; T,TR = adjust T
			}
		}
		MinWidth := MinResizeWidth, MinHeight := MinResizeHeight
		If guiSSR.CropBounds
		{
			Bounds := guiSSR.CropBounds
			MinWidth := Min(MinWidth, Bounds.W), MinHeight := Min(MinHeight, Bounds.H)
		}
		L := NumGet(lParam, 0, 'Int'), T := NumGet(lParam, 4, 'Int')
		R := NumGet(lParam, 8, 'Int'), B := NumGet(lParam, 12, 'Int')
		Width := R - L, Height := B - T
		If guiSSR.AspectRatio
		{
			MinWidth := Max(MinWidth, MinHeight * guiSSR.AspectRatio)
			MinHeight := MinWidth / guiSSR.AspectRatio
		}
		If Width < MinWidth or Height < MinHeight
		{
			LeftEdge := wParam = 1 or wParam = 4 or wParam = 7
			TopEdge := wParam = 3 or wParam = 4 or wParam = 5
			AnchorX := LeftEdge ? R : L, AnchorY := TopEdge ? B : T
			If guiSSR.AspectRatio
				Width := Max(Width, MinWidth), Height := Width / guiSSR.AspectRatio
			Else
				Width := Max(Width, MinWidth), Height := Max(Height, MinHeight)
			L := LeftEdge ? AnchorX - Width : AnchorX
			R := LeftEdge ? AnchorX : AnchorX + Width
			T := TopEdge ? AnchorY - Height : AnchorY
			B := TopEdge ? AnchorY : AnchorY + Height
			NumPut('int', L, 'int', T, 'int', R, 'int', B, lParam)
		}
		If guiSSR.CropBounds
		{
			Bounds := guiSSR.CropBounds
			L := NumGet(lParam, 0, 'Int'), T := NumGet(lParam, 4, 'Int')
			R := NumGet(lParam, 8, 'Int'), B := NumGet(lParam, 12, 'Int')
			LeftEdge := wParam = 1 or wParam = 4 or wParam = 7
			TopEdge := wParam = 3 or wParam = 4 or wParam = 5
			If guiSSR.CropZoom > 1
			{
				AnchorX := LeftEdge ? R : L, AnchorY := TopEdge ? B : T
				Width := Max(1, R - L), Height := Max(1, B - T)
				If guiSSR.AspectRatio
				{
					Scale := Min(1, Bounds.W / Width, Bounds.H / Height)
					Width := Max(1, Round(Width * Scale)), Height := Max(1, Round(Height * Scale))
				}
				Else
					Width := Min(Width, Bounds.W), Height := Min(Height, Bounds.H)
				L := LeftEdge ? AnchorX - Width : AnchorX
				T := TopEdge ? AnchorY - Height : AnchorY
				CropFramePosition(Bounds, &L, &T, Width, Height, guiSSR.CropZoom, guiSSR.PreviewBorder)
				R := L + Width, B := T + Height
			}
			Else If guiSSR.AspectRatio
			{
				AnchorX := LeftEdge ? R : L, AnchorY := TopEdge ? B : T
				MaxW := LeftEdge ? AnchorX - Bounds.X : Bounds.X + Bounds.W - AnchorX
				MaxH := TopEdge ? AnchorY - Bounds.Y : Bounds.Y + Bounds.H - AnchorY
				Width := Max(1, R - L), Height := Max(1, B - T)
				Scale := Min(1, MaxW / Width, MaxH / Height)
				Width := Min(MaxW, Max(1, Round(Width * Scale)))
				Height := Min(MaxH, Max(1, Round(Height * Scale)))
				L := LeftEdge ? AnchorX - Width : AnchorX
				R := LeftEdge ? AnchorX : AnchorX + Width
				T := TopEdge ? AnchorY - Height : AnchorY
				B := TopEdge ? AnchorY : AnchorY + Height
			}
			Else
			{
				L := Max(Bounds.X, L), T := Max(Bounds.Y, T)
				R := Min(Bounds.X + Bounds.W, R), B := Min(Bounds.Y + Bounds.H, B)
			}
			NumPut('int', L, 'int', T, 'int', R, 'int', B, lParam)
		}
	}

	WM_MOVING(wParam, lParam, msg, hwnd)
	{
		If hwnd != guiSSR.Hwnd or !guiSSR.CropBounds
			Return
		Bounds := guiSSR.CropBounds
		L := NumGet(lParam, 0, 'Int'), T := NumGet(lParam, 4, 'Int')
		W := NumGet(lParam, 8, 'Int') - L, H := NumGet(lParam, 12, 'Int') - T
		CropFramePosition(Bounds, &L, &T, W, H, guiSSR.CropZoom, guiSSR.PreviewBorder)
		NumPut('int', L, 'int', T, 'int', L + W, 'int', T + H, lParam)
	}

	WM_EXITSIZEMOVE(wParam, lParam, msg, hwnd)
	{
		If hwnd = guiSSR.Hwnd
		{
			ControlFocus(A_ScriptHwnd)
		}
		Else If guiSnips.Has(hwnd) and AutoPositionDrag
		{
			WinGetPos(&X, &Y, &W, &H, 'ahk_id ' hwnd)

			PosBounds := PositionBounds(0, 0, A_ScreenWidth, A_ScreenHeight)
			CheckX := PosBounds.FromRight ? X + W : X
			CheckY := PosBounds.FromBottom ? Y + H : Y
			TargetX := PosBounds.FromRight ? PosBounds.R : PosBounds.L
			TargetY := PosBounds.FromBottom ? PosBounds.B : PosBounds.T

			; Flag as Auto_Position if snip corner is at or beyond the cascade corner
			; (toward the screen edge, or even off-screen)
			If (PosBounds.FromRight ? CheckX >= TargetX : CheckX <= TargetX)
				and (PosBounds.FromBottom ? CheckY >= TargetY : CheckY <= TargetY)
			{
				guiSnips[hwnd].Auto_Position := true
			}
			RepositionFlaggedSnips(hwnd)
		}
	}

	WM_NCCALCSIZE(wParam, lParam, msg, hwnd)
	{
		If hwnd != guiSSR.Hwnd
			Return

		If guiSSR.AdvanceSelectMode
			Return 0x0300	; WVR_REDRAW
		Return 0
	}

	WM_NCACTIVATE(wParam, lParam, msg, hwnd)
	{
		; The default handler paints the thick selection frame over the magnified preview.
		If hwnd = guiSSR.Hwnd and guiSSR.Preview.Visible
			Return 1
	}

	WM_NCHITTEST(wParam, lParam, msg, hwnd)
	{
		Static Border_Size := 10

		If hwnd != guiSSR.Hwnd or !guiSSR.AdvanceSelectMode
			Return

		X := lParam << 48 >> 48, Y := lParam << 32 >> 48
		WinGetPos(&gX, &gY, &gW, &gH, 'ahk_id ' hwnd)

		hit_Left := X < gX + Border_Size
		hit_Right := X >= gX + gW - Border_Size
		hit_Top := Y < gY + Border_Size
		hit_Bottom := Y >= gY + gH - Border_Size

		If hit_Top
		{
			If hit_Left
				Return 0xD
			Else If hit_Right
				Return 0xE
			Else
				Return 0xC
		}
		Else If hit_Bottom
		{
			If hit_Left
				Return 0x10
			Else If hit_Right
				Return 0x11
			Else
				Return 0xF
		}
		Else If hit_Left
			Return 0xA
		Else If hit_Right
			Return 0xB

		; else default hit-testing
	}
	;}
}
;}
;{ Crop selection geometry
ResolveImageColor(Value, Default)
{
	Static ColorTable := Map('Black', 0x000000, 'White', 0xFFFFFF, 'Red', 0xFF0000, 'Lime', 0x00FF00, 'Green', 0x008000
		, 'Blue', 0x0000FF, 'Yellow', 0xFFFF00, 'Cyan', 0x00FFFF, 'Aqua', 0x00FFFF, 'Magenta', 0xFF00FF
		, 'Fuchsia', 0xFF00FF, 'Orange', 0xFFA500, 'Purple', 0x800080, 'Pink', 0xFFC0CB, 'Brown', 0xA52A2A
		, 'Maroon', 0x800000, 'Navy', 0x000080, 'Olive', 0x808000, 'Teal', 0x008080, 'Silver', 0xC0C0C0
		, 'Gray', 0x808080, 'Grey', 0x808080, 'LightGray', 0xD3D3D3, 'DarkGray', 0xA9A9A9, 'Gold', 0xFFD700)
	If IsInteger(Value) and Integer(Value) >= 0 and Integer(Value) <= 0xFFFFFF
		Return Integer(Value)
	If Value is String and ColorTable.Has(Value)
		Return ColorTable[Value]
	Return ColorTable[Default]
}

; Colors are 0xRRGGBB numbers (hex or decimal) or names from ColorTable; anything else uses the default color.
; The border is three rings: outer, inner, outer. 2 * BorderSizeOut + BorderSizeIn must not exceed 10 pixels,
; which keeps it inside the resize hit zone.
DrawCropPreviewBorder(DC, Width, Height, BorderColorOut := 'Black', BorderColorIn := 'White', BorderSizeOut := 3, BorderSizeIn := 3)
{
	If !IsInteger(BorderSizeOut) or !IsInteger(BorderSizeIn) or BorderSizeOut < 0 or BorderSizeIn < 0
		or 2 * BorderSizeOut + BorderSizeIn > 10
		Throw ValueError('Crop border sizes must be whole numbers where 2 * BorderSizeOut + BorderSizeIn is at most 10.')
	ColorOut := ResolveColor(BorderColorOut, 'Black'), ColorIn := ResolveColor(BorderColorIn, 'White')
	; DC_BRUSH draws with the color set by SetDCBrushColor, so no brushes need creating or deleting.
	If !DcBrush := GDIp.GetStockObject(18)
		Throw Error('Could not obtain the brush for the crop selection border.')

	BorderSize := 2 * BorderSizeOut + BorderSizeIn
	Rect := Buffer(16)
	Loop BorderSize
	{
		Inset := A_Index - 1
		SetBrushColor(Inset >= BorderSizeOut and Inset < BorderSizeOut + BorderSizeIn ? ColorIn : ColorOut)
		NumPut('int', Inset, 'int', Inset, 'int', Width - Inset, 'int', Height - Inset, Rect)
		If !GDIp.FrameRect(DC, Rect, DcBrush)
			Throw Error('Could not draw the crop selection border.')
	}
	; Center the handles in the border so they never cover the preview area.
	HandleSize := Min(7, BorderSize), HandleInset := (BorderSize - HandleSize) // 2
	For Row, Top in [HandleInset, (Height - HandleSize) // 2, Height - HandleInset - HandleSize]
		For Column, Left in [HandleInset, (Width - HandleSize) // 2, Width - HandleInset - HandleSize]
		{
			If Row = 2 and Column = 2 or HandleSize < 1
				Continue
			SetBrushColor(ColorOut)
			NumPut('int', Left, 'int', Top, 'int', Left + HandleSize, 'int', Top + HandleSize, Rect)
			If !GDIp.FillRect(DC, Rect, DcBrush)
				Throw Error('Could not draw the crop resize handles.')
			If HandleSize < 3
				Continue
			SetBrushColor(ColorIn)
			NumPut('int', Left + 1, 'int', Top + 1, 'int', Left + HandleSize - 1, 'int', Top + HandleSize - 1, Rect)
			If !GDIp.FillRect(DC, Rect, DcBrush)
				Throw Error('Could not draw the crop resize handles.')
		}

	ResolveColor(Value, Default)
	{
		RGB := ResolveImageColor(Value, Default)
		; GDI expects 0xBBGGRR.
		Return (RGB & 0xFF) << 16 | RGB & 0xFF00 | RGB >> 16
	}

	SetBrushColor(BGR)
	{
		If GDIp.SetDCBrushColor(DC, BGR) = 0xFFFFFFFF
			Throw Error('Could not set the crop selection border color.')
	}
}

; At zoom levels above 1, Border pixels on each side of the frame hold the magnified-preview border, not source pixels.
CropFrameDimension(Pixels, Zoom, Border := 0)
{
	Return Round(Pixels * Zoom) + (Zoom > 1 ? 2 * Border : 0)
}

CropFrameGeometry(Bounds, W, H, Zoom, Border := 0)
{
	Inset := Zoom > 1 ? 2 * Border : 0
	Width := Min(Bounds.W, Max(1, Round((W - Inset) / Zoom)))
	Height := Min(Bounds.H, Max(1, Round((H - Inset) / Zoom)))
	Return { W: Width, H: Height, OffsetX: Floor((W - Width) / 2), OffsetY: Floor((H - Height) / 2) }
}

CropSelectionArea(Bounds, X, Y, W, H, Zoom, Border := 0)
{
	Geometry := CropFrameGeometry(Bounds, W, H, Zoom, Border)
	Left := MinMax(X + Geometry.OffsetX, Bounds.X, Bounds.X + Bounds.W - Geometry.W)
	Top := MinMax(Y + Geometry.OffsetY, Bounds.Y, Bounds.Y + Bounds.H - Geometry.H)
	Return { X: Left, Y: Top, W: Geometry.W, H: Geometry.H, X2: Left + Geometry.W, Y2: Top + Geometry.H }
}

CropFramePosition(Bounds, &X, &Y, W, H, Zoom, Border := 0)
{
	Geometry := CropFrameGeometry(Bounds, W, H, Zoom, Border)
	X := MinMax(X, Bounds.X - Geometry.OffsetX, Bounds.X + Bounds.W - Geometry.W - Geometry.OffsetX)
	Y := MinMax(Y, Bounds.Y - Geometry.OffsetY, Bounds.Y + Bounds.H - Geometry.H - Geometry.OffsetY)
}
;}
;{ WM Event Functions - General
OnMessage(0x200, WM_MOUSEMOVE)
WM_MOUSEMOVE(wParam, lParam, msg, hwnd)
{
	If WinGetTitle('ahk_id' hwnd) = 'SnipperSelect'
		WinActivate('ahk_id ' A_ScriptHwnd)
}

OnMessage(0x201, WM_LBUTTONDOWN)
OnMessage(0x203, WM_LBUTTONDOWN) ; WM_LBUTTONDBLCLK
OnMessage(0xA3, WM_LBUTTONDOWN) ; WM_NCLBUTTONDBLCLK from caption dragging
WM_LBUTTONDOWN(wParam, lParam, msg, hwnd)
{
	Static LastClick := 0
	SnipHwnd := DllCall('GetAncestor', 'ptr', hwnd, 'uint', 2, 'ptr')
	If guiSnips.Has(SnipHwnd)
	{
		If CropSelecting
		{
			LastClick := 0
			Return 0
		}
		Point := Buffer(8)
		NumPut('int', (lParam & 0xFFFF) << 48 >> 48, 'int', (lParam >> 16 & 0xFFFF) << 48 >> 48, Point)
		If msg != 0xA3 and !DllCall('ClientToScreen', 'ptr', hwnd, 'ptr', Point)
			Throw Error('Could not locate the snip click.')
		X := NumGet(Point, 0, 'int'), Y := NumGet(Point, 4, 'int')
		Time := DllCall('GetTickCount64', 'uint64')
		WinGetPos(&WindowX, &WindowY, , , 'ahk_id ' SnipHwnd)
		If LastClick and LastClick.Hwnd = SnipHwnd
			and Time - LastClick.Time <= DllCall('GetDoubleClickTime', 'uint')
			and Abs(X - LastClick.X) <= SysGet(36) / 2 and Abs(Y - LastClick.Y) <= SysGet(37) / 2
			and WindowX = LastClick.WindowX and WindowY = LastClick.WindowY
		{
			guiSnips[SnipHwnd].Auto_Position := LastClick.Auto_Position
			LastClick := 0
			ToggleSnipThumbnail(SnipHwnd)
			Return 0
		}
		LastClick := { Hwnd: SnipHwnd, X: X, Y: Y, Time: Time, WindowX: WindowX, WindowY: WindowY
			, Auto_Position: guiSnips[SnipHwnd].Auto_Position }
		guiSnips[SnipHwnd].Auto_Position := false
		PostMessage(0xA1, 2, , SnipHwnd)
		Return 0
	}
	LastClick := 0
	If msg != 0x201
		Return
	If WinGetTitle('ahk_id ' hwnd) != 'SnipperSelect' or !GuiFromHwnd(hwnd).AdvanceSelectMode
		Return
	PostMessage(0xA1, 2, , hwnd)
}

OnMessage(0x6, WM_ACTIVATE)
WM_ACTIVATE(wParam, lParam, msg, hwnd)
{
	If WinGetTitle('ahk_id' hwnd) = 'SnipperWindow'
		If (Activated := wParam << 48 >> 48)
			SnipWinBorderColor(guiSnips[hwnd].GuiObj, 'Green')
		Else
			SnipWinBorderColor(guiSnips[hwnd].GuiObj, 'Blue')
}
;}
;{ SnipArea
SnipArea(Area, SetClipboard := false, CreateWindow := true, &ObjMap?, BorderColorOut := 'Blue', BorderColorIn := 'White')
{
	GDIp.Startup()
	pBitmap := 0, hBitmap := 0, KeepGDIp := false
	Try
	{
		pBitmap := GDIp.BitmapFromScreen(Area)
		If !pBitmap
			Throw Error('Could not capture the selected screen area.')
		If SetClipboard
			GDIp.SetBitmapToClipboard(pBitmap)
		If CreateWindow and IsSet(ObjMap)
		{
			guiObj := Gui('-Caption +AlwaysOnTop +OwnDialogs -DPIScale +E0x80000 +E0x02000000', 'SnipperWindow')
			If Settings_ToolWindow
				guiObj.Opt('+ToolWindow')
			ObjMap[guiObj.hwnd] := { GuiObj: guiObj, Area: Area, Auto_Position: false, Thumbnail: false }
			guiObj.MarginX := 0, guiObj.MarginY := 0
			hBitmap := GDIp.CreateHBITMAPFromBitmap(pBitmap)
			If !hBitmap
				Throw Error('Could not create the snip bitmap.')
			guiObj.Pic := guiObj.Add('Picture', 'x3 y3', 'HBITMAP:*' hBitmap)
			guiObj.Border1 := guiObj.Add('Text', 'x2 y2 w' Area.W + 2 ' h' Area.H + 2 ' Background' BorderColorOut)
			guiObj.Border2 := guiObj.Add('Text', 'x1 y1 w' Area.W + 4 ' h' Area.H + 4 ' Background' BorderColorIn)
			guiObj.Border3 := guiObj.Add('Text', 'x0 y0 w' Area.W + 6 ' h' Area.H + 6 ' Background' BorderColorOut)
			guiObj.BorderColorOut := BorderColorOut
			; New snips are always shown and activated, even if existing snips are hidden.
			guiObj.Show('x' Area.X - 3 ' y' Area.Y - 3)
			KeepGDIp := true
			Return guiObj.hwnd
		}
		Return false
	}
	Finally
	{
		Try
		{
			If pBitmap
				GDIp.DisposeImage(pBitmap)
			If hBitmap
				GDIp.DeleteObject(hBitmap)
		}
		Finally
			If !KeepGDIp
				GDIp.Shutdown()
	}
}
;}
;{ Thumbnail display
ToggleSnipThumbnail(Hwnd)
{
	SetSnipThumbnail(Hwnd, !guiSnips[Hwnd].Thumbnail)
	If guiSnips[Hwnd].Auto_Position
		RepositionFlaggedSnips(Hwnd)
}

SetSnipThumbnail(Hwnd, Thumbnail)
{
	If CropSelecting
		Throw Error('Finish or cancel cropping before changing thumbnails.')
	If !guiSnips.Has(Hwnd)
		Throw Error('The selected snip is no longer available.')
	guiSnip := guiSnips[Hwnd], guiObj := guiSnip.GuiObj
	If guiSnip.Thumbnail = Thumbnail
		Return
	If Thumbnail and !guiObj.HasOwnProp('ThumbPic')
	{
		If !IsInteger(ThumbWidth) or !IsInteger(ThumbHeight) or ThumbWidth < 1 or ThumbHeight < 1
			Throw ValueError('ThumbWidth and ThumbHeight must be positive integers.')
		If !IsInteger(ThumbArrowSize) or ThumbArrowSize < 0
			Throw ValueError('ThumbArrowSize must be a nonnegative integer.')
		If ThumbArrowSize and (!IsNumber(ThumbArrowBold) or ThumbArrowBold <= 0
			or ThumbArrowSize <= 3 * ThumbArrowBold + 2 or 2 * ThumbArrowSize > Min(ThumbWidth, ThumbHeight))
			Throw ValueError('Thumbnail arrows require positive ThumbArrowBold, ThumbArrowSize > 3 * ThumbArrowBold + 2, and 2 * ThumbArrowSize within both thumbnail dimensions.')
		Source := 0, Image := 0, Graphics := 0, Bitmap := 0, Pens := []
		GDIp.Startup()
		Try
		{
			SourceBitmap := SendMessage(0x173, 0, 0, guiObj.Pic)
			If !SourceBitmap or !(Source := GDIp.CreateBitmapFromHBITMAP(SourceBitmap))
				Throw Error('Could not access the original snip image for its thumbnail.')
			Image := GDIp.CreateBitmap(ThumbWidth, ThumbHeight)
			If !Image
				Throw Error('Could not create the thumbnail image.')
			Graphics := GDIp.GraphicsFromImage(Image)
			If !Graphics
				Throw Error('Could not create the thumbnail graphics context.')
			If GDIp.SetInterpolationMode(Graphics, 7)
				Throw Error('Could not set thumbnail interpolation.')
			Scale := Max(ThumbWidth / guiSnip.Area.W, ThumbHeight / guiSnip.Area.H)
			SourceW := ThumbWidth / Scale, SourceH := ThumbHeight / Scale
			SourceX := (guiSnip.Area.W - SourceW) / 2, SourceY := (guiSnip.Area.H - SourceH) / 2
			If GDIp.DrawImageRectRect(Graphics, Source, 0, 0, ThumbWidth, ThumbHeight, SourceX, SourceY, SourceW, SourceH)
				Throw Error('Could not render the thumbnail image.')
			If ThumbArrowSize
			{
				If GDIp.SetSmoothingMode(Graphics, 4)
					Throw Error('Could not configure thumbnail arrow rendering.')
				For Layer in [[ThumbArrowColorOut, 'Black', 3 * ThumbArrowBold], [ThumbArrowColorIn, 'White', ThumbArrowBold]]
				{
					Pen := GDIp.CreatePen(0xFF000000 | ResolveImageColor(Layer[1], Layer[2]), Layer[3])
					If !Pen
						Throw Error('Could not create the thumbnail arrow pen.')
					Pens.Push(Pen)
					If GDIp.SetPenStartCap(Pen, 2) or GDIp.SetPenEndCap(Pen, 2) or GDIp.SetPenLineJoin(Pen, 2)
						Throw Error('Could not configure the thumbnail arrow pen.')
				}
				; Half-pixel outer bounds keep whole-pixel layer widths crisp without clipping.
				Inset := 3 * ThumbArrowBold / 2 + 0.5, Length := ThumbArrowSize - 3 * ThumbArrowBold - 1
				Points := Buffer(24)
				For Corner in [[0, 0, 1, 1], [ThumbWidth - 1, 0, -1, 1]
					, [0, ThumbHeight - 1, 1, -1], [ThumbWidth - 1, ThumbHeight - 1, -1, -1]]
				{
					TipX := Corner[1] + Corner[3] * Inset, TipY := Corner[2] + Corner[4] * Inset
					TailX := TipX + Corner[3] * Length, TailY := TipY + Corner[4] * Length
					NumPut('float', TailX, 'float', TipY, 'float', TipX, 'float', TipY
						, 'float', TipX, 'float', TailY, Points)
					; A 3 * Bold outline under a Bold center gives Out/In/Out bands of equal thickness.
					For Pen in Pens
						If GDIp.DrawLine(Graphics, Pen, TailX, TailY, TipX, TipY)
							or GDIp.DrawLines(Graphics, Pen, Points, 3)
							Throw Error('Could not draw the thumbnail arrows.')
				}
			}
			Bitmap := GDIp.CreateHBITMAPFromBitmap(Image)
			If !Bitmap
				Throw Error('Could not create the thumbnail bitmap.')
			ThumbPic := guiObj.Add('Picture', 'x3 y3 w' ThumbWidth ' h' ThumbHeight ' Hidden', 'HBITMAP:*' Bitmap)
			If !DllCall('SetWindowPos', 'ptr', ThumbPic.Hwnd, 'ptr', 0
				, 'int', 0, 'int', 0, 'int', 0, 'int', 0, 'uint', 0x13)
				Throw Error('Could not position the thumbnail image.')
			guiObj.ThumbPic := ThumbPic
		}
		Finally
		{
			For Pen in Pens
				GDIp.DeletePen(Pen)
			If Bitmap
				GDIp.DeleteObject(Bitmap)
			If Graphics
				GDIp.DeleteGraphics(Graphics)
			If Image
				GDIp.DisposeImage(Image)
			If Source
				GDIp.DisposeImage(Source)
			GDIp.Shutdown()
		}
	}

	guiObj.GetPos(&X, &Y, &W, &H)
	CenterX := X + W // 2, CenterY := Y + H // 2
	If Thumbnail
		NewW := ThumbWidth, NewH := ThumbHeight
	Else
		NewW := guiSnip.Area.W, NewH := guiSnip.Area.H
	Point := (CenterY & 0xFFFFFFFF) << 32 | (CenterX & 0xFFFFFFFF)
	Reposition := !Thumbnail and !DllCall('MonitorFromPoint', 'int64', Point, 'uint', 0, 'ptr')
	If Thumbnail
	{
		Width := NewW + 6, Height := NewH + 6
		Left := CenterX - Width // 2, Top := CenterY - Height // 2
		Uncovered := [{ L: Left, T: Top, R: Left + Width, B: Top + Height }]
		; Subtract monitor rectangles so thumbnails spanning screens stay in place when fully visible.
		Loop MonitorGetCount()
		{
			MonitorGet(A_Index, &MonitorLeft, &MonitorTop, &MonitorRight, &MonitorBottom)
			Remaining := []
			For Rect in Uncovered
			{
				L := Max(Rect.L, MonitorLeft), T := Max(Rect.T, MonitorTop)
				R := Min(Rect.R, MonitorRight), B := Min(Rect.B, MonitorBottom)
				If L >= R or T >= B
					Remaining.Push(Rect)
				Else
				{
					If Rect.T < T
						Remaining.Push({ L: Rect.L, T: Rect.T, R: Rect.R, B: T })
					If B < Rect.B
						Remaining.Push({ L: Rect.L, T: B, R: Rect.R, B: Rect.B })
					If Rect.L < L
						Remaining.Push({ L: Rect.L, T: T, R: L, B: B })
					If R < Rect.R
						Remaining.Push({ L: R, T: T, R: Rect.R, B: B })
				}
			}
			Uncovered := Remaining
			If !Uncovered.Length
				Break
		}
		Reposition := Uncovered.Length > 0
	}
	If Reposition
	{
		Monitor := DllCall('MonitorFromPoint', 'int64', Point, 'uint', 2, 'ptr')
		Info := Buffer(40, 0), NumPut('uint', Info.Size, Info)
		If !Monitor or !DllCall('GetMonitorInfoW', 'ptr', Monitor, 'ptr', Info)
			Throw Error('Could not determine the screen for the snip.')
		Bounds := PositionBounds(NumGet(Info, 4, 'int'), NumGet(Info, 8, 'int')
			, NumGet(Info, 12, 'int'), NumGet(Info, 16, 'int'))
		Left := Bounds.L, Top := Bounds.T, Right := Bounds.R, Bottom := Bounds.B
		If Thumbnail
		{
			CenterX := Right - Left >= Width ? MinMax(CenterX, Left + Width // 2, Right - (Width - Width // 2))
				: Left + (Right - Left) // 2
			CenterY := Bottom - Top >= Height ? MinMax(CenterY, Top + Height // 2, Bottom - (Height - Height // 2))
				: Top + (Bottom - Top) // 2
		}
		Else
		{
			CenterX := MinMax(CenterX, Left, Right - 1)
			CenterY := MinMax(CenterY, Top, Bottom - 1)
		}
	}
	guiObj.Pic.Visible := !Thumbnail
	guiObj.ThumbPic.Visible := Thumbnail
	guiObj.Border1.Move(2, 2, NewW + 2, NewH + 2)
	guiObj.Border2.Move(1, 1, NewW + 4, NewH + 4)
	guiObj.Border3.Move(0, 0, NewW + 6, NewH + 6)
	guiObj.Move(CenterX - (NewW + 6) // 2, CenterY - (NewH + 6) // 2, NewW + 6, NewH + 6)
	guiSnip.Thumbnail := Thumbnail
}
;}
;{ SnipWinBorderColor
SnipWinBorderColor(guiObj, BorderColorOut := 'Blue', BorderColorIn := 'White')
{
	guiObj.BorderColorOut := BorderColorOut
	guiObj.Border1.Opt('Background' BorderColorOut), guiObj.Border1.Redraw()
	guiObj.Border2.Opt('Background' BorderColorIn), guiObj.Border2.Redraw()
	guiObj.Border3.Opt('Background' BorderColorOut), guiObj.Border3.Redraw()
}
;}
;{ CropSnip
CropSnip(Hwnd)
{
	Global guiSnips, CropSelecting
	If CropSelecting
		Return
	CropSelecting := true
	Try
	{
		If !guiSnips.Has(Hwnd)
			Throw Error('The selected snip is no longer available.')
		If guiSnips[Hwnd].Thumbnail
			Throw Error('Restore the snip before cropping it.')
		If guiSnips[Hwnd].Area.W < MinResizeWidth or guiSnips[Hwnd].Area.H < MinResizeHeight
		{
			MsgBox('Crop requires a snip of at least ' MinResizeWidth ' pixels wide by ' MinResizeHeight ' pixels high.', 'Crop', 0x40000)
			Return
		}
		OnMessage(0x46, CropSource_WindowPosChanging)
		WinActivate('ahk_id ' Hwnd)
		WinGetPos(&X, &Y, , , 'ahk_id ' Hwnd)
		Bounds := { X: X + 3, Y: Y + 3, W: guiSnips[Hwnd].Area.W, H: guiSnips[Hwnd].Area.H }
		Area := SelectScreenRegion('', , , , Bounds, Hwnd)
		If !Area
			Return
		If !guiSnips.Has(Hwnd)
			Throw Error('The selected snip is no longer available.')
		WinGetPos(&X, &Y, , , 'ahk_id ' Hwnd)
		If X + 3 != Bounds.X or Y + 3 != Bounds.Y
			Throw Error('The selected snip moved during cropping. Please try again.')
		WinActivate('ahk_id ' Hwnd)
		If !WinWaitActive('ahk_id ' Hwnd, , 2)
			Throw Error('Could not bring the selected snip to the foreground.')
		DllCall('dwmapi\DwmFlush')
		SnipArea(Area, false, true, &guiSnips)
	}
	Finally
	{
		OnMessage(0x46, CropSource_WindowPosChanging, 0)
		CropSelecting := false
	}

	CropSource_WindowPosChanging(wParam, lParam, msg, MessageHwnd)
	{
		If MessageHwnd = Hwnd
		{
			FlagsOffset := 2 * A_PtrSize + 16 ; WINDOWPOS.flags
			NumPut('uint', NumGet(lParam, FlagsOffset, 'uint') | 0x2, lParam, FlagsOffset)
		}
	}
}
;}
;{ GetSnipBitmap
; Returns an owned GDI+ bitmap; the caller must dispose it before shutting down GDI+.
GetSnipBitmap(Hwnd, Borders := false)
{
	If Borders and guiSnips[Hwnd].Thumbnail
	{
		guiSnip := guiSnips[Hwnd], W := guiSnip.Area.W, H := guiSnip.Area.H
		SourceDC := 0, DestDC := 0, Bitmap := 0, OldSource := 0, OldDest := 0
		Try
		{
			SourceBitmap := SendMessage(0x173, 0, 0, guiSnip.GuiObj.Pic)
			SourceDC := GDIp.CreateCompatibleDC(), DestDC := GDIp.CreateCompatibleDC()
			If !SourceBitmap or !SourceDC or !DestDC
				Throw Error('Could not access the original snip for bordered output.')
			Bitmap := GDIp.CreateDIBSection(W + 6, H + 6, DestDC, 24)
			If !Bitmap
				Throw Error('Could not create the bordered snip image.')
			OldSource := GDIp.SelectObject(SourceDC, SourceBitmap), OldDest := GDIp.SelectObject(DestDC, Bitmap)
			If !OldSource or !OldDest or OldSource = -1 or OldDest = -1
				Throw Error('Could not select the bordered snip image.')
			If !GDIp.BitBlt(DestDC, 3, 3, W, H, SourceDC, 0, 0)
				Throw Error('Could not copy the original snip image.')
			Brush := GDIp.GetStockObject(18), Rect := Buffer(16)
			If !Brush
				Throw Error('Could not obtain the snip border brush.')
			Loop 3
			{
				Inset := A_Index - 1
				Color := Inset = 1 ? 0xFFFFFF : (guiSnip.GuiObj.BorderColorOut = 'Green' ? 0x008000 : 0xFF0000)
				If GDIp.SetDCBrushColor(DestDC, Color) = 0xFFFFFFFF
					Throw Error('Could not set the snip border color.')
				NumPut('int', Inset, 'int', Inset, 'int', W + 6 - Inset, 'int', H + 6 - Inset, Rect)
				If !GDIp.FrameRect(DestDC, Rect, Brush)
					Throw Error('Could not draw the snip border.')
			}
			GDIp.SelectObject(DestDC, OldDest), OldDest := 0
			pBitmap := GDIp.CreateBitmapFromHBITMAP(Bitmap)
		}
		Finally
		{
			If OldSource and OldSource != -1
				GDIp.SelectObject(SourceDC, OldSource)
			If OldDest and OldDest != -1
				GDIp.SelectObject(DestDC, OldDest)
			If Bitmap
				GDIp.DeleteObject(Bitmap)
			If SourceDC
				GDIp.DeleteDC(SourceDC)
			If DestDC
				GDIp.DeleteDC(DestDC)
		}
	}
	Else If Borders
	{
		If InStr(A_OSVersion, '6.1') ; win 7
		{
			guiSnips[Hwnd].GuiObj.GetPos(&X, &Y, &W, &H)
			pBitmap := GDIp.BitmapFromScreen({ X: X, Y: Y, W: W, H: H })
		}
		Else
			pBitmap := GDIp.BitmapFromHWND(Hwnd)
	}
	Else
	{
		hBitmap := SendMessage(0x173, 0, 0, guiSnips[Hwnd].GuiObj.Pic)
		pBitmap := GDIp.CreateBitmapFromHBITMAP(hBitmap)
	}
	If !pBitmap
		Throw Error('Could not acquire the snip image for output.')
	Return pBitmap
}
;}
;{ Snip2Clipboard
Snip2Clipboard(Borders := false, Hwnd?)
{
	If !IsSet(Hwnd)
		Hwnd := WinGetID('A')
	pBitmap := 0
	GDIp.Startup()
	Try
	{
		pBitmap := GetSnipBitmap(Hwnd, Borders)
		GDIp.SetBitmapToClipboard(pBitmap)
	}
	Finally
	{
		Try
		{
			If pBitmap
				GDIp.DisposeImage(pBitmap)
		}
		Finally
			GDIp.Shutdown()
	}
}
;}
;{ Snip2File
Snip2File(Borders := false, SavePath?, FileNameOnly?, FileExt?, Hwnd?, Quality?)
{
	If !FileExist(SavePath)
		DirCreate(SavePath)
	If !IsSet(Hwnd)
		Hwnd := WinGetID('A')
	If !IsSet(Quality)
		Quality := 75
	pBitmap := 0
	GDIp.Startup()
	Try
	{
		pBitmap := GetSnipBitmap(Hwnd, Borders)
		If IsSet(FileNameOnly)
			FileName := FileNameOnly '.' FileExt
		Else
		{
			TimeStamp := FormatTime(, 'yyyy_MM_dd @ HH_mm_ss')
			Border := Borders ? 6 : 0
			FileName := TimeStamp ' (' guiSnips[Hwnd].Area.W + Border 'x' guiSnips[Hwnd].Area.H + Border ').' FileExt
		}
		SaveResult := GDIp.SaveBitmapToFile(pBitmap, SavePath FileName, Quality)
	}
	Finally
	{
		Try
		{
			If pBitmap
				GDIp.DisposeImage(pBitmap)
		}
		Finally
			GDIp.Shutdown()
	}
	If SaveResult
		Throw Error('Could not save image to ' SavePath FileName '. Save error code: ' SaveResult)
	Return SavePath FileName
}
;}
;{ Settings Save / Load
Settings_Save(FileName := 'Snipper.ini')
{
	Try FileMove(FileName, FileName '.bak', true)
	For ItemPos, GuiCtrlCheck in guiSettings.Check.OwnProps()
		IniWrite GuiCtrlCheck.Value, FileName, 'Check', GuiCtrlCheck.Text
}
Settings_Load(FileName := 'Snipper.ini')
{
	For ItemPos, GuiCtrlCheck in guiSettings.Check.OwnProps()
		Try If GuiCtrlCheck.Value := IniRead(FileName, 'Check', GuiCtrlCheck.Text)
			ContextSnipMenu.Check(ItemPos '&')
		Else
			ContextSnipMenu.Uncheck(ItemPos '&')
}
;}
;}

;; LIBRARY
;{-----------------------------------------------
;
;{ MinMax
MinMax(Num, MinNum, MaxNum) => Min(Max(Num, MinNum), MaxNum)
;}
;{ RangeArray
RangeArray(Arr, Start := 1, Stop := unset, Step := 1)
{
	If !IsSet(Stop)
		Stop := Arr.Length
	If Start > Stop and Step = 1
		Step := -1
	Enumerate(&p1, &p2 := false)
	{
		If IsSet(p2)
		{
			p2 := Start, Start += Step
			Try p1 := Arr[p2]
			Return Step > 0 ? p2 <= Stop : p2 >= Stop
		}
		Else
		{
			p1 := Start, Start += Step
			Try p2 := Arr[p1]
			Return Step > 0 ? p1 <= Stop : p1 >= Stop
		}
	}
	Return Enumerate
}
;}
;{ GetFullPathName
GetFullPathName(path)
{
	cc := DllCall('GetFullPathNameW', 'str', path, 'uint', 0, 'ptr', 0, 'ptr', 0, 'uint')
	buf := Buffer(cc * 2)
	DllCall('GetFullPathNameW', 'str', path, 'uint', cc, 'ptr', buf, 'ptr', 0, 'uint')
	Return StrGet(buf)
}
;}
;{ GDIp Class - Select GDI and GDI+ functions wrapped specifically for this script
#DllLoad 'GdiPlus'
Class GDIp
{
	;{ Startup
	Static Startup()
	{
		If (this.HasProp("Token"))
			Return
		input := Buffer((A_PtrSize = 8) ? 24 : 16, 0)
		NumPut("UInt", 1, input)
		DllCall("gdiplus\GdiplusStartup", "UPtr*", &pToken := 0, "UPtr", input.ptr, "UPtr", 0)
		this.Token := pToken
	}
	;}
	;{ Shutdown
	Static Shutdown()
	{
		If (this.HasProp("Token"))
			DllCall("Gdiplus\GdiplusShutdown", "UPtr", this.DeleteProp("Token"))
	}
	;}
	;{ CreateBitmap
	Static CreateBitmap(Width, Height)
	{
		Status := DllCall('gdiplus\GdipCreateBitmapFromScan0', 'int', Width, 'int', Height
			, 'int', 0, 'int', 0x26200A, 'ptr', 0, 'ptr*', &Image := 0)
		Return Status ? 0 : Image
	}
	;}
	;{ GraphicsFromImage
	Static GraphicsFromImage(Image)
	{
		Status := DllCall('gdiplus\GdipGetImageGraphicsContext', 'ptr', Image, 'ptr*', &Graphics := 0)
		Return Status ? 0 : Graphics
	}
	;}
	;{ SetInterpolationMode
	Static SetInterpolationMode(Graphics, Mode)
	{
		Return DllCall('gdiplus\GdipSetInterpolationMode', 'ptr', Graphics, 'int', Mode)
	}
	;}
	;{ SetSmoothingMode
	Static SetSmoothingMode(Graphics, Mode)
	{
		Return DllCall('gdiplus\GdipSetSmoothingMode', 'ptr', Graphics, 'int', Mode)
	}
	;}
	;{ CreatePen
	Static CreatePen(Color, Width)
	{
		Status := DllCall('gdiplus\GdipCreatePen1', 'uint', Color, 'float', Width
			, 'int', 2, 'ptr*', &Pen := 0)
		Return Status ? 0 : Pen
	}
	;}
	;{ SetPenStartCap
	Static SetPenStartCap(Pen, Cap)
	{
		Return DllCall('gdiplus\GdipSetPenStartCap', 'ptr', Pen, 'int', Cap)
	}
	;}
	;{ SetPenEndCap
	Static SetPenEndCap(Pen, Cap)
	{
		Return DllCall('gdiplus\GdipSetPenEndCap', 'ptr', Pen, 'int', Cap)
	}
	;}
	;{ SetPenLineJoin
	Static SetPenLineJoin(Pen, Join)
	{
		Return DllCall('gdiplus\GdipSetPenLineJoin', 'ptr', Pen, 'int', Join)
	}
	;}
	;{ DrawLine
	Static DrawLine(Graphics, Pen, X1, Y1, X2, Y2)
	{
		Return DllCall('gdiplus\GdipDrawLine', 'ptr', Graphics, 'ptr', Pen
			, 'float', X1, 'float', Y1, 'float', X2, 'float', Y2)
	}
	;}
	;{ DrawLines
	Static DrawLines(Graphics, Pen, Points, Count)
	{
		Return DllCall('gdiplus\GdipDrawLines', 'ptr', Graphics, 'ptr', Pen, 'ptr', Points, 'int', Count)
	}
	;}
	;{ DeletePen
	Static DeletePen(Pen)
	{
		Return DllCall('gdiplus\GdipDeletePen', 'ptr', Pen)
	}
	;}
	;{ DrawImageRectRect
	Static DrawImageRectRect(Graphics, Image, X, Y, W, H, SourceX, SourceY, SourceW, SourceH)
	{
		Return DllCall('gdiplus\GdipDrawImageRectRect', 'ptr', Graphics, 'ptr', Image
			, 'float', X, 'float', Y, 'float', W, 'float', H
			, 'float', SourceX, 'float', SourceY, 'float', SourceW, 'float', SourceH
			, 'int', 2, 'ptr', 0, 'ptr', 0, 'ptr', 0)
	}
	;}
	;{ DeleteGraphics
	Static DeleteGraphics(Graphics)
	{
		Return DllCall('gdiplus\GdipDeleteGraphics', 'ptr', Graphics)
	}
	;}
	;{ BitmapFromHWND
	Static BitmapFromHWND(hwnd, clientOnly := 0)
	{
		If DllCall("IsIconic", "UPtr", hwnd)
			DllCall("ShowWindow", "UPtr", hwnd, "int", 4)

		thisFlag := 0
		If (clientOnly = 1)
		{
			rc := Buffer(16, 0)
			DllCall("GetClientRect", "UPtr", hwnd, "UPtr", rc.ptr)
			Width := NumGet(rc, 8, "int")
			Height := NumGet(rc, 12, "int")
			thisFlag := 1
		} Else this.GetWindowRect(hwnd, &Width, &Height)

		hbm := this.CreateDIBSection(Width, Height)
		hdc := this.CreateCompatibleDC(), obm := this.SelectObject(hdc, hbm)
		this.PrintWindow(hwnd, hdc, 2 + thisFlag)
		pBitmap := this.CreateBitmapFromHBITMAP(hbm)
		this.SelectObject(hdc, obm), this.DeleteObject(hbm), this.DeleteDC(hdc)
		Return pBitmap
	}
	;}
	;{ PrintWindow
	Static PrintWindow(hwnd, hdc, Flags := 2)
	{
		Return DllCall("PrintWindow", "UPtr", hwnd, "UPtr", hdc, "uint", Flags)
	}
	;}
	;{ GetWindowRect
	Static GetWindowRect(hwnd, &W, &H)
	{
		rect := Buffer(16, 0)
		er := DllCall("dwmapi\DwmGetWindowAttribute"
			, "UPtr", hwnd        ; HWND  hwnd
			, "UInt", 9           ; DWORD dwAttribute (DWMWA_EXTENDED_FRAME_BOUNDS)
			, "UPtr", rect.ptr    ; PVOID pvAttribute
			, "UInt", rect.size   ; DWORD cbAttribute
			, "UInt")             ; HRESULT

		If er
			DllCall("GetWindowRect", "UPtr", hwnd, "UPtr", rect.ptr, "UInt")

		r := {}
		r.x1 := NumGet(rect, 0, "Int"), r.y1 := NumGet(rect, 4, "Int")
		r.x2 := NumGet(rect, 8, "Int"), r.y2 := NumGet(rect, 12, "Int")
		r.w := Abs(Max(r.x1, r.x2) - Min(r.x1, r.x2))
		r.h := Abs(Max(r.y1, r.y2) - Min(r.y1, r.y2))
		W := r.w, H := r.h
		Return r
	}
	;}
	;{ BitmapFromScreen
	Static BitmapFromScreen(Area)
	{
		chdc := this.CreateCompatibleDC()
		hbm := this.CreateDIBSection(Area.W, Area.H, chdc)
		obm := this.SelectObject(chdc, hbm)
		hhdc := this.GetDC()
		this.BitBlt(chdc, 0, 0, Area.W, Area.H, hhdc, Area.X, Area.Y)
		this.ReleaseDC(hhdc)
		pBitmap := this.CreateBitmapFromHBITMAP(hbm)
		this.SelectObject(chdc, obm), this.DeleteObject(hbm), this.DeleteDC(chdc)
		Return pBitmap
	}
	;}
	;{ SetHBITMAPToClipboard
	; Borrows hBitmap; transfers a separate CF_DIB allocation to Windows. Returns 0 or throws.
	Static SetHBITMAPToClipboard(hBitmap)
	{
		Info := Buffer(A_PtrSize = 8 ? 32 : 24, 0)
		If !DllCall("gdi32\GetObjectW", "ptr", hBitmap, "int", Info.Size, "ptr", Info)
			Throw Error('Could not read the bitmap for the clipboard.')
		Width := NumGet(Info, 4, "int"), Height := NumGet(Info, 8, "int")
		ImageSize := Width * Height * 4
		If Width <= 0 or Height <= 0 or ImageSize > 0xFFFFFFFF
			Throw Error('The bitmap dimensions are invalid for the clipboard.')
		hdib := 0, pdib := 0, hdc := 0, ClipboardOpen := false
		Try
		{
			hdib := DllCall("GlobalAlloc", "uint", 0x42, "UPtr", 40 + ImageSize, "ptr")
			If !hdib
				Throw Error('Could not allocate the clipboard image.')
			pdib := DllCall("GlobalLock", "ptr", hdib, "ptr")
			If !pdib
				Throw Error('Could not lock the clipboard image.')
			NumPut("uint", 40, "int", Width, "int", Height, "ushort", 1, "ushort", 32, pdib)
			NumPut("uint", ImageSize, pdib, 20)
			hdc := this.CreateCompatibleDC()
			If !hdc
				Throw Error('Could not create the clipboard image device context.')
			If DllCall("gdi32\GetDIBits", "ptr", hdc, "ptr", hBitmap, "uint", 0, "uint", Height
				, "ptr", pdib + 40, "ptr", pdib, "uint", 0) != Height
				Throw Error('Could not read the clipboard image pixels.')
			DllCall("SetLastError", "uint", 0)
			If !DllCall("GlobalUnlock", "ptr", hdib) and A_LastError
				Throw Error('Could not unlock the clipboard image.')
			pdib := 0
			If !DllCall("user32\OpenClipboard", "ptr", A_ScriptHwnd)
				Throw Error('Could not open the clipboard. Another application may be using it.')
			ClipboardOpen := true
			If !DllCall("user32\EmptyClipboard")
				Throw Error('Could not empty the clipboard.')
			If !DllCall("user32\SetClipboardData", "uint", 8, "ptr", hdib, "ptr")
				Throw Error('Could not put the image on the clipboard.')
			hdib := 0 ; Windows owns the allocation after SetClipboardData succeeds.
			Return 0
		}
		Finally
		{
			Try
			{
				If ClipboardOpen and !DllCall("user32\CloseClipboard")
					Throw Error('Could not close the clipboard.')
			}
			Finally
			{
				If pdib
					DllCall("GlobalUnlock", "ptr", hdib)
				If hdib
					DllCall("GlobalFree", "ptr", hdib)
				If hdc
					this.DeleteDC(hdc)
			}
		}
	}
	;}
	;{ SetBitmapToClipboard
	Static SetBitmapToClipboard(pBitmap)
	{
		hBitmap := this.CreateHBITMAPFromBitmap(pBitmap, 0)
		If !hBitmap
			Throw Error('Could not create the bitmap for the clipboard.')
		Try
			Return this.SetHBITMAPToClipboard(hBitmap)
		Finally
			this.DeleteObject(hBitmap)
	}
	;}
	;{ CreateCompatibleDC
	Static CreateCompatibleDC(hdc := 0)
	{
		Return DllCall("CreateCompatibleDC", "UPtr", hdc)
	}
	;}
	;{ CreateDIBSection
	Static CreateDIBSection(w, h, hdc := "", bpp := 32, &ppvBits := 0, Usage := 0, hSection := 0, Offset := 0)
	{
		hdc2 := hdc ? hdc : this.GetDC()
		bi := Buffer(40, 0)
		NumPut("UInt", 40, bi, 0)
		NumPut("UInt", w, bi, 4)
		NumPut("UInt", h, bi, 8)
		NumPut("UShort", 1, bi, 12)
		NumPut("UShort", bpp, bi, 14)
		NumPut("UInt", 0, bi, 16)

		hbm := DllCall("CreateDIBSection"
			, "UPtr", hdc2
			, "UPtr", bi.ptr    ; BITMAPINFO
			, "uint", Usage
			, "UPtr*", &ppvBits
			, "UPtr", hSection
			, "uint", Offset, "UPtr")

		If !hdc
			this.ReleaseDC(hdc2)
		Return hbm
	}
	;}
	;{ SelectObject
	Static SelectObject(hdc, hgdiobj)
	{
		Return DllCall("SelectObject", "UPtr", hdc, "UPtr", hgdiobj)
	}
	;}
	;{ BitBlt
	Static BitBlt(ddc, dx, dy, dw, dh, sdc, sx, sy, raster := "")
	{
		Return DllCall("gdi32\BitBlt"
			, "UPtr", ddc
			, "int", dx, "int", dy
			, "int", dw, "int", dh
			, "UPtr", sdc
			, "int", sx, "int", sy
			, "uint", raster ? raster : 0x00CC0020)
	}
	;}
	;{ StretchBlt
	Static StretchBlt(ddc, dx, dy, dw, dh, sdc, sx, sy, sw, sh, raster := 0x00CC0020)
	{
		Return DllCall("gdi32\StretchBlt"
			, "UPtr", ddc
			, "int", dx, "int", dy
			, "int", dw, "int", dh
			, "UPtr", sdc
			, "int", sx, "int", sy
			, "int", sw, "int", sh
			, "uint", raster)
	}
	;}
	;{ SetStretchBltMode
	Static SetStretchBltMode(hdc, Mode := 4)
	{
		Return DllCall("gdi32\SetStretchBltMode", "UPtr", hdc, "int", Mode)
	}
	;}
	;{ GetStockObject
	Static GetStockObject(Index)
	{
		Return DllCall("gdi32\GetStockObject", "int", Index, "UPtr")
	}
	;}
	;{ SetDCBrushColor
	Static SetDCBrushColor(hdc, Color)
	{
		Return DllCall("gdi32\SetDCBrushColor", "UPtr", hdc, "uint", Color, "uint")
	}
	;}
	;{ FrameRect
	Static FrameRect(hdc, Rect, Brush)
	{
		Return DllCall("user32\FrameRect", "UPtr", hdc, "ptr", Rect, "UPtr", Brush)
	}
	;}
	;{ FillRect
	Static FillRect(hdc, Rect, Brush)
	{
		Return DllCall("user32\FillRect", "UPtr", hdc, "ptr", Rect, "UPtr", Brush)
	}
	;}
	;{ CreateBitmapFromHBITMAP
	Static CreateBitmapFromHBITMAP(hBitmap, hPalette := 0)
	{
		DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "UPtr", hBitmap, "UPtr", hPalette, "UPtr*", &pBitmap := 0)
		Return pBitmap
	}
	;}
	;{ CreateHBITMAPFromBitmap
	Static CreateHBITMAPFromBitmap(pBitmap, Background := 0xffffffff)
	{
		DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "UPtr", pBitmap, "UPtr*", &hBitmap := 0, "int", Background)
		Return hBitmap
	}
	;}
	;{ DeleteObject
	Static DeleteObject(hObject)
	{
		Return DllCall("DeleteObject", "UPtr", hObject)
	}
	;}
	;{ ReleaseDC
	Static ReleaseDC(hdc, hwnd := 0)
	{
		Return DllCall("ReleaseDC", "UPtr", hwnd, "UPtr", hdc)
	}
	;}
	;{ DeleteDC
	Static DeleteDC(hdc)
	{
		Return DllCall("DeleteDC", "UPtr", hdc)
	}
	;}
	;{ DisposeImage
	Static DisposeImage(pBitmap, noErr := 0)
	{
		If (StrLen(pBitmap) <= 2 && noErr = 1)
			Return 0

		r := DllCall("gdiplus\GdipDisposeImage", "UPtr", pBitmap)
		If (r = 2 || r = 1) && (noErr = 1)
			r := 0
		Return r
	}
	;}
	;{ GetDC
	Static GetDC(hwnd := 0)
	{
		Return DllCall("GetDC", "UPtr", hwnd)
	}
	;}
	;{ SaveBitmapToFile
	Static SaveBitmapToFile(pBitmap, sOutput, Quality := 75)
	{
		_p := 0, pCodec := 0

		SplitPath sOutput, , , &Extension
		If !RegExMatch(Extension, "^(?i:BMP|DIB|RLE|JPG|JPEG|JPE|JFIF|GIF|TIF|TIFF|PNG)$")
			Return -1

		Extension := "." Extension
		DllCall("gdiplus\GdipGetImageEncodersSize", "uint*", &nCount := 0, "uint*", &nSize := 0)
		If !(nCount && nSize)
			Return -2
		ci := Buffer(nSize)
		DllCall("gdiplus\GdipGetImageEncoders", "uint", nCount, "uint", nSize, "UPtr", ci.ptr)

		Loop nCount
		{
			sString := StrGet(NumGet(ci, (idx := (48 + 7 * A_PtrSize) * (A_Index - 1)) + 32 + 3 * A_PtrSize, "UPtr"), "UTF-16")
			If !InStr(sString, "*" Extension)
				Continue

			pCodec := ci.ptr + idx
			Break
		}

		If !pCodec
			Return -3

		If (Quality != 75)
		{
			Quality := (Quality < 0) ? 0 : (Quality > 100) ? 100 : Quality
			If RegExMatch(Extension, "^\.(?i:JPG|JPEG|JPE|JFIF)$")
			{
				DllCall("gdiplus\GdipGetEncoderParameterListSize", "UPtr", pBitmap, "UPtr", pCodec, "uint*", &nSize)
				EncoderParameters := Buffer(nSize, 0)
				DllCall("gdiplus\GdipGetEncoderParameterList", "UPtr", pBitmap, "UPtr", pCodec, "uint", nSize, "UPtr", EncoderParameters.ptr)
				nCount := NumGet(EncoderParameters, "UInt")
				Loop nCount
				{
					elem := (24 + A_PtrSize) * (A_Index - 1) + 4 + (pad := (A_PtrSize = 8) ? 4 : 0)
					If (NumGet(EncoderParameters, elem + 16, "UInt") = 1) && (NumGet(EncoderParameters, elem + 20, "UInt") = 6)
					{
						_p := elem + EncoderParameters.ptr - pad - 4
						NumPut("UInt", Quality, NumGet(NumPut("UInt", 4, NumPut("UPtr", 1, _p + 0) + 20), "UPtr"))
						Break
					}
				}
			}
		}

		_E := DllCall("gdiplus\GdipSaveImageToFile", "UPtr", pBitmap, "WStr", sOutput, "UPtr", pCodec, "ptr", _p)
		Return _E ? -5 : 0
	}
	;}
}
;}
;}
