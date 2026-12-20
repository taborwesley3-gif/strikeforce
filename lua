--==================================================
-- VIOLET.LUAU | SWAY.NPC UI EDITION
-- Line-numbered rows • Sleek toggles • Text tabs
--==================================================

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ReplicatedFirst = game:GetService("ReplicatedFirst")

local lp = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local playerGui = lp:WaitForChild("PlayerGui")

-- Team check: ReplicatedStorage.Modules.PlayerStatus.GetTeam(player) returns
-- "CT"/"T" (the same module the game's own viewmodel/recoil code uses to
-- tell teams apart). Used to optionally skip teammates in ESP and silent aim.
local PlayerStatusModule = nil
local function GetPlayerStatusModule()
    if PlayerStatusModule then return PlayerStatusModule end
    local ok, mod = pcall(function()
        return require(ReplicatedStorage:WaitForChild("Modules", 10):WaitForChild("PlayerStatus", 10))
    end)
    if ok then PlayerStatusModule = mod end
    return PlayerStatusModule
end

local function IsSameTeam(player)
    local mod = GetPlayerStatusModule()
    if not mod or not mod.GetTeam then return false end
    local ok1, myTeam = pcall(mod.GetTeam, lp)
    local ok2, theirTeam = pcall(mod.GetTeam, player)
    if not ok1 or not ok2 or myTeam == nil then return false end
    return myTeam == theirTeam
end

for _, name in ipairs({ "SwayNPC", "VioletLuau", "VioletDamascusFOVCircle",
                        "VioletDamascusScreenTint", "VioletDamascusCrosshair",
                        "SwayNPC_ESP", "SwayNPC_FOV", "SwayNPC_Crosshair",
                        "VioletToasts" }) do
    local old = playerGui:FindFirstChild(name)
    if old then old:Destroy() end
end

--==================================================
-- FEATURE CONFIG
--==================================================

local FeatureConfig = {
    FOVValue = 70,
    SilentAimFOV = 180,
    SilentAimFullScreen = false,
    SilentAimRange = 800,
    SilentAimPart = "HeadHitbox",
    AirStrafeFixedSpeed = 60,
    AirStrafeDistance = 5,
    PersonalChamsFill = 0.5,
    PersonalChamsOutline = 0,
    PersonalChamsMaterial = "Highlight",
    PersonalChamsColorR = 137,
    PersonalChamsColorG = 91,
    PersonalChamsColorB = 205,
    HitmarkerStyle = "X",
}

-- Styles the hitmarker can be drawn in.
local HITMARKER_STYLES = { "X", "Cross", "Circle", "Dot" }

local function GetPersonalChamsColor()
    return Color3.fromRGB(FeatureConfig.PersonalChamsColorR, FeatureConfig.PersonalChamsColorG, FeatureConfig.PersonalChamsColorB)
end

-- "Highlight" uses the see-through outline/fill overlay (the original
-- behavior). The rest directly recolor/re-material the viewmodel's own
-- parts for a solid-chams look.
local PERSONAL_CHAMS_MATERIALS = { "Highlight", "Neon", "ForceField", "Glass", "SmoothPlastic", "Metal" }


-- Hitbox/bone names the game's own InitiateAimPunch handler recognizes
-- (taken from the recoil module's hit-part whitelist), used for the silent
-- aim "target bone" dropdown.
local SILENT_AIM_BONES = {
    "Head", "HeadHitbox", "UpperTorso", "LowerTorso",
    "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
}

local ToggleStates = {}
local ToggleRefresh = {}
local ToggleCallbacks = {}

local ESPOptions = {
    BoundingBoxes = false, NameESP = false,
    HealthDisplay = false, Healthbar = false,
    Skeleton = false, AimArrow = false,
}
local ESP_FEATURES = {
    { Name = "boundingBoxes",  Option = "BoundingBoxes" },
    { Name = "nameESP",        Option = "NameESP" },
    { Name = "healthDisplay",  Option = "HealthDisplay" },
    { Name = "healthbar",      Option = "Healthbar" },
    { Name = "skeleton",       Option = "Skeleton" },
    { Name = "aimArrow",       Option = "AimArrow" },
}
local ESP_MASTER_KEY = "Visuals.masterESP"

local AmbientPresets = {
    ["Damascus Violet"] = Color3.fromRGB(145,125,185),
    ["Neutral White"]   = Color3.fromRGB(190,190,190),
    ["Warm Gold"]       = Color3.fromRGB(190,155,105),
    ["Ice Blue"]        = Color3.fromRGB(115,165,210),
    ["Emerald"]         = Color3.fromRGB(105,175,130),
    ["Crimson"]         = Color3.fromRGB(190,105,115),
}
local AmbientOrder = { "Damascus Violet", "Neutral White", "Warm Gold", "Ice Blue", "Emerald", "Crimson" }
local SelectedAmbient = "Damascus Violet"

--==================================================
-- COLOR SCHEMES
--==================================================

local COLOR_SCHEMES = {
    ["Damascus Violet"] = {
        bg = Color3.fromRGB(9,9,12), panel = Color3.fromRGB(17,17,21),
        stroke = Color3.fromRGB(67,64,76), text = Color3.fromRGB(240,238,246),
        dim = Color3.fromRGB(143,140,153), faint = Color3.fromRGB(77,76,87),
        accent = Color3.fromRGB(137,91,205),
    },
    ["Midnight"] = {
        bg = Color3.fromRGB(8,12,19), panel = Color3.fromRGB(14,20,30),
        stroke = Color3.fromRGB(48,65,88), text = Color3.fromRGB(235,243,255),
        dim = Color3.fromRGB(135,155,180), faint = Color3.fromRGB(65,86,110),
        accent = Color3.fromRGB(75,145,220),
    },
    ["Crimson"] = {
        bg = Color3.fromRGB(14,9,11), panel = Color3.fromRGB(23,15,18),
        stroke = Color3.fromRGB(77,49,56), text = Color3.fromRGB(245,235,238),
        dim = Color3.fromRGB(165,135,143), faint = Color3.fromRGB(95,62,68),
        accent = Color3.fromRGB(190,70,100),
    },
    ["Emerald"] = {
        bg = Color3.fromRGB(8,13,11), panel = Color3.fromRGB(14,22,18),
        stroke = Color3.fromRGB(48,76,56), text = Color3.fromRGB(235,245,237),
        dim = Color3.fromRGB(135,165,143), faint = Color3.fromRGB(65,95,73),
        accent = Color3.fromRGB(75,170,110),
    },
}
local SCHEME_ORDER = { "Damascus Violet", "Midnight", "Crimson", "Emerald" }
local styleSettings = { FontName = "Code", SchemeName = "Damascus Violet" }

local FONT_OPTIONS = {
    Code         = Enum.Font.Code,
    RobotoMono   = Enum.Font.RobotoMono,
    Gotham       = Enum.Font.Gotham,
    GothamBold   = Enum.Font.GothamBold,
    SourceSans   = Enum.Font.SourceSans,
    Ubuntu       = Enum.Font.Ubuntu,
    Cartoon      = Enum.Font.Cartoon,
    SciFi        = Enum.Font.SciFi,
    Fantasy      = Enum.Font.Fantasy,
    Antique      = Enum.Font.Antique,
    Arcade       = Enum.Font.Arcade,
    SpecialElite = Enum.Font.SpecialElite,
}
local FONT_ORDER = { "Code", "RobotoMono", "Gotham", "GothamBold", "SourceSans",
                     "Ubuntu", "Cartoon", "SciFi", "Fantasy", "Antique", "Arcade", "SpecialElite" }

--==================================================
-- THEME / HELPERS
--==================================================

local C = {
    bg = COLOR_SCHEMES["Damascus Violet"].bg,
    panel = COLOR_SCHEMES["Damascus Violet"].panel,
    stroke = COLOR_SCHEMES["Damascus Violet"].stroke,
    text = COLOR_SCHEMES["Damascus Violet"].text,
    dim = COLOR_SCHEMES["Damascus Violet"].dim,
    faint = COLOR_SCHEMES["Damascus Violet"].faint,
    accent = COLOR_SCHEMES["Damascus Violet"].accent,
    white = Color3.fromRGB(255,255,255),
    black = Color3.fromRGB(0,0,0),
}

local originalTheme = { bg=C.bg, panel=C.panel, stroke=C.stroke, text=C.text,
                        dim=C.dim, faint=C.faint, accent=C.accent }

local FONT = FONT_OPTIONS[styleSettings.FontName] or Enum.Font.Code

local function new(class, props, parent)
    local obj = Instance.new(class)
    for k,v in pairs(props or {}) do obj[k] = v end
    if parent then obj.Parent = parent end
    return obj
end
local function corner(parent, radius)
    return new("UICorner", { CornerRadius = UDim.new(0, radius or 4) }, parent)
end
local function stroke(parent, color, thickness)
    return new("UIStroke", { Color = color or C.stroke, Thickness = thickness or 1 }, parent)
end
local function gradient(parent, c1, c2, rotation)
    return new("UIGradient", { Color = ColorSequence.new(c1, c2), Rotation = rotation or 90 }, parent)
end
local function tween(object, duration, properties, style, direction)
    local tw = TweenService:Create(object,
        TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
        properties)
    tw:Play()
    return tw
end
local function text(parent, properties)
    properties.BackgroundTransparency = 1
    properties.Font = FONT
    properties.TextSize = properties.TextSize or 11
    properties.TextColor3 = properties.TextColor3 or C.text
    return new("TextLabel", properties, parent)
end

--==================================================
-- NOTIFICATIONS
--==================================================

local toastGui = new("ScreenGui", {
    Name = "VioletToasts", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 200, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local function Notify(message)
    local toast = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, -40),
        Size = UDim2.fromOffset(200, 30),
        BackgroundColor3 = C.panel, BorderSizePixel = 0, ZIndex = 200,
    }, toastGui)
    corner(toast, 5)
    stroke(toast, C.accent, 1)
    text(toast, {
        Size = UDim2.new(1, -12, 1, 0), Position = UDim2.fromOffset(6, 0),
        Text = message, TextColor3 = C.text,
        TextXAlignment = Enum.TextXAlignment.Center,
    })
    tween(toast, 0.22, { Position = UDim2.new(0.5, 0, 0, 10) }, Enum.EasingStyle.Quint)
    task.delay(2, function()
        if toast.Parent then
            tween(toast, 0.2, { Position = UDim2.new(0.5, 0, 0, -40) })
            task.delay(0.25, function() if toast.Parent then toast:Destroy() end end)
        end
    end)
