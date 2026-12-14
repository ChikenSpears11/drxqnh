-- DRXQNH UI Library
-- Extracted from ChikenSpears11/drxqnh/DRXQNH. UI only.
-- Usage and all controls: UIExample.lua and UI_README.md in this repository.
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
assert(player, "DRXQNH UI must run on the client")

local function newWindow(settings)
local drxTheme = {
    purple = Color3.fromRGB(56, 16, 120),
    purpleHover = Color3.fromRGB(76, 37, 143),
    window = Color3.fromRGB(25, 25, 25),
    section = Color3.fromRGB(34, 34, 34),
    input = Color3.fromRGB(41, 41, 41),
    inputHover = Color3.fromRGB(51, 48, 57),
    text = Color3.fromRGB(255, 255, 255),
    font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold),
    bodyFont = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Medium),
    muted = Color3.fromRGB(212, 205, 223),
    panelRadius = UDim.new(0, 14),
    radius = UDim.new(0, 10),
    gap = 8,
    headerHeight = 36,
    titleHeight = 38,
    bodyTextSize = 15,
    titleTextSize = 20,
    scrollThickness = 4,
    tween = TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
}
local DRXQNHUI = { flags = {}, flagValues = {}, widgets = {}, tabs = {}, connections = {}, loaded = true }

local function drxMake(className, properties, parent)
    local object = Instance.new(className)
    for property, value in pairs(properties) do
        object[property] = value
    end
    object.Parent = parent
    return object
end

