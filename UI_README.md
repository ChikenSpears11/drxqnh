# DRXQNH UI Library

Standalone Roblox client UI extracted from DRXQNH. Preserves the dark panels, purple headers, horizontal tabs, collapsible sections, controls and animations. Includes no farming logic or username gate.

## Quick start

```lua
local ui = loadstring(game:HttpGet("https://raw.githubusercontent.com/ChikenSpears11/drxqnh/main/UILibrary.lua"))()
local tab = ui:CreateTab({ Name = "Home", Icon = 4483362458 })
tab:CreateButton({ Name = "Hello", Callback = function() print("Hello!") end })
```

Calling CreateTab directly creates a default window. For a title, dimensions, keybind, optional saving, or separate windows, use Library:CreateWindow(options); see [UIExample.lua](UIExample.lua).

The loadstring loader requires a client environment providing loadstring and game:HttpGet. In Roblox Studio, place UILibrary.lua's contents in a ModuleScript and require it from a LocalScript; optionally pass Parent = Players.LocalPlayer.PlayerGui.

## Window options

| Option | Default | Meaning |
| --- | --- | --- |
| Name | DRXQNH | Window title |
| GuiName | DRXQNHUILibrary | ScreenGui name |
| Width / Height | 700 / 510 | Maximum size, fitted to viewport |
| ToggleUIKeybind | K | Key name or Enum.KeyCode; ignored while typing |
| Parent | Automatic | Optional GUI parent |
| ConfigurationSaving | Disabled | { Enabled = true, FolderName = "MyScript", FileName = "Settings" } |

Drag the title bar to move the window. Press the toggle key to hide/show it.

## Methods

- ui:CreateTab("Home", 4483362458) or ui:CreateTab({ Name = "Home", Icon = "rbxassetid://4483362458" }). Icons are optional Roblox image asset IDs or image content strings, not named icon packs.
- tab:Select() selects the tab.
- tab:CreateSection("Section", expanded) starts a section. Expanded defaults to true. Subsequent tab:Create... calls add controls to this section; a General section is created automatically when needed.
- tab:CreateButton({ Name, Callback }) invokes Callback() on click.
- tab:CreateToggle({ Name, Flag, CurrentValue, Callback }) invokes Callback(boolean).
- tab:CreateSlider({ Name, Flag, Range = { min, max }, Increment, CurrentValue, Suffix, Callback }) invokes Callback(number).
- tab:CreateDropdown({ Name, Flag, Options, CurrentOption, MultipleOptions, Callback }) invokes Callback(array), including for single selection. Clicking a selected option deselects it.
- tab:CreateInput({ Name, Flag, CurrentValue, PlaceholderText, Callback }) invokes Callback(string) when focus leaves the input.
- tab:CreateParagraph({ Title, Content }) displays text.
- ui:SetVisible(boolean) hides/shows a window.
- ui:Destroy() disconnects its listeners, cancels tweens and removes the window. Library:Destroy() destroys the most recently created/default window; retain window handles to destroy other windows.

Toggle, slider, dropdown and input controls return a handle with :Set(value), which updates the control and calls its callback. Dropdown handles also provide :Refresh(options), retaining valid selected options without firing the callback. Paragraph handles provide :Set("content") or :Set({ Title = "...", Content = "..." }).

Flags default to the control Name and must be unique within a window. Supply explicit Flags when reusing names. Creation applies defaults without firing callbacks; initialize your script state accordingly.

## Optional configuration

Enable ConfigurationSaving and call ui:LoadConfiguration() **after creating all controls**. It applies saved values through their callbacks and returns true on success, false for unavailable/invalid configuration. Changes save after a short debounce. File APIs (readfile/writefile, and folder helpers when needed) must be provided by the host. Use distinct folder/file names for independent scripts or windows. No files are written by default.

## Validation

The library and example compile with Luau. A mock Roblox smoke test covers creation, tab icons/selection, control values/callbacks, independent windows, configuration loading and cleanup. Actual Roblox rendering and input still need an in-game check.