end

--==================================================
-- SCREEN GUI + MAIN
--==================================================

local gui = new("ScreenGui", {
    Name = "SwayNPC", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 100,
}, playerGui)

local viewport = camera.ViewportSize
local W = math.clamp(viewport.X - 24, 260, 380)
local H = math.clamp(viewport.Y - 60, 200, 280)

local main = new("Frame", {
    Name = "Main", Size = UDim2.fromOffset(W, H),
    Position = UDim2.new(0.5, -W/2, 0.5, -H/2),
    BackgroundColor3 = C.bg, BorderSizePixel = 0, ClipsDescendants = true,
}, gui)
corner(main, 6)
stroke(main, C.stroke, 1)
gradient(main, Color3.fromRGB(20,20,24), Color3.fromRGB(4,4,6), 90)

local uiScale = new("UIScale", { Scale = 1 }, main)

--==================================================
-- DRAGGING
--==================================================

local function makeDraggable(handle)
    handle.Active = true
    local dragging = false
    local startPosition, startInput
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            startPosition = main.Position
            startInput = input.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - startInput
            main.Position = UDim2.new(
                startPosition.X.Scale, startPosition.X.Offset + delta.X,
                startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        end
    end)
end

--==================================================
-- HEADER / FOOTER
--==================================================

local gutter = new("Frame", { Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1 }, main)
makeDraggable(gutter)

for index = 1, 3 do
    local dot = new("Frame", {
        Size = UDim2.fromOffset(4, 4),
        Position = UDim2.fromOffset(8 + (index-1)*8, 5),
        BackgroundColor3 = index == 1 and C.accent or C.faint,
        BorderSizePixel = 0,
    }, gutter)
    corner(dot, 2)
end

text(gutter, {
    Size = UDim2.new(1, -40, 1, 0), Position = UDim2.fromOffset(40, 0),
    Text = "violet.luau", TextSize = 9, TextColor3 = C.text,
    TextTransparency = 0.45, TextXAlignment = Enum.TextXAlignment.Right,
})

local footer = new("Frame", {
    Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 1, -16),
    BackgroundTransparency = 1,
}, main)
makeDraggable(footer)
text(footer, {
    Size = UDim2.new(1, -10, 1, 0), Text = "damascus", TextSize = 9,
    TextColor3 = C.text, TextTransparency = 0.55,
    TextXAlignment = Enum.TextXAlignment.Right,
})

--==================================================
-- SIDEBAR / PAGES
--==================================================

local SIDE_W = 80
local TAB_N = 5

local sidebar = new("Frame", {
    Size = UDim2.new(0, SIDE_W, 1, -32), Position = UDim2.fromOffset(6, 14),
    BackgroundColor3 = C.panel, BorderSizePixel = 0,
}, main)
corner(sidebar, 4)
stroke(sidebar, C.stroke, 1)
gradient(sidebar, Color3.fromRGB(22,22,26), Color3.fromRGB(10,10,13), 90)
makeDraggable(sidebar)

local sideInner = new("Frame", {
    Size = UDim2.new(1, -6, 1, -6), Position = UDim2.fromOffset(3, 3),
    BackgroundTransparency = 1,
}, sidebar)

local indicator = new("Frame", {
    Size = UDim2.new(1, 0, 1/TAB_N, -2),
    BackgroundColor3 = C.accent, BackgroundTransparency = 0.88,
    BorderSizePixel = 0,
}, sideInner)
corner(indicator, 3)

local indicatorBar = new("Frame", {
    Size = UDim2.new(0, 2, 1, -6), Position = UDim2.fromOffset(0, 3),
    BackgroundColor3 = C.accent, BorderSizePixel = 0,
}, indicator)
corner(indicatorBar, 1)

local tabList = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 }, sideInner)
new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, tabList)

local pages = new("CanvasGroup", {
    Size = UDim2.new(1, -(SIDE_W + 18), 1, -32),
    Position = UDim2.fromOffset(SIDE_W + 12, 14),
    BackgroundTransparency = 1,
}, main)

local tabNames = { "combat", "visuals", "movement", "world", "settings" }
local tabButtons = {}
local tabPages = {}
local currentTab
local switchToken = 0
local lineCount = {}

local function tabLabel(name, active)
    return (active and "> " or "  ") .. name
end

local function makePage()
    local page = new("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 2, ScrollBarImageColor3 = C.dim,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
    }, pages)
    new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 1) }, page)
    new("UIPadding", { PaddingRight = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, page)
    lineCount[page] = 0
    return page
end

local function selectTab(name, instant)
    if name == currentTab and not instant then return end
    currentTab = name
    switchToken += 1
    local token = switchToken
    local index = table.find(tabNames, name)
    if not index then return end

    local target = UDim2.new(0, 0, (index-1)/TAB_N, 0)
    if instant then indicator.Position = target
    else tween(indicator, 0.22, { Position = target }, Enum.EasingStyle.Quint) end

    for tabName, button in pairs(tabButtons) do
        button.Text = tabLabel(tabName, tabName == name)
        tween(button, 0.18, { TextColor3 = tabName == name and C.text or C.dim })
    end

    if instant then
        for tabName, page in pairs(tabPages) do page.Visible = tabName == name end
        return
    end

    tween(pages, 0.07, { GroupTransparency = 1 })
    task.delay(0.07, function()
        if token ~= switchToken then return end
        for tabName, page in pairs(tabPages) do page.Visible = tabName == name end
        local page = tabPages[name]
        page.CanvasPosition = Vector2.zero
        page.Position = UDim2.fromOffset(12, 0)
        tween(page, 0.22, { Position = UDim2.new() }, Enum.EasingStyle.Quint)
        tween(pages, 0.18, { GroupTransparency = 0 })
    end)
end

for index, name in ipairs(tabNames) do
    local button = new("TextButton", {
        Name = name, LayoutOrder = index, Size = UDim2.new(1, 0, 1/TAB_N, -2),
        BackgroundTransparency = 1, Text = tabLabel(name, false),
        Font = FONT, TextSize = 10, TextColor3 = C.dim,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = false, ZIndex = 2,
    }, tabList)
    new("UIPadding", { PaddingLeft = UDim.new(0, 6) }, button)
    tabButtons[name] = button
    tabPages[name] = makePage()
    button.Activated:Connect(function() selectTab(name) end)
    button.MouseEnter:Connect(function()
        if currentTab ~= name then tween(button, 0.12, { TextColor3 = C.text }) end
    end)
    button.MouseLeave:Connect(function()
        if currentTab ~= name then tween(button, 0.12, { TextColor3 = C.dim }) end
    end)
end

--==================================================
-- COMPONENTS
--==================================================

local function baseRow(page, height)
    local row = new("Frame", {
        Size = UDim2.new(1, 0, 0, height),
        BackgroundColor3 = C.white, BackgroundTransparency = 1,
        BorderSizePixel = 0,
    }, page)
    corner(row, 3)
    lineCount[page] = (lineCount[page] or 0) + 1
    text(row, {
        Name = "Line", Size = UDim2.fromOffset(16, height),
        Position = UDim2.fromOffset(0, 0),
        Text = string.format("%02d", lineCount[page]), TextSize = 9,
        TextColor3 = C.faint, TextXAlignment = Enum.TextXAlignment.Right,
    })
    row.MouseEnter:Connect(function() tween(row, 0.12, { BackgroundTransparency = 0.94 }) end)
    row.MouseLeave:Connect(function() tween(row, 0.15, { BackgroundTransparency = 1 }) end)
    return row
end

local function makeSwitch(parent, initial, callback, position, size)
    local state = initial == true
    local track = new("Frame", {
        Size = size or UDim2.fromOffset(30, 14),
        Position = position or UDim2.new(1, -39, 0.5, -7),
        BackgroundColor3 = C.panel, BorderSizePixel = 0,
        ClipsDescendants = true, ZIndex = 5,
    }, parent)
    corner(track, 3)
    stroke(track, C.stroke, 1)
    local knob = new("Frame", {
        Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(2, 3),
        BackgroundColor3 = C.dim, BorderSizePixel = 0, ZIndex = 6,
    }, track)
    corner(knob, 2)
    local hit = new("TextButton", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        Text = "", AutoButtonColor = false, ZIndex = 7,
    }, track)

    local function render(animated)
        local knobPosition = state and UDim2.new(1, -10, 0, 3) or UDim2.fromOffset(2, 3)
        local trackColor = state and Color3.fromRGB(48, 48, 60) or C.panel
        local knobColor = state and C.accent or C.dim
        if animated then
            tween(knob, 0.16, { Position = knobPosition, BackgroundColor3 = knobColor })
            tween(track, 0.16, { BackgroundColor3 = trackColor })
        else
            knob.Position = knobPosition
            knob.BackgroundColor3 = knobColor
            track.BackgroundColor3 = trackColor
        end
    end

    local api = {}
    function api.Set(value, fire)
        state = value == true
        render(true)
        if fire ~= false and callback then task.spawn(callback, state) end
    end
    function api.Get() return state end
    function api.ReRender() render(false) end
    hit.Activated:Connect(function() api.Set(not state) end)
    render(false)
    return api
end

