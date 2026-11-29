

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer

local UI = {}

local Theme = {
    Background = Color3.fromRGB(19, 20, 24),
    Panel = Color3.fromRGB(25, 27, 32),
    Element = Color3.fromRGB(34, 36, 42),
    Hover = Color3.fromRGB(43, 46, 53),
    Accent = Color3.fromRGB(145, 105, 255),
    Text = Color3.fromRGB(240, 240, 245),
    Muted = Color3.fromRGB(150, 153, 164),
    Border = Color3.fromRGB(53, 56, 64),
}

local function corner(object, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 6)
    c.Parent = object
    return c
end

local function stroke(object, color, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color or Theme.Border
    s.Transparency = transparency or 0
    s.Thickness = 1
    s.Parent = object
    return s
end

local function make(className, props, parent)
    local object = Instance.new(className)
    for key, value in pairs(props or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function label(parent, text, size, color, font)
    return make("TextLabel", {
        BackgroundTransparency = 1,
        Text = tostring(text or ""),
        TextColor3 = color or Theme.Text,
        TextSize = size or 13,
        Font = font or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        Size = UDim2.new(1, 0, 0, 20),
    }, parent)
end

local function tween(object, properties, duration)
    TweenService:Create(object, TweenInfo.new(duration or 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties):Play()
end

local function control(initial)
    local object = {Value = initial, _callbacks = {}}

    function object:Get()
        return self.Value
    end

    function object:Set(value)
        if self.Value == value then return end
        self.Value = value
        for _, callback in ipairs(self._callbacks) do
            task.spawn(callback, value)
        end
    end

    function object:OnChanged(callback)
        table.insert(self._callbacks, callback)
        return self
    end

    return object
end

local function makeRow(section, height)
    local row = make("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, height or 34),
    }, section.Content)
    return row
end

local function makeButton(parent, text, width)
    local button = make("TextButton", {
        AutoButtonColor = false,
        BackgroundColor3 = Theme.Element,
        BorderSizePixel = 0,
        Size = UDim2.new(width or 1, 0, 0, 28),
        Text = text,
        TextColor3 = Theme.Text,
        TextSize = 12,
        Font = Enum.Font.GothamMedium,
    }, parent)
    corner(button, 5)
    button.MouseEnter:Connect(function() tween(button, {BackgroundColor3 = Theme.Hover}) end)
    button.MouseLeave:Connect(function() tween(button, {BackgroundColor3 = Theme.Element}) end)
    return button
end

local WindowMethods = {}
local TabMethods = {}
local SectionMethods = {}

function UI.new(config)
    config = config or {}
    local parent = config.Parent
    if not parent then
        local playerGui = LocalPlayer:WaitForChild("PlayerGui")
        parent = playerGui
    end

    local gui = make("ScreenGui", {
        Name = "TRIXO_UI",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }, parent)

    local main = make("Frame", {
        Name = "Main",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(config.Width or 650, config.Height or 430),
        BackgroundColor3 = Theme.Background,
        BorderSizePixel = 0,
    }, gui)
    corner(main, 9)
    stroke(main)

    local top = make("Frame", {
        Size = UDim2.new(1, 0, 0, 42),
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
    }, main)
    corner(top, 9)
    local title = label(top, config.Title or "TRIXO", 14, Theme.Text, Enum.Font.GothamBold)
    title.Position = UDim2.fromOffset(15, 0)
    title.Size = UDim2.new(1, -30, 1, 0)

    local sidebar = make("Frame", {
        Position = UDim2.fromOffset(0, 42),
        Size = UDim2.new(0, 145, 1, -42),
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
    }, main)
    local tabList = make("ScrollingFrame", {
        Position = UDim2.fromOffset(9, 10),
        Size = UDim2.new(1, -18, 1, -20),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, sidebar)
    make("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, tabList)

    local pages = make("Frame", {
        Position = UDim2.fromOffset(145, 42),
        Size = UDim2.new(1, -145, 1, -42),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
    }, main)

    local window = setmetatable({
        Gui = gui, Main = main, Pages = pages, TabList = tabList,
        Tabs = {}, ActiveTab = nil, _connections = {},
    }, {__index = WindowMethods})

    local dragging, dragStart, startPos
    top.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = main.Position
        end
    end)
    top.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    table.insert(window._connections, UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))

    local toggleKey = config.ToggleKey or Enum.KeyCode.RightShift
    table.insert(window._connections, UserInputService.InputBegan:Connect(function(input, processed)
        if not processed and input.KeyCode == toggleKey then
            main.Visible = not main.Visible
        end
    end))

    function window:Notify(message, duration)
        local toast = make("TextLabel", {
            AnchorPoint = Vector2.new(1, 1),
            Position = UDim2.new(1, -18, 1, -18),
            Size = UDim2.fromOffset(260, 42),
            BackgroundColor3 = Theme.Panel,
            Text = tostring(message),
            TextColor3 = Theme.Text,
            TextSize = 12,
            Font = Enum.Font.Gotham,
            TextWrapped = true,
            ZIndex = 20,
        }, gui)
        corner(toast, 6)
        stroke(toast, Theme.Accent)
        task.delay(duration or 2.5, function()
            if toast.Parent then toast:Destroy() end
        end)
    end

    function window:Destroy()
        for _, connection in ipairs(self._connections) do connection:Disconnect() end
        gui:Destroy()
    end

    return setmetatable(window, {__index = WindowMethods})
end

function WindowMethods:Tab(name)
    local page = make("ScrollingFrame", {
        Name = tostring(name),
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.Accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
    }, self.Pages)

    local content = make("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(12, 12),
        Size = UDim2.new(1, -24, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
    }, page)
    make("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder}, content)

    local tabButton = makeButton(self.TabList, tostring(name), 1)
    tabButton.Size = UDim2.new(1, 0, 0, 31)

    local tab = setmetatable({
        Name = tostring(name), Page = page, Content = content,
        Button = tabButton, Sections = {}, Window = self,
    }, {__index = TabMethods})

    tabButton.MouseButton1Click:Connect(function()
        self:SelectTab(tab)
    end)

    table.insert(self.Tabs, tab)
    if not self.ActiveTab then self:SelectTab(tab) end
    return tab
end

function WindowMethods:SelectTab(tab)
    self.ActiveTab = tab
    for _, item in ipairs(self.Tabs) do
        local active = item == tab
        item.Page.Visible = active
        item.Button.BackgroundColor3 = active and Theme.Accent or Theme.Element
    end
end

function TabMethods:Section(name, side)
    side = side or "Left"
    local column
    if side == "Right" then
        column = self.Content:FindFirstChild("RightColumn")
    else
        column = self.Content:FindFirstChild("LeftColumn")
    end
    if not column then
        column = make("Frame", {
            Name = side == "Right" and "RightColumn" or "LeftColumn",
            BackgroundTransparency = 1,
            Size = UDim2.new(0.5, -5, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
        }, self.Content)
        local layout = make("UIListLayout", {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder}, column)
        if side == "Right" then
            column.Position = UDim2.new(0.5, 5, 0, 0)
        end
    end

    local box = make("Frame", {
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 38),
        AutomaticSize = Enum.AutomaticSize.Y,
    }, column)
    corner(box, 6)
    stroke(box)

    local header = label(box, name, 12, Theme.Text, Enum.Font.GothamBold)
    header.Position = UDim2.fromOffset(10, 4)
    header.Size = UDim2.new(1, -20, 0, 23)

    local list = make("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(9, 31),
        Size = UDim2.new(1, -18, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
    }, box)
    make("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, list)
    make("UIPadding", {PaddingBottom = UDim.new(0, 9)}, list)

    local section = setmetatable({Frame = box, Content = list, Tab = self}, {__index = SectionMethods})
    table.insert(self.Sections, section)
    return section
end

function SectionMethods:Label(text)
    local row = makeRow(self, 22)
    local txt = label(row, text, 12, Theme.Muted)
    return txt
end

function SectionMethods:Button(text, callback)
    local row = makeRow(self, 31)
    local button = makeButton(row, text)
    button.MouseButton1Click:Connect(function()
        if callback then task.spawn(callback) end
    end)
    return button
end

function SectionMethods:Toggle(text, default, callback)
    local row = makeRow(self, 30)
    local title = label(row, text, 12)
    title.Size = UDim2.new(1, -48, 1, 0)
    local button = makeButton(row, default and "ON" or "OFF", 0)
    button.AnchorPoint = Vector2.new(1, 0.5)
    button.Position = UDim2.new(1, 0, 0.5, 0)
    button.Size = UDim2.fromOffset(42, 23)
    local value = control(default == true)
    local function refresh()
        button.Text = value.Value and "ON" or "OFF"
        button.BackgroundColor3 = value.Value and Theme.Accent or Theme.Element
    end
    button.MouseButton1Click:Connect(function()
        value:Set(not value.Value)
        refresh()
    end)
    value:OnChanged(function(v) refresh(); if callback then callback(v) end end)
    refresh()
    return value
end

function SectionMethods:Slider(text, min, max, default, callback)
    min, max = min or 0, max or 100
    local row = makeRow(self, 48)
    local title = label(row, text, 12)
    title.Size = UDim2.new(1, -55, 0, 20)
    local number = label(row, default or min, 11, Theme.Muted)
    number.TextXAlignment = Enum.TextXAlignment.Right
    number.Position = UDim2.new(1, -48, 0, 0)
    number.Size = UDim2.fromOffset(48, 20)

    local bar = make("Frame", {
        Position = UDim2.fromOffset(0, 29),
        Size = UDim2.new(1, 0, 0, 6),
        BackgroundColor3 = Theme.Element,
        BorderSizePixel = 0,
    }, row)
    corner(bar, 4)
    local fill = make("Frame", {Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0}, bar)
    corner(fill, 4)

    local value = control(math.clamp(default or min, min, max))
    local dragging = false
    local function setFromX(x)
        local alpha = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        local v = min + (max - min) * alpha
        v = math.floor(v + 0.5)
        value:Set(v)
    end
    local function refresh(v)
        local alpha = (v - min) / (max - min)
        fill.Size = UDim2.new(alpha, 0, 1, 0)
        number.Text = tostring(v)
    end
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            setFromX(input.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            setFromX(input.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
    value:OnChanged(function(v) refresh(v); if callback then callback(v) end end)
    refresh(value.Value)
    return value
end

function SectionMethods:Dropdown(text, options, default, callback)
    local row = makeRow(self, 32)
    local button = makeButton(row, text .. ": " .. tostring(default or (options and options[1]) or "Select"))
    local value = control(default or (options and options[1]))
    local index = 0
    button.MouseButton1Click:Connect(function()
        if not options or #options == 0 then return end
        index = table.find(options, value.Value) or 0
        index = index % #options + 1
        value:Set(options[index])
    end)
    value:OnChanged(function(v)
        button.Text = text .. ": " .. tostring(v)
        if callback then callback(v) end
    end)
    return value
end

function SectionMethods:Input(text, placeholder, callback)
    local row = makeRow(self, 32)
    local box = make("TextBox", {
        BackgroundColor3 = Theme.Element,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 28),
        PlaceholderText = placeholder or text,
        Text = "",
        TextColor3 = Theme.Text,
        PlaceholderColor3 = Theme.Muted,
        TextSize = 12,
        Font = Enum.Font.Gotham,
        ClearTextOnFocus = false,
    }, row)
    corner(box, 5)
    local value = control("")
    box.FocusLost:Connect(function()
        value:Set(box.Text)
        if callback then callback(box.Text) end
    end)
    return value
end

function SectionMethods:Keybind(text, default, callback)
    local row = makeRow(self, 30)
    local title = label(row, text, 12)
    title.Size = UDim2.new(1, -85, 1, 0)
    local button = makeButton(row, (default and default.Name) or "None", 0)
    button.AnchorPoint = Vector2.new(1, 0.5)
    button.Position = UDim2.new(1, 0, 0.5, 0)
    button.Size = UDim2.fromOffset(78, 24)
    local value = control(default or Enum.KeyCode.Unknown)
    local listening = false
    button.MouseButton1Click:Connect(function()
        listening = true
        button.Text = "Press key..."
    end)
    local connection = UserInputService.InputBegan:Connect(function(input, processed)
        if listening and input.UserInputType == Enum.UserInputType.Keyboard then
            listening = false
            value:Set(input.KeyCode)
            button.Text = input.KeyCode.Name
        elseif not processed and input.KeyCode == value.Value and callback then
            callback(input.KeyCode)
        end
    end)
    value:OnChanged(function(v) button.Text = v.Name end)
    return value, connection
end

function SectionMethods:Colorpicker(text, default, callback)
    local row = makeRow(self, 30)
    label(row, text, 12).Size = UDim2.new(1, -45, 1, 0)
    local swatch = makeButton(row, "", 0)
    swatch.AnchorPoint = Vector2.new(1, 0.5)
    swatch.Position = UDim2.new(1, 0, 0.5, 0)
    swatch.Size = UDim2.fromOffset(38, 22)
    local value = control(default or Theme.Accent)
    local palette = {
        Color3.fromRGB(145, 105, 255),
        Color3.fromRGB(70, 150, 255),
        Color3.fromRGB(65, 200, 140),
        Color3.fromRGB(255, 95, 110),
        Color3.fromRGB(245, 180, 70),
        Color3.fromRGB(235, 235, 240),
    }
    local index = 1
    local function refresh(color)
        swatch.BackgroundColor3 = color
    end
    swatch.MouseButton1Click:Connect(function()
        index = index % #palette + 1
        value:Set(palette[index])
    end)
    value:OnChanged(function(v) refresh(v); if callback then callback(v) end end)
    refresh(value.Value)
    return value
end

return UI
