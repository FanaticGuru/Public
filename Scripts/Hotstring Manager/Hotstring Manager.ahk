; Hotstring Manager
; Fanatic Guru
;
; Version 2026 11 03
; Updated 2026 11 04 - Added HTML mode
; Updated 2026 11 05 - Added Help button and dialog
; Updated 2026 11 06 - Refined GuiResizer settings for HTML mode to not use a custom function
;
; #Requires AutoHotkey v2
;
; Manager for Hotstrings
;
;{-----------------------------------------------
;
; Hotstring Manager allows you to create, edit, delete, and manage many hotstrings in an easy to use interface.
;
;}

;; INITIALIZATION - ENVIROMENT
;{-----------------------------------------------
;
#Requires AutoHotkey v2.0
#Warn All, Off
#SingleInstance force ; Ensures that only the last executed instance of script is running
;}

;; DEFAULT SETTING - VARIABLES
;{-----------------------------------------------
;
Settings := { Save: {}, File: {}, Font: {} }
Settings.Save.HS := true
Settings.Save.INI := true
Settings.File.HS := "Hotstring Manager.sav"
Settings.File.INI := "Hotstring Manager.ini"
Settings.Font.Size := 12
Settings.Columns := { C1: 0, C2: 0, C3: 0, C4: 0 }	; guiList ListView column widths in pixels, 0 = auto-size to header
Settings.GuiPositions := { guiList: { X: A_ScreenWidth / 3.5, Y: A_ScreenHeight / 5, Width: A_ScreenWidth / 5, Height: A_ScreenHeight / 5 },
	guiInput: { X: A_ScreenWidth / 3.25, Y: A_ScreenWidth / 6, Width: A_ScreenWidth / 6, Height: A_ScreenHeight / 6 },
	guiSettings: { X: A_ScreenWidth / 3.25, Y: A_ScreenWidth / 6, Width: A_ScreenWidth / 6, Height: A_ScreenHeight / 10 } }
;}

;; INITIALIZATION - VARIABLES
;{-----------------------------------------------
;
Hotstrings := Array()
OptionFlags := { NoEndChar: "*", CaseSensitive: "C", TriggerInside: "?", NoConformCase: "C1", NoAutoBack: "B0", OmitEndChar: "O", SendRaw: "R", TextRaw: "T", Execute: "X" }
Toggle_Active := true
ContextFuncs := Map()	; Context string -> HotIf callback (same function object must be reused to match hotstrings)
; copy default gui positions
DefaultGuiPositions := { guiList: { X: Settings.GuiPositions.guiList.X, Y: Settings.GuiPositions.guiList.Y, Width: Settings.GuiPositions.guiList.Width, Height: Settings.GuiPositions.guiList.Height },
	guiInput: { X: Settings.GuiPositions.guiInput.X, Y: Settings.GuiPositions.guiInput.Y, Width: Settings.GuiPositions.guiInput.Width, Height: Settings.GuiPositions.guiInput.Height },
	guiSettings: { X: Settings.GuiPositions.guiSettings.X, Y: Settings.GuiPositions.guiSettings.Y, Width: Settings.GuiPositions.guiSettings.Width, Height: Settings.GuiPositions.guiSettings.Height } }
; load INI and overwrite default settings
If Settings.Save.INI
	Load_Settings()
;}

