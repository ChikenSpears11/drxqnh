-- Run in a client environment that supports loadstring and game:HttpGet.
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/ChikenSpears11/drxqnh/main/UILibrary.lua"))()
local ui = Library:CreateWindow({
    Name = "My Script",
    ToggleUIKeybind = "K",
    ConfigurationSaving = {
        Enabled = false, -- Enable only when your environment provides file APIs.
        FolderName = "MyScript",
        FileName = "Settings"
    }
})

local home = ui:CreateTab({ Name = "Home", Icon = 4483362458 })
local settings = ui:CreateTab("Settings", "rbxassetid://4483362458")

home:CreateSection("Welcome")
local info = home:CreateParagraph({ Title = "My UI", Content = "Same DRXQNH style, ready for your own script." })
home:CreateButton({
    Name = "Say hello",
    Callback = function() info:Set({ Content = "Hello!" }) end
})
home:CreateToggle({
    Name = "Enabled", Flag = "FeatureEnabled", CurrentValue = false,
    Callback = function(value) print("Enabled:", value) end
})
home:CreateSlider({
    Name = "Amount", Flag = "Amount", Range = { 0, 100 },
    Increment = 5, CurrentValue = 25, Suffix = "%",
    Callback = function(value) print("Amount:", value) end
})
home:CreateDropdown({
    Name = "Mode", Flag = "Mode", Options = { "Easy", "Normal", "Hard" },
    CurrentOption = { "Normal" }, MultipleOptions = false,
    Callback = function(selected) print("Mode:", selected[1]) end
})
settings:CreateSection("Preferences")
settings:CreateInput({
    Name = "Display name", Flag = "DisplayName", CurrentValue = "",
    PlaceholderText = "Enter a name",
    Callback = function(value) print("Name:", value) end
})
settings:CreateDropdown({
    Name = "Extras", Flag = "Extras", Options = { "Music", "Effects", "Hints" },
    CurrentOption = { "Hints" }, MultipleOptions = true,
    Callback = function(selected) print(table.concat(selected, ", ")) end
})
settings:CreateSection("Advanced", false) -- Start collapsed.
settings:CreateButton({ Name = "Return home", Callback = function() home:Select() end })
settings:CreateButton({ Name = "Destroy UI", Callback = function() ui:Destroy() end })

-- Call after all controls exist. Returns false if saving is disabled/no file exists.
ui:LoadConfiguration()