local function Toggle(page, name, default, callback, key)
    key = key or name
    ToggleStates[key] = default == true
    ToggleCallbacks[key] = callback

    local row = baseRow(page, 20)
    text(row, {
        Size = UDim2.new(1, -66, 0, 20), Position = UDim2.fromOffset(22, 0),
        Text = name, TextXAlignment = Enum.TextXAlignment.Left,
    })
    local control = makeSwitch(row, ToggleStates[key],
        function(enabled)
            ToggleStates[key] = enabled
            if callback then callback(enabled) end
        end,
        UDim2.new(1, -39, 0.5, -7), UDim2.fromOffset(30, 14))

    ToggleRefresh[key] = function() control.Set(ToggleStates[key], false) end
    return { Row = row, Set = control.Set, Get = control.Get }
end

local function Slider(page, name, minimum, maximum, default, callback, decimals)
    local row = baseRow(page, 32)
    text(row, {
        Size = UDim2.new(1, -78, 0, 20), Position = UDim2.fromOffset(22, 0),
        Text = name, TextXAlignment = Enum.TextXAlignment.Left,
    })
    local valueLabel = text(row, {
        Size = UDim2.fromOffset(56, 20), Position = UDim2.new(1, -58, 0, 0),
        TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.text,
    })
    local track = new("TextButton", {
        Size = UDim2.new(1, -32, 0, 4), Position = UDim2.fromOffset(22, 23),
        BackgroundColor3 = C.stroke, BorderSizePixel = 0,
        Text = "", AutoButtonColor = false, ZIndex = 3,
    }, row)
    corner(track, 2)
    local fill = new("Frame", {
        Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.accent, BorderSizePixel = 0,
    }, track)
    corner(fill, 2)

    local value = default or minimum
    local dragging = false
    local function setValue(newValue, fire)
        local step = decimals and (10 ^ decimals) or 1
        newValue = math.clamp(math.floor(newValue * step + 0.5) / step, minimum, maximum)
        value = newValue
        fill.Size = UDim2.fromScale((value-minimum)/(maximum-minimum), 1)
        valueLabel.Text = tostring(value) .. ";"
        if fire and callback then callback(value) end
    end
    local function fromInput(x)
        if track.AbsoluteSize.X <= 0 then return end
        local alpha = (x - track.AbsolutePosition.X) / track.AbsoluteSize.X
        setValue(minimum + (maximum-minimum) * math.clamp(alpha, 0, 1), true)
    end
    setValue(value, false)
    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            page.ScrollingEnabled = false
            fromInput(input.Position.X)
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            fromInput(input.Position.X)
        end
    end)
    UIS.InputEnded:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            page.ScrollingEnabled = true
        end
    end)
    return {
        Set = function(v) setValue(v, false) end,
        Get = function() return value end,
        Row = row,
    }
end

local function Button(page, name, callback)
    local row = baseRow(page, 20)
    local label = text(row, {
        Size = UDim2.new(1, -22, 0, 20), Position = UDim2.fromOffset(22, 0),
        Text = name .. "();", TextColor3 = C.text,
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    local hit = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1,
        Text = "", ZIndex = 3,
    }, row)
    hit.Activated:Connect(function()
        tween(label, 0.3, { TextColor3 = C.dim })
        task.delay(0.3, function()
            if label.Parent then label.TextColor3 = C.text end
        end)
        if callback then callback() end
    end)
    return { Row = row, Label = label }
end

local function Dropdown(page, name, options, default, callback)
    local container = baseRow(page, 22)
    container.ClipsDescendants = true
    local selected = default
    local expanded = false
    local header = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1,
        BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 2,
    }, container)
    text(header, {
        Size = UDim2.new(0.55, 0, 1, 0), Position = UDim2.fromOffset(22, 0),
        Text = name, TextXAlignment = Enum.TextXAlignment.Left,
    })
    local selectedLabel = text(header, {
        Size = UDim2.new(0.4, -8, 1, 0), Position = UDim2.new(0.6, 0, 0, 0),
        Text = tostring(selected) .. " v",
        TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C.text,
    })
    local optionHolder = new("Frame", {
        Size = UDim2.new(1, -22, 0, #options * 20), Position = UDim2.fromOffset(22, 23),
        BackgroundColor3 = C.panel, BorderSizePixel = 0,
        Visible = false, ZIndex = 5,
    }, container)
    corner(optionHolder, 3)
    stroke(optionHolder, C.stroke, 1)
    new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 1) }, optionHolder)

    local optionButtons = {}
    local function renderOptions()
        for i, btn in ipairs(optionButtons) do
            btn.TextColor3 = options[i] == selected and C.text or C.dim
        end
        selectedLabel.Text = tostring(selected) .. (expanded and " ^" or " v")
    end
    local function setSelected(value, fire)
        if not table.find(options, value) then return end
        selected = value
        renderOptions()
        if fire and callback then callback(value) end
    end

    for index, option in ipairs(options) do
        local optionButton = new("TextButton", {
            LayoutOrder = index, Size = UDim2.new(1, 0, 0, 19),
            BackgroundColor3 = C.panel, BorderSizePixel = 0,
            Text = "  " .. tostring(option), Font = FONT, TextSize = 10,
            TextColor3 = option == selected and C.text or C.dim,
            TextXAlignment = Enum.TextXAlignment.Left,
            AutoButtonColor = false, ZIndex = 6,
        }, optionHolder)
        optionButton.Activated:Connect(function()
            setSelected(option, true)
            expanded = false
            optionHolder.Visible = false
            container.Size = UDim2.new(1, 0, 0, 22)
            renderOptions()
        end)
        table.insert(optionButtons, optionButton)
    end

    header.Activated:Connect(function()
        expanded = not expanded
        optionHolder.Visible = expanded
        container.Size = UDim2.new(1, 0, 0, expanded and (23 + #options*20) or 22)
        renderOptions()
    end)
    return {
        Set = function(v) setSelected(v, true) end,
        Get = function() return selected end,
        Row = container,
    }
end

local function TextInput(page, name, default, callback)
    local row = baseRow(page, 22)
    text(row, {
        Size = UDim2.new(0.5, -22, 0, 22), Position = UDim2.fromOffset(22, 0),
        Text = name, TextXAlignment = Enum.TextXAlignment.Left,
    })
    local box = new("TextBox", {
        Size = UDim2.new(0.5, -10, 0, 18), Position = UDim2.new(0.5, 0, 0, 2),
        BackgroundColor3 = C.panel, BorderSizePixel = 0,
        Text = tostring(default or ""), PlaceholderText = "asset id / url",
        Font = FONT, TextSize = 10, TextColor3 = C.text, ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
    }, row)
    corner(box, 3)
    stroke(box, C.stroke, 1)
    new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, box)
    local value = tostring(default or "")
    box.FocusLost:Connect(function(enterPressed)
        value = box.Text
        if callback then callback(value) end
    end)
    return {
        Set = function(v) value = tostring(v or ""); box.Text = value end,
        Get = function() return value end,
        Row = row,
    }
end

local function CollapsibleSection(page, name)
    local header = baseRow(page, 22)
    local expanded = false
    local rows = {}
    text(header, {
        Size = UDim2.new(1, -42, 0, 22), Position = UDim2.fromOffset(22, 0),
        Text = name, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left,
    })
    local arrow = text(header, {
        Size = UDim2.fromOffset(20, 22), Position = UDim2.new(1, -24, 0, 0),
        Text = ">", TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Center,
    })
    local hit = new("TextButton", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
        Text = "", ZIndex = 4,
    }, header)
    local api = {}
    function api.Add(row) table.insert(rows, row); row.Visible = expanded end
    function api.SetExpanded(value)
        expanded = value == true
        arrow.Text = expanded and "v" or ">"
        for _, row in ipairs(rows) do row.Visible = expanded end
    end
    function api.GetExpanded() return expanded end
    hit.Activated:Connect(function() api.SetExpanded(not expanded) end)
    return api
end

--==================================================
-- THEME ENGINE
--==================================================

local themeRegistry = nil
local function colorMatch(a, b)
    return a and b and math.abs(a.R-b.R)<0.01 and math.abs(a.G-b.G)<0.01 and math.abs(a.B-b.B)<0.01
end
local function captureThemeRegistry()
    themeRegistry = { bg={}, panel={}, stroke={}, text={}, dim={}, faint={}, accent={}, fonts={} }
    local function classify(obj)
        if obj:IsA("TextLabel") or obj:IsA("TextButton") then
            table.insert(themeRegistry.fonts, obj)
            local tc = obj.TextColor3
            if colorMatch(tc, originalTheme.text) then
                table.insert(themeRegistry.text, { obj=obj, prop="TextColor3" })
            elseif colorMatch(tc, originalTheme.dim) then
                table.insert(themeRegistry.dim, { obj=obj, prop="TextColor3" })
            elseif colorMatch(tc, originalTheme.faint) then
                table.insert(themeRegistry.faint, { obj=obj, prop="TextColor3" })
            elseif colorMatch(tc, originalTheme.accent) then
                table.insert(themeRegistry.accent, { obj=obj, prop="TextColor3" })
            end
        end
        if obj:IsA("Frame") or obj:IsA("TextLabel") or obj:IsA("TextButton") then
            if obj.BackgroundTransparency < 0.99 then
                local bg = obj.BackgroundColor3
                if colorMatch(bg, originalTheme.bg) then
                    table.insert(themeRegistry.bg, { obj=obj, prop="BackgroundColor3" })
                elseif colorMatch(bg, originalTheme.panel) then
                    table.insert(themeRegistry.panel, { obj=obj, prop="BackgroundColor3" })
                elseif colorMatch(bg, originalTheme.accent) then
                    table.insert(themeRegistry.accent, { obj=obj, prop="BackgroundColor3" })
                end
            end
        end
        local st = obj:FindFirstChildOfClass("UIStroke")
        if st then
            if colorMatch(st.Color, originalTheme.stroke) then
                table.insert(themeRegistry.stroke, { obj=st, prop="Color" })
            elseif colorMatch(st.Color, originalTheme.accent) then
                table.insert(themeRegistry.accent, { obj=st, prop="Color" })
            end
        end
    end
    for _, d in ipairs(gui:GetDescendants()) do classify(d) end