;; INITIALIZATION - GUI
;{-----------------------------------------------
;
;{ guiList
guiList := Gui(, "Hotstring Manager - List"), guiList.Opt("+AlwaysOnTop +Resize +MinSize650x300")
guiList.OnEvent("Size", GuiReSizer)
guiList.OnEvent("Escape", gui_Escape)
guiList.SetFont("s" Settings.Font.Size)
guiList.Button := {}, guiList.Edit := {}
guiList.Button.Add := guiList.Add("Button", "Default", "&Add")
guiList.Button.Add.OnEvent("Click", guiList_Button_Add_Click)
GuiButtonIcon(guiList.Button.Add.Hwnd, A_WinDir '\system32\wmploc.dll', 12, "a1 r10 s" Settings.Font.Size * 2)
guiList.Button.Edit := guiList.Add("Button", "yp", "&Edit")
guiList.Button.Edit.OnEvent("Click", guiList_Button_Edit_Click)
GuiButtonIcon(guiList.Button.Edit.Hwnd, A_WinDir '\system32\wmploc.dll', 133, "a1 r10 s" Settings.Font.Size * 2)
guiList.Button.Delete := guiList.Add("Button", "yp", "&Delete")
guiList.Button.Delete.OnEvent("Click", guiList_Button_Delete_Click)
GuiButtonIcon(guiList.Button.Delete.Hwnd, A_WinDir '\system32\shell32.dll', 220, "a1 r10 s" Settings.Font.Size * 2)
guiList.Button.Settings := guiList.Add("Button", "yp", "&Settings")
guiList.Button.Settings.OnEvent("Click", guiList_Button_Settings_Click)
GuiButtonIcon(guiList.Button.Settings.Hwnd, A_WinDir '\system32\wmploc.dll', 18, "a1 r10 s" Settings.Font.Size * 2)
guiList.Button.Settings.GetPos(, , , &BtnH)
guiList.Button.Help := guiList.Add("Button", "yp")	; icon only, no text
guiList.Button.Help.OnEvent("Click", guiList_Button_Help_Click)
GuiButtonIcon(guiList.Button.Help.Hwnd, A_WinDir '\system32\user32.dll', 3, "a4 s" Settings.Font.Size * 1.5)
; guiList - Tab Buttons
guiList.Tab := [], guiList.Button.Tab := [], CurrentLV := 1, InitialLV := 1, TabNames := ["General"]
guiList.SetFont("s" Settings.Font.Size * 0.75)
For Index, TabName in TabNames
{
	If Index = 1
		guiList.Button.Tab.Push(guiList.Add("Text", "Border Center xm", TabName))
	Else
		guiList.Button.Tab.Push(guiList.Add("Text", "Border Center yp x+2", TabName))
	guiList.Button.Tab[Index].OnEvent("Click", guiList_Button_Tab_Click)
	guiList.Button.Tab[Index].OnEvent("ContextMenu", guiList_Button_Tab_RClick)
	Default_Map := Map(), Default_Map.Default := ""
	Hotstrings.Push(Default_Map)
}
; guiList - Tab - Move and Add Buttons
guiList.Button.Tab.Right := guiList.Add("Text", "Border yp", " > ")
guiList.Button.Tab.Right.OnEvent("Click", guiList_Button_Tab_Right_Click)
guiList.Button.Tab.Right.OXP := 1
guiList.Button.Tab.Right.X := -10
guiList.Button.Tab.Right.Cleanup := true
guiList.Button.Tab.Right.GetPos(&X, &Y, &W, &H)
guiList.Button.Tab.Plus := guiList.Add("Text", "Border yp", " + ")
guiList.Button.Tab.Plus.OnEvent("Click", guiList_Button_Tab_Plus_Click)
guiList.Button.Tab.Plus.OnEvent("ContextMenu", guiList_Button_Tab_Plus_RClick)
guiList.Button.Tab.Plus.OXP := 1
guiList.Button.Tab.Plus.X := -10 - W
guiList.Button.Tab.Plus.Cleanup := true
guiList.Button.Tab.Plus.GetPos(&X2, &Y2, &W2, &H2)
guiList.Button.Tab.Left := guiList.Add("Text", "Border yp", " < ")
guiList.Button.Tab.Left.OnEvent("Click", guiList_Button_Tab_Left_Click)
guiList.Button.Tab.Left.OXP := 1
guiList.Button.Tab.Left.X := -10 - W - W2
guiList.Button.Tab.Left.Cleanup := true
; guiList - Tab - Listviews
guiList.SetFont("s" Settings.Font.Size)
For Index, TabName in TabNames
{
	If Index = 1
		guiList.Tab.Push({ LV: guiList.Add("ListView", "+Grid -Multi xm r20 w750 y+0", ["Options", "Abbreviation", "Replacement", "Context"]) })
	Else
		guiList.Tab.Push({ LV: guiList.Add("ListView", "+Grid -Multi xm r20 w750 yp Hidden", ["Options", "Abbreviation", "Replacement", "Context"]) })
	guiList.Tab[Index].LV.OnEvent("DoubleClick", guiList_Button_Edit_Click)
	Columns_Apply(guiList.Tab[Index].LV)
	guiList.Tab[Index].LV.Width := -10
	guiList.Tab[Index].LV.Height := -10
}
; guiList - Button - Resizing
guiList.Button.Add.X := 10
guiList.Button.Add.WidthP := 0.18
guiList.Button.Edit.XP := 0.32
guiList.Button.Edit.OriginXP := 0.5
guiList.Button.Edit.WidthP := 0.18
guiList.Button.Delete.XP := 0.54
guiList.Button.Delete.OriginXP := 0.5
guiList.Button.Delete.WidthP := 0.19
guiList.Button.Settings.XP := 0.78
guiList.Button.Settings.OriginXP := .5
guiList.Button.Settings.WidthP := 0.22
guiList.Button.Help.X := -10
guiList.Button.Help.OriginXP := 1
;}
;{ guiInput
guiInput := Gui(, "Hotstring Manager - Add"), guiInput.Opt("+AlwaysOnTop +Resize +MinSize" Settings.Font.Size * 48 "x" Settings.Font.Size * 27.5)
guiInput.OnEvent("Size", GuiReSizer)
guiInput.OnEvent("Escape", gui_Escape)
guiInput.OnEvent("Close", gui_Close)
guiInput.SetFont("s" Settings.Font.Size)
guiInput.Edit := {}, guiInput.Checkbox := {}, guiInput.Button := {}
guiInput.Add("Text", "Right w" Settings.Font.Size * 8, "Abbreviation:")
guiInput.Edit.Abbr := guiInput.Add("Edit", "w400 yp x" Settings.Font.Size * 11)
guiInput.Add("Text", "Right xm w" Settings.Font.Size * 8, "Replacement:").GetPos(&LabelX, &LabelY, &LabelW, &LabelH)
guiInput.Edit.Replace := guiInput.Add("Edit", "r3 w400 WantTab x" Settings.Font.Size * 11 " y" LabelY)
; HTML mode: the Replace edit is swapped for these two edits, laid out in the Replace edit's area by guiInput_Replace_Layout
guiInput.Edit.HtmlText := guiInput.Add("Edit", "r1 Multi WantReturn w400 WantTab Hidden x" Settings.Font.Size * 11 " y" LabelY)
guiInput.Edit.HtmlCode := guiInput.Add("Edit", "r1 Multi WantReturn w400 WantTab Hidden x" Settings.Font.Size * 11 " y" LabelY)
guiInput.SetFont("s" Settings.Font.Size * 0.7)
; small buttons that also label the edits, clicking one imports the matching clipboard content
guiInput.HtmlButtonText := guiInput.Add("Button", "Hidden xm w" Settings.Font.Size * 3 " h" Settings.Font.Size * 1.6, "Text")
guiInput.HtmlButtonHtml := guiInput.Add("Button", "Hidden xm w" Settings.Font.Size * 3 " h" Settings.Font.Size * 1.6, "Html")
guiInput.HtmlButtonText.OnEvent("Click", guiInput_HtmlButtonText_Click)
guiInput.HtmlButtonHtml.OnEvent("Click", guiInput_HtmlButtonHtml_Click)
guiInput.SetFont("s" Settings.Font.Size * 0.75)
guiInput.Button.Html := guiInput.Add("Button", "xm w" Settings.Font.Size * 8 " y" LabelY + LabelH + 2, "HTML")
guiInput.SetFont("s" Settings.Font.Size)
guiInput.Button.Html.OnEvent("Click", guiInput_Button_Html_Click)
guiInput.HtmlMode := false
guiInput.Line := guiInput.Add("Text", "x10 h1 w400 0x7 Hidden")
; guiInput - Tab Buttons
guiInput.Button.Tab := []
guiInput.SetFont("s" Settings.Font.Size * 0.75)
For Index, TabName in TabNames
{
	If Index = 1
		guiInput.Button.Tab.Push(guiInput.Add("Text", "Border Center xm", TabName))
	Else
		guiInput.Button.Tab.Push(guiInput.Add("Text", "Border Center yp x+2", TabName))
	guiInput.Button.Tab[Index].OnEvent("Click", guiList_Button_Tab_Click)
	guiInput.Button.Tab[Index].AnchorIn := true
	guiInput.Button.Tab[Index].Anchor := guiInput.Line
}
guiInput.SetFont("s" Settings.Font.Size)
; guiInput - Checkboxes
guiInput.Checkbox.NoEndChar := guiInput.Add("Checkbox", , "No ending character (*)")
guiInput.Checkbox.CaseSensitive := guiInput.Add("Checkbox", , "Case sensitive (C)")
guiInput.Checkbox.TriggerInside := guiInput.Add("Checkbox", , "Trigger inside another word (?)")
guiInput.Checkbox.NoConformCase := guiInput.Add("Checkbox", , "Do not conform to typed case (C1)")
guiInput.Checkbox.NoAutoBack := guiInput.Add("Checkbox", , "No automatic backspacing (B0)")
guiInput.Checkbox.OmitEndChar := guiInput.Add("Checkbox", , "Omit ending character (O)")
guiInput.Checkbox.SendRaw := guiInput.Add("Checkbox", , "Send raw (R)")
guiInput.Checkbox.TextRaw := guiInput.Add("Checkbox", , "Send text mode (T)")
guiInput.Checkbox.Execute := guiInput.Add("Checkbox", , "Execute (X)")
guiInput.Checkbox.Context := guiInput.Add("Checkbox", , "Context sensitive")
guiInput.Checkbox.Context.OnEvent("Click", guiInput_Checkbox_Context_Click)
guiInput.Edit.Context := guiInput.Add("Edit", "r1 -WantReturn Hidden w300")
guiInput.SetFont("s" Settings.Font.Size * 0.75)
guiInput.Button.Pick := guiInput.Add("Button", "h" Settings.Font.Size * 1.8, "⌖ Pick Window")
guiInput.SetFont("s" Settings.Font.Size)
guiInput.Button.Pick.OnEvent("Click", guiInput_Button_Pick_Click)
guiInput.DropDownList := {}
guiInput.DropDownList.SendMode := guiInput.Add("DropDownList", "Choose1 w" Settings.Font.Size * 6, ["SI", "SP", "SE"])
guiInput.Text := {}
guiInput.Text.KeyDelay := guiInput.Add("Text", , "K:")
guiInput.Edit.KeyDelay := guiInput.Add("Edit", "r1 -WantReturn w" Settings.Font.Size * 5, "0")
; guiInput - Finish Buttons
guiInput.Button.Confirm := guiInput.Add("Button", "Default", "&Confirm")
guiInput.Button.Confirm.OnEvent("Click", guiInput_Button_Confirm_Click)
guiInput.Button.Cancel := guiInput.Add("Button", , "&Cancel")
guiInput.Button.Cancel.OnEvent("Click", guiInput_Button_Cancel_Click)
; guiInput - Resizing
guiInput.Edit.Abbr.Width := -10
guiInput.Edit.Replace.Width := -10
guiInput.Edit.Replace.Height := -Settings.Font.Size * 19
guiInput.Edit.HtmlText.Anchor := guiInput.Edit.Replace
guiInput.Edit.HtmlText.X := Settings.Font.Size * 3
guiInput.Edit.HtmlText.YP := 0
guiInput.Edit.HtmlText.Width := 0
guiInput.Edit.HtmlText.HeightP := .48
guiInput.Edit.HtmlCode.Anchor := guiInput.Edit.Replace
guiInput.Edit.HtmlCode.X := Settings.Font.Size * 3
guiInput.Edit.HtmlCode.YP := .50
guiInput.Edit.HtmlCode.Width := 0
guiInput.Edit.HtmlCode.HeightP := 0.48
guiInput.HtmlButtonText.Anchor := guiInput.Edit.Replace
guiInput.HtmlButtonText.OriginYP := 0.5
guiInput.HtmlButtonText.X := 0
guiInput.HtmlButtonText.YP := .25
guiInput.HtmlButtonHtml.Anchor := guiInput.Edit.Replace
guiInput.HtmlButtonHtml.X := 0
guiInput.HtmlButtonHtml.OriginYP := 0.5
guiInput.HtmlButtonHtml.YP := .75
guiInput.Line.X := 10
guiInput.Line.Y := -Settings.Font.Size * 18.5
guiInput.Line.Width := -10
For FlagName, Val in OptionFlags.OwnProps()	; Resizing - Checkboxes
{
	Mod(A_Index, 2) ? guiInput.Checkbox.%FlagName%.XP := 0.05 : guiInput.Checkbox.%FlagName%.XP := 0.52
	guiInput.Checkbox.%FlagName%.Y := -Settings.Font.Size * 18.75 + (Ceil(A_Index / 2) * Settings.Font.Size * 2)
	guiInput.Checkbox.%FlagName%.Cleanup := true
}
guiInput.Checkbox.Context.XP := 0.05
guiInput.Checkbox.Context.Y := -Settings.Font.Size * 18.75 + (6 * Settings.Font.Size * 2)
guiInput.Checkbox.Context.Cleanup := true
guiInput.Button.Pick.XP := 0.05
guiInput.Button.Pick.X := Settings.Font.Size * 12.5
guiInput.Button.Pick.Y := -Settings.Font.Size * 18.75 + (6 * Settings.Font.Size * 2)
guiInput.Button.Pick.Cleanup := true
guiInput.Edit.Context.XP := 0.52
guiInput.Edit.Context.Y := -Settings.Font.Size * 18.75 + (6 * Settings.Font.Size * 2) + 3
guiInput.Edit.Context.Width := -10
guiInput.Edit.Context.Cleanup := true
SendRow_Y := -Settings.Font.Size * 18.75 + (5 * Settings.Font.Size * 2) - 4	; row under 'Send text raw (T)'
guiInput.DropDownList.SendMode.XP := 0.52
guiInput.DropDownList.SendMode.Y := SendRow_Y
guiInput.DropDownList.SendMode.Cleanup := true
guiInput.Text.KeyDelay.XP := 0.52
guiInput.Text.KeyDelay.X := Settings.Font.Size * 7.5
guiInput.Text.KeyDelay.Y := SendRow_Y + 4
guiInput.Text.KeyDelay.Cleanup := true
guiInput.Edit.KeyDelay.XP := 0.52
guiInput.Edit.KeyDelay.X := Settings.Font.Size * 9.5
guiInput.Edit.KeyDelay.Y := SendRow_Y
guiInput.Edit.KeyDelay.Cleanup := true
guiInput.Button.Confirm.XP := 0.20
guiInput.Button.Confirm.Y := -Settings.Font.Size
guiInput.Button.Confirm.OriginYP := 1
guiInput.Button.Confirm.WidthP := 0.25
guiInput.Button.Cancel.XP := 0.60
guiInput.Button.Cancel.Y := -Settings.Font.Size
guiInput.Button.Cancel.OriginYP := 1
guiInput.Button.Cancel.WidthP := 0.25
;}
;{ guiSettings
guiSettings := Gui(, "Hotstring Manager - Settings"), guiSettings.Opt("+AlwaysOnTop +Resize +MinSize" Settings.Font.Size * 35 "x" Settings.Font.Size * 18 + 50)
guiSettings.OnEvent("Size", GuiReSizer)
guiSettings.OnEvent("Escape", gui_Escape)
guiSettings.OnEvent("Close", gui_Close)
guiSettings.SetFont("s" Settings.Font.Size)
guiSettings.Button := {}, guiSettings.Edit := {}, guiSettings.Checkbox := {}, guiSettings.DropDownList := {}
guiSettings.Button.Load := guiSettings.Add("Button", "Default y10 x10 w150", "&Load`nHotstrings")
guiSettings.Button.Load.OnEvent("Click", guiSettings_Button_Load_Click)
GuiButtonIcon(guiSettings.Button.Load.Hwnd, A_WinDir '\system32\imageres.dll', 280, "a1 r10 s" Settings.Font.Size * 3)
guiSettings.Button.Save := guiSettings.Add("Button", "Default yp x+50 w150", "&Save`nHotstrings")
guiSettings.Button.Save.OnEvent("Click", guiSettings_Button_Save_Click)
GuiButtonIcon(guiSettings.Button.Save.Hwnd, A_WinDir '\system32\wmploc.dll', 132, "a1 r10 s" Settings.Font.Size * 3)
guiSettings.Line := guiSettings.Add("Text", "y+20 x10 w350 h1 0x7")	; horizontal line
guiSettings.Text1 := guiSettings.Add("Text", "y+10 x10", "Auto Save/Load File Name:")
guiSettings.Edit.SaveHS := guiSettings.Add("Edit", "r1 yp-5 x+10 w210", Settings.File.HS)
guiSettings.Checkbox.SaveHS := guiSettings.Add("Checkbox", "y+10 x10", "Auto Save/Load Hotstrings")
guiSettings.Checkbox.SaveHS.Value := Settings.Save.HS
guiSettings.Text2 := guiSettings.Add("Text", "yp+" Settings.Font.Size * 3 " x10", "Font Size [Reload Required]:")
guiSettings.DropDownList.Font := guiSettings.Add("DropDownList", "yp x+10 w50", ["10", "12", "14", "16", "18"])
guiSettings.DropDownList.Font.Text := Settings.Font.Size
guiSettings.Button.Confirm := guiSettings.Add("Button", "Default y+20 x10 w150", "&Confirm")
guiSettings.Button.Confirm.OnEvent("Click", guiSettings_Button_Confirm_Click)
guiSettings.Button.Cancel := guiSettings.Add("Button", "yp x+50 w150", "&Cancel")
guiSettings.Button.Cancel.OnEvent("Click", guiSettings_Button_Cancel_Click)
guiSettings.Button.Load.XP := 0.05
guiSettings.Button.Load.WidthP := 0.4
guiSettings.Button.Save.XP := -0.05
guiSettings.Button.Save.OriginXP := 1
guiSettings.Button.Save.WidthP := 0.4
guiSettings.Line.Width := -10
guiSettings.Edit.SaveHS.Width := -10
guiSettings.Button.Confirm.XP := 0.20
guiSettings.Button.Confirm.Y := -Settings.Font.Size
guiSettings.Button.Confirm.OriginYP := 1
guiSettings.Button.Confirm.WidthP := 0.25
guiSettings.Button.Cancel.XP := 0.60
guiSettings.Button.Cancel.Y := -Settings.Font.Size
guiSettings.Button.Cancel.OriginYP := 1
guiSettings.Button.Cancel.WidthP := 0.25
;}
;{ guiFind
guiFind := Gui(, "Hotstring Manager - Find"), guiFind.Opt("-Caption +AlwaysOnTop")
guiFind.OnEvent("Size", GuiReSizer)
guiFind.OnEvent("Escape", gui_Escape)
guiFind.SetFont("s" Settings.Font.Size ** 0.55 * 2.75)
guiFind.Button := {}, guiFind.Edit := {}, guiFind.Checkbox := {}
guiFind.Header := guiFind.Add("Text", , "Hotstring Find")
guiFind.Checkbox.RegEx := guiFind.Add("Checkbox", "yp", "Regular Expression")
guiFind.SetFont("s" Settings.Font.Size)
guiFind.Button.Find := guiFind.Add("Button", "Default x10 w150", "&Find")
guiFind.Edit.FindText := guiFind.Add("Edit", "-WantReturn r1 yp+5 x+10 w300")
guiFind.Edit.FindText.OnEvent("Change", guiFind_Edit_Change)
guiFind.Button.Find.OnEvent("Click", guiFind_Button_Find_Click)
guiFind.Edit.FindText.Width := -10
guiFind.Checkbox.RegEx.OriginXP := 1
guiFind.Checkbox.RegEx.X := -10
;}
;{ guiHelp
;{ guiHelp HTML Content
HelpHtml := "
(LTrim
<html>
<head>
<meta http-equiv='X-UA-Compatible' content='IE=edge'>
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
<h1>Hotstring Manager</h1>
<p>Create, edit, find, organize, save and load many hotstrings from one window - no script editing required.</p>
</div>
<div class='page'>

<div class='toc'><b>Contents:</b><br>
<a href='#quick'>Quick start</a> <a href='#keys'>Global hotkeys</a> <a href='#list'>List window</a> <a href='#tabs'>Tabs</a>
<a href='#addedit'>Add / Edit window</a> <a href='#exec'>Execute hotstrings</a> <a href='#html'>HTML mode</a>
<a href='#find'>Find</a> <a href='#settings'>Settings</a> <a href='#file'>Save file</a> <a href='#tips'>Tips</a>
</div>

<p>A hotstring types a replacement for you when you type an abbreviation followed by an ending character (space, Enter, Tab or punctuation).</p>

<a name='quick'></a><h2>Quick start</h2>
<ol>
<li>Press <kbd>Win</kbd>+<kbd>H</kbd> to open the List window.</li>
<li>Click <b>Add</b>, type an Abbreviation (for example <code>btw</code>) and a Replacement (for example <code>by the way</code>).</li>
<li>Click <b>Confirm</b>. The hotstring works right away in most programs.</li>
<li>Hotstrings are saved automatically when the script exits and loaded when it starts.</li>
</ol>

<a name='keys'></a><h2>Global hotkeys</h2>
<table>
<tr><th>Hotkey</th><th>What it does</th></tr>
<tr><td class='f'><kbd>Win</kbd>+<kbd>H</kbd></td><td>Show the List window.</td></tr>
<tr><td class='f'><kbd>Win</kbd>+<kbd>Alt</kbd>+<kbd>H</kbd></td><td>Show the List window and reset every Hotstring Manager window to its default size and position.</td></tr>
<tr><td class='f'><kbd>Win</kbd>+<kbd>Space</kbd></td><td>Type a space <b>without</b> expanding a hotstring. Use it when you just typed an abbreviation you do not want expanded.</td></tr>
<tr><td class='f'><kbd>Ctrl</kbd>+<kbd>Win</kbd>+<kbd>Space</kbd></td><td>Toggle all hotstrings ON/OFF. A tooltip shows the new state. Hotstring Manager hotkeys keep working while hotstrings are off.</td></tr>
<tr><td class='f'><kbd>Ctrl</kbd>+<kbd>F</kbd></td><td>In the List window, open the Find box.</td></tr>
</table>

<a name='list'></a><h2>The List window</h2>
<p>Shows the hotstrings of the current tab in four columns:</p>
<table>
<tr><th>Column</th><th>Contents</th></tr>
<tr><td class='f'>Options</td><td>The hotstring options, such as <code>*</code>, <code>C</code>, <code>?</code>, <code>X</code>, <code>SE</code>, <code>K10</code>.</td></tr>
<tr><td class='f'>Abbreviation</td><td>What you type.</td></tr>
<tr><td class='f'>Replacement</td><td>What is typed or run. New lines and tabs are shown as escape codes so each hotstring fits on one row. HTML hotstrings are shown as <b>[HTML]</b> followed by their plain text.</td></tr>
<tr><td class='f'>Context</td><td>The condition (if any) that must be true for the hotstring to work. Empty means it works everywhere.</td></tr>
</table>
<table>
<tr><th>Button</th><th>What it does</th></tr>
<tr><td class='f'>Add</td><td>Open the Add window to create a hotstring in the current tab.</td></tr>
<tr><td class='f'>Edit</td><td>Edit the selected hotstring. Double-clicking a row does the same.</td></tr>
<tr><td class='f'>Delete</td><td>Delete the selected hotstring after you confirm.</td></tr>
<tr><td class='f'>Settings</td><td>Open the Settings window.</td></tr>
</table>
<p>The window can be resized. Column widths, window sizes and positions are remembered between runs.</p>

<a name='tabs'></a><h2>Tabs</h2>
<p>Hotstrings are organized in tabs shown above the list. The first tab is named <b>General</b>.</p>
<table>
<tr><th>Action</th><th>Result</th></tr>
<tr><td class='f'>Click a tab</td><td>Show that tab's hotstrings and make it the current tab.</td></tr>
<tr><td class='f'>+ button</td><td>Add a new tab.</td></tr>
<tr><td class='f'>Right-click a tab</td><td>Rename it. Type the new name and press <kbd>Enter</kbd>.</td></tr>
<tr><td class='f'>&lt; and &gt; buttons</td><td>Move the current tab left or right.</td></tr>
<tr><td class='f'>Right-click +</td><td>Delete the <b>current tab and all its hotstrings</b> (you are asked to confirm).</td></tr>
</table>
<div class='note'>The Add/Edit window shows the same tabs along its top. Click a tab there to choose which tab the hotstring is saved in. Editing a hotstring and choosing a different tab moves it to that tab.</div>

<a name='addedit'></a><h2>The Add / Edit window</h2>
<table>
<tr><td class='f'>Abbreviation</td><td>The text you type to trigger the hotstring.</td></tr>
<tr><td class='f'>Replacement</td><td>The text to type. It can be several lines, and the <kbd>Tab</kbd> key types a tab. The <b>HTML</b> button under the label switches to HTML mode (see below).</td></tr>
</table>

<h3>Option checkboxes</h3>
<p>The code in parentheses is the AutoHotkey option.</p>
<table>
<tr><th>Option</th><th>What it does</th></tr>
<tr><td class='f'>No ending character (<code>*</code>)</td><td>Trigger as soon as the abbreviation is typed, without waiting for an ending character.</td></tr>
<tr><td class='f'>Case sensitive (<code>C</code>)</td><td>The abbreviation must be typed in the exact case.</td></tr>
<tr><td class='f'>Trigger inside another word (<code>?</code>)</td><td>Also trigger when the abbreviation is typed in the middle of a word.</td></tr>
<tr><td class='f'>Do not conform to typed case (<code>C1</code>)</td><td>Do not match the capitalization you typed (for example <i>Btw</i> becomes <i>by the way</i>, not <i>By The Way</i>).</td></tr>
<tr><td class='f'>No automatic backspacing (<code>B0</code>)</td><td>Do not delete the typed abbreviation before typing the replacement.</td></tr>
<tr><td class='f'>Omit ending character (<code>O</code>)</td><td>Do not type the ending character after the replacement.</td></tr>
<tr><td class='f'>Send raw (<code>R</code>)</td><td>Send characters literally, so <code>{Enter}</code> or <code>^c</code> are typed as text instead of being interpreted as keys.</td></tr>
<tr><td class='f'>Send text mode (<code>T</code>)</td><td>Send as text; characters are sent by Unicode and are not affected by the keyboard layout.</td></tr>
<tr><td class='f'>Execute (<code>X</code>)</td><td>The Replacement is AutoHotkey v2 <b>code</b> that runs when the hotstring triggers, not text to type.</td></tr>
</table>

<h3>Send mode and K</h3>
<ul>
<li><code>SI</code> / <code>SP</code> / <code>SE</code> choose the send method (SendInput, SendPlay, SendEvent). <code>SI</code> is the default and is not added to the options.</li>
<li><code>K</code> is the key delay in milliseconds. <code>0</code> is the default and is not added to the options.</li>
</ul>

<h3>Context sensitive</h3>
<p>Tick it to make the hotstring work only when a condition is true. Enter an AutoHotkey expression, for example:</p>
<pre>WinActive('ahk_exe notepad.exe')</pre>
<ul>
<li>The hotstring only works when the expression is true.</li>
<li>The example is if a window is active.  But the expression can be any valid AutoHotkey expression.</li>
<li><b>Pick Window</b>: click it, then click any window outside Hotstring Manager. The cursor becomes a crosshair and a tooltip shows the window class. The condition is filled in as <code>WinActive('ahk_class ...')</code>. Press <kbd>Esc</kbd> to cancel.</li>
<li>Hotstrings with the same abbreviation can exist with different contexts.</li>
</ul>

<h3>Confirm / Cancel</h3>
<p><b>Confirm</b> saves the hotstring. If a hotstring with the same options, abbreviation and context already exists it is replaced. <b>Cancel</b> (or <kbd>Esc</kbd>) closes the window without saving.</p>

<a name='exec'></a><h2>Execute (X) hotstrings</h2>
<p>When <b>Execute</b> is ticked the Replacement is run as AutoHotkey v2 code, for example:</p>
<pre>MsgBox 'Today is ' A_DD '/' A_MM '/' A_YYYY
Send FormatTime(, 'yyyy-MM-dd')</pre>
<div class='warn'>The code runs in its own separate AutoHotkey process, so it does not share variables or functions with Hotstring Manager or your other scripts. Context conditions are evaluated the same way.</div>

<a name='html'></a><h2>HTML mode - paste formatted text</h2>
<p>Use HTML mode to make a hotstring that pastes formatted HTML (links, bold, tables, etc.) into programs that accept rich text, and plain text into programs that do not.</p>
<ol>
<li>In the Add or Edit window click the <b>HTML</b> button under the Replacement label. The Replacement edit is replaced by two edits: the plain <b>Text</b> on top and the <b>Html</b> code below.</li>
<li>Type or paste the content into each edit. <kbd>Enter</kbd> adds a new line in the edit.</li>
<li>Optional shortcut: copy something first, then click the small <b>Text</b> button to put the plain text from the clipboard into the Text edit, or the small <b>Html</b> button to put the raw HTML from the clipboard into the Html edit.</li>
<li>Click <b>Confirm</b>.</li>
</ol>
<div class='note'><b>Html button import:</b> only the core html code is imported and it is neatened - blank lines, indentation and line breaks inside tags are removed. Quoted attribute values, spaces within a line, and the content of <code>pre</code>, <code>textarea</code>, <code>script</code>, <code>style</code> and comments are left unchanged so the HTML works the same.</div>
<p>When the hotstring triggers, both the HTML and the plain text are put on the clipboard and <kbd>Ctrl</kbd>+<kbd>V</kbd> is sent, so the program pastes whichever form is preferred by the location.</p>
<div class='warn'>This <b>replaces</b> whatever was on the clipboard.</div>
<h3>Behind the scenes</h3>
<p>An HTML hotstring is stored as an Execute (X) hotstring whose code starts with a <code>;HTML</code> line followed by your Text and Html and the clipboard code. The Add/Edit window only ever shows the Text and Html. The Execute checkbox is ticked and locked in HTML mode.</p>
<p>Click the <b>Plain</b> button to go back to the normal Replacement edit. It then shows the generated code; switching back to HTML mode reads your Text and Html back out of it. If the Replacement does not start with <code>;HTML</code>, all of it goes into the Text edit when you switch to HTML mode.</p>

<a name='find'></a><h2>Find</h2>
<p>Press <kbd>Ctrl</kbd>+<kbd>F</kbd> in the List window to open the Find box over the window.</p>
<ul>
<li>Type text and click <b>Find</b> (or press <kbd>Enter</kbd>). Every column of the current tab is searched, ignoring case.</li>
<li>The box turns <b style='color:#2e8b2e'>green</b> when something is found and the row is selected. Press Find again for the next match; the search wraps around to the start.</li>
<li>The box turns <b style='color:#c0392b'>red</b> when nothing matches.</li>
<li><b>Regular Expression</b> tick box: treat the text as a regular expression instead of plain text.</li>
<li><kbd>Esc</kbd> closes the Find box.</li>
</ul>

<a name='settings'></a><h2>Settings</h2>
<table>
<tr><td class='f'>Load Hotstrings</td><td>Choose a hotstring file to load. Its hotstrings are added to the list (tabs are created as needed).</td></tr>
<tr><td class='f'>Save Hotstrings</td><td>Save all hotstrings to a file you choose. An existing file is kept as a <code>.bak</code> copy.</td></tr>
<tr><td class='f'>Auto Save/Load File Name</td><td>The file used for automatic saving and loading (default: <code>Hotstring Manager.sav</code> in the script folder).</td></tr>
<tr><td class='f'>Auto Save/Load Hotstrings</td><td>When ticked, that file is loaded when the script starts and saved when it exits.</td></tr>
<tr><td class='f'>Font Size</td><td>The text size of all windows. The script reloads when you change it.</td></tr>
</table>
<p>Window positions and sizes, column widths and these settings are stored in <code>Hotstring Manager.ini</code> and restored next time.</p>

<a name='file'></a><h2>The save file</h2>
<p>The saved file is a normal AutoHotkey v2 script:</p>
<table>
<tr><td class='f'><code>;;; *** Tab Name ***</code></td><td>Marks the start of each tab.</td></tr>
<tr><td class='f'><code>:options:abbreviation::replacement</code></td><td>One line per hotstring.</td></tr>
<tr><td class='f'><code>:X:abbreviation::</code></td><td>Followed by a block between <code>{</code> and <code>}</code> for Execute and HTML hotstrings.</td></tr>
<tr><td class='f'><code>#HotIf condition ... #HotIf</code></td><td>Wraps the context sensitive hotstrings.</td></tr>
</table>
<p>You can run the file on its own, back it up, or copy it to another computer and Load it there. Keep the <code>;;; *** ... ***</code> and <code>;HTML</code> lines intact if you edit the file by hand.</p>

<a name='tips'></a><h2>Tips</h2>
<ul>
<li>Use abbreviations that are easy to type but will not conflict with real words (for example <code>;sig</code> or <code>zzmail</code>) avoid accidental expansion.</li>
<li>Use <kbd>Win</kbd>+<kbd>Space</kbd> when you do not want an abbreviation to expand.</li>
<li>Use a Context to give the same abbreviation a different replacement in different programs.</li>
<li>Use tabs to group hotstrings (email, code, symbols, etc.).</li>
<li>Turn Hotstring Manager off temporarily with <kbd>Ctrl</kbd>+<kbd>Win</kbd>+<kbd>Space</kbd>.</li>
</ul>

</div>
</body>
</html>
)"
;}
guiHelp := Gui(, 'Hotstring Manager - Help'), guiHelp.Opt("+AlwaysOnTop +Resize +MinSize800x400")
guiHelp.OnEvent("Size", GuiReSizer)
guiHelp.OnEvent("Escape", gui_Escape)
guiHelp.Ctrl := guiHelp.Add('ActiveX', 'w900 h700', 'Shell.Explorer')
HelpBrowser := guiHelp.Ctrl.Value
HelpBrowser.Silent := true	; no script error dialogs
HelpBrowser.Navigate('about:blank')
While HelpBrowser.ReadyState != 4
	Sleep 10
HelpBrowser.Document.Write(HelpHtml)
HelpBrowser.Document.Close()
guiHelp.MarginX := guiHelp.MarginY := 0
guiHelp.Ctrl.Width := -10
guiHelp.Ctrl.Height := -10
;}

;{ Gui Initialize
Tab_Color()
Tab_Size()
;}
;}