local function drxListen(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(DRXQNHUI.connections, connection)
    return connection
end

local function drxRound(parent, radius)
    drxMake("UICorner", { CornerRadius = radius or drxTheme.radius }, parent)
end

local drxActiveTweens = setmetatable({}, { __mode = "k" })

local function drxAnimate(object, properties, duration)
    if not object or not object.Parent then return end
    local previous = drxActiveTweens[object]
    if previous then previous:Cancel() end
    local tween = TweenService:Create(object, duration and TweenInfo.new(duration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out) or drxTheme.tween, properties)
    drxActiveTweens[object] = tween
    tween.Completed:Once(function()
        if drxActiveTweens[object] == tween then drxActiveTweens[object] = nil end
    end)
    tween:Play()
    return tween
end

local function drxRelayoutSection(section, animate)
    if not section or not section.contentLayout then return end
    section.contentHeight = section.contentLayout.AbsoluteContentSize.Y + 10
    local targetContent = section.expanded and section.contentHeight or 0
    local targetHolder = drxTheme.headerHeight + (section.expanded and section.contentHeight + 4 or 0)
    local sameTarget = section.targetContent == targetContent and section.targetHolder == targetHolder
    if not animate and sameTarget and section.animating then return end
    section.targetContent = targetContent
    section.targetHolder = targetHolder
    if animate or section.animating then
        section.tweenVersion = (section.tweenVersion or 0) + 1
        local version = section.tweenVersion
        section.animating = true
        section.contentTween = drxAnimate(section.content, { Size = UDim2.new(1, 0, 0, targetContent) })
        section.holderTween = drxAnimate(section.holder, { Size = UDim2.new(1, -8, 0, targetHolder) })
        local holderTween = section.holderTween
        if holderTween then
            holderTween.Completed:Once(function()
                if section.tweenVersion == version and section.holderTween == holderTween then section.animating = false end
            end)
        end
    else
        section.content.Size = UDim2.new(1, 0, 0, targetContent)
        section.holder.Size = UDim2.new(1, -8, 0, targetHolder)
    end
end

local function drxRefreshTabCanvas(tab)
    if tab and tab.scroll and tab.layout then
        tab.scroll.CanvasSize = UDim2.fromOffset(0, tab.layout.AbsoluteContentSize.Y + 8)
    end
end

local function drxSaveConfiguration()
    if not DRXQNHUI.loaded or not DRXQNHUI.saveEnabled or DRXQNHUI.saveQueued then return end
    DRXQNHUI.saveQueued = true
    task.delay(0.45, function()
        DRXQNHUI.saveQueued = false
        if DRXQNHUI.destroyed then return end
        pcall(function()
            if type(writefile) ~= "function" then return end
            if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(DRXQNHUI.folder) then
                makefolder(DRXQNHUI.folder)
            end
            writefile(DRXQNHUI.path, HttpService:JSONEncode(DRXQNHUI.flagValues or {}))
        end)
    end)
end

local function drxTrackValue(flag, value)
    if not flag then return end
    DRXQNHUI.flagValues = DRXQNHUI.flagValues or {}
    DRXQNHUI.flagValues[flag] = value
    drxSaveConfiguration()
end

local function drxAddControl(tab, name, height)
    if not tab.currentSection then tab:CreateSection("General") end
    local frame = drxMake("Frame", {
        Name = "Control_" .. tostring(name or "Item"),
        Size = UDim2.new(1, -12, 0, height),
        BackgroundColor3 = drxTheme.input,
        BorderSizePixel = 0
    }, tab.currentSection.content)
    frame.LayoutOrder = #tab.currentSection.content:GetChildren()
    drxRound(frame)
    return frame
end

local function drxText(parent, text, size, position, dimensions, align)
    return drxMake("TextLabel", {
        Text = tostring(text or ""),
        Size = dimensions or UDim2.new(1, -20, 1, 0),
        Position = position or UDim2.fromOffset(10, 0),
        BackgroundTransparency = 1,
        FontFace = drxTheme.font,
        TextSize = size or drxTheme.bodyTextSize,
        TextColor3 = drxTheme.text,
        TextXAlignment = align or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = true
    }, parent)
end

local function drxNormalizeChoice(value)
    if type(value) == "table" then return value end
    if value == nil then return {} end
    return { value }
end

local function drxSetToggle(control, value, fireCallback)
    control.Value = value == true
    local color = control.Value and drxTheme.purple or drxTheme.section
    local position = control.Value and UDim2.new(1, -21, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
    if fireCallback and DRXQNHUI.loaded then
        drxAnimate(control.track, { BackgroundColor3 = color }, 0.2)
        drxAnimate(control.knob, { Position = position }, 0.2)
    else
        control.track.BackgroundColor3 = color
        control.knob.Position = position
    end
    drxTrackValue(control.Flag, control.Value)
    if fireCallback and type(control.Callback) == "function" then pcall(control.Callback, control.Value) end
end

local function drxCreateToggle(tab, settings)
    local item = drxAddControl(tab, settings.Name, 44)
    drxText(item, settings.Name, 15, UDim2.fromOffset(12, 0), UDim2.new(1, -78, 1, 0))
    local track = drxMake("TextButton", {
        Size = UDim2.fromOffset(42, 24), Position = UDim2.new(1, -54, 0.5, -12),
        BackgroundColor3 = drxTheme.section, BorderSizePixel = 0,
        Text = "", AutoButtonColor = false
    }, item)
    drxRound(track, UDim.new(1, 0))
    local knob = drxMake("Frame", {
        Size = UDim2.fromOffset(18, 18), Position = UDim2.new(0, 3, 0.5, -9),
        BackgroundColor3 = drxTheme.text, BorderSizePixel = 0
    }, track)
    drxRound(knob, UDim.new(1, 0))
    local control = { Value = settings.CurrentValue == true, Flag = settings.Flag or settings.Name, Callback = settings.Callback, track = track, knob = knob }
    function control:Set(value) drxSetToggle(control, value, true) end
    assert(not DRXQNHUI.flags[control.Flag], "Duplicate control Flag: " .. tostring(control.Flag))
    DRXQNHUI.flags[control.Flag] = control
    drxSetToggle(control, control.Value, false)
    drxListen(track.MouseButton1Click, function() control:Set(not control.Value) end)
    drxListen(track.MouseEnter, function() if not control.Value then drxAnimate(track, { BackgroundColor3 = drxTheme.inputHover }, 0.15) end end)
    drxListen(track.MouseLeave, function() if not control.Value then drxAnimate(track, { BackgroundColor3 = drxTheme.section }, 0.15) end end)
    return control
end

local function drxSetSlider(control, value, fireCallback)
    local low, high = control.Range[1], control.Range[2]
    value = math.clamp(tonumber(value) or low, low, high)
    local step = math.max(tonumber(control.Increment) or 1, 0.000001)
    value = math.clamp(low + math.floor((value - low) / step + 0.5) * step, low, high)
    control.Value = value
    control.valueLabel.Text = tostring(value) .. tostring(control.Suffix or "")
    control.visualFraction = high == low and 0 or (value - low) / (high - low)
    control.fill.Size = UDim2.new(control.visualFraction, 0, 1, 0)
    if control.thumb then control.thumb.Position = UDim2.new(control.visualFraction, 0, 0.5, 0) end
    drxTrackValue(control.Flag, value)
    if fireCallback and type(control.Callback) == "function" then pcall(control.Callback, value) end
end

local function drxCreateSlider(tab, settings)
    local range = settings.Range or { 0, 100 }
    assert(type(range[1]) == "number" and type(range[2]) == "number" and range[1] <= range[2], "Range must be { min, max }")
    local item = drxAddControl(tab, settings.Name, 64)
    drxText(item, settings.Name, 15, UDim2.fromOffset(12, 2), UDim2.new(1, -115, 0, 27))
    local valueLabel = drxText(item, "", 14, UDim2.new(1, -105, 0, 2), UDim2.fromOffset(92, 27), Enum.TextXAlignment.Right)
    local track = drxMake("TextButton", {
        Size = UDim2.new(1, -24, 0, 12), Position = UDim2.fromOffset(12, 41),
        BackgroundColor3 = drxTheme.section, BorderSizePixel = 0,
        Text = "", AutoButtonColor = false
    }, item)
    drxRound(track, UDim.new(1, 0))
    local fill = drxMake("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = drxTheme.purple, BorderSizePixel = 0 }, track)
    drxRound(fill, UDim.new(1, 0))
    local thumb = drxMake("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = drxTheme.text, BorderSizePixel = 0, ZIndex = 3 }, track)
    drxRound(thumb, UDim.new(1, 0))
    local control = { Range = settings.Range or { 0, 100 }, Increment = settings.Increment or 1, Suffix = settings.Suffix, Flag = settings.Flag or settings.Name, Callback = settings.Callback, valueLabel = valueLabel, fill = fill, thumb = thumb }
    function control:Set(value) drxSetSlider(control, value, true) end
    DRXQNHUI.flags[control.Flag] = control
    drxSetSlider(control, settings.CurrentValue, false)
    local function updateAt(input)
        local width = math.max(track.AbsoluteSize.X, 1)
        local fraction = math.clamp((input.Position.X - track.AbsolutePosition.X) / width, 0, 1)
        local rawValue = control.Range[1] + fraction * (control.Range[2] - control.Range[1])
        local step = math.max(tonumber(control.Increment) or 1, 0.000001)
        local rounded = math.clamp(control.Range[1] + math.floor((rawValue - control.Range[1]) / step + 0.5) * step, control.Range[1], control.Range[2])
        if control.Value ~= rounded then control:Set(rawValue) end
        -- Keep the thumb and fill under the pointer; only the saved value and
        -- callback use the nearest configured step.
        control.fill.Size = UDim2.new(fraction, 0, 1, 0)
        control.thumb.Position = UDim2.new(fraction, 0, 0.5, 0)
    end
    local dragging = false
    drxListen(track.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            drxAnimate(thumb, { Size = UDim2.fromOffset(20, 20) }, 0.12)
            updateAt(input)
        end
    end)
    drxListen(UserInputService.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then updateAt(input) end
    end)
    drxListen(UserInputService.InputEnded, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            drxAnimate(thumb, { Size = UDim2.fromOffset(16, 16) }, 0.18)
            control.fill.Size = UDim2.new(control.visualFraction, 0, 1, 0)
            control.thumb.Position = UDim2.new(control.visualFraction, 0, 0.5, 0)
        end
    end)
    return control
end

local function drxSetDropdown(control, selection, fireCallback)
    local choices = drxNormalizeChoice(selection)
    local valid = {}
    for _, option in ipairs(control.Options) do
        for _, picked in ipairs(choices) do
            if picked == option then table.insert(valid, option); break end
        end
    end
    if not control.MultipleOptions and #valid > 1 then valid = { valid[1] } end
    control.Selection = valid
    control.valueLabel.Text = #valid > 0 and table.concat(valid, ", ") or "Select..."
    drxTrackValue(control.Flag, valid)
    if fireCallback and type(control.Callback) == "function" then pcall(control.Callback, valid) end
    if control.renderOptions then control:renderOptions() end
end

local function drxCreateDropdown(tab, settings)
    local item = drxAddControl(tab, settings.Name, 42)
    local control = { Options = settings.Options or {}, MultipleOptions = settings.MultipleOptions == true, Flag = settings.Flag or settings.Name, Callback = settings.Callback, Selection = {} }
    local head = drxMake("TextButton", {
        Size = UDim2.new(1, -8, 0, 38), Position = UDim2.fromOffset(4, 2),
        BackgroundColor3 = drxTheme.section, BorderSizePixel = 0,
        Text = "", AutoButtonColor = false
    }, item)
    drxRound(head)
    drxText(head, settings.Name, 15, UDim2.fromOffset(10, 0), UDim2.new(0.42, -10, 1, 0))
    local valueLabel = drxText(head, "Select...", 14, UDim2.new(0.42, 0, 0, 0), UDim2.new(0.58, -26, 1, 0), Enum.TextXAlignment.Right)
    -- Draw the chevron from UI frames. The font renders the old glyph as a box.
    local arrow = drxMake("Frame", { Name = "Arrow", Size = UDim2.fromOffset(18, 18), Position = UDim2.new(1, -26, 0.5, -9), BackgroundTransparency = 1 }, head)
    for _, segment in ipairs({ {6, 9, 45}, {12, 9, -45} }) do
        local line = drxMake("Frame", { Size = UDim2.fromOffset(10, 2), Position = UDim2.fromOffset(segment[1], segment[2]), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = segment[3], BackgroundColor3 = drxTheme.text, BorderSizePixel = 0 }, arrow)
        drxRound(line, UDim.new(1, 0))
    end
    local optionsFrame = drxMake("ScrollingFrame", { Position = UDim2.fromOffset(4, 42), Size = UDim2.new(1, -8, 0, 0), BackgroundTransparency = 1, Visible = false, ClipsDescendants = true, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = drxTheme.purple, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.fromOffset(0, 0) }, item)
    local optionsLayout = drxMake("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, optionsFrame)
    control.valueLabel = valueLabel
    control.renderedOptions = {}
    control.optionButtons = {}
    control.renderOptions = function(self)
        local rebuild = #self.Options ~= #self.renderedOptions
        if not rebuild then
            for index, option in ipairs(self.Options) do
                if option ~= self.renderedOptions[index] then rebuild = true; break end
            end
        end
        if rebuild then
            for _, child in ipairs(optionsFrame:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end
            self.optionButtons = {}
            for index, option in ipairs(self.Options) do
                local button = drxMake("TextButton", {
                    Name = "Option", LayoutOrder = index, Size = UDim2.new(1, 0, 0, 30),
                    BackgroundColor3 = drxTheme.input, BorderSizePixel = 0, Text = tostring(option),
                    FontFace = drxTheme.font, TextSize = 14, TextColor3 = drxTheme.text,
                    TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false
                }, optionsFrame)
                drxRound(button)
                drxMake("UIPadding", { PaddingLeft = UDim.new(0, 10) }, button)
                self.optionButtons[index] = button
                drxListen(button.MouseEnter, function() drxAnimate(button, { BackgroundColor3 = drxTheme.purpleHover }, 0.14) end)
                drxListen(button.MouseLeave, function()
                    drxAnimate(button, { BackgroundColor3 = table.find(self.Selection, option) and drxTheme.purple or drxTheme.input }, 0.14)
                end)
                drxListen(button.MouseButton1Click, function()
                    local nextSelection = table.clone(self.Selection)
                    local found = table.find(nextSelection, option)
                    if found then table.remove(nextSelection, found)
                    elseif self.MultipleOptions then table.insert(nextSelection, option)
                    else nextSelection = { option } end
                    drxSetDropdown(self, nextSelection, true)
                end)
            end
            self.renderedOptions = table.clone(self.Options)
        end
        for index, button in ipairs(self.optionButtons) do
            local color = table.find(self.Selection, self.Options[index]) and drxTheme.purple or drxTheme.input
            if DRXQNHUI.loaded and button.BackgroundColor3 ~= color then
                drxAnimate(button, { BackgroundColor3 = color }, 0.16)
            else
                button.BackgroundColor3 = color
            end
        end
        local expanded = optionsFrame.Visible
        local fullHeight = optionsLayout.AbsoluteContentSize.Y + 4
        local height = expanded and math.min(180, fullHeight) or 0
        item.Size = UDim2.new(1, -12, 0, 42 + height)
        optionsFrame.Size = UDim2.new(1, 0, 0, height)
        optionsFrame.CanvasSize = UDim2.fromOffset(0, fullHeight)
    end
    drxListen(optionsLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function() control:renderOptions() end)
    function control:Set(value) drxSetDropdown(control, value, true) end
    function control:Refresh(options)
        self.Options = options or {}
        local retained = {}
        for _, picked in ipairs(self.Selection) do if table.find(self.Options, picked) then table.insert(retained, picked) end end
        drxSetDropdown(self, retained, false)
    end
    DRXQNHUI.flags[control.Flag] = control
    drxListen(head.MouseButton1Click, function()
        optionsFrame.Visible = not optionsFrame.Visible
        drxAnimate(arrow, { Rotation = optionsFrame.Visible and 180 or 0 }, 0.2)
        drxAnimate(head, { BackgroundColor3 = optionsFrame.Visible and drxTheme.inputHover or drxTheme.section }, 0.2)
        control:renderOptions()
    end)
    drxSetDropdown(control, settings.CurrentOption, false)
    return control
end

local function drxCreateInput(tab, settings)
    local item = drxAddControl(tab, settings.Name, 74)
    drxText(item, settings.Name, 15, UDim2.fromOffset(12, 1), UDim2.new(1, -24, 0, 26))
    local box = drxMake("TextBox", {
        Size = UDim2.new(1, -20, 0, 36), Position = UDim2.fromOffset(10, 32),
        BackgroundColor3 = drxTheme.section, BorderSizePixel = 0,
        Text = tostring(settings.CurrentValue or ""), PlaceholderText = settings.PlaceholderText or "",
        ClearTextOnFocus = false, FontFace = drxTheme.font, TextSize = 14,
        TextColor3 = drxTheme.text, PlaceholderColor3 = Color3.fromRGB(175, 175, 175),
        TextXAlignment = Enum.TextXAlignment.Left
    }, item)
    drxRound(box)
    drxListen(box.Focused, function() drxAnimate(box, { BackgroundColor3 = drxTheme.inputHover }, 0.18) end)
    drxListen(box.FocusLost, function() drxAnimate(box, { BackgroundColor3 = drxTheme.section }, 0.18) end)
    local control = { Value = box.Text, Flag = settings.Flag or settings.Name, Callback = settings.Callback, box = box }
    function control:Set(value)
        self.Value = tostring(value or "")
        box.Text = self.Value
        drxTrackValue(self.Flag, self.Value)
        if type(self.Callback) == "function" then pcall(self.Callback, self.Value) end
    end
    DRXQNHUI.flags[control.Flag] = control
    drxTrackValue(control.Flag, control.Value)
    drxListen(box.FocusLost, function(enterPressed)
        control.Value = box.Text
        drxTrackValue(control.Flag, control.Value)
        if type(control.Callback) == "function" then pcall(control.Callback, control.Value) end
    end)
    return control
end

local function drxCreateButton(tab, settings)
    local item = drxAddControl(tab, settings.Name, 42)
    local button = drxMake("TextButton", {
        Size = UDim2.new(1, -8, 0, 36), Position = UDim2.fromOffset(4, 3),
        BackgroundColor3 = drxTheme.purple, BorderSizePixel = 0,
        Text = settings.Name or "Button", FontFace = drxTheme.font,
        TextSize = 15, TextColor3 = drxTheme.text, AutoButtonColor = false
    }, item)
    drxRound(button)
    drxListen(button.MouseEnter, function() drxAnimate(button, { BackgroundColor3 = drxTheme.purpleHover }, 0.16) end)
    drxListen(button.MouseLeave, function() drxAnimate(button, { BackgroundColor3 = drxTheme.purple }, 0.16) end)
    drxListen(button.MouseButton1Down, function() drxAnimate(button, { BackgroundColor3 = drxTheme.section }, 0.1) end)
    drxListen(button.MouseButton1Up, function() drxAnimate(button, { BackgroundColor3 = drxTheme.purpleHover }, 0.16) end)
    drxListen(button.MouseButton1Click, function() if type(settings.Callback) == "function" then pcall(settings.Callback) end end)
    return { Button = button }
end

local function drxCreateParagraph(tab, settings)
    local item = drxAddControl(tab, settings.Title or "", 54)
    item.AutomaticSize = Enum.AutomaticSize.Y
    item.Size = UDim2.new(1, -12, 0, 54)
    local layout = drxMake("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, item)
    drxMake("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7) }, item)
    local sectionTitle = tab.currentSection and tab.currentSection.holder.Name or nil
    local repeatedTitle = settings.Title == sectionTitle
    local titleLabel = drxMake("TextLabel", {
        LayoutOrder = 1, Size = UDim2.new(1, 0, 0, settings.Title and not repeatedTitle and 20 or 0),
        AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        Text = repeatedTitle and "" or (settings.Title or ""), Visible = not repeatedTitle, FontFace = drxTheme.font, TextSize = 15,
        TextColor3 = drxTheme.text, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true
    }, item)
    local contentLabel = drxMake("TextLabel", {
        LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, Text = settings.Content or "",
        FontFace = drxTheme.bodyFont, TextSize = 15, TextColor3 = drxTheme.muted,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true
    }, item)
    local control = { Title = titleLabel, Content = contentLabel, Holder = item, SectionTitle = sectionTitle }
    function control:Set(value)
        if type(value) == "table" then
            if value.Title ~= nil then
                titleLabel.Visible = value.Title ~= "" and value.Title ~= sectionTitle
                titleLabel.Text = titleLabel.Visible and tostring(value.Title) or ""
            end
            if value.Content ~= nil then contentLabel.Text = tostring(value.Content) end
        else contentLabel.Text = tostring(value or "") end
    end
    table.insert(DRXQNHUI.widgets, control)
    return control
end

local function drxCreateSection(tab, name, expanded)
    local holder = drxMake("Frame", { Name = tostring(name), Size = UDim2.new(1, -8, 0, drxTheme.headerHeight + 4), BackgroundTransparency = 1, BorderSizePixel = 0 }, tab.scroll)
    holder.LayoutOrder = #tab.scroll:GetChildren()
    local header = drxMake("TextButton", {
        Name = "Header", Size = UDim2.new(1, 0, 0, drxTheme.headerHeight),
        BackgroundColor3 = drxTheme.purple, BorderSizePixel = 0,
        Text = "  " .. tostring(name), FontFace = drxTheme.font,
        TextSize = 15, TextColor3 = drxTheme.text,
        TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false
    }, holder)
    drxRound(header)
    local keepOpen = expanded ~= false
    local arrow = drxMake("Frame", { Name = "Arrow", Size = UDim2.fromOffset(18, 18), Position = UDim2.new(1, -28, 0.5, -9), BackgroundTransparency = 1, Rotation = keepOpen and 0 or -90 }, header)
    for _, segment in ipairs({ {6, 9, 45}, {12, 9, -45} }) do
        local line = drxMake("Frame", { Size = UDim2.fromOffset(10, 2), Position = UDim2.fromOffset(segment[1], segment[2]), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = segment[3], BackgroundColor3 = drxTheme.text, BorderSizePixel = 0 }, arrow)
        drxRound(line, UDim.new(1, 0))
    end
    local content = drxMake("Frame", { Name = "Content", Position = UDim2.fromOffset(0, drxTheme.headerHeight + 4), Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = drxTheme.section, BorderSizePixel = 0, ClipsDescendants = true, Visible = keepOpen }, holder)
    drxRound(content)
    local layout = drxMake("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, content)
    drxMake("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, content)
    local section = { holder = holder, content = content, contentLayout = layout, expanded = keepOpen, contentHeight = 10 }
    tab.currentSection = section
    drxListen(layout:GetPropertyChangedSignal("AbsoluteContentSize"), function() drxRelayoutSection(section); drxRefreshTabCanvas(tab) end)
    drxListen(header.MouseButton1Click, function()
        section.expanded = not section.expanded
        content.Visible = true
        drxAnimate(arrow, { Rotation = section.expanded and 0 or -90 })
        drxRelayoutSection(section, true)
        task.delay(drxTheme.tween.Time, function() if not section.expanded and content.Parent then content.Visible = false end end)
    end)
    drxListen(header.MouseEnter, function() drxAnimate(header, { BackgroundColor3 = drxTheme.purpleHover }, 0.16) end)
    drxListen(header.MouseLeave, function() drxAnimate(header, { BackgroundColor3 = drxTheme.purple }, 0.16) end)
    drxRefreshTabCanvas(tab)
    return section
end

function DRXQNHUI:_Initialize(settings)
    self.saveEnabled = settings.ConfigurationSaving and settings.ConfigurationSaving.Enabled == true
    self.toggleKey = settings.ToggleUIKeybind or Enum.KeyCode.K
    if type(self.toggleKey) == "string" then self.toggleKey = Enum.KeyCode[self.toggleKey] end
    self.width = settings.Width or 700
    self.height = settings.Height or 510
    self.folder = (settings.ConfigurationSaving and settings.ConfigurationSaving.FolderName) or "DRXQNHUI"
    self.path = self.folder .. "/" .. ((settings.ConfigurationSaving and settings.ConfigurationSaving.FileName) or "Settings") .. ".json"
    self.gui = drxMake("ScreenGui", { Name = settings.GuiName or "DRXQNHUILibrary", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 300, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
    local guiParent = settings.Parent
    if not guiParent and typeof(gethui) == "function" then pcall(function() guiParent = gethui() end) end
    guiParent = guiParent or game:GetService("CoreGui")
    local parented = pcall(function() self.gui.Parent = guiParent end)
    if not parented then self.gui.Parent = player:WaitForChild("PlayerGui") end
    self.panel = drxMake("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(700, 510), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = drxTheme.window, BorderSizePixel = 0 }, self.gui)
    drxRound(self.panel, drxTheme.panelRadius)
    self.scale = drxMake("UIScale", { Scale = 0.985 }, self.panel)
    drxAnimate(self.scale, { Scale = 1 })
    self.titleBar = drxMake("Frame", { Size = UDim2.new(1, 0, 0, drxTheme.titleHeight), BackgroundColor3 = drxTheme.purple, BorderSizePixel = 0 }, self.panel)
    self.titleBar.Active = true
    drxRound(self.titleBar)
    drxText(self.titleBar, settings.Name or "DRXQNH", 18, UDim2.fromOffset(14, 0), UDim2.new(1, -28, 1, 0))
    self.tabHighlightHost = drxMake("Frame", { Name = "TabHighlightHost", Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, drxTheme.titleHeight + 4), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 1 }, self.panel)
    self.tabSelection = drxMake("Frame", { Name = "SelectedTab", Size = UDim2.fromOffset(0, 30), BackgroundColor3 = drxTheme.purple, BorderSizePixel = 0, Visible = false, ZIndex = 2 }, self.tabHighlightHost)
    drxRound(self.tabSelection)
    self.tabStrip = drxMake("ScrollingFrame", { Name = "Tabs", Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, drxTheme.titleHeight + 4), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.fromOffset(0, 0), ZIndex = 2 }, self.panel)
    self.tabButtons = drxMake("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, self.tabStrip)
    drxListen(self.tabButtons:GetPropertyChangedSignal("AbsoluteContentSize"), function() self.tabStrip.CanvasSize = UDim2.fromOffset(self.tabButtons.AbsoluteContentSize.X + 8, 0) end)
    self.body = drxMake("Frame", { Name = "Body", Size = UDim2.new(1, -16, 1, -(drxTheme.titleHeight + 48)), Position = UDim2.fromOffset(8, drxTheme.titleHeight + 42), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true }, self.panel)
    self.bodyLayout = nil
    self.updateTabSelection = function(animate)
        local active = self.activeTab
        if not active or not active.button or not active.button.Parent then return end
        local x = active.button.AbsolutePosition.X - self.tabStrip.AbsolutePosition.X
        local pos = UDim2.fromOffset(x, 0)
        local size = UDim2.fromOffset(active.button.AbsoluteSize.X, active.button.AbsoluteSize.Y)
        if animate and self.tabSelection.Visible then
            if self.tabSelectionTween then self.tabSelectionTween:Cancel() end
            self.tabSelectionTween = drxAnimate(self.tabSelection, { Position = pos, Size = size }, 0.25)
        else
            if self.tabSelectionTween then self.tabSelectionTween:Cancel(); self.tabSelectionTween = nil end
            self.tabSelection.Position = pos
            self.tabSelection.Size = size
        end
        self.tabSelection.Visible = true
    end
    self.setActive = function(activeTab)
        for _, tab in ipairs(self.tabs) do
            tab.scroll.Visible = tab == activeTab
            local selected = tab == activeTab
            local color = selected and drxTheme.purple or drxTheme.section
            if self.loaded then
                drxAnimate(tab.button, { BackgroundColor3 = color, BackgroundTransparency = selected and 1 or 0 }, 0.18)
            else
                tab.button.BackgroundColor3 = color
                tab.button.BackgroundTransparency = selected and 1 or 0
            end
        end
        self.activeTab = activeTab
        self.updateTabSelection(self.loaded)
    end
    drxListen(self.tabStrip:GetPropertyChangedSignal("CanvasPosition"), function() self.updateTabSelection(false) end)
    local dragInput, dragStart, panelStart
    drxListen(self.titleBar.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragInput, dragStart, panelStart = input, input.Position, self.panel.Position
        end
    end)
    drxListen(UserInputService.InputChanged, function(input)
        if dragInput and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            self.panel.Position = UDim2.new(panelStart.X.Scale, panelStart.X.Offset + delta.X, panelStart.Y.Scale, panelStart.Y.Offset + delta.Y)
        end
    end)
    drxListen(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragInput = nil end
    end)
    drxListen(UserInputService.InputBegan, function(input, processed)
        if not processed and not UserInputService:GetFocusedTextBox() and input.KeyCode == self.toggleKey then
            self.gui.Enabled = not self.gui.Enabled
            if self.gui.Enabled then self.scale.Scale = 0.985; drxAnimate(self.scale, { Scale = 1 }) end
        end
    end)
    self.resize = function()
        local camera = workspace.CurrentCamera
        if not camera or not self.panel.Parent then return end
        local view = camera.ViewportSize
        self.panel.Size = UDim2.fromOffset(math.min(self.width, math.max(1, view.X - 20)), math.min(self.height, math.max(1, view.Y - 20)))
    end
    self.bindCamera = function()
        if self.cameraViewportConnection then
            self.cameraViewportConnection:Disconnect()
            self.cameraViewportConnection = nil
        end
        local camera = workspace.CurrentCamera
        if camera then
            self.cameraViewportConnection = drxListen(camera:GetPropertyChangedSignal("ViewportSize"), self.resize)
            self.resize()
        end
    end
    drxListen(workspace:GetPropertyChangedSignal("CurrentCamera"), function() self.bindCamera() end)
    self.bindCamera()
    return self
end

function DRXQNHUI:CreateTab(name, icon)
    assert(not self.destroyed, "This window has been destroyed")
    if type(name) == "table" then icon, name = name.Icon, name.Name end
    name = tostring(name or "Tab")
    local iconAsset
    if icon ~= nil and tostring(icon) ~= "" then
        iconAsset = tostring(icon)
        if iconAsset:match("^%d+$") then iconAsset = "rbxassetid://" .. iconAsset end
    end
    local iconSpace = iconAsset and 24 or 0
    local tab = { name = name, window = self }
    table.insert(self.tabs, tab)
    tab.button = drxMake("TextButton", { Name = "Tab_" .. name, LayoutOrder = #self.tabs, Size = UDim2.fromOffset(math.max(44, #name * 8 + 24 + iconSpace), 30), BackgroundColor3 = drxTheme.section, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 3 }, self.tabStrip)
    drxRound(tab.button)
    tab.label = drxText(tab.button, name, 13, UDim2.fromOffset(12 + iconSpace, 0), UDim2.new(1, -24 - iconSpace, 1, 0))
    tab.label.TextWrapped = false
    tab.label.ZIndex = 4
    if iconAsset then
        tab.icon = drxMake("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(10, 6), Image = iconAsset, ScaleType = Enum.ScaleType.Fit, ZIndex = 4 }, tab.button)
    end
    local function resizeTab()
        local width = math.max(44, math.ceil(tab.label.TextBounds.X) + 24 + iconSpace)
        if tab.button.Size.X.Offset ~= width then tab.button.Size = UDim2.fromOffset(width, 30) end
        if self.activeTab == tab then self.updateTabSelection(false) end
    end
    drxListen(tab.label:GetPropertyChangedSignal("TextBounds"), resizeTab)
    tab.scroll = drxMake("ScrollingFrame", { Name = "Page_" .. name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = drxTheme.scrollThickness, ScrollBarImageColor3 = drxTheme.purple, CanvasSize = UDim2.fromOffset(0, 0), Visible = false }, self.body)
    tab.layout = drxMake("UIListLayout", { Padding = UDim.new(0, drxTheme.gap), SortOrder = Enum.SortOrder.LayoutOrder }, tab.scroll)
    drxMake("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingRight = UDim.new(0, 5), PaddingBottom = UDim.new(0, 8) }, tab.scroll)
    drxListen(tab.layout:GetPropertyChangedSignal("AbsoluteContentSize"), function() drxRefreshTabCanvas(tab) end)
    function tab:CreateSection(sectionName, expanded) return drxCreateSection(self, sectionName, expanded) end
    function tab:Select() self.window.setActive(self) end
    function tab:CreateToggle(options) return drxCreateToggle(self, options) end
    function tab:CreateSlider(options) return drxCreateSlider(self, options) end
    function tab:CreateDropdown(options) return drxCreateDropdown(self, options) end
    function tab:CreateInput(options) return drxCreateInput(self, options) end
    function tab:CreateButton(options) return drxCreateButton(self, options) end
    function tab:CreateParagraph(options) return drxCreateParagraph(self, options) end
    drxListen(tab.button.MouseButton1Click, function() self.setActive(tab) end)
    drxListen(tab.button.MouseEnter, function() if self.activeTab ~= tab then drxAnimate(tab.button, { BackgroundColor3 = drxTheme.inputHover }, 0.15) end end)
    drxListen(tab.button.MouseLeave, function() if self.activeTab ~= tab then drxAnimate(tab.button, { BackgroundColor3 = drxTheme.section }, 0.15) end end)
    drxListen(tab.button:GetPropertyChangedSignal("AbsolutePosition"), function() if self.activeTab == tab then self.updateTabSelection(false) end end)
    if #self.tabs == 1 then self.setActive(tab) end
    task.defer(function() if self.activeTab == tab then self.updateTabSelection(false) end end)
    return tab
end

function DRXQNHUI:LoadConfiguration()
    if not self.saveEnabled or self.destroyed then return false end
    local ok, values = pcall(function()
        if type(readfile) ~= "function" then return nil end
        if type(isfile) == "function" and not isfile(self.path) then return nil end
        return HttpService:JSONDecode(readfile(self.path))
    end)
    if not ok or type(values) ~= "table" then return false end
    self.loaded = false
    for flag, value in pairs(values) do
        local control = self.flags[flag]
        if control then control:Set(value) end
    end
    self.loaded = true
    return true
end

function DRXQNHUI:SetVisible(visible)
    if not self.destroyed then self.gui.Enabled = visible == true end
end

function DRXQNHUI:Destroy()
    if self.destroyed then return end
    self.destroyed = true
    for _, connection in ipairs(self.connections) do connection:Disconnect() end
    table.clear(self.connections)
    for _, tween in pairs(drxActiveTweens) do tween:Cancel() end
    table.clear(drxActiveTweens)
    if self.gui then self.gui:Destroy() end
end

DRXQNHUI:_Initialize(settings or {})
drxListen(DRXQNHUI.gui.Destroying, function() DRXQNHUI:Destroy() end)
return DRXQNHUI

end

local Library = {}
local defaultWindow
function Library:CreateWindow(settings)
    local window = newWindow(settings)
    defaultWindow = window
    return window
end
function Library:CreateTab(name, icon)
    if not defaultWindow or defaultWindow.destroyed then
        defaultWindow = self:CreateWindow()
    end
    return defaultWindow:CreateTab(name, icon)
end
function Library:Destroy()
    if defaultWindow then defaultWindow:Destroy(); defaultWindow = nil end
end
return Library