end

local function applyScheme(scheme)
    scheme = scheme or COLOR_SCHEMES["Damascus Violet"]
    C.bg = scheme.bg; C.panel = scheme.panel; C.stroke = scheme.stroke
    C.text = scheme.text; C.dim = scheme.dim; C.faint = scheme.faint
    C.accent = scheme.accent
    if not themeRegistry then return end
    local function retint(list, color)
        for _, entry in ipairs(list) do
            if entry.obj and entry.obj.Parent then entry.obj[entry.prop] = color end
        end
    end
    retint(themeRegistry.bg, scheme.bg)
    retint(themeRegistry.panel, scheme.panel)
    retint(themeRegistry.stroke, scheme.stroke)
    retint(themeRegistry.text, scheme.text)
    retint(themeRegistry.dim, scheme.dim)
    retint(themeRegistry.faint, scheme.faint)
    retint(themeRegistry.accent, scheme.accent)
end

local function applyFont(fontName)
    local fontEnum = FONT_OPTIONS[fontName]
    if not fontEnum then return end
    FONT = fontEnum
    if not themeRegistry then return end
    for _, label in ipairs(themeRegistry.fonts) do
        if label.Parent then label.Font = fontEnum end
    end
end

--==================================================
-- ESP SYSTEM
--==================================================

local ESPObjects = {}
local ESPColor = C.accent