;; AUTO-EXECUTE
;{-----------------------------------------------
;
; Init positioning of Gui
For GuiName, Pos in Settings.GuiPositions.OwnProps()
{
	%GuiName%.Show("Hide")
	%GuiName%.Move(Pos.X, Pos.Y, Pos.Width, Pos.Height)
	GuiReSizer.Now(%GuiName%)
}
; Load Hotstrings
If Settings.Save.HS
{
	Load_Hotstrings(Settings.File.HS)
}
; Redraw twiced when restoring a snapped window by move drag
OnMessage(0x3, (wParam, lParam, msg, hwnd) => GuiFromHwnd(hwnd).Init := 2)

OnExit(OnExit_Save)
;}

;; HOTKEYS
;{-----------------------------------------------
;
#SuspendExempt	; Only Hotstrings affected by Suspend
#h:: guiList.Show	; <-- Hotstring Manager - List

!#h::		; <-- Hotstring Manager - List (Default Position)
{
	For GuiName, Pos in DefaultGuiPositions.OwnProps()
	{
		%GuiName%.Show("Hide")
		%GuiName%.Move(Pos.X, Pos.Y, Pos.Width, Pos.Height)
		GuiReSizer.Now(%GuiName%)
	}
	guiList.Show
}

#space::	; <-- Space without expanding hotstring
{
	Hotstring("Reset")
	Send "{Space}"
}

^#space::	; <-- Toggle On/Off
{
	Global
	Toggle_Active := !Toggle_Active
	ToolTip "Hotsting Manager`n" (Toggle_Active ? "ON" : "OFF")
	SetTimer () => ToolTip(), -5000
	(Toggle_Active ? Suspend(false) : Suspend(true))
}

#HotIf WinActive(guiList.Hwnd)
^f::
{
	guiList.Opt("+Disabled")
	guiFind.Show("Hide")
	guiList.GetPos(&X, &Y, &Width, &Height)
	X *= 96 / A_ScreenDPI, Y *= 96 / A_ScreenDPI
	guiFind.Move(X + 7, Y, Width - 14.5)
	GuiReSizer.Now(guiFind)
	guiFind.Show
	guiFind.Edit.FindText.Focus()
}
#HotIf
#SuspendExempt false
;}