-- Bone pairs used to draw skeleton ESP, R15 and R6 rigs.
local R15_BONES = {
    { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local R6_BONES = {
    { "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
    { "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}

-- Positions/sizes/rotates a Frame (AnchorPoint 0.5,0.5) into a line
-- between two screen points.
local function PositionLine(frame, a, b, thickness)
    local delta = b - a
    local length = delta.Magnitude
    frame.Size = UDim2.fromOffset(length, thickness)
    frame.Position = UDim2.fromOffset((a.X + b.X) * 0.5, (a.Y + b.Y) * 0.5)
    frame.Rotation = math.deg(math.atan2(delta.Y, delta.X))
end

local function Rotate2D(v, angleRad)
    local c, s = math.cos(angleRad), math.sin(angleRad)
    return Vector2.new(v.X * c - v.Y * s, v.X * s + v.Y * c)
end

local function RemoveESP(player)
    local data = ESPObjects[player]
    if not data then return end
    if data.Bones then
        for _, bone in ipairs(data.Bones) do
            if typeof(bone) == "Instance" then bone:Destroy() end
        end
    end
    for _, obj in pairs(data) do
        if typeof(obj) == "Instance" then obj:Destroy() end
    end
    ESPObjects[player] = nil
end

local function CreateESP(player)
    if player == lp or ESPObjects[player] then return end
    if ToggleStates["Visuals.espTeamCheck"] and IsSameTeam(player) then return end
    local character = player.Character
    if not character then return end
    local root = character:FindFirstChild("HumanoidRootPart")
    local head = character:FindFirstChild("Head")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not root or not head or not humanoid then return end

    local data = {}

    local healthbar = Instance.new("Frame")
    healthbar.Name = "VioletHealthbar"
    healthbar.AnchorPoint = Vector2.new(1,1)
    healthbar.BackgroundColor3 = Color3.fromRGB(20,20,24)
    healthbar.BackgroundTransparency = 0.15
    healthbar.BorderSizePixel = 0
    healthbar.Visible = false
    healthbar.ZIndex = 11
    healthbar.Parent = gui
    local healthFill = Instance.new("Frame")
    healthFill.Name = "Fill"
    healthFill.AnchorPoint = Vector2.new(0,1)
    healthFill.Position = UDim2.new(0,0,1,0)
    healthFill.Size = UDim2.fromScale(1,1)
    healthFill.BackgroundColor3 = Color3.fromRGB(80,220,120)
    healthFill.BorderSizePixel = 0
    healthFill.ZIndex = 12
    healthFill.Parent = healthbar
    data.Healthbar = healthbar
    data.HealthFill = healthFill

    local box = Instance.new("Frame")
    box.Name = "VioletBox"
    box.AnchorPoint = Vector2.new(0.5,0.5)
    box.Position = UDim2.fromOffset(0,0)
    box.Size = UDim2.fromOffset(0,0)
    box.BackgroundTransparency = 1
    box.BorderSizePixel = 0
    box.Visible = false
    box.ZIndex = 10
    box.Parent = gui
    local boxStroke = Instance.new("UIStroke")
    boxStroke.Name = "BoxOutline"
    boxStroke.Color = ESPColor
    boxStroke.Thickness = 1.5
    boxStroke.Transparency = 0
    boxStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    boxStroke.Parent = box
    data.Box = box

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "VioletInfo"
    billboard.Adornee = head
    billboard.Size = UDim2.fromOffset(150, 35)
    billboard.StudsOffset = Vector3.new(0, 2.7, 0)
    billboard.AlwaysOnTop = true
    billboard.Enabled = ESPOptions.NameESP or ESPOptions.HealthDisplay
    billboard.Parent = playerGui
    data.Billboard = billboard

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Name = "PlayerName"
    nameLabel.Size = UDim2.new(1,0,0,17)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = player.DisplayName
    nameLabel.TextColor3 = Color3.fromRGB(255,255,255)
    nameLabel.TextSize = 12
    nameLabel.Font = Enum.Font.Code
    nameLabel.TextStrokeTransparency = 0.25
    nameLabel.Visible = ESPOptions.NameESP
    nameLabel.Parent = billboard
    data.Name = nameLabel

    local healthLabel = Instance.new("TextLabel")
    healthLabel.Name = "Health"
    healthLabel.Size = UDim2.new(1,0,0,15)
    healthLabel.Position = UDim2.fromOffset(0,17)
    healthLabel.BackgroundTransparency = 1
    healthLabel.TextColor3 = Color3.fromRGB(255,255,255)
    healthLabel.TextSize = 10
    healthLabel.Font = Enum.Font.Code
    healthLabel.TextStrokeTransparency = 0.25
    healthLabel.Visible = ESPOptions.HealthDisplay
    healthLabel.Parent = billboard
    data.Health = healthLabel

    local function makeAimPart(name)
        local part = Instance.new("Frame")
        part.Name = name
        part.AnchorPoint = Vector2.new(0.5, 0.5)
        part.BorderSizePixel = 0
        part.Visible = false
        part.ZIndex = 10
        part.Parent = gui
        return part
    end
    data.AimLine = makeAimPart("VioletAimLine")
    data.AimWing1 = makeAimPart("VioletAimWing1")
    data.AimWing2 = makeAimPart("VioletAimWing2")
    data.Bones = {}

    ESPObjects[player] = data
end

local function RefreshESP()
    local cam = workspace.CurrentCamera
    if not cam then return end
    for player, data in pairs(ESPObjects) do
        local character = player.Character
        if not character or not character.Parent then RemoveESP(player) continue end
        local head = character:FindFirstChild("Head")
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not head or not humanoid then RemoveESP(player) continue end

        data.Billboard.Adornee = head
        data.Billboard.Enabled = ESPOptions.NameESP or ESPOptions.HealthDisplay
        data.Name.Visible = ESPOptions.NameESP
        data.Name.Text = player.DisplayName
        data.Health.Visible = ESPOptions.HealthDisplay
        data.Health.Text = string.format("HP: %d/%d",
            math.floor(humanoid.Health), math.floor(humanoid.MaxHealth))

        if ESPOptions.Skeleton then
            local list = character:FindFirstChild("UpperTorso") and R15_BONES
                or (character:FindFirstChild("Torso") and R6_BONES or nil)
            local used = 0
            if list then
                for _, pair in ipairs(list) do
                    local partA = character:FindFirstChild(pair[1])
                    local partB = character:FindFirstChild(pair[2])
                    if partA and partB then
                        local pa = cam:WorldToViewportPoint(partA.Position)
                        local pb = cam:WorldToViewportPoint(partB.Position)
                        if pa.Z > 0 and pb.Z > 0 then
                            used = used + 1
                            local bone = data.Bones[used]
                            if not bone then
                                bone = Instance.new("Frame")
                                bone.Name = "VioletBone"
                                bone.AnchorPoint = Vector2.new(0.5, 0.5)
                                bone.BorderSizePixel = 0
                                bone.ZIndex = 10
                                bone.Parent = gui
                                data.Bones[used] = bone
                            end
                            bone.BackgroundColor3 = ESPColor
                            PositionLine(bone, Vector2.new(pa.X, pa.Y), Vector2.new(pb.X, pb.Y), 1.5)
                            bone.Visible = true
                        end
                    end
                end
            end
            for i = used + 1, #data.Bones do data.Bones[i].Visible = false end
        else
            for _, bone in ipairs(data.Bones) do bone.Visible = false end
        end

        if ESPOptions.AimArrow then
            local dir = head.CFrame.LookVector
            local p0 = cam:WorldToViewportPoint(head.Position)
            local p1 = cam:WorldToViewportPoint(head.Position + dir * 3.5)
            if p0.Z > 0 and p1.Z > 0 then
                local a = Vector2.new(p0.X, p0.Y)
                local b = Vector2.new(p1.X, p1.Y)
                local delta = b - a
                data.AimLine.BackgroundColor3 = ESPColor
                PositionLine(data.AimLine, a, b, 2)
                data.AimLine.Visible = true
                if delta.Magnitude > 1 then
                    local backDir = -delta.Unit
                    local wing1 = b + Rotate2D(backDir, math.rad(25)) * 6
                    local wing2 = b + Rotate2D(backDir, math.rad(-25)) * 6
                    data.AimWing1.BackgroundColor3 = ESPColor
                    data.AimWing2.BackgroundColor3 = ESPColor
                    PositionLine(data.AimWing1, b, wing1, 2)
                    PositionLine(data.AimWing2, b, wing2, 2)
                    data.AimWing1.Visible = true
                    data.AimWing2.Visible = true
                else
                    data.AimWing1.Visible = false
                    data.AimWing2.Visible = false
                end
            else
                data.AimLine.Visible = false
                data.AimWing1.Visible = false
                data.AimWing2.Visible = false
            end
        else
            data.AimLine.Visible = false
            data.AimWing1.Visible = false
            data.AimWing2.Visible = false
        end

        if ESPOptions.BoundingBoxes or ESPOptions.Healthbar then
            local success, cframe, size = pcall(function() return character:GetBoundingBox() end)
            if not success or not cframe or not size then
                data.Box.Visible = false
                data.Healthbar.Visible = false
                continue
            end
            local half = size * 0.5
            local corners = {}
            for x = -1, 1, 2 do
                for y = -1, 1, 2 do
                    for z = -1, 1, 2 do
                        local sp, on = cam:WorldToViewportPoint(
                            (cframe * CFrame.new(half.X*x, half.Y*y, half.Z*z)).Position)
                        if on and sp.Z > 0 then
                            table.insert(corners, Vector2.new(sp.X, sp.Y))
                        end
                    end
                end
            end
            if #corners < 4 then
                data.Box.Visible = false
                data.Healthbar.Visible = false
            else
                local minX, minY = math.huge, math.huge
                local maxX, maxY = -math.huge, -math.huge
                for _, p in ipairs(corners) do
                    minX = math.min(minX, p.X); minY = math.min(minY, p.Y)
                    maxX = math.max(maxX, p.X); maxY = math.max(maxY, p.Y)
                end
                local w, h = maxX-minX, maxY-minY
                if w >= 2 and h >= 2 then
                    data.Box.Position = UDim2.fromOffset((minX+maxX)*0.5, (minY+maxY)*0.5)
                    data.Box.Size = UDim2.fromOffset(w, h)
                    local outline = data.Box:FindFirstChild("BoxOutline")
                    if outline then outline.Color = ESPColor end
                    data.Box.Visible = ESPOptions.BoundingBoxes

                    local ratio = math.clamp(humanoid.Health / math.max(1, humanoid.MaxHealth), 0, 1)
                    data.Healthbar.Position = UDim2.fromOffset(minX-4, maxY)
                    data.Healthbar.Size = UDim2.fromOffset(4, h)
                    data.HealthFill.Size = UDim2.new(1, 0, ratio, 0)
                    data.HealthFill.BackgroundColor3 = Color3.fromRGB(
                        math.floor(220*(1-ratio)+70*ratio),
                        math.floor(70*(1-ratio)+220*ratio), 75)
                    data.Healthbar.Visible = ESPOptions.Healthbar
                else
                    data.Box.Visible = false
                    data.Healthbar.Visible = false
                end
            end
        else
            data.Box.Visible = false
            data.Healthbar.Visible = false
        end
    end
end

local function SyncMasterESP()
    local any = false
    for _, f in ipairs(ESP_FEATURES) do
        if ESPOptions[f.Option] then any = true; break end
    end
    ToggleStates[ESP_MASTER_KEY] = any
    if ToggleRefresh[ESP_MASTER_KEY] then ToggleRefresh[ESP_MASTER_KEY]() end
end

local function SetESPOption(option, enabled)
    ESPOptions[option] = enabled
    for _, f in ipairs(ESP_FEATURES) do
        if f.Option == option then
            local key = "Visuals." .. f.Name
            ToggleStates[key] = enabled
            if ToggleRefresh[key] then ToggleRefresh[key]() end
            break
        end
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp then CreateESP(p) end
    end
    SyncMasterESP()
    RefreshESP()
end

local function SetAllESP(enabled)
    for _, f in ipairs(ESP_FEATURES) do
        ESPOptions[f.Option] = enabled
        local key = "Visuals." .. f.Name
        ToggleStates[key] = enabled
        if ToggleRefresh[key] then ToggleRefresh[key]() end
    end
    SyncMasterESP()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp then CreateESP(p) end
    end
    RefreshESP()
end

local function RefreshESPTeamFilter()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp then
            if ToggleStates["Visuals.espTeamCheck"] and IsSameTeam(p) then
                RemoveESP(p)
            elseif p.Character then
                CreateESP(p)
            end
        end
    end
end

local function RefreshESPColors()
    ESPColor = C.accent
    for _, data in pairs(ESPObjects) do
        if data.Box then
            local o = data.Box:FindFirstChild("BoxOutline")
            if o then o.Color = ESPColor end
        end
    end
end

local function TrackPlayer(player)
    if player == lp then return end
    player.CharacterAdded:Connect(function()
        task.wait(0.5)
        if player.Parent then CreateESP(player); RefreshESP() end
    end)
    player.CharacterRemoving:Connect(function() RemoveESP(player) end)
    if player.Character then CreateESP(player) end
end
for _, p in ipairs(Players:GetPlayers()) do TrackPlayer(p) end
Players.PlayerAdded:Connect(TrackPlayer)
Players.PlayerRemoving:Connect(function(p) RemoveESP(p) end)

RunService.RenderStepped:Connect(RefreshESP)

--==================================================
-- FOV + LIGHTING
--==================================================

local originalFOV = nil
local function SetFOV(value)
    FeatureConfig.FOVValue = value
    local cam = workspace.CurrentCamera
    if cam and ToggleStates["Visuals.fovChanger"] then
        if originalFOV == nil then originalFOV = cam.FieldOfView end
        cam.FieldOfView = value
    elseif cam and originalFOV ~= nil then
        cam.FieldOfView = originalFOV
        originalFOV = nil
    end
end

RunService.Heartbeat:Connect(function()
    local cam = workspace.CurrentCamera
    if cam and ToggleStates["Visuals.fovChanger"] then
        pcall(function() cam.FieldOfView = FeatureConfig.FOVValue end)
    end
end)

local originalLighting = nil
local function CaptureLighting()
    if originalLighting then return end
    originalLighting = {
        Ambient = Lighting.Ambient,
        OutdoorAmbient = Lighting.OutdoorAmbient,
        Brightness = Lighting.Brightness,
        ClockTime = Lighting.ClockTime,
        FogEnd = Lighting.FogEnd,
        GlobalShadows = Lighting.GlobalShadows,
    }
end
local function RestoreLighting()
    if not originalLighting then return end
    for prop, value in pairs(originalLighting) do
        pcall(function() Lighting[prop] = value end)
    end
    originalLighting = nil
end
local function ApplyLighting()
    if not ToggleStates["World.ambient"] and not ToggleStates["World.fullbright"] then
        RestoreLighting(); return
    end
    CaptureLighting()
    if originalLighting then
        for prop, value in pairs(originalLighting) do
            pcall(function() Lighting[prop] = value end)
        end
    end
    if ToggleStates["World.ambient"] then
        local c = AmbientPresets[SelectedAmbient] or AmbientPresets["Damascus Violet"]
        Lighting.Ambient = c
        Lighting.OutdoorAmbient = c
    end
    if ToggleStates["World.fullbright"] then
        Lighting.Brightness = 3
        Lighting.ClockTime = 14
        Lighting.FogEnd = 1000000
        Lighting.GlobalShadows = false
        Lighting.Ambient = Color3.fromRGB(255,255,255)
        Lighting.OutdoorAmbient = Color3.fromRGB(255,255,255)
    end
end

--==================================================
-- AIR STRAFE
--==================================================

-- Tracks, per character, how many studs of horizontal distance the
-- strafe redirect has already granted since the character last left
-- the ground (reset on landing), so the redirect can be capped at
-- FeatureConfig.AirStrafeDistance studs instead of running forever.
local airStrafeTraveled = 0
local airStrafeWasAirborne = false

RunService.Heartbeat:Connect(function(dt)
    local character = lp.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not root or humanoid.Health <= 0 then
        airStrafeWasAirborne = false
        return
    end

    local airborne = humanoid.FloorMaterial == Enum.Material.Air

    if airborne and not airStrafeWasAirborne then
        -- Just left the ground.
        airStrafeTraveled = 0
    end
    airStrafeWasAirborne = airborne

    if ToggleStates["Movement.airStrafe"] and airborne then
        local wishDir = humanoid.MoveDirection
        wishDir = Vector3.new(wishDir.X, 0, wishDir.Z)
        if wishDir.Magnitude >= 0.05 and airStrafeTraveled < FeatureConfig.AirStrafeDistance then
            wishDir = wishDir.Unit
            local vel = root.AssemblyLinearVelocity
            local speed = FeatureConfig.AirStrafeFixedSpeed
            local newHoriz = wishDir * speed
            local before = root.Position
            pcall(function()
                root.AssemblyLinearVelocity = Vector3.new(newHoriz.X, vel.Y, newHoriz.Z)
            end)
            airStrafeTraveled = airStrafeTraveled + speed * math.max(dt, 0)
        end
    end
end)

--==================================================
-- NO FLASH / NO SMOKE
--==================================================

task.spawn(function()
    local ok, modules = pcall(function()
        return ReplicatedStorage:WaitForChild("Modules", 30)
    end)
    if not ok or not modules then return end
    local flashChild = modules:FindFirstChild("FlashGrenade")
    if flashChild then
        local ok2, mod = pcall(require, flashChild)
        if ok2 and mod and mod.GenerateFlashEffect then
            local orig = mod.GenerateFlashEffect
            mod.GenerateFlashEffect = function(...)
                if ToggleStates["Visuals.noFlash"] then return end
                return orig(...)
            end
        end
    end
    local smokeChild = modules:FindFirstChild("SmokeGrenade")
    if smokeChild then
        local ok3, mod = pcall(require, smokeChild)
        if ok3 and mod and mod.GenerateSmoke then
            local orig = mod.GenerateSmoke
            mod.GenerateSmoke = function(p1, p2, p3, p4)
                if ToggleStates["Visuals.noSmoke"] and not p3 then return end
                return orig(p1, p2, p3, p4)
            end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(0.3)
        if ToggleStates["Visuals.noFlash"] then
            local hud = playerGui:FindFirstChild("HUDUI")
            local ff = hud and hud:FindFirstChild("FlashFrame")
            if ff and ff.BackgroundTransparency < 1 then ff.BackgroundTransparency = 1 end
            local fcc = Lighting:FindFirstChild("FlashColorCorrection")
            if fcc and (fcc.Brightness ~= 0 or fcc.Contrast ~= 0) then
                fcc.Brightness = 0; fcc.Contrast = 0
            end
        end
        if ToggleStates["Visuals.noSmoke"] then
            local props = workspace:FindFirstChild("Props")
            local effects = props and props:FindFirstChild("Effects")
            local voxels = effects and effects:FindFirstChild("SmokeVoxels")
            if voxels then
                for _, v in ipairs(voxels:GetChildren()) do
                    pcall(function() v:Destroy() end)
                end
            end
        end
    end
end)

--==================================================
-- NO RECOIL / NO SPREAD
--==================================================

task.spawn(function()
    local ok, processes = pcall(function()
        return ReplicatedFirst:WaitForChild("ClientInitializer", 30):WaitForChild("ClientProcesses", 30)
    end)
    if not ok or not processes then return end
    local mgf = processes:FindFirstChild("MainGameplayFramework")
    if not mgf then return end
    local modules = mgf:FindFirstChild("Modules")
    if not modules then return end
    local recoilChild = modules:FindFirstChild("GetRecoil")
    if not recoilChild then return end
    local ok2, recoil = pcall(require, recoilChild)
    if not ok2 or not recoil then return end

    -- Shove is always called with colon syntax (spring:Shove(vector)), so the
    -- spring table arrives as the first argument either way; forward with ...
    -- rather than fixed positional params so this can't silently drop args.
    if recoil.RecoilSpring and recoil.RecoilSpring.Shove then
        local orig = recoil.RecoilSpring.Shove
        recoil.RecoilSpring.Shove = function(...)
            if ToggleStates["Combat.noRecoil"] then return end
            return orig(...)
        end
    end
    if recoil.AimPunchSpring and recoil.AimPunchSpring.Shove then
        local orig = recoil.AimPunchSpring.Shove
        recoil.AimPunchSpring.Shove = function(...)
            if ToggleStates["Combat.noRecoil"] then return end
            return orig(...)
        end
    end
    -- The real t.Update is `function(a)` — a single dt argument, called as
    -- recoil.Update(dt) (a plain dot-call, not a method call). The previous
    -- hook here used `function(self, dt)`, which silently ate the real dt
    -- value as "self" and left dt nil, so no-recoil never actually engaged.
    if recoil.Update then
        local origUpdate = recoil.Update
        recoil.Update = function(dt)
            if ToggleStates["Combat.noRecoil"] then
                local safeDt = typeof(dt) == "number" and math.min(dt, 0.066) or 0.016
                local rp = recoil.RecoilSpring:Update(safeDt)
                local ap = recoil.AimPunchSpring:Update(safeDt)
                recoil.LastRecoilSpringVector3 = rp
                recoil.LastAimPunchSpringVector3 = ap
                return
            end
            return origUpdate(dt)
        end
    end
end)

task.spawn(function()
    local ok, processes = pcall(function()
        return ReplicatedFirst:WaitForChild("ClientInitializer", 30):WaitForChild("ClientProcesses", 30)
    end)
    if not ok or not processes then return end
    local mgf = processes:FindFirstChild("MainGameplayFramework")
    if not mgf then return end
    local modules = mgf:FindFirstChild("Modules")
    if not modules then return end
    local rcChild = modules:FindFirstChild("GetRaycast")
    if not rcChild then return end
    local ok2, rc = pcall(require, rcChild)
    if not ok2 or not rc then return end
    local origMove = rc.GetMovementAccuracyModifier
    if origMove then
        rc.GetMovementAccuracyModifier = function(...)
            if ToggleStates["Combat.noSpread"] then
                local p1, _, _, _, p5 = ...
                if p1 then
                    local mode = p5 or 1
                    local range = 15
                    if p1.AccurateRange then
                        range = p1.AccurateRange[mode] or p1.AccurateRange[1] or 15
                    end
                    return -math.atan(0.15 / math.max(range, 0.001))
                end
            end
            return origMove(...)
        end
    end
    local origFiring = rc.GetFiringInaccuracy
    if origFiring then
        rc.GetFiringInaccuracy = function(...)
            if ToggleStates["Combat.noSpread"] then return 0 end
            return origFiring(...)
        end
    end
end)

--==================================================
-- PERSONAL CHAMS
--==================================================

-- GetViewmodel.GetViewmodelVariable() returns the LocalPlayer's own live
-- first-person viewmodel instance (the clone parented under CurrentCamera,
-- recreated whenever the equipped weapon/hands change) -- not the static
-- template at ReplicatedStorage.Storage.ViewmodelComponents.Viewmodels.
-- BaseViewmodel, which is only the model GetViewmodel clones FROM.
local personalChamsHighlight = nil
local personalChamsAttachedTo = nil
local personalChamsOriginalParts = nil   -- part -> {Material=..., Color=...}
local personalChamsMaterializedOn = nil  -- which vm instance currently has parts overridden

local function DestroyPersonalChamsHighlight()
    if personalChamsHighlight then personalChamsHighlight:Destroy() end
    personalChamsHighlight = nil
    personalChamsAttachedTo = nil
end

local function RestorePersonalChamsMaterials()
    if personalChamsOriginalParts then
        for part, orig in pairs(personalChamsOriginalParts) do
            if part and part.Parent then
                pcall(function()
                    part.Material = orig.Material
                    part.Color = orig.Color
                end)
            end
        end
    end
    personalChamsOriginalParts = nil
    personalChamsMaterializedOn = nil
end

local function ApplyPersonalChamsMaterial(vm, materialName)
    if personalChamsMaterializedOn ~= vm then
        RestorePersonalChamsMaterials()
        personalChamsOriginalParts = {}
        for _, d in ipairs(vm:GetDescendants()) do
            if d:IsA("BasePart") then
                personalChamsOriginalParts[d] = { Material = d.Material, Color = d.Color }
            end
        end
        personalChamsMaterializedOn = vm
    end
    local mat = Enum.Material[materialName] or Enum.Material.Neon
    local col = GetPersonalChamsColor()
    for part in pairs(personalChamsOriginalParts) do
        if part.Parent then
            pcall(function()
                part.Material = mat
                part.Color = col
            end)
        end
    end
end

local function EnsurePersonalChams()
    if not ToggleStates["Visuals.personalChams"] then
        DestroyPersonalChamsHighlight()
        RestorePersonalChamsMaterials()
        return
    end

    local ok, viewmodelModule = pcall(function()
        local processes = ReplicatedFirst:WaitForChild("ClientInitializer", 10):WaitForChild("ClientProcesses", 10)
        local mgf = processes:FindFirstChild("MainGameplayFramework")
        if not mgf then return nil end
        local modules = mgf:FindFirstChild("Modules")
        if not modules then return nil end
        local child = modules:FindFirstChild("GetViewmodel")
        if not child then return nil end
        return require(child)
    end)
    if not ok or not viewmodelModule or not viewmodelModule.GetViewmodelVariable then return end

    local vm = viewmodelModule.GetViewmodelVariable()
    if not vm or not vm.Parent then
        DestroyPersonalChamsHighlight()
        RestorePersonalChamsMaterials()
        return
    end

    if FeatureConfig.PersonalChamsMaterial == "Highlight" then
        RestorePersonalChamsMaterials()
        if personalChamsAttachedTo ~= vm then
            DestroyPersonalChamsHighlight()
            local h = Instance.new("Highlight")
            h.Name = "VioletPersonalChams"
            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            h.Parent = vm
            personalChamsHighlight = h
            personalChamsAttachedTo = vm
        end
        local col = GetPersonalChamsColor()
        personalChamsHighlight.FillColor = col
        personalChamsHighlight.OutlineColor = col
        personalChamsHighlight.FillTransparency = FeatureConfig.PersonalChamsFill
        personalChamsHighlight.OutlineTransparency = FeatureConfig.PersonalChamsOutline
    else
        DestroyPersonalChamsHighlight()
        ApplyPersonalChamsMaterial(vm, FeatureConfig.PersonalChamsMaterial)
    end
end

-- The viewmodel instance gets destroyed/recloned on weapon swaps, so poll
-- rather than attach once.
task.spawn(function()
    while true do
        task.wait(0.5)
        pcall(EnsurePersonalChams)
    end
end)

--==================================================
-- SILENT AIM + FOV CIRCLE
--==================================================

local FOVCircleGui = new("ScreenGui", {
    Name = "VioletDamascusFOVCircle", ResetOnSpawn = false,
    IgnoreGuiInset = true, DisplayOrder = 20,
}, playerGui)

local FOVCircle = new("Frame", {
    Name = "Circle", AnchorPoint = Vector2.new(0.5,0.5),
    Position = UDim2.fromScale(0.5,0.5),
    Size = UDim2.fromOffset(FeatureConfig.SilentAimFOV*2, FeatureConfig.SilentAimFOV*2),
    BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
}, FOVCircleGui)
new("UICorner", { CornerRadius = UDim.new(1,0) }, FOVCircle)
local fovStroke = new("UIStroke", { Color = C.accent, Thickness = 1.5, Transparency = 0.12 }, FOVCircle)

local function UpdateFOVCircle()
    FOVCircle.Size = UDim2.fromOffset(FeatureConfig.SilentAimFOV*2, FeatureConfig.SilentAimFOV*2)
    FOVCircle.Visible = ToggleStates["Combat.fovCircle"] == true
        and not FeatureConfig.SilentAimFullScreen
end

RunService.RenderStepped:Connect(UpdateFOVCircle)

local function FindSilentAimTarget()
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local camPos = cam.CFrame.Position
    local vp = cam.ViewportSize
    local center = Vector2.new(vp.X/2, vp.Y/2)
    local best, bestDist = nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp and not (ToggleStates["Combat.teamCheck"] and IsSameTeam(plr)) then
            local char = plr.Character
            if char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    local part = char:FindFirstChild(FeatureConfig.SilentAimPart)
                    if not part then
                        for _, boneName in ipairs(SILENT_AIM_BONES) do
                            part = char:FindFirstChild(boneName)
                            if part then break end
                        end
                    end
                    part = part or char:FindFirstChild("HumanoidRootPart")
                    if part then
                        local dist = (part.Position - camPos).Magnitude
                        if dist > 0.1 and dist <= FeatureConfig.SilentAimRange then
                            local sp, on = cam:WorldToViewportPoint(part.Position)
                            if on and sp.Z > 0 then
                                local offset = Vector2.new(sp.X, sp.Y) - center
                                local sd = offset.Magnitude
                                local inside = FeatureConfig.SilentAimFullScreen or sd <= FeatureConfig.SilentAimFOV
                                if inside and sd < bestDist then
                                    bestDist = sd
                                    best = part
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

--==================================================
-- HIT FEEDBACK (hitmarker)
--==================================================

local HitmarkerGui = new("ScreenGui", {
    Name = "VioletHitmarker", ResetOnSpawn = false,
    IgnoreGuiInset = true, DisplayOrder = 21,
}, playerGui)

local hitmarkerHolder = new("Frame", {
    Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1,
    Visible = false,
}, HitmarkerGui)

local function makeHitmarkerLine(rotation)
    local line = new("Frame", {
        Size = UDim2.fromOffset(26, 2), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), Rotation = rotation,
        BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 1,
        BorderSizePixel = 0, Visible = false,
    }, hitmarkerHolder)
    corner(line, 1)
    return line
end
local hmX1 = makeHitmarkerLine(45)
local hmX2 = makeHitmarkerLine(-45)
local hmCross1 = makeHitmarkerLine(0)
local hmCross2 = makeHitmarkerLine(90)
local hmDot = new("Frame", {
    Size = UDim2.fromOffset(9, 9), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(255, 255, 255),
    BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
}, hitmarkerHolder)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, hmDot)
local hmCircle = new("Frame", {
    Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1,
    BorderSizePixel = 0, Visible = false,
}, hitmarkerHolder)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, hmCircle)
local hmCircleStroke = new("UIStroke", {
    Color = Color3.fromRGB(255, 255, 255), Thickness = 2, Transparency = 1,
}, hmCircle)

-- Each style lists the parts to flash, and whether to animate the part's
-- own BackgroundTransparency ("bg") or an attached UIStroke's ("stroke").
local HITMARKER_PARTS = {
    X = { { Object = hmX1, Kind = "bg" }, { Object = hmX2, Kind = "bg" } },
    Cross = { { Object = hmCross1, Kind = "bg" }, { Object = hmCross2, Kind = "bg" } },
    Circle = { { Object = hmCircle, Kind = "stroke", Stroke = hmCircleStroke } },
    Dot = { { Object = hmDot, Kind = "bg" } },
}

local hitmarkerToken = 0
local function ShowHitmarker(screenPos)
    if not ToggleStates["Combat.hitmarker"] then return end
    hitmarkerToken = hitmarkerToken + 1
    local myToken = hitmarkerToken
    if screenPos then
        hitmarkerHolder.Position = UDim2.fromOffset(screenPos.X, screenPos.Y)
    end
    hitmarkerHolder.Visible = true
    local parts = HITMARKER_PARTS[FeatureConfig.HitmarkerStyle] or HITMARKER_PARTS.X
    for _, entry in ipairs(parts) do
        entry.Object.Visible = true
        if entry.Kind == "stroke" then
            entry.Stroke.Transparency = 0
            tween(entry.Stroke, 0.25, { Transparency = 1 })
        else
            entry.Object.BackgroundTransparency = 0
            tween(entry.Object, 0.25, { BackgroundTransparency = 1 })
        end
    end
    task.delay(0.25, function()
        if hitmarkerToken == myToken then hitmarkerHolder.Visible = false end
    end)
end

-- Fires our own lightweight raycast alongside the game's own shot so we
-- can tell whether the shot landed on another player, without touching
-- how the game's own hit detection or damage works.
local function DoHitFeedbackRaycast(origin, direction)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { lp.Character }
    params.IgnoreWater = true
    local result = workspace:Raycast(origin, direction.Unit * FeatureConfig.SilentAimRange, params)
    if result and result.Instance then
        local model = result.Instance:FindFirstAncestorOfClass("Model")
        local hitPlayer = model and Players:GetPlayerFromCharacter(model)
        if hitPlayer then
            local cam = workspace.CurrentCamera
            local screenPos = nil
            if cam then
                local point = cam:WorldToViewportPoint(result.Position)
                if point.Z > 0 then
                    screenPos = Vector2.new(point.X, point.Y)
                end
            end
            ShowHitmarker(screenPos)
        end
    end
end

task.spawn(function()
    local ok, processes = pcall(function()
        return ReplicatedFirst:WaitForChild("ClientInitializer", 30):WaitForChild("ClientProcesses", 30)
    end)
    if not ok or not processes then return end
    local mgf = processes:FindFirstChild("MainGameplayFramework")
    if not mgf then return end
    local modules = mgf:FindFirstChild("Modules")
    if not modules then return end
    local rcChild = modules:FindFirstChild("GetRaycast")
    if not rcChild then return end
    local ok2, rc = pcall(require, rcChild)
    if not ok2 or not rc or not rc.GetRaycast then return end
    local origGetRaycast = rc.GetRaycast
    rc.GetRaycast = function(...)
        local cam = workspace.CurrentCamera
        local oldCF = cam and cam.CFrame

        if cam and ToggleStates["Combat.silentAim"] then
            local target = FindSilentAimTarget()
            if target then
                cam.CFrame = CFrame.lookAt(oldCF.Position, target.Position)
            end
        end

        if cam and ToggleStates["Combat.hitmarker"] then
            pcall(DoHitFeedbackRaycast, cam.CFrame.Position, cam.CFrame.LookVector)
        end

        local results = table.pack(pcall(origGetRaycast, ...))
        if cam and oldCF then cam.CFrame = oldCF end
        if not results[1] then error(results[2]) end
        return table.unpack(results, 2, results.n)
    end
end)

--==================================================
-- COMBAT PAGE
--==================================================

local combatPage = tabPages.combat

local aimSection = CollapsibleSection(combatPage, "aim")
aimSection.SetExpanded(true)

local saToggle = Toggle(combatPage, "silent aim", false, function(enabled)
    UpdateFOVCircle()
    Notify(enabled and "Silent Aim enabled" or "Silent Aim disabled")
end, "Combat.silentAim")
aimSection.Add(saToggle.Row)

local fovcToggle = Toggle(combatPage, "fov circle", false, function(enabled)
    UpdateFOVCircle()
end, "Combat.fovCircle")
aimSection.Add(fovcToggle.Row)

local saFovSlider = Slider(combatPage, "fov size", 50, 600, FeatureConfig.SilentAimFOV, function(v)
    FeatureConfig.SilentAimFOV = v
    UpdateFOVCircle()
end)
aimSection.Add(saFovSlider.Row)

local fullFovToggle = Toggle(combatPage, "full screen fov", false, function(enabled)
    FeatureConfig.SilentAimFullScreen = enabled
    UpdateFOVCircle()
end, "Combat.fullScreenFov")
aimSection.Add(fullFovToggle.Row)

local saBoneDD = Dropdown(combatPage, "target bone", SILENT_AIM_BONES, FeatureConfig.SilentAimPart, function(v)
    FeatureConfig.SilentAimPart = v
end)
aimSection.Add(saBoneDD.Row)

local saTeamCheckToggle = Toggle(combatPage, "team check", false, function(enabled)
    Notify(enabled and "Silent Aim Team Check enabled" or "Silent Aim Team Check disabled")
end, "Combat.teamCheck")
aimSection.Add(saTeamCheckToggle.Row)

local weaponSection = CollapsibleSection(combatPage, "weapon control")
weaponSection.SetExpanded(true)
local nrToggle = Toggle(combatPage, "no recoil", false, nil, "Combat.noRecoil")
weaponSection.Add(nrToggle.Row)
local nsToggle = Toggle(combatPage, "no spread", false, nil, "Combat.noSpread")
weaponSection.Add(nsToggle.Row)

local feedbackSection = CollapsibleSection(combatPage, "feedback")
feedbackSection.SetExpanded(true)

local hitmarkerToggle = Toggle(combatPage, "hitmarker", false, function(enabled)
    Notify(enabled and "Hitmarker enabled" or "Hitmarker disabled")
end, "Combat.hitmarker")
feedbackSection.Add(hitmarkerToggle.Row)

local hitmarkerStyleDD = Dropdown(combatPage, "hitmarker style", HITMARKER_STYLES, FeatureConfig.HitmarkerStyle, function(v)
    FeatureConfig.HitmarkerStyle = v
end)
feedbackSection.Add(hitmarkerStyleDD.Row)

--==================================================
-- VISUALS PAGE
--==================================================

local visualsPage = tabPages.visuals

local espSection = CollapsibleSection(visualsPage, "esp")
espSection.SetExpanded(true)

-- Master toggle row (custom, needs sync)
local espMasterRow = baseRow(visualsPage, 22)
text(espMasterRow, {
    Size = UDim2.new(1, -100, 0, 22), Position = UDim2.fromOffset(22, 0),
    Text = "master esp", TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left,
})
local espMasterSwitch = makeSwitch(espMasterRow, ESPOptions.BoundingBoxes or ESPOptions.NameESP
    or ESPOptions.HealthDisplay or ESPOptions.Healthbar,
    function(enabled)
        SetAllESP(enabled)
        Notify(enabled and "Master ESP enabled" or "Master ESP disabled")
    end,
    UDim2.new(1, -39, 0.5, -7), UDim2.fromOffset(30, 14))
ToggleStates[ESP_MASTER_KEY] = false
ToggleRefresh[ESP_MASTER_KEY] = function() espMasterSwitch.Set(ToggleStates[ESP_MASTER_KEY], false) end
espSection.Add(espMasterRow)

local espSubRows = {}
for _, feature in ipairs(ESP_FEATURES) do
    local key = "Visuals." .. feature.Name
    ToggleStates[key] = ESPOptions[feature.Option]
    local row = baseRow(visualsPage, 20)
    text(row, {
        Size = UDim2.new(1, -66, 0, 20), Position = UDim2.fromOffset(22, 0),
        Text = feature.Name, TextXAlignment = Enum.TextXAlignment.Left,
    })
    local ctrl = makeSwitch(row, ToggleStates[key], function(enabled)
        ToggleStates[key] = enabled
        SetESPOption(feature.Option, enabled)
    end, UDim2.new(1, -39, 0.5, -7), UDim2.fromOffset(30, 14))
    ToggleRefresh[key] = function() ctrl.Set(ToggleStates[key], false) end
    espSection.Add(row)
    table.insert(espSubRows, row)
end

local espTeamCheckToggle = Toggle(visualsPage, "team check", false, function(enabled)
    RefreshESPTeamFilter()
    Notify(enabled and "ESP Team Check enabled" or "ESP Team Check disabled")
end, "Visuals.espTeamCheck")
espSection.Add(espTeamCheckToggle.Row)

-- Camera
local camSection = CollapsibleSection(visualsPage, "camera")
camSection.SetExpanded(true)
local fovToggle = Toggle(visualsPage, "fov changer", false, function(enabled)
    if enabled then
        originalFOV = workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView or 70
        SetFOV(FeatureConfig.FOVValue)
    else
        SetFOV(FeatureConfig.FOVValue)
    end
end, "Visuals.fovChanger")
camSection.Add(fovToggle.Row)

local fovSlider = Slider(visualsPage, "field of view", 50, 120, FeatureConfig.FOVValue, function(v)
    FeatureConfig.FOVValue = v
    if ToggleStates["Visuals.fovChanger"] then SetFOV(v) end
end)
camSection.Add(fovSlider.Row)

-- Effects
local fxSection = CollapsibleSection(visualsPage, "effects")
fxSection.SetExpanded(true)
local nfToggle = Toggle(visualsPage, "no flash", false, nil, "Visuals.noFlash")
fxSection.Add(nfToggle.Row)
local nsToggle2 = Toggle(visualsPage, "no smoke", false, nil, "Visuals.noSmoke")
fxSection.Add(nsToggle2.Row)

-- Personal chams (local player's own viewmodel/hands, not other players)
local pcSection = CollapsibleSection(visualsPage, "personal chams")
pcSection.SetExpanded(true)
local pcToggle = Toggle(visualsPage, "personal chams", false, function(enabled)
    EnsurePersonalChams()
    Notify(enabled and "Personal Chams enabled" or "Personal Chams disabled")
end, "Visuals.personalChams")
pcSection.Add(pcToggle.Row)

local pcMaterialDD = Dropdown(visualsPage, "material", PERSONAL_CHAMS_MATERIALS, FeatureConfig.PersonalChamsMaterial, function(v)
    FeatureConfig.PersonalChamsMaterial = v
    EnsurePersonalChams()
end)
pcSection.Add(pcMaterialDD.Row)

local pcFillSlider = Slider(visualsPage, "fill transparency", 0, 1, FeatureConfig.PersonalChamsFill, function(v)
    FeatureConfig.PersonalChamsFill = v
    if personalChamsHighlight then personalChamsHighlight.FillTransparency = v end
end, 2)
pcSection.Add(pcFillSlider.Row)

local pcOutlineSlider = Slider(visualsPage, "outline transparency", 0, 1, FeatureConfig.PersonalChamsOutline, function(v)
    FeatureConfig.PersonalChamsOutline = v
    if personalChamsHighlight then personalChamsHighlight.OutlineTransparency = v end
end, 2)
pcSection.Add(pcOutlineSlider.Row)

local pcColorRSlider = Slider(visualsPage, "color r", 0, 255, FeatureConfig.PersonalChamsColorR, function(v)
    FeatureConfig.PersonalChamsColorR = v
    EnsurePersonalChams()
end)
pcSection.Add(pcColorRSlider.Row)

local pcColorGSlider = Slider(visualsPage, "color g", 0, 255, FeatureConfig.PersonalChamsColorG, function(v)
    FeatureConfig.PersonalChamsColorG = v
    EnsurePersonalChams()
end)
pcSection.Add(pcColorGSlider.Row)

local pcColorBSlider = Slider(visualsPage, "color b", 0, 255, FeatureConfig.PersonalChamsColorB, function(v)
    FeatureConfig.PersonalChamsColorB = v
    EnsurePersonalChams()
end)
pcSection.Add(pcColorBSlider.Row)


--==================================================
-- MOVEMENT PAGE
--==================================================

local movePage = tabPages.movement

local airStrafeToggle = Toggle(movePage, "air strafe", false, function(enabled)
    Notify(enabled and "Air Strafe enabled" or "Air Strafe disabled")
end, "Movement.airStrafe")

local airStrafeDistanceSlider = Slider(movePage, "strafe distance", 1, 10, FeatureConfig.AirStrafeDistance, function(v)
    FeatureConfig.AirStrafeDistance = v
end)


--==================================================
-- WORLD PAGE
--==================================================

local worldPage = tabPages.world

local ambientToggle = Toggle(worldPage, "ambient", false, function(enabled)
    ApplyLighting()
    Notify(enabled and ("Ambient: " .. SelectedAmbient) or "Ambient disabled")
end, "World.ambient")

local ambientDD = Dropdown(worldPage, "ambient color", AmbientOrder, SelectedAmbient, function(v)
    SelectedAmbient = v
    if ToggleStates["World.ambient"] or ToggleStates["World.fullbright"] then ApplyLighting() end
end)

local fbToggle = Toggle(worldPage, "fullbright", false, function(enabled)
    ApplyLighting()
    Notify(enabled and "Fullbright enabled" or "Fullbright disabled")
end, "World.fullbright")

--==================================================
-- SETTINGS PAGE
--==================================================

local settingsPage = tabPages.settings

local schemeDD = Dropdown(settingsPage, "color scheme", SCHEME_ORDER, styleSettings.SchemeName, function(v)
    styleSettings.SchemeName = v
    applyScheme(COLOR_SCHEMES[v])
    RefreshESPColors()
    fovStroke.Color = C.accent
end)

local fontDD = Dropdown(settingsPage, "font", FONT_ORDER, styleSettings.FontName, function(v)
    styleSettings.FontName = v
    applyFont(v)
end)

--==================================================
-- WATERMARK
--==================================================

local watermark = new("Frame", {
    Name = "Watermark", AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(230, 22),
    BackgroundColor3 = C.bg, BackgroundTransparency = 0.2, BorderSizePixel = 0,
    ZIndex = 50,
}, gui)
corner(watermark, 6)
stroke(watermark, C.accent, 1)

local watermarkLabel = text(watermark, {
    Size = UDim2.fromScale(1, 1), TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 51,
})

local watermarkFrames, watermarkAccum, watermarkFps = 0, 0, 0
RunService.RenderStepped:Connect(function(dt)
    watermarkFrames += 1
    watermarkAccum += dt
    if watermarkAccum >= 0.5 then
        watermarkFps = math.floor(watermarkFrames / watermarkAccum + 0.5)
        watermarkFrames, watermarkAccum = 0, 0
    end
    watermarkLabel.Text = string.format("violet.luau | %s | %d fps", lp.Name, watermarkFps)
end)

--==================================================
-- OPEN / CLOSE
--==================================================

local openBtn = new("TextButton", {
    Name = "OpenButton", Size = UDim2.fromOffset(38, 32),
    Position = UDim2.new(0, 10, 0.5, -16),
    BackgroundColor3 = C.bg, Text = "</>", Font = FONT, TextSize = 12,
    TextColor3 = C.text, AutoButtonColor = false,
}, gui)
corner(openBtn, 6)
stroke(openBtn, C.accent, 1)
gradient(openBtn, Color3.fromRGB(30, 24, 44), Color3.fromRGB(6, 6, 8), 90)

local isOpen = true
local fullSize = main.Size
local animToken = 0
local function setOpen(value)
    isOpen = value
    animToken += 1
    local token = animToken
    if value then
        main.Visible = true
        main.Size = UDim2.fromOffset(W, 0)
        tween(main, 0.28, { Size = fullSize }, Enum.EasingStyle.Quint)
    else
        tween(main, 0.18, { Size = UDim2.fromOffset(W, 0) },
            Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        task.delay(0.18, function()
            if token == animToken and not isOpen then main.Visible = false end
        end)
    end
end

-- PC keyboard toggle: RightShift opens/closes the main UI.
-- The floating </> button remains available for touch/mobile users.
UIS.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        setOpen(not isOpen)
    end
end)

local btnMoved = false
openBtn.Activated:Connect(function()
    if btnMoved then btnMoved = false; return end
    setOpen(not isOpen)
end)

do
    local dragging, moved = false, false
    local startPosition, startInput
    openBtn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true; moved = false
            startPosition = openBtn.Position
            startInput = input.Position
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = input.Position - startInput
            if delta.Magnitude > 6 then moved = true; btnMoved = true end
            if moved then
                openBtn.Position = UDim2.new(
                    startPosition.X.Scale, startPosition.X.Offset + delta.X,
                    startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
            end
        end
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
end

--==================================================
-- INITIALIZE
--==================================================

SyncMasterESP()
selectTab("combat", true)
captureThemeRegistry()
applyScheme(COLOR_SCHEMES[styleSettings.SchemeName])
applyFont(styleSettings.FontName)
fovStroke.Color = C.accent

for _, p in ipairs(Players:GetPlayers()) do
    if p ~= lp then CreateESP(p) end
end
RefreshESP()

print("[violet.luau] sway.npc UI edition loaded")