;; CLASSES & FUNCTIONS - GUI
;{-----------------------------------------------
;
;{ guiList
guiList_Button_Add_Click(GuiCtrlObj, Info)
{
	For PropDesc, Prop in guiInput.Edit.OwnProps()
		Prop.Text := ""
	For PropDesc, Prop in guiInput.Checkbox.OwnProps()
		Prop.Value := 0
	guiInput.Edit.Context.Visible := false
	guiInput.DropDownList.SendMode.Choose(1)
	guiInput.Edit.KeyDelay.Text := "0"
	guiInput_HtmlMode(false, false)
	guiInput.Title := "Hotstring Manager - Add"
	guiInput.Edit.Abbr.Focus()
	guiList.Opt("+Disabled")
	guiInput.Show
}

guiList_Button_Edit_Click(GuiCtrlObj, RowNumber := 0)	; also List View DoubleClick
{
	Global CurrentHS, InitialLV
	If !RowNumber
		RowNumber := guiList.Tab[CurrentLV].LV.GetNext()
	If RowNumber = 0
	{
		MsgBox("Select Hotstring to Edit", , 4112)
		Return
	}
	Options := guiList.Tab[CurrentLV].LV.GetText(RowNumber)
	Context := guiList.Tab[CurrentLV].LV.GetText(RowNumber, 4)
	guiInput.Edit.Abbr.Text := Abbr := guiList.Tab[CurrentLV].LV.GetText(RowNumber, 2)
	Replace := Hotstrings[CurrentLV][HS_Key(Options, Abbr, Context)].Replace
	guiInput.Edit.Replace.Text := StrReplace(Replace, "`n", "`r`n")
	guiInput_HtmlMode(false, false)
	If HTML_Parse(Replace, &HtmlText, &HtmlCode)
	{
		guiInput_HtmlMode(true, false)
		guiInput.Edit.HtmlText.Text := StrReplace(HtmlText, "`n", "`r`n")
		guiInput.Edit.HtmlCode.Text := StrReplace(HtmlCode, "`n", "`r`n")
	}
	guiInput.Checkbox.Context.Value := (Context != "")
	guiInput.Edit.Context.Text := Context
	guiInput.Edit.Context.Visible := (Context != "")
	For Flag, Value in OptionFlags.OwnProps()
	{
		If RegExMatch(Options, "\Q" Value "\E(?!\d)")
			guiInput.Checkbox.%Flag%.Value := true
		Else
			guiInput.Checkbox.%Flag%.Value := false
	}
	If RegExMatch(Options, "i)S([IPE])", &SM)
		guiInput.DropDownList.SendMode.Text := "S" StrUpper(SM[1])
	Else
		guiInput.DropDownList.SendMode.Choose(1)
	guiInput.Edit.KeyDelay.Text := RegExMatch(Options, "i)K(-?\d+)", &KM) ? KM[1] : "0"
	guiInput.Title := "Hotstring Manager - Edit"
	CurrentHS := { RowNumber: RowNumber, Options: Options, Abbr: Abbr, Replace: Replace, Context: Context }
	guiInput.Edit.Abbr.Focus()
	InitialLV := CurrentLV
	guiList.Opt("+Disabled")
	guiInput.Show
}

guiList_Button_Delete_Click(GuiCtrlObj, Info)
{
	Options := Abbr := Replace := Context := unset
	RowNumber := guiList.Tab[CurrentLV].LV.GetNext()
	If RowNumber = 0
	{
		MsgBox("Select Hotstring to Delete", , 4112)
		Return
	}
	For Index, Element in ["Options", "Abbr", "Replace", "Context"]
		%Element% := guiList.Tab[CurrentLV].LV.GetText(RowNumber, Index)
	If MsgBox("Are you sure you want to Delete?`n`n" Abbr "`n" Replace (Context != "" ? "`n`nContext: " Context : ""), "Delete Hotstring", 4 + 32 + 256 + 4096) = "Yes"
	{
		guiList.Tab[CurrentLV].LV.Delete(RowNumber)
		Hotstrings[CurrentLV].Delete(HS_Key(Options, Abbr, Context))
		HS_Disable(Options, Abbr, Context)
	}
}

guiList_Button_Settings_Click(GuiCtrlObj, Info)
{
	guiSettings.Show
}

guiList_Button_Help_Click(GuiCtrlObj, Info)
{
	guiHelp.Show()
}

guiList_Button_Tab_Click(GuiCtrlObj, Info)
{
	Global CurrentLV
	For Index, TabName in TabNames
	{
		If GuiCtrlObj.Text = TabName
			guiList.Tab[Index].LV.Visible := true, CurrentLV := Index
		Else
			guiList.Tab[Index].LV.Visible := false
	}
	Tab_Color()
}

guiList_Button_Tab_Plus_Click(GuiCtrlObj, Info)
{
	Global CurrentLV
	Index := guiList.Button.Tab.Length + 1
	If Info
		TabName := Info
	Else
		TabName := "  " Index "  "
	TabNames.Push(TabName)
	GuiCtrlObj.GetPos(&X, &Y, &W, &H)
	guiList.SetFont("s" Settings.Font.Size * 0.75)
	guiList.Button.Tab.Push(guiList.Add("Text", "Border Center y" Y, TabName))
	guiList.SetFont("s" Settings.Font.Size)
	guiList.Button.Tab[Index].OnEvent("Click", guiList_Button_Tab_Click)
	guiList.Button.Tab[Index].OnEvent("ContextMenu", guiList_Button_Tab_RClick)
	Default_Map := Map(), Default_Map.Default := ""
	Hotstrings.Push(Default_Map)
	guiList.Tab.Push({ LV: guiList.Add("ListView", "+Grid -Multi xm r20 w750 y+0", ["Options", "Abbreviation", "Replacement", "Context"]) })
	guiList.Tab[Index].LV.OnEvent("DoubleClick", guiList_Button_Edit_Click)
	Columns_Apply(guiList.Tab[Index].LV)
	guiList.Tab[Index].LV.Width := -10
	guiList.Tab[Index].LV.Height := -10
	; guiInput - Tab Button
	guiInput.SetFont("s" Settings.Font.Size * 0.75)
	guiInput.Button.Tab.Push(guiInput.Add("Text", "Border Center yp x+2", TabName))
	guiInput.Button.Tab[Index].OnEvent("Click", guiList_Button_Tab_Click)
	guiInput.Button.Tab[Index].AnchorIn := true
	guiInput.Button.Tab[Index].Anchor := guiInput.Line
	guiInput.SetFont("s" Settings.Font.Size)
	CurrentLV := Index
	Tab_Color(), Tab_Size()
	GuiReSizer.Now(guiList), GuiReSizer.Now(guiInput)
}

guiList_Button_Tab_Plus_RClick(GuiCtrlObj, Item, IsRightClick, X, Y)
{
	If MsgBox("ARE YOU SURE YOU WANT TO DELETE TAB`nAND ALL HOTSTRINGS IN TAB?`n`n" TabNames[CurrentLV], "DELETE TAB!", 0X1033) = 'Yes'
		Tab_Delete()
}

guiList_Button_Tab_Left_Click(GuiCtrlObj, Info)
{
	Global CurrentLV
	If CurrentLV > 1
	{
		; swap Button text and TabNames
		temp := guiList.Button.Tab[CurrentLV].Text
		guiList.Button.Tab[CurrentLV].Text := guiList.Button.Tab[CurrentLV - 1].Text
		guiInput.Button.Tab[CurrentLV].Text := guiInput.Button.Tab[CurrentLV - 1].Text
		TabNames[CurrentLV] := TabNames[CurrentLV - 1]
		guiList.Button.Tab[CurrentLV - 1].Text := temp
		guiInput.Button.Tab[CurrentLV - 1].Text := temp
		TabNames[CurrentLV - 1] := temp
		; swap Tab ListView
		temp := guiList.Tab[CurrentLV]
		guiList.Tab[CurrentLV] := guiList.Tab[CurrentLV - 1]
		guiList.Tab[CurrentLV - 1] := temp
		; swap Hotstrings
		temp := Hotstrings[CurrentLV]
		Hotstrings[CurrentLV] := Hotstrings[CurrentLV - 1]
		Hotstrings[CurrentLV - 1] := temp
		CurrentLV--
		Tab_Color()
	}
}

guiList_Button_Tab_Right_Click(GuiCtrlObj, Info)
{
	Global CurrentLV
	If CurrentLV < TabNames.Length
	{
		; swap Button text and TabNames
		temp := guiList.Button.Tab[CurrentLV].Text
		guiList.Button.Tab[CurrentLV].Text := guiList.Button.Tab[CurrentLV + 1].Text
		guiInput.Button.Tab[CurrentLV].Text := guiInput.Button.Tab[CurrentLV + 1].Text
		TabNames[CurrentLV] := TabNames[CurrentLV + 1]
		guiList.Button.Tab[CurrentLV + 1].Text := temp
		guiInput.Button.Tab[CurrentLV + 1].Text := temp
		TabNames[CurrentLV + 1] := temp
		; swap Tab ListView
		temp := guiList.Tab[CurrentLV]
		guiList.Tab[CurrentLV] := guiList.Tab[CurrentLV + 1]
		guiList.Tab[CurrentLV + 1] := temp
		; swap Hotstrings
		temp := Hotstrings[CurrentLV]
		Hotstrings[CurrentLV] := Hotstrings[CurrentLV + 1]
		Hotstrings[CurrentLV + 1] := temp
		CurrentLV++
		Tab_Color()
	}
}

guiList_Button_Tab_RClick(GuiCtrlObj, Item, IsRightClick, X, Y)
{
	For TabName in TabNames
		If TabName = GuiCtrlObj.Text
			Index := A_Index
	guiList.Edit.Rename_Default := guiList.Add("Button", "Hidden Default")
	GuiCtrlObj.GetPos(&X, &Y, &W, &H)
	guiList.SetFont("s" Settings.Font.Size * 0.75)
	guiList.Edit.Rename := guiList.Add("Edit", " x" X " y" Y " w" W " h" H)
	guiList.Edit.Rename.Focus()
	guiList.SetFont("s" Settings.Font.Size)
	guiList.Edit.Rename_Default.OnEvent("Click", guiList_Edit_Rename_Default)
	guiList_Edit_Rename_Default(GuiCtrlObj, Info)
	{
		guiList.Edit.Rename.Visible := false
		guiList.Button.Tab[Index].Text := TabNames[Index] := guiList.Edit.Rename.Value
	}
}

;}
;{ guiInput
guiInput_Button_Confirm_Click(*)
{
	guiInput.Hide
	guiList.Opt("-Disabled")
	guiList.Show
	Options := ""
	For Opt, Flag in OptionFlags.OwnProps()
		If guiInput.Checkbox.%Opt%.Value
			Options .= Flag
	If guiInput.DropDownList.SendMode.Text != "SI"	; SI and K0 are defaults and omitted
		Options .= guiInput.DropDownList.SendMode.Text
	KeyDelay := Trim(guiInput.Edit.KeyDelay.Value)
	If IsInteger(KeyDelay) and Integer(KeyDelay) != 0
		Options .= "K" Integer(KeyDelay)
	If guiInput.Title ~= "Edit"
		If guiInput.Title ~= "Edit"
		{
			; when editting - delete current Hotstring to recreate
			guiList.Tab[InitialLV].LV.Delete(CurrentHS.RowNumber)
			Hotstrings[InitialLV].Delete(HS_Key(CurrentHS.Options, CurrentHS.Abbr, CurrentHS.Context))
			HS_Disable(CurrentHS.Options, CurrentHS.Abbr, CurrentHS.Context)	; Disable the original hotstring (its context may have changed)
			HS_Disable("BCO0R0*0", CurrentHS.Abbr, CurrentHS.Context)	; Disable Exsisting Options Variants (C)
			HS_Disable("BC1O0R0*0", CurrentHS.Abbr, CurrentHS.Context)	; Disable Exsisting Options Variants (C1)
			HS_Disable("BC0O0R0*0", CurrentHS.Abbr, CurrentHS.Context)	; Disable Exsisting Options Variants (C0)
		}
	Abbr := guiInput.Edit.Abbr.Value, Replace := guiInput.Edit.Replace.Value
	If guiInput.HtmlMode
	{
		Replace := HTML_Build(guiInput.Edit.HtmlText.Value, guiInput.Edit.HtmlCode.Value)
		If !(Options ~= "X")
			Options .= "X"
	}
	Context := guiInput.Checkbox.Context.Value ? Trim(guiInput.Edit.Context.Value) : ""
	; remove any Initial list View duplicate
	Loop guiList.Tab[InitialLV].LV.GetCount()
		If (guiList.Tab[InitialLV].LV.GetText(A_Index) = Options and guiList.Tab[InitialLV].LV.GetText(A_Index, 2) = Abbr and guiList.Tab[InitialLV].LV.GetText(A_Index, 4) = Context)
			guiList.Tab[InitialLV].LV.Delete(A_Index)
	; remove any Current list View duplicate
	Loop guiList.Tab[CurrentLV].LV.GetCount()
		If (guiList.Tab[CurrentLV].LV.GetText(A_Index) = Options and guiList.Tab[CurrentLV].LV.GetText(A_Index, 2) = Abbr and guiList.Tab[CurrentLV].LV.GetText(A_Index, 4) = Context)
			guiList.Tab[CurrentLV].LV.Delete(A_Index)
	; create Hotstring
	Hotstrings[CurrentLV][HS_Key(Options, Abbr, Context)] := { Options: Options, Abbr: Abbr, Replace: Replace, Context: Context }
	HS_Create(Options, Abbr, Replace, Context)
	guiList.Tab[CurrentLV].LV.Add(, Options, Abbr, Replace_Display(Options, Replace), Context)
}

guiInput_Button_Html_Click(*)
{
	guiInput_HtmlMode(!guiInput.HtmlMode)
}

guiInput_HtmlMode(On, Convert := true)	; Convert false only switches the controls, the caller fills them
{
	If !!On = guiInput.HtmlMode
		Return
	guiInput.HtmlMode := !!On
	If On
	{
		If Convert
		{
			If HTML_Parse(StrReplace(guiInput.Edit.Replace.Value, "`r`n", "`n"), &Text, &Html)
				guiInput.Edit.HtmlText.Text := StrReplace(Text, "`n", "`r`n"), guiInput.Edit.HtmlCode.Text := StrReplace(Html, "`n", "`r`n")
			Else
				guiInput.Edit.HtmlText.Text := guiInput.Edit.Replace.Value, guiInput.Edit.HtmlCode.Text := ""
		}
		guiInput.Checkbox.Execute.Value := 1	; the generated hotstring is code
	}
	Else If Convert
		guiInput.Edit.Replace.Text := StrReplace(HTML_Build(guiInput.Edit.HtmlText.Value, guiInput.Edit.HtmlCode.Value), "`n", "`r`n")	; Execute stays checked, the replacement is now code
	Else
		guiInput.Checkbox.Execute.Value := 0
	guiInput.Checkbox.Execute.Enabled := !On
	guiInput.Edit.Replace.Visible := !On
	guiInput.Edit.HtmlText.Visible := !!On
	guiInput.Edit.HtmlCode.Visible := !!On
	guiInput.HtmlButtonText.Visible := !!On
	guiInput.HtmlButtonHtml.Visible := !!On
	guiInput.Button.Html.Text := On ? "Plain" : "HTML"
	GuiReSizer.Now(guiInput)
}

guiInput_HtmlButtonText_Click(*)
{
	If A_Clipboard != ""
		guiInput.Edit.HtmlText.Text := StrReplace(StrReplace(A_Clipboard, "`r`n", "`n"), "`n", "`r`n")
}

guiInput_HtmlButtonHtml_Click(*)
{
	If (Html := Html_Clean(Clipboard_Html())) != ""
		guiInput.Edit.HtmlCode.Text := StrReplace(Html, "`n", "`r`n")
}

guiInput_Button_Pick_Click(*)
{
	Picked := false, Cancelled := false
	Hotkey "*LButton", (*) => Picked := true, "On S"	; swallow the click so it does not reach the picked window
	Hotkey "*Escape", (*) => Cancelled := true, "On S"
	CursorIDs := [32512, 32513, 32649, 32642, 32643, 32644, 32645, 32646, 32648, 32650]
	For ID in CursorIDs	; show crosshair for every common cursor while picking
		DllCall("SetSystemCursor", "Ptr", DllCall("CopyImage", "Ptr", DllCall("LoadCursor", "Ptr", 0, "Ptr", 32515, "Ptr"), "UInt", 2, "Int", 0, "Int", 0, "UInt", 0, "Ptr"), "UInt", ID)
	Class := ""
	Try
	{
		Loop
		{
			MouseGetPos(, , &Hwnd)
			Class := (Hwnd and WinGetPID(Hwnd) != ProcessExist()) ? WinGetClass(Hwnd) : ""
			ToolTip(Class ? "ahk_class " Class "`nClick to pick, Esc to cancel" : "Click a window outside this script`nEsc to cancel")
			If Picked and Class
				Break
			Picked := false
			If Cancelled
			{
				Class := ""
				Break
			}
			Sleep 25
		}
	}
	Finally
	{
		DllCall("SystemParametersInfo", "UInt", 0x57, "UInt", 0, "Ptr", 0, "UInt", 0)	; restore system cursors
		ToolTip()
		Hotkey "*LButton", "Off"
		Hotkey "*Escape", "Off"
	}
	If Class
	{
		guiInput.Checkbox.Context.Value := 1
		guiInput.Edit.Context.Visible := true
		guiInput.Edit.Context.Value := 'WinActive("ahk_class ' Class '")'
	}
	WinActivate(guiInput.Hwnd)
}

guiInput_Checkbox_Context_Click(GuiCtrlObj, *)
{
	guiInput.Edit.Context.Visible := GuiCtrlObj.Value
	If GuiCtrlObj.Value
		guiInput.Edit.Context.Focus()
}

guiInput_Button_Cancel_Click(*)
{
	guiInput.Hide
	guiList.Opt("-Disabled")
	guiList.Show
}
;}
;{ guiSettings
guiSettings_Button_Confirm_Click(Dialog, *)
{
	Global Settings
	guiSettings.Hide
	(Settings.Font.Size != guiSettings.DropDownList.Font.Text) ? DoReload := true : DoReload := false
	Settings.Font.Size := guiSettings.DropDownList.Font.Text
	Settings.Save.HS := guiSettings.Checkbox.SaveHS.Value
	Settings.File.HS := guiSettings.Edit.SaveHS.Value
	If DoReload
		Reload
}

guiSettings_Button_Load_Click(*)
{
	guiSettings.Opt("+OwnDialogs")
	FileName := FileSelect(3, , "Select Hotstring File to Load")
	If FileName
		Load_Hotstrings(FileName)
}

guiSettings_Button_Save_Click(*)
{
	guiSettings.Opt("+OwnDialogs")
	FileName := FileSelect('S16', , "Select Hotstring File for Save")
	If FileName
		Save_Hotstrings(FileName)
}

guiSettings_Button_Cancel_Click(*)
{
	guiSettings.Hide
}
;}
;{ guiFind
guiFind_Button_Find_Click(*)
{
	Static FindText := '', Found := false
	guiFind.BackColor := ''
	Repeat:
	If guiFind.Edit.FindText.Value != FindText or !Found
		guiList.Tab[CurrentLV].LV.Modify(0, '-Select')
	FindText := guiFind.Edit.FindText.Value
	RowNumber := guiList.Tab[CurrentLV].LV.GetNext(RowNumber ?? 0)
	Found := false
	Loop
	{
		RowNumber++
		Loop 4
		{
			ItemText := guiList.Tab[CurrentLV].LV.GetText(RowNumber, A_Index)
			If guiFind.Checkbox.RegEx.Value
				Needle := FindText
			Else
				Needle := 'i)\Q' FindText '\E'
			If ItemText ~= Needle
			{
				guiList.Tab[CurrentLV].LV.Modify(RowNumber, '+Select Vis')
				Found := true
				guiFind.BackColor := 'Green'
				Break 2
			}
		}
	} Until RowNumber = guiList.Tab[CurrentLV].LV.GetCount()
	If !Found and guiList.Tab[CurrentLV].LV.GetNext(0)
		Goto Repeat
	If !Found
		guiFind.BackColor := 'Red'
}
guiFind_Edit_Change(*)
{
	guiFind.BackColor := ''
}
;}
;{ Gui Escape
gui_Close(GuiObj)	; same as Escape, but returns true so the Gui is hidden rather than destroyed
{
	gui_Escape(GuiObj)
	Return true
}
gui_Escape(GuiObj)
{
	Try
		If ControlGetFocus() = guiList.Edit.Rename.Hwnd
		{
			guiList.Edit.Rename.Visible := false
			Return
		}
	guiList.Opt("-Disabled"), GuiObj.Hide()
	If GuiObj != guiList
		guiList.Show()
}
;}
;{ Tab - Functions for managing tab buttons and their appearance.
Tab_Size()
{
	X := TabNames.Length + 1
	Loop (X - 1) ; Resizing - List Tab Buttons
	{
		guiList.Button.Tab[A_Index].XP := 1 - ((X + 1 - A_Index) / X)
		guiList.Button.Tab[A_Index].X := 18
		guiList.Button.Tab[A_Index].WidthP := 1 / X - 0.01
	}
	Loop (X := TabNames.Length) ; Resizing - Input Tab Buttons
	{
		guiInput.Button.Tab[A_Index].XP := (A_Index - 1) / X
		guiInput.Button.Tab[A_Index].WidthP := 1 / X
		guiInput.Button.Tab[A_Index].Y := 0
		guiInput.Button.Tab[A_Index].Cleanup := true
	}
}

Tab_Color()
{
	For Index, TabName in TabNames
		Try
			If Index = CurrentLV
			{
				guiList.Button.Tab[Index].Opt("+BackgroundLime"), guiList.Button.Tab[Index].Redraw()
				guiInput.Button.Tab[Index].Opt("+BackgroundLime"), guiInput.Button.Tab[Index].Redraw()
			}
			Else
			{
				guiList.Button.Tab[Index].Opt("+BackgroundDefault"), guiList.Button.Tab[Index].Redraw()
				guiInput.Button.Tab[Index].Opt("+BackgroundDefault"), guiInput.Button.Tab[Index].Redraw()
			}
}

Tab_Delete()
{
	Global CurrentLV
	guiList.Button.Tab[CurrentLV].Visible := false
	guiList.Tab[CurrentLV].LV.Visible := false
	guiList.Button.Tab.RemoveAt(CurrentLV)
	guiList.Tab.RemoveAt(CurrentLV)
	guiInput.Button.Tab[CurrentLV].Visible := false
	guiInput.Button.Tab.RemoveAt(CurrentLV)
	TabNames.RemoveAt(CurrentLV)
	Hotstrings.RemoveAt(CurrentLV)
	If CurrentLV > TabNames.Length
		CurrentLV := TabNames.Length
	Tab_Size(), GuiReSizer.Now(guiList), GuiReSizer.Now(guiInput)
	guiList_Button_Tab_Click(guiList.Button.Tab[CurrentLV], false)
}

Tab_Index(Query)
{
	For Index, TabName in TabNames
		If TabName = Query
			Return Index
}
;}
;}

;; FUNCTIONS
;{-----------------------------------------------
;
;{ Save/Load/Exit
Save_Hotstrings(FileName)
{
	For Index, Hotstrings_Tab in Hotstrings
	{
		String .= ";;; *** " TabNames[Index] " ***`n"
		Contexts := []
		For Key, Entry in Hotstrings_Tab
			If Entry.Context != "" and !HasValue(Contexts, Entry.Context)
				Contexts.Push(Entry.Context)
		For Context in Contexts	; context sensitive first, each turned on and off with #HotIf so the file runs independently
		{
			String .= "#HotIf " Context "`n"
			For Key, Entry in Hotstrings_Tab
				If Entry.Context = Context
					String .= HS_Line(Entry)
			String .= "#HotIf`n"
		}
		For Key, Entry in Hotstrings_Tab	; then hotstrings without context
			If Entry.Context = ""
				String .= HS_Line(Entry)
	}
	Try FileMove(FileName, FileName ".bak", true)
	Try FileAppend(SubStr(String, 1, -1), FileName, 'UTF-8')
}

HS_Line(Entry)
{
	If Entry.Options ~= 'X'
		Return ":" Entry.Options ":" Entry.Abbr "::`n{`n" Entry.Replace "`n}`n"
	Return ":" Entry.Options ":" Entry.Abbr "::" Escape_CC(Entry.Replace) "`n"
}

HasValue(Arr, Value)
{
	For Item in Arr
		If Item = Value
			Return true
	Return false
}

; Hotstring key in the Hotstrings maps: context sensitive and non-context hotstrings can share options and abbreviation
HS_Key(Options, Abbr, Context := "")
{
	Return Options ":" Abbr (Context = "" ? "" : "`n" Context)
}

Context_Check(Context)
{
	Return Trim(ExecScript('FileAppend((' Context ') ? 1 : 0, "*")'), " `t`r`n") = "1"
}

Context_Func(Context)	; the same function object must be used each time for a given context
{
	If !ContextFuncs.Has(Context)
		ContextFuncs[Context] := (*) => Context_Check(Context)
	Return ContextFuncs[Context]
}

HS_Create(Options, Abbr, Replace, Context := "")
{
	If Context != ""
		HotIf Context_Func(Context)
	Try
	{
		If Options ~= 'X'
			Hotstring(":" Options ":" Abbr, (*) => ExecScript(Replace), true)
		Else
			Hotstring(":" Options ":" Abbr, Replace, true)
	}
	Finally
		HotIf()
}

HS_Disable(Options, Abbr, Context := "")
{
	If Context != ""
		HotIf Context_Func(Context)
	Try
		Hotstring(":" Options ":" Abbr, , false)
	Catch	; variant does not exist, nothing to disable
		Return
	Finally
		HotIf()
}

Load_Hotstrings(FileName)
{
	Global CurrentLV, TabNames
	Try
		String := FileRead(FileName, 'UTF-8')
	Catch
		Return
	GetBlock := false, BraceCount := 0, BlockText := '', TabName := '', Context := '', Options := Abbr := Replace := ''
	Loop Parse, String, "`n", "`r"
	{
		If !GetBlock
		{
			If RegExMatch(A_LoopField, "\Q;;; *** \E(.*)\Q ***\E", &Header)
				TabName := Header[1], Context := ''
			If RegExMatch(A_LoopField, "i)^#HotIf\b\s*(.*)$", &HotIfMatch)
			{
				Context := Trim(HotIfMatch[1])	; plain #HotIf turns context off
				Continue
			}
		}
		If GetBlock = true
		{
			BlockText .= A_LoopField '`n'
			If A_LoopField = '{'
				BraceCount++
			Else If A_LoopField = '}'
				BraceCount--
			If !BraceCount
			{
				BlockText := Trim(BlockText, ' `n')		; remove stray spaces and newline outside braces
				BlockText := SubStr(BlockText, 2, -1)	; remove open and close { }
				BlockText := Trim(BlockText, ' `n')		; remove stray spaces and newline inside braces
				Replace := BlockText
				BlockText := ''
			}
			Else
				Continue
		}
		Else If RegExMatch(A_LoopField, "U)^:(?<Options>.*):(?<Abbr>.*)::(?<Replace>.*)$", &Match)
			Options := Match.Options, Abbr := Match.Abbr, Replace := Match.Replace
		Else
			Continue
		If Replace = ''
		{
			GetBlock := true
			Continue
		}
		GetBlock := false
		If !TabName
			CurrentLV := 1
		Else If !(CurrentLV := Tab_Index(TabName))
		{
			guiList_Button_Tab_Plus_Click(guiList.Button.Tab.Plus, TabName)
		}

		Key := HS_Key(Options, Abbr, Context)
		If !(Options ~= 'X')	; code (X) hotstrings are stored raw, their backtick escapes belong to the code
			Replace := Unescape_CC(Replace)
		If !Hotstrings[CurrentLV].Has(Key) or Hotstrings[CurrentLV][Key].Replace !== Replace
		{
			guiList.Tab[CurrentLV].LV.Add(, Options, Abbr, Replace_Display(Options, Replace), Context)
			Hotstrings[CurrentLV][Key] := { Options: Options, Abbr: Abbr, Replace: Replace, Context: Context }
			HS_Create(Options, Abbr, Replace, Context)
		}
	}
	Columns_Apply(guiList.Tab[CurrentLV].LV)
	guiList.Tab[CurrentLV].LV.ModifyCol(3, "Sort")
	guiList_Button_Tab_Click(guiList.Button.Tab[1], false)
	If Hotstrings.Length > 1 and !Hotstrings[1].Count
		Tab_Delete()
}

Columns_Apply(LV)
{
	Loop 4
	{
		Width := Settings.Columns.%"C" A_Index%
		LV.ModifyCol(A_Index, IsInteger(Width) and Width > 0 ? Width : "AutoHdr")
	}
}

Columns_Capture()	; LVM_GETCOLUMNWIDTH from the current tab's ListView
{
	LV := guiList.Tab[CurrentLV].LV
	Loop 4
	{
		Width := SendMessage(0x101D, A_Index - 1, 0, LV.Hwnd)
		If Width > 0
			Settings.Columns.%"C" A_Index% := Round(Width * 96 / A_ScreenDPI)	; ModifyCol scales by DPI, so save in 96 DPI units
	}
}

Save_Settings()
{
	Try FileMove(Settings.File.INI, Settings.File.INI ".bak", true)
	Columns_Capture()
	For GuiName, Pos in Settings.GuiPositions.OwnProps()
	{
		%GuiName%.GetPos(&X, &Y, &W, &H)
		Pos.X := X, Pos.Y := Y, Pos.Width := W, Pos.Height := H
	}
	For Section_Name, Section in Settings.OwnProps()
		For Setting_Name, Value in Section.OwnProps()
			If !IsObject(Value)
				IniWrite Value, Settings.File.INI, Section_Name, Setting_Name

	For Section_Name, Section in Settings.GuiPositions.OwnProps()
		For Setting_Name, Value in Section.OwnProps()
			; Gui.Move scales X and Y by DPI but not Width and Height, so only X and Y are saved in 96 DPI units
			IniWrite (Setting_Name = "X" or Setting_Name = "Y") ? Value * 96 / A_ScreenDPI : Value, Settings.File.INI, Section_Name, Setting_Name
}

Load_Settings()
{
	For Section_Name, Section in Settings.OwnProps()
		For Setting_Name, Value in Section.OwnProps()
			If !IsObject(Value)
				Try Settings.%Section_Name%.%Setting_Name% := IniRead(Settings.File.INI, Section_Name, Setting_Name)
	For Section_Name, Section in Settings.GuiPositions.OwnProps()
		For Setting_Name, Value in Section.OwnProps()
			Try Settings.GuiPositions.%Section_Name%.%Setting_Name% := IniRead(Settings.File.INI, Section_Name, Setting_Name)
}

OnExit_Save(*)
{
	If Settings.Save.HS
		Save_Hotstrings(Settings.File.HS)
	If Settings.Save.INI
		Save_Settings()
}
;}
;{ HTML Hotstrings
Clipboard_Html()	; raw HTML fragment from the "HTML Format" clipboard data, empty if there is none
{
	Format := DllCall("RegisterClipboardFormat", "Str", "HTML Format", "UInt")
	If !DllCall("IsClipboardFormatAvailable", "UInt", Format) or !DllCall("OpenClipboard", "Ptr", A_ScriptHwnd)
		Return ""
	Try
	{
		If !(hMem := DllCall("GetClipboardData", "UInt", Format, "Ptr")) or !(pData := DllCall("GlobalLock", "Ptr", hMem, "Ptr"))
			Return ""
		Try
		{
			Header := StrGet(pData, "UTF-8")	; offsets in the header are UTF-8 byte offsets into the data
			If RegExMatch(Header, "StartFragment:\s*(\d+)", &Start) and RegExMatch(Header, "EndFragment:\s*(\d+)", &End) and End[1] > Start[1]
				Return StrGet(pData + Start[1], End[1] - Start[1], "UTF-8")
			Return RegExReplace(Header, "s)^.*?(?=<)")	; no usable offsets, drop the header
		}
		Finally
			DllCall("GlobalUnlock", "Ptr", hMem)
	}
	Finally
		DllCall("CloseClipboard")
}

;{ HTML cleaning functions
Html_Clean(Html)	; tidy whitespace that HTML already collapses: blank lines, indentation, line breaks inside tags
{
	Html := StrReplace(StrReplace(Html, "`r`n", "`n"), "`r", "`n"), Out := "", Pos := 1
	; whitespace is significant in these, so they are copied unchanged
	While RegExMatch(Html, "is)<!--.*?-->|<(pre|textarea|script|style)\b.*?</\1\s*>", &M, Pos)
	{
		Out .= Html_CleanPart(SubStr(Html, Pos, M.Pos - Pos)) M[0]
		Pos := M.Pos + M.Len
	}
	Return Trim(Out Html_CleanPart(SubStr(Html, Pos)), "`n")
}

Html_CleanPart(Part)
{
	Out := "", Pos := 1
	While RegExMatch(Part, "<(?:`"[^`"]*`"|'[^']*'|[^>`"'])*>", &M, Pos)
	{
		Out .= RegExReplace(SubStr(Part, Pos, M.Pos - Pos), "\s*\n\s*", "`n") Html_CleanTag(M[0])
		Pos := M.Pos + M.Len
	}
	Return Out RegExReplace(SubStr(Part, Pos), "\s*\n\s*", "`n")
}

Html_CleanTag(Tag)	; whitespace and line breaks between attributes become one space, quoted values are untouched
{
	Out := "", Pos := 1
	While RegExMatch(Tag, "`"[^`"]*`"|'[^']*'|\s+", &M, Pos)
	{
		Out .= SubStr(Tag, Pos, M.Pos - Pos) (RegExMatch(M[0], "^\s") ? " " : M[0])
		Pos := M.Pos + M.Len
	}
	Return RegExReplace(Out SubStr(Tag, Pos), " (?=/?>$)")
}
;}

;{ HTML_Build - Builds an HTML hotstring from the given Text and Html content. Returns the code for the hotstring.
; An HTML hotstring is an X (code) hotstring whose first line is the ;HTML marker. The Text and Html are stored as quoted literals
; on lines 2 and 3 so they can be read back for editing; the rest is the clipboard code
HTML_Build(Text, Html)
{
	Code := ";HTML`nText := " HTML_Quote(Text) "`nHtml := " HTML_Quote(Html) "`n"
	Code .= "
	(
		Data := 'Version:0.9``nStartHTML:-1``nEndHTML:-1``nStartFragment:00074``nEndFragment:' Format('{:05u}', StrPut(Html, 'UTF-8') - 1 + 74) '``n' Html
		DllCall('OpenClipboard', 'Ptr', A_ScriptHwnd)
		DllCall('EmptyClipboard')
		hMem := DllCall('GlobalAlloc', 'UInt', 0x42, 'UPtr', StrPut(Data, 'UTF-8'), 'Ptr')
		StrPut(Data, DllCall('GlobalLock', 'Ptr', hMem, 'Ptr'), 'UTF-8')
		DllCall('GlobalUnlock', 'Ptr', hMem)
		DllCall('SetClipboardData', 'UInt', DllCall('RegisterClipboardFormat', 'Str', 'HTML Format', 'UInt'), 'Ptr', hMem)
		hMem := DllCall('GlobalAlloc', 'UInt', 0x42, 'UPtr', StrPut(Text, 'UTF-16') * 2, 'Ptr')
		StrPut(Text, DllCall('GlobalLock', 'Ptr', hMem, 'Ptr'), 'UTF-16')
		DllCall('GlobalUnlock', 'Ptr', hMem)
		DllCall('SetClipboardData', 'UInt', 13, 'Ptr', hMem)
		DllCall('CloseClipboard')
		Send '^v'
	)"
	Return Code
}

HTML_Parse(Replace, &Text, &Html)	; returns true and the Text and Html if Replace is an HTML hotstring
{
	Lines := StrSplit(Replace, "`n")
	If Lines.Length < 3 or Lines[1] != ";HTML" or SubStr(Lines[2], 1, 9) != "Text := '" or SubStr(Lines[3], 1, 9) != "Html := '"
		Return false
	Text := HTML_Unquote(SubStr(Lines[2], 9)), Html := HTML_Unquote(SubStr(Lines[3], 9))
	Return true
}

HTML_Quote(String)	; AutoHotkey single quoted string literal on one line
{
	String := StrReplace(StrReplace(String, "`r`n", "`n"), "`r", "`n")
	String := StrReplace(String, "``", "````")
	String := StrReplace(String, "'", "``'")
	String := StrReplace(String, "`n", "``n")
	String := StrReplace(String, "`t", "``t")
	Return "'" String "'"
}

HTML_Unquote(Literal)
{
	String := SubStr(Literal, 2, -1)
	String := RegExReplace(String, "(?<!``)((?:````)*)``n", "$1`n")	; an odd backtick before n is an escape, pairs before it are literal backticks
	String := RegExReplace(String, "(?<!``)((?:````)*)``t", "$1`t")
	Return RegExReplace(String, "``(.)", "$1")	; remaining escapes: `` and `'
}
;}

;{ Replace_Display - Returns the display text for the List View Replacement column, optionally parsing HTML hotstrings.
Replace_Display(Options, Replace)
{
	If Options ~= "X" and HTML_Parse(Replace, &Text, &Html)
		Return "[HTML] " Escape_CC(Text)
	Return Escape_CC(Replace)
}
;}
;}
;{ Escape / Unescape Control Characters
Escape_CC(String)	; Escape Control Characters
{
	String := StrReplace(String, "`n", "``n")
	String := StrReplace(String, "`t", "``t")
	String := StrReplace(String, "`b", "``b")
	Return String
}

Unescape_CC(String)	; Unescape Control Characters
{
	String := StrReplace(String, "``n", "`n")
	String := StrReplace(String, "``t", "`t")
	String := StrReplace(String, "``b", "`b")
	Return String
}
;}
;{ ExecScript
ExecScript(Script, Wait := true) ; execute dynamic AutoHotkey code
{
	shell := ComObject("WScript.Shell")
	exec := shell.Exec("AutoHotkey.exe /ErrorStdOut *")
	exec.StdIn.Write(Script)
	exec.StdIn.Close()
	If Wait
		Return exec.StdOut.ReadAll()
}
;}
;}

;; Library
;{-----------------------------------------------
;
#Include Hotstring Manager - Load - Library.ahk
; The above Loader contains path information for non-standard library locations. As a seperate file it makes updating this script simplier.
; If the below files are in a standard library location then the loader is not needed and the above #Include can be commented and the below can be uncommented.
; #Include GuiReSizer.ahk
; #Include GuiButtonIcon.ahk
;}
