
type Module = {[string]: any}

local function create(Options)

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local StatsService = game:GetService("Stats")
local MarketplaceService = game:GetService("MarketplaceService")
local LocalPlayer = Players.LocalPlayer
assert(LocalPlayer, "run this on the client")

local env = type(getgenv) == "function" and getgenv() or {}

if type(Options) ~= "table" then
    Options = {}
end
local function opt(key, default)
    local value = Options[key]
    if value == nil then
        return default
    end
    return value
end
local GuiRoot = LocalPlayer:WaitForChild("PlayerGui")
local hiddenOk, hiddenRoot = pcall(function()
    if type(gethui) == "function" then
        return gethui()
    end
    local core = game:GetService("CoreGui")
    core:GetChildren()
    return core
end)
if hiddenOk and typeof(hiddenRoot) == "Instance" then
    GuiRoot = hiddenRoot
end

local rgb = Color3.fromRGB
local NAME = tostring(opt("Name", "Hoopr"))
local FOLDER = tostring(opt("Folder", NAME))
local CONFIG_TITLE = tostring(opt("ConfigTitle", "Config"))
local TITLE = tostring(opt("Title", NAME))
local TITLE_SUFFIX = tostring(opt("TitleSuffix", ".UI"))
local PLAYER_TITLE = tostring(opt("PlayerListTitle", "Players"))
local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and not UserInputService.MouseEnabled
local WIDTH, HEIGHT = 602, 366
if IS_MOBILE then
    WIDTH, HEIGHT = 420, 410
end
local MIN_WIDTH, MIN_HEIGHT, EDGE = 420, IS_MOBILE and 410 or 366, 5
local DOCK_WIDTH, PROFILE_HEIGHT, CARD_HEIGHT = 230, 129, 224
local TITLE_HEIGHT, TAB_HEIGHT, GAP = 20, 24, 6
local FONT = Font.fromEnum(Enum.Font.Arial)
local BOLD = Font.fromEnum(Enum.Font.ArialBold)
local TEXT_SIZE = 10
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

local Theme = {
    ["accent"] = typeof(Options.Accent) == "Color3" and Options.Accent or rgb(91, 143, 240),
    ["fill"] = rgb(16, 16, 16),
    ["bevelOuter"] = rgb(23, 23, 23),
    ["bevelInner"] = rgb(30, 30, 30),
    ["pad"] = rgb(20, 20, 20),
    ["tabLine"] = rgb(30, 30, 30),
    ["tabShine"] = rgb(23, 23, 23),
    ["tabTop"] = rgb(21, 21, 23),
    ["tabBottom"] = rgb(16, 16, 18),
    ["groupEdge"] = rgb(5, 5, 5),
    ["groupLine"] = rgb(34, 34, 34),
    ["dot"] = rgb(22, 22, 22),
    ["padDot"] = rgb(27, 27, 27),
    ["checkLine"] = rgb(31, 30, 31),
    ["checkBody"] = rgb(15, 14, 14),
    ["checkLight"] = rgb(58, 58, 62),
    ["checkDark"] = rgb(36, 36, 40),
    ["boxTop"] = rgb(23, 23, 23),
    ["boxBottom"] = rgb(20, 20, 20),
    ["fieldShine"] = rgb(32, 32, 32),
    ["fieldTop"] = rgb(26, 26, 26),
    ["fieldBottom"] = rgb(18, 18, 18),
    ["rowHover"] = rgb(30, 30, 30),
    ["trackTop"] = rgb(11, 11, 11),
    ["trackBottom"] = rgb(20, 20, 20),
    ["healthLow"] = rgb(206, 74, 74),
    ["healthMid"] = rgb(219, 174, 70),
    ["healthHigh"] = rgb(94, 188, 108),
    ["title"] = rgb(235, 235, 240),
    ["tab"] = rgb(128, 128, 134),
    ["tabHover"] = rgb(175, 175, 180),
    ["caption"] = rgb(118, 118, 124),
    ["dim"] = rgb(118, 118, 124),
    ["label"] = rgb(198, 198, 203),
    ["value"] = rgb(226, 226, 231),
    ["sign"] = rgb(240, 240, 245),
    ["key"] = rgb(150, 150, 156),
}

local KEY_LABELS = {
    ["MouseButton2"] = "M2",
    ["MouseButton3"] = "M3",
    ["LeftShift"] = "LShift",
    ["RightShift"] = "RShift",
    ["LeftControl"] = "LCtrl",
    ["RightControl"] = "RCtrl",
    ["LeftAlt"] = "LAlt",
    ["RightAlt"] = "RAlt",
}

local PAGES = {}
for _, entry in ipairs(type(Options.Tabs) == "table" and Options.Tabs or {}) do
    table.insert(PAGES, entry)
end
table.insert(PAGES, {"Settings", {"Menu"}})
local SETTINGS_TAB = #PAGES

local Settings = {}
local Store = {["painters"] = {}, ["defaults"] = {}, ["skip"] = {}}

function Store.define(key, value, painter)
    Settings[key] = value
    Store.defaults[key] = value
    if painter then
        Store.painters[key] = painter
        painter(value, true)
    end
end

function Store.set(key, value)
    if Settings[key] == value then
        return
    end
    Settings[key] = value
    local painter = Store.painters[key]
    if painter then
        painter(value, false)
    end
    if Store.changed then
        Store.changed(key)
    end
end

local Watermark: Module = {}
local Ui: Module, Popup: Module, Binds: Module, Window: Module, Tabs: Module, Group: Module, Config: Module, List: Module = {}, {}, {}, {}, {}, {}, {}, {}

Ui.connections = {}

function Ui.track(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(Ui.connections, connection)
    return connection
end

function Ui.new(class, parent, props)
    local object = Instance.new(class)
    if object:IsA("GuiObject") then
        object.BorderSizePixel = 0
        if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
            object.FontFace = FONT
            object.TextSize = TEXT_SIZE
            object.TextColor3 = Theme.label
            object.BackgroundTransparency = 1
        end
        if object:IsA("GuiButton") then
            object.AutoButtonColor = false
        end
    end
    for key, value in pairs(props) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

function Ui.frame(parent, color, props)
    props = props or {}
    props["BackgroundColor3"] = color
    return Ui.new("Frame", parent, props)
end

function Ui.inset(parent, color, left, top, right, bottom)
    top, right = top or left, right or left
    bottom = bottom or top
    return Ui.new("Frame", parent, {
        ["Position"] = UDim2.fromOffset(left, top),
        ["Size"] = UDim2.new(1, -(left + right), 1, -(top + bottom)),
        ["BackgroundColor3"] = color or BLACK,
        ["BackgroundTransparency"] = color and 0 or 1,
    })
end

function Ui.fade(object, top, bottom)
    object.BackgroundColor3 = WHITE
    return Ui.new("UIGradient", object, {
        ["Rotation"] = 90,
        ["Color"] = ColorSequence.new(top, bottom),
    })
end

function Ui.bevel(parent, position, size)
    local edge = Ui.frame(parent, BLACK, {
        ["Position"] = position,
        ["Size"] = size,
    })
    local outer = Ui.inset(edge, Theme.bevelOuter, 1)
    local inner = Ui.inset(outer, Theme.bevelInner, 1)
    local pad = Ui.inset(inner, Theme.pad, 1)
    return Ui.inset(pad, BLACK, 4), pad
end

Ui.roots = {}

function Ui.offset(object)
    local x, y = 0, 0
    while object and not Ui.roots[object] do
        x += object.Position.X.Offset
        y += object.Position.Y.Offset
        object = object.Parent
    end
    return x, y
end

function Ui.dots(parent, color)
    local grid = Ui.new("Frame", parent, {
        ["Size"] = UDim2.fromScale(1, 1),
        ["BackgroundTransparency"] = 1,
        ["ClipsDescendants"] = true,
        ["ZIndex"] = 0,
    })
    local left, top = Ui.offset(parent)
    local y, x = (2 - top) % 4, (3 - left) % 4 - 4
    Window.fit(function(width, height)
        while y <= height do
            Ui.frame(grid, color or Theme.dot, {
                ["Position"] = UDim2.fromOffset(0, y),
                ["Size"] = UDim2.new(1, 0, 0, 1),
            })
            y += 4
        end
        while x <= width do
            Ui.frame(grid, parent.BackgroundColor3, {
                ["Position"] = UDim2.fromOffset(x, 0),
                ["Size"] = UDim2.new(0, 3, 1, 0),
                ["ZIndex"] = 2,
            })
            x += 4
        end
    end)
    return grid
end

function Ui.cell(parent, position, size)
    local cell = Ui.frame(parent, Theme.tabLine, {
        ["Position"] = position,
        ["Size"] = size,
    })
    local shine = Ui.inset(cell, Theme.tabShine, 0, 1, 0, 0)
    local body = Ui.inset(shine, WHITE, 0, 1, 0, 0)
    Ui.fade(body, Theme.tabTop, Theme.tabBottom)
    return cell
end

function Ui.text(parent, text, props)
    props["Text"] = text
    props["ZIndex"] = 3
    return Ui.new("TextLabel", parent, props)
end

function Ui.tween(object, goal, time, direction, done)
    local info = TweenInfo.new(time or .15, Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
    local tween = TweenService:Create(object, info, goal)
    if done then
        tween.Completed:Connect(done)
    end
    tween:Play()
    return tween
end

function Ui.isPress(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

Ui.scale = 1

function Ui.origin()
    local main = Window.main
    return main.AbsolutePosition - Vector2.new(main.Position.X.Offset, main.Position.Y.Offset) * Ui.scale
end

function Ui.inside(object, point)
    local position, size = object.AbsolutePosition, object.AbsoluteSize
    return point.X >= position.X and point.Y >= position.Y
        and point.X <= position.X + size.X and point.Y <= position.Y + size.Y
end

function Ui.hover(button, target, property, normal, lit)
    button.MouseEnter:Connect(function()
        Ui.tween(target, {[property] = lit()}, .12)
    end)
    button.MouseLeave:Connect(function()
        Ui.tween(target, {[property] = normal()}, .2)
    end)
end

function Ui.box(parent, title, props, centered)
    local frame = Ui.frame(parent, Theme.groupEdge, props)
    local border = Ui.inset(frame, Theme.groupLine, 1)
    Ui.inset(border, Theme.fill, 1)
    Ui.text(frame, title, {
        ["Position"] = UDim2.fromOffset(7, 4),
        ["Size"] = UDim2.new(1, -14, 0, 20),
        ["TextColor3"] = Theme.caption,
        ["TextXAlignment"] = centered and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,
    })
    return frame
end

function Ui.bar(parent, props)
    local edge = Ui.frame(parent, BLACK, props)
    local body = Ui.inset(edge, WHITE, 1)
    Ui.fade(body, Theme.trackTop, Theme.trackBottom)
    local fill = Ui.frame(body, WHITE, {
        ["Size"] = UDim2.fromScale(0, 1),
        ["ClipsDescendants"] = true,
    })
    local paint = Ui.fade(fill, Theme.accent, Theme.accent)
    Ui.tint(paint, Theme.accent)
    local gloss = Ui.frame(fill, WHITE, {
        ["Size"] = UDim2.new(1, 0, 0, 1),
        ["BackgroundTransparency"] = .72,
    })
    Ui.frame(fill, WHITE, {
        ["AnchorPoint"] = Vector2.new(1, 0),
        ["Position"] = UDim2.fromScale(1, 0),
        ["Size"] = UDim2.new(0, 1, 1, 0),
        ["BackgroundTransparency"] = .55,
    })
    return edge, fill, paint, gloss
end

function Ui.tint(gradient, color)
    gradient.Color = ColorSequence.new(color:Lerp(WHITE, .08), color:Lerp(BLACK, .32))
end

function Ui.checker(parent, width, height)
    local base = Ui.frame(parent, Theme.checkLight, {
        ["Size"] = UDim2.fromScale(1, 1),
        ["ClipsDescendants"] = true,
    })
    for y = 0, height - 1, 4 do
        for x = y / 4 % 2 * 4, width - 1, 8 do
            Ui.frame(base, Theme.checkDark, {
                ["Position"] = UDim2.fromOffset(x, y),
                ["Size"] = UDim2.fromOffset(4, 4),
            })
        end
    end
    return base
end

function Ui.field(parent, props)
    local edge = Ui.frame(parent, BLACK, props)
    local shine = Ui.inset(edge, Theme.fieldShine, 1)
    local body = Ui.inset(shine, WHITE, 0, 1, 0, 0)
    Ui.fade(body, Theme.fieldTop, Theme.fieldBottom)
    local button = Ui.new("TextButton", edge, {
        ["Size"] = UDim2.fromScale(1, 1),
        ["Text"] = "",
        ["ZIndex"] = 4,
    })
    return edge, shine, button
end

function Popup.close()
    local current = Popup.current
    if not current then
        return
    end
    Popup.current = nil
    current.closed()
    local frame = current.frame
    Ui.tween(frame, {["Size"] = UDim2.fromOffset(frame.Size.X.Offset, 0)}, .12, Enum.EasingDirection.In, function()
        frame:Destroy()
    end)
end

function Popup.open(owner, options, picked, pick, closed, wide)
    Popup.close()
    local width = wide or owner.AbsoluteSize.X / Ui.scale
    local height = #options * 18 + 2
    local place = (owner.AbsolutePosition - Ui.origin()) / Ui.scale
    local ownerSize = owner.AbsoluteSize / Ui.scale
    local frame = Ui.frame(Window.screen, BLACK, {
        ["Name"] = "Popup",
        ["Position"] = UDim2.fromOffset(place.X + ownerSize.X - width, place.Y + ownerSize.Y - 1),
        ["Size"] = UDim2.fromOffset(width, 0),
        ["ClipsDescendants"] = true,
        ["ZIndex"] = 50,
    })
    local inner = Ui.frame(frame, Theme.pad, {
        ["Position"] = UDim2.fromOffset(1, 1),
        ["Size"] = UDim2.fromOffset(width - 2, height - 2),
        ["ZIndex"] = 50,
    })
    for i, option in ipairs(options) do
        local row = Ui.new("TextButton", inner, {
            ["Position"] = UDim2.fromOffset(0, (i - 1) * 18),
            ["Size"] = UDim2.new(1, 0, 0, 18),
            ["BackgroundColor3"] = Theme.rowHover,
            ["Text"] = "",
            ["ZIndex"] = 51,
        })
        local label = Ui.text(row, option, {
            ["Position"] = UDim2.fromOffset(6, 0),
            ["Size"] = UDim2.new(1, -12, 1, 0),
            ["TextXAlignment"] = Enum.TextXAlignment.Left,
            ["TextColor3"] = option == picked and Theme.accent or Theme.value,
        })
        label.ZIndex = 53
        Ui.hover(row, row, "BackgroundTransparency", function()
            return 1
        end, function()
            return 0
        end)
        row.Activated:Connect(function()
            pick(option)
            Popup.close()
        end)
    end
    Popup.current = {["frame"] = frame, ["owner"] = owner, ["closed"] = closed}
    Ui.tween(frame, {["Size"] = UDim2.fromOffset(width, height)}, .15)
end

function Popup.panel(owner, width, height, closed)
    Popup.close()
    local place = (owner.AbsolutePosition - Ui.origin()) / Ui.scale
    local ownerSize = owner.AbsoluteSize / Ui.scale
    local frame = Ui.frame(Window.screen, BLACK, {
        ["Name"] = "Popup",
        ["Position"] = UDim2.fromOffset(place.X + ownerSize.X - width, place.Y + ownerSize.Y + 2),
        ["Size"] = UDim2.fromOffset(width, 0),
        ["ClipsDescendants"] = true,
        ["Active"] = true,
        ["ZIndex"] = 50,
    })
    local inner = Ui.frame(frame, Theme.pad, {
        ["Position"] = UDim2.fromOffset(1, 1),
        ["Size"] = UDim2.fromOffset(width - 2, height - 2),
    })
    Popup.current = {["frame"] = frame, ["owner"] = owner, ["closed"] = closed or function() end}
    Ui.tween(frame, {["Size"] = UDim2.fromOffset(width, height)}, .15)
    return inner
end

function Popup.outside(point)
    local current = Popup.current
    if current and not Ui.inside(current.frame, point) and not Ui.inside(current.owner, point) then
        Popup.close()
    end
end

Binds.keys = {}
Binds.held = {}
Binds.toggled = {}
Binds.MODES = {"Hold", "Toggle", "Always"}

function Binds.label(name)
    if name == "None" then
        return "–"
    end
    return KEY_LABELS[name] or name
end

function Binds.inputName(input)
    if input.UserInputType == Enum.UserInputType.Keyboard then
        return input.KeyCode.Name
    end
    if input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
        return input.UserInputType.Name
    end
    return nil
end

function Binds.cancel()
    local waiting = Binds.waiting
    if waiting then
        Binds.waiting = nil
        Store.painters[waiting](Settings[waiting], true)
    end
end

function Binds.capture(input)
    local waiting = Binds.waiting
    if not waiting then
        return false
    end
    if input.KeyCode == Enum.KeyCode.Escape then
        Binds.cancel()
        return true
    end
    if input.KeyCode == Enum.KeyCode.Backspace or input.KeyCode == Enum.KeyCode.Delete then
        Binds.waiting = nil
        Store.set(waiting, "None")
        Store.painters[waiting](Settings[waiting], true)
        return true
    end
    local name = Binds.inputName(input)
    if name then
        Binds.waiting = nil
        table.clear(Binds.held)
        table.clear(Binds.toggled)
        Store.set(waiting, name)
        Store.painters[waiting](Settings[waiting], true)
        return true
    end
    if Ui.isPress(input) then
        Binds.cancel()
    end
    return false
end

function Binds.press(input)
    local name = Binds.inputName(input)
    if not name then
        return
    end
    if name == Settings.menuKey then
        Window.setVisible(not Window.visible)
        return
    end
    for flag, bindKey in pairs(Binds.keys) do
        if Settings[bindKey] == name then
            if Settings[flag .. "Mode"] == "Toggle" then
                Binds.toggled[flag] = not Binds.toggled[flag] or nil
            else
                Binds.held[flag] = true
            end
        end
    end
end

function Binds.release(input)
    local name = Binds.inputName(input)
    if not name then
        return
    end
    for flag, bindKey in pairs(Binds.keys) do
        if Settings[bindKey] == name then
            Binds.held[flag] = nil
        end
    end
end

function Binds.active(flag)
    if Settings[flag] ~= true then
        return false
    end
    local mode = Settings[flag .. "Mode"]
    if mode == "Always" then
        return true
    elseif mode == "Toggle" then
        return Binds.toggled[flag] == true
    end
    return Binds.held[flag] == true
end

function Binds.button(parent, key, default, flag)
    local edge = Ui.frame(parent, BLACK, {
        ["AnchorPoint"] = Vector2.new(1, 0),
        ["Position"] = UDim2.new(1, 0, 0, 2),
        ["Size"] = UDim2.fromOffset(27, 13),
    })
    local body = Ui.inset(edge, WHITE, 1)
    Ui.fade(body, Theme.boxTop, Theme.boxBottom)
    local text = Ui.text(edge, "", {
        ["Position"] = UDim2.fromOffset(0, -1),
        ["Size"] = UDim2.fromScale(1, 1),
        ["TextColor3"] = Theme.key,
    })
    local button = Ui.new("TextButton", edge, {
        ["Size"] = UDim2.fromScale(1, 1),
        ["Text"] = "",
        ["ZIndex"] = 4,
    })
    local function fit()
        edge.Size = UDim2.fromOffset(math.max(27, text.TextBounds.X + 12), 13)
    end
    button.Activated:Connect(function()
        Binds.cancel()
        Popup.close()
        Binds.waiting = key
        text.Text = "..."
        text.TextColor3 = Theme.accent
        fit()
    end)
    Store.define(key, default, function(value)
        text.Text = Binds.label(value)
        text.TextColor3 = Theme.key
        fit()
    end)
    if flag then
        local mode = flag .. "Mode"
        Store.define(mode, "Hold", function()
            Binds.held[flag] = nil
            Binds.toggled[flag] = nil
        end)
        button.MouseButton2Click:Connect(function()
            Binds.cancel()
            if Popup.current and Popup.current.owner == edge then
                Popup.close()
                return
            end
            Popup.open(edge, Binds.MODES, Settings[mode], function(option)
                Store.set(mode, option)
            end, function() end, 54)
        end)
    end
    return edge
end

Window.visible = true

function Window.setVisible(visible)
    Window.visible = visible
    if Window.toggleButton then
        Window.toggleButton.Text = visible and "close" or "open"
    end
    Popup.close()
    Binds.cancel()
    Window.pointer = nil
    Window.fade(visible)
end

function Window.collect()
    local list = {}
    local function add(object, property)
        local base = object[property]
        if base < 1 then
            table.insert(list, {object, property, base})
        end
    end
    local function scan(object)
        if not object:IsA("GuiObject") then
            return
        end
        add(object, "BackgroundTransparency")
        if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
            add(object, "TextTransparency")
            add(object, "TextStrokeTransparency")
        elseif object:IsA("ImageLabel") or object:IsA("ImageButton") then
            add(object, "ImageTransparency")
        end
    end
    scan(Window.main)
    for _, object in ipairs(Window.main:GetDescendants()) do
        scan(object)
    end
    return list
end

function Window.blend()
    local fading = Window.fading
    if not fading then
        return
    end
    local amount = Window.openness.Value
    for _, entry in ipairs(fading) do
        entry[1][entry[2]] = 1 - (1 - entry[3]) * amount
    end
end

function Window.fade(open)
    local main = Window.main
    if not Window.fading then
        Window.fading = Window.collect()
        Window.blend()
    end
    main.Visible = true
    if Window.motion then
        Window.motion:Cancel()
    end
    local goal = open and 1 or 0
    local time = math.abs(goal - Window.openness.Value) * (open and .22 or .16)
    local info = TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
    local motion = TweenService:Create(Window.openness, info, {["Value"] = goal})
    Window.motion = motion
    motion.Completed:Connect(function(state)
        if state ~= Enum.PlaybackState.Completed or Window.motion ~= motion or not Window.fading then
            return
        end
        local fading = Window.fading
        Window.fading, Window.motion = nil, nil
        main.Visible = open
        for _, entry in ipairs(fading) do
            entry[1][entry[2]] = entry[3]
        end
    end)
    motion:Play()
end

function Window.view()
    local camera = workspace.CurrentCamera
    local size = camera and camera.ViewportSize or Vector2.new(1280, 720)
    return size / Ui.scale
end

function Window.clamp()
    local main = Window.main
    if not main then
        return
    end
    local view = Window.view()
    local width = main.Size.X.Offset + GAP + DOCK_WIDTH * 2
    local height = main.Size.Y.Offset
    local x = math.clamp(main.Position.X.Offset, 0, math.max(0, view.X - width))
    local y = math.clamp(main.Position.Y.Offset, 0, math.max(0, view.Y - height))
    main.Position = UDim2.fromOffset(x, y)
end

function Window.rescale()
    local main = Window.main
    if not main or not Window.uiscale then
        return
    end
    local camera = workspace.CurrentCamera
    local view = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local total = main.Size.X.Offset + GAP + DOCK_WIDTH * 2
    Ui.scale = math.clamp(math.min(view.X / (total + 20), view.Y / (main.Size.Y.Offset + 24)), 0.2, 1)
    Window.uiscale.Scale = Ui.scale
    Window.clamp()
end

function Window.drag(handle, target, clamp)
    handle.InputBegan:Connect(function(input)
        if not Ui.isPress(input) or Window.fading then
            return
        end
        Popup.close()
        local start, origin = input.Position, target.Position
        Window.pointer = {
            ["touch"] = input.UserInputType == Enum.UserInputType.Touch and input or nil,
            ["move"] = function(position)
                local delta = (position - start) / Ui.scale
                target.Position = origin + UDim2.fromOffset(delta.X, delta.Y)
                if clamp then
                    clamp()
                end
            end,
        }
    end)
end

Window.fitters = {}

function Window.fit(callback)
    table.insert(Window.fitters, callback)
    local size = Window.main.Size
    callback(size.X.Offset, size.Y.Offset)
end

function Window.refit()
    local size = Window.main.Size
    for _, callback in ipairs(Window.fitters) do
        callback(size.X.Offset, size.Y.Offset)
    end
end

function Window.resize(input, point)
    local main = Window.main
    if not Window.visible or Window.fading or Popup.current or not Ui.inside(main, point) then
        return false
    end
    local spot, size = point - main.AbsolutePosition, main.AbsoluteSize
    local h = spot.X <= EDGE and -1 or spot.X >= size.X - EDGE and 1 or 0
    local v = spot.Y <= EDGE and -1 or spot.Y >= size.Y - EDGE and 1 or 0
    if h == 0 and v == 0 then
        return false
    end
    Binds.cancel()
    local camera = workspace.CurrentCamera
    local view = (camera and camera.ViewportSize or Vector2.new(1920, 1080)) / Ui.scale
    local start, origin = input.Position, main.Position
    local width, height = main.Size.X.Offset, main.Size.Y.Offset
    Window.pointer = {
        ["touch"] = input.UserInputType == Enum.UserInputType.Touch and input or nil,
        ["move"] = function(position)
            local delta = (position - start) / Ui.scale
            local w = math.clamp(math.floor(width + delta.X * h), MIN_WIDTH, math.max(MIN_WIDTH, view.X - GAP - DOCK_WIDTH * 2))
            local t = math.clamp(math.floor(height + delta.Y * v), MIN_HEIGHT, math.max(MIN_HEIGHT, view.Y))
            w -= w % 2
            main.Size = UDim2.fromOffset(w, t)
            main.Position = origin + UDim2.fromOffset(h < 0 and width - w or 0, v < 0 and height - t or 0)
            Window.clamp()
        end,
    }
    return true
end

function Window.build()
    local old = env[NAME .. "Unload"]
    if type(old) == "function" then
        pcall(old)
    end
    for _, child in ipairs(GuiRoot:GetChildren()) do
        if child:GetAttribute("MenuOwner") == NAME then
            child:Destroy()
        end
    end
    local screen = Ui.new("ScreenGui", GuiRoot, {
        ["Name"] = "Menu",
        ["ResetOnSpawn"] = false,
        ["IgnoreGuiInset"] = true,
        ["DisplayOrder"] = 90,
        ["ZIndexBehavior"] = Enum.ZIndexBehavior.Sibling,
    })
    screen:SetAttribute("MenuOwner", NAME)
    Window.screen = screen

    local camera = workspace.CurrentCamera
    local view = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local totalW = WIDTH + GAP + DOCK_WIDTH * 2
    Ui.scale = math.clamp(math.min(view.X / (totalW + 20), view.Y / (HEIGHT + 24)), 0.2, 1)
    Window.uiscale = Ui.new("UIScale", screen, {["Scale"] = Ui.scale})
    local sw, sh = view.X / Ui.scale, view.Y / Ui.scale
    local main = Ui.frame(screen, BLACK, {
        ["Name"] = "Window",
        ["Position"] = UDim2.fromOffset(math.max(0, math.floor((sw - totalW) / 2)), math.max(0, math.floor((sh - HEIGHT) / 2))),
        ["Size"] = UDim2.fromOffset(WIDTH, HEIGHT),
        ["Active"] = true,
    })
    Window.main = main
    Ui.roots[main] = true
    Window.openness = Ui.new("NumberValue", screen, {["Value"] = 1})
    Window.openness:GetPropertyChangedSignal("Value"):Connect(Window.blend)
    main:GetPropertyChangedSignal("Size"):Connect(Window.refit)
    local fill = Ui.inset(main, Theme.fill, 1)

    Ui.dots(fill)
    local holder, ring = Ui.bevel(fill, UDim2.fromOffset(4, 4), UDim2.new(1, -8, 1, -8))
    Window.holder = holder
    Ui.dots(ring, Theme.padDot)
    Window.holder.BackgroundColor3 = Theme.pad
    Ui.dots(Window.holder, Theme.padDot)

    local titleEdge = Ui.frame(Window.holder, BLACK, {
        ["Size"] = UDim2.new(1, 0, 0, TITLE_HEIGHT + 2),
    })
    local titleBar = Ui.cell(titleEdge, UDim2.fromOffset(1, 1), UDim2.new(1, -2, 0, TITLE_HEIGHT))
    titleBar.Active = true
    local function escape(text)
        return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
    end
    Ui.text(titleBar, ("<font color=\"#%s\">%s</font>%s"):format(Theme.accent:ToHex(), escape(TITLE), escape(TITLE_SUFFIX)), {
        ["Size"] = UDim2.fromScale(1, 1),
        ["RichText"] = true,
        ["FontFace"] = BOLD,
        ["TextColor3"] = Theme.title,
    })
    local sizeText = Ui.text(titleBar, "", {
        ["AnchorPoint"] = Vector2.new(1, 0),
        ["Position"] = UDim2.new(1, -8, 0, 0),
        ["Size"] = UDim2.new(0, 80, 1, 0),
        ["TextColor3"] = Theme.tab,
        ["TextXAlignment"] = Enum.TextXAlignment.Right,
    })
    Window.fit(function(width, height)
        sizeText.Text = width .. "x" .. height
    end)
    Window.drag(titleBar, main, Window.clamp)
end

function Tabs.row(parent, position, size, widthOf, names, changed)
    local count = #names
    local row = {
        ["frame"] = Ui.frame(parent, BLACK, {
            ["Position"] = position,
            ["Size"] = size,
            ["ZIndex"] = 3,
        }),
        ["labels"] = {},
        ["cells"] = {},
        ["picked"] = 1,
    }
    for i, name in ipairs(names) do
        local cell = Ui.cell(row.frame, UDim2.fromOffset(0, 1), UDim2.fromOffset(0, TAB_HEIGHT))
        row.cells[i] = cell
        local label = Ui.text(cell, name, {
            ["Size"] = UDim2.fromScale(1, 1),
            ["TextColor3"] = i == 1 and WHITE or Theme.tab,
        })
        local button = Ui.new("TextButton", cell, {
            ["Size"] = UDim2.fromScale(1, 1),
            ["Text"] = "",
            ["ZIndex"] = 4,
        })
        Ui.hover(button, label, "TextColor3", function()
            return row.picked == i and WHITE or Theme.tab
        end, function()
            return row.picked == i and WHITE or Theme.tabHover
        end)
        button.Activated:Connect(function()
            if row.picked == i then
                return
            end
            row.picked = i
            for index, other in ipairs(row.labels) do
                Ui.tween(other, {["TextColor3"] = index == i and WHITE or Theme.tab})
            end
            changed()
        end)
        row.labels[i] = label
    end
    Window.fit(function(width, height)
        local room = widthOf(width, height) - 2 - (count - 1)
        local base = math.floor(room / count)
        local extra = room - base * count
        local x = 1
        for i, cell in ipairs(row.cells) do
            local w = base + (i <= extra and 1 or 0)
            cell.Position = UDim2.fromOffset(x, 1)
            cell.Size = UDim2.fromOffset(w, TAB_HEIGHT)
            x += w + 1
        end
    end)
    return row
end

function Tabs.build()
    local holder = Window.holder
    local top = TITLE_HEIGHT + 2 + GAP
    local step = TAB_HEIGHT + 2 + GAP
    local box, ring = Ui.bevel(holder, UDim2.fromOffset(0, top + step), UDim2.new(1, 0, 1, -(top + step)))
    Ui.dots(ring, Theme.padDot)
    local content = Ui.inset(box, Theme.fill, 1)
    Ui.dots(content)

    Tabs.pages = {}
    Tabs.subRows = {}
    local names = {}
    for m, entry in ipairs(PAGES) do
        names[m] = entry[1]
    end
    Tabs.mainRow = Tabs.row(holder, UDim2.fromOffset(0, top), UDim2.new(1, 0, 0, TAB_HEIGHT + 2), function(width)
        return width - 24
    end, names, Tabs.show)
    for m, entry in ipairs(PAGES) do
        Tabs.subRows[m] = Tabs.row(content, UDim2.fromOffset(5, 5), UDim2.new(0.5, -9, 0, TAB_HEIGHT + 2), function(width)
            return (width - 58) / 2
        end, entry[2], Tabs.show)
        Tabs.pages[m] = {}
        for s in ipairs(entry[2]) do
            local page = {
                ["frame"] = Ui.new("Frame", content, {
                    ["Size"] = UDim2.fromScale(1, 1),
                    ["BackgroundTransparency"] = 1,
                    ["ZIndex"] = 2,
                }),
                ["columns"] = {{}, {}},
                ["header"] = entry[3] ~= nil,
            }
            if entry[3] then
                Tabs.row(page.frame, UDim2.new(0.5, 2, 0, 5), UDim2.new(0.5, -9, 0, TAB_HEIGHT + 2), function(width)
                    return (width - 58) / 2
                end, {entry[3]}, function() end)
            end
            Tabs.pages[m][s] = page
        end
    end
    Tabs.show()
end

function Tabs.show()
    Popup.close()
    Binds.cancel()
    local main = Tabs.mainRow.picked
    for m, pages in ipairs(Tabs.pages) do
        local sub = Tabs.subRows[m]
        sub.frame.Visible = m == main
        for s, page in ipairs(pages) do
            page.frame.Visible = m == main and s == sub.picked
        end
    end
end

function Tabs.page(main, sub)
    return Tabs.pages[main][sub]
end

function Group.new(page, column, title, centered)
    local frame = Ui.box(page.frame, title, {
        ["Position"] = column == 2 and UDim2.new(0.5, 2, 0, 5) or UDim2.fromOffset(5, 5),
        ["Size"] = UDim2.new(0.5, -9, 0, 0),
    }, centered)
    local group = {["frame"] = frame, ["y"] = 26, ["items"] = {}, ["page"] = page, ["column"] = column}
    table.insert(page.columns[column], group)
    Group.layout(page, column)
    return group
end

function Group.layout(page, column)
    local y = (column == 1 or page.header) and 7 + TAB_HEIGHT or 5
    for _, group in ipairs(page.columns[column]) do
        local height = group.y + 10
        local x = group.frame.Position.X
        group.frame.Position = UDim2.new(x.Scale, x.Offset, 0, y)
        group.frame.Size = UDim2.new(0.5, -9, 0, height)
        y += height + 6
    end
end

function Group.add(group, object, height, gap, shown)
    table.insert(group.items, {["object"] = object, ["height"] = height, ["gap"] = gap or 0, ["shown"] = shown})
    Group.reflow(group)
    return object
end

function Group.reflow(group)
    local y = 26
    for _, item in ipairs(group.items) do
        local visible = item.shown == nil or item.shown()
        item.object.Visible = visible
        if visible then
            y += item.gap
            local x = item.object.Position.X
            item.object.Position = UDim2.new(x.Scale, x.Offset, 0, y)
            y += item.height
        end
    end
    group.y = y
    Group.layout(group.page, group.column)
end

function Group.row(group, height, shown)
    return Group.add(group, Ui.new("TextButton", group.frame, {
        ["Position"] = UDim2.fromOffset(7, 0),
        ["Size"] = UDim2.new(1, -14, 0, height),
        ["Text"] = "",
        ["ZIndex"] = 2,
    }), height, 0, shown)
end

function Group.check(parent)
    local edge = Ui.frame(parent, BLACK, {
        ["Position"] = UDim2.fromOffset(0, 3),
        ["Size"] = UDim2.fromOffset(12, 12),
    })
    local line = Ui.inset(edge, Theme.checkLine, 1)
    local check = Ui.inset(line, Theme.checkBody, 1)
    local fill = Ui.new("UIGradient", check, {
        ["Rotation"] = 90,
        ["Color"] = ColorSequence.new(Theme.accent, Theme.accent:Lerp(BLACK, .18)),
        ["Enabled"] = false,
    })
    return check, fill
end

function Group.paint(key, check, fill, label, value, instant)
    local color, textColor = value and WHITE or Theme.checkBody, value and WHITE or Theme.dim
    if instant then
        check.BackgroundColor3, fill.Enabled, label.TextColor3 = color, value, textColor
        return
    end
    fill.Enabled = true
    Ui.tween(label, {["TextColor3"] = textColor})
    Ui.tween(check, {["BackgroundColor3"] = color}, nil, nil, function()
        fill.Enabled = Settings[key] == true
    end)
end

function Group.toggle(group, key, text, default, bind)
    local row = Group.row(group, 19)
    local check, fill = Group.check(row)
    local label = Ui.text(row, text, {
        ["Position"] = UDim2.fromOffset(19, -2),
        ["Size"] = UDim2.new(1, -50, 1, 0),
        ["TextColor3"] = Theme.dim,
        ["TextXAlignment"] = Enum.TextXAlignment.Left,
    })
    row.Activated:Connect(function()
        Store.set(key, not Settings[key])
    end)
    Store.define(key, default, function(value, instant)
        Group.paint(key, check, fill, label, value, instant)
    end)
    if bind then
        Binds.keys[key] = key .. "Key"
        Binds.button(row, key .. "Key", bind, key)
    end
    return row
end

function Group.hotkey(group, key, text, default)
    local row = Group.row(group, 19)
    Ui.text(row, text, {
        ["Size"] = UDim2.new(1, -40, 1, 0),
        ["TextColor3"] = Theme.label,
        ["TextXAlignment"] = Enum.TextXAlignment.Left,
    })
    Binds.button(row, key, default)
    return row
end

function Group.axis(row, key, letter, offset, changed)
    local button = Ui.new("TextButton", row, {
        ["AnchorPoint"] = Vector2.new(1, 0),
        ["Position"] = UDim2.new(1, offset, 0, 0),
        ["Size"] = UDim2.new(0, 12, 1, 0),
        ["Text"] = "",
        ["ZIndex"] = 4,
    })
    local check, fill = Group.check(button)
    local label = Ui.text(button, letter, {
        ["Position"] = UDim2.fromOffset(0, 2),
        ["Size"] = UDim2.fromOffset(12, 12),
        ["TextColor3"] = Theme.dim,
    })
    button.Activated:Connect(function()
        Store.set(key, not Settings[key])
    end)
    Store.define(key, false, function(on, instant)
        Group.paint(key, check, fill, label, on, instant)
        if not instant then
            changed()
        end
    end)
end

function Group.slider(group, key, text, low, high, default, places, shown)
    local holder = Ui.new("Frame", group.frame, {
        ["Position"] = UDim2.fromOffset(7, 0),
        ["Size"] = UDim2.new(1, -14, 0, 28),
        ["BackgroundTransparency"] = 1,
        ["ZIndex"] = 2,
    })
    Ui.text(holder, text, {
        ["Size"] = UDim2.new(1, 0, 0, 13),
        ["TextColor3"] = Theme.label,
        ["TextXAlignment"] = Enum.TextXAlignment.Left,
    })
    local edge, fill, _, gloss = Ui.bar(holder, {
        ["Position"] = UDim2.fromOffset(0, 14),
        ["Size"] = UDim2.new(1, 0, 0, 14),
    })
    local value = Ui.text(edge, "", {
        ["Position"] = UDim2.fromOffset(0, -1),
        ["Size"] = UDim2.fromScale(1, 1),
        ["TextColor3"] = Theme.value,
    })
    local button = Ui.new("TextButton", holder, {
        ["Position"] = UDim2.fromOffset(0, 12),
        ["Size"] = UDim2.new(1, 0, 0, 16),
        ["Text"] = "",
        ["ZIndex"] = 4,
    })
    Ui.hover(button, gloss, "BackgroundTransparency", function()
        return .72
    end, function()
        return .5
    end)
    Ui.hover(button, value, "TextColor3", function()
        return Theme.value
    end, function()
        return WHITE
    end)
    local scale = 10 ^ places
    local function pick()
        local point = UserInputService:GetMouseLocation() + Ui.origin()
        local ratio = math.clamp((point.X - edge.AbsolutePosition.X) / math.max(1, edge.AbsoluteSize.X), 0, 1)
        Store.set(key, math.round((low + (high - low) * ratio) * scale) / scale)
    end
    button.InputBegan:Connect(function(input)
        if not Ui.isPress(input) then
            return
        end
        Popup.close()
        Binds.cancel()
        pick()
        Window.pointer = {
            ["touch"] = input.UserInputType == Enum.UserInputType.Touch and input or nil,
            ["move"] = pick,
        }
    end)
    Store.define(key, default, function(number, instant)
        value.Text = places > 0 and string.format("%." .. places .. "f", number) or tostring(math.round(number))
        local goal = UDim2.fromScale((number - low) / (high - low), 1)
        if instant then
            fill.Size = goal
        else
            Ui.tween(fill, {["Size"] = goal}, .08)
        end
    end)
    return Group.add(group, holder, 28, 3, shown)
end

function Group.section(group, text)
    local holder = Ui.new("Frame", group.frame, {
        ["Position"] = UDim2.fromOffset(7, 0),
        ["Size"] = UDim2.new(1, -14, 0, 18),
        ["BackgroundTransparency"] = 1,
        ["ZIndex"] = 2,
    })
    Ui.text(holder, text, {
        ["Size"] = UDim2.new(1, 0, 0, 14),
        ["TextColor3"] = Theme.caption,
    })
    Ui.frame(holder, Theme.groupLine, {
        ["Position"] = UDim2.fromOffset(0, 16),
        ["Size"] = UDim2.new(1, 0, 0, 1),
    })
    return Group.add(group, holder, 18, 4)
end

function Group.axes(group, key, text, default, prefix, low, high, amount, places)
    local x, y = prefix .. "X", prefix .. "Y"
    local function refresh()
        Group.reflow(group)
    end
    local row = Group.toggle(group, key, text, default)
    Group.axis(row, x, "X", -17, refresh)
    Group.axis(row, y, "Y", 0, refresh)
    Group.slider(group, prefix .. "Amount", "Amount", low, high, amount, places, function()
        return not Settings[x] and not Settings[y]
    end)
    Group.slider(group, prefix .. "XValue", "X", low, high, amount, places, function()
        return Settings[x]
    end)
    Group.slider(group, prefix .. "YValue", "Y", low, high, amount, places, function()
        return Settings[y]
    end)
    return row
end

function Group.picker(owner, key, title)
    local alpha = key .. "Transparency"
    local h, s, v = Color3.fromHex(Settings[key]):ToHSV()
    local inner = Popup.panel(owner, 190, 211)
    local box = Ui.box(inner, title, {
        ["Position"] = UDim2.fromOffset(4, 4),
        ["Size"] = UDim2.new(1, -8, 1, -8),
    }, true)
    local function framed(y, width, height, x)
        local edge = Ui.frame(box, BLACK, {
            ["Position"] = UDim2.fromOffset(x or 7, y),
            ["Size"] = UDim2.fromOffset(width, height),
        })
        return edge, Ui.inset(edge, Theme.checkLine, 1)
    end
    local squareEdge, squareLine = framed(24, 166, 100)
    local square = Ui.inset(squareLine, WHITE, 1)
    local whites = Ui.inset(square, WHITE, 0)
    Ui.new("UIGradient", whites, {
        ["Transparency"] = NumberSequence.new(0, 1),
    })
    local blacks = Ui.inset(square, BLACK, 0)
    Ui.new("UIGradient", blacks, {
        ["Rotation"] = 90,
        ["Transparency"] = NumberSequence.new(1, 0),
    })
    local cursor = Ui.frame(square, BLACK, {
        ["AnchorPoint"] = Vector2.new(0.5, 0.5),
        ["Size"] = UDim2.fromOffset(7, 7),
        ["ZIndex"] = 2,
    })
    local dot = Ui.inset(Ui.inset(cursor, WHITE, 1), WHITE, 1)
    local hueEdge, hueLine = framed(128, 166, 10)
    local hue = Ui.inset(hueLine, WHITE, 1)
    local stops = {}
    for i = 0, 6 do
        stops[i + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6 % 1, 1, 1))
    end
    Ui.new("UIGradient", hue, {
        ["Color"] = ColorSequence.new(stops),
    })
    local marker = Ui.frame(hueEdge, BLACK, {
        ["Size"] = UDim2.fromOffset(5, 14),
        ["ZIndex"] = 2,
    })
    local tick = Ui.inset(Ui.inset(marker, WHITE, 1), WHITE, 1)
    Ui.text(box, "Transparency", {
        ["Position"] = UDim2.fromOffset(7, 142),
        ["Size"] = UDim2.fromOffset(166, 13),
        ["TextColor3"] = Theme.label,
        ["TextXAlignment"] = Enum.TextXAlignment.Left,
    })
    local barEdge, fill, _, gloss = Ui.bar(box, {
        ["Position"] = UDim2.fromOffset(7, 156),
        ["Size"] = UDim2.fromOffset(166, 14),
    })
    local percent = Ui.text(barEdge, "", {
        ["Position"] = UDim2.fromOffset(0, -1),
        ["Size"] = UDim2.fromScale(1, 1),
        ["TextColor3"] = Theme.value,
    })
    local _, fieldShine, fieldButton = Ui.field(box, {
        ["Position"] = UDim2.fromOffset(7, 176),
        ["Size"] = UDim2.fromOffset(128, 18),
    })
    fieldButton:Destroy()
    local field = Ui.new("TextBox", fieldShine, {
        ["Position"] = UDim2.fromOffset(6, 0),
        ["Size"] = UDim2.new(1, -12, 1, 0),
        ["Text"] = "",
        ["PlaceholderText"] = "#RRGGBB",
        ["PlaceholderColor3"] = Theme.caption,
        ["TextColor3"] = Theme.value,
        ["TextXAlignment"] = Enum.TextXAlignment.Center,
        ["ClearTextOnFocus"] = false,
        ["ZIndex"] = 4,
    })
    local _, previewLine = framed(176, 32, 18, 141)
    Ui.checker(Ui.inset(previewLine, WHITE, 1), 28, 14)
    local preview = Ui.inset(previewLine, WHITE, 1)
    preview.ZIndex = 2
    local typing = false
    local function show(commit)
        local color = commit and Color3.fromHSV(h, s, v) or Color3.fromHex(Settings[key])
        square.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        cursor.Position = UDim2.fromScale(s, 1 - v)
        dot.BackgroundColor3 = color
        marker.Position = UDim2.fromOffset(math.round(h * 161), -2)
        tick.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        preview.BackgroundColor3 = color
        if not typing then
            field.Text = "#" .. color:ToHex():upper()
        end
        if commit then
            Store.set(key, color:ToHex())
        end
    end
    local function fade(instant)
        local amount = Settings[alpha]
        percent.Text = amount .. "%"
        preview.BackgroundTransparency = amount / 100
        local goal = UDim2.fromScale(amount / 100, 1)
        if instant then
            fill.Size = goal
        else
            Ui.tween(fill, {["Size"] = goal}, .08)
        end
    end
    local function apply(text)
        local digits = text:gsub("[#%s]", ""):lower()
        if #digits == 3 then
            digits = digits:gsub("%x", "%0%0")
        end
        if #digits ~= 6 or digits:find("%X") then
            return false
        end
        h, s, v = Color3.fromHex(digits):ToHSV()
        Store.set(key, digits)
        show(false)
        return true
    end
    field.Focused:Connect(function()
        typing = true
    end)
    field:GetPropertyChangedSignal("Text"):Connect(function()
        if typing and #field.Text:gsub("[#%s]", "") == 6 then
            apply(field.Text)
        end
    end)
    field.FocusLost:Connect(function()
        typing = false
        if not apply(field.Text) then
            show(false)
        end
    end)
    local function point(frame)
        local spot = UserInputService:GetMouseLocation() + Ui.origin() - frame.AbsolutePosition
        local size = frame.AbsoluteSize
        return math.clamp(spot.X / math.max(1, size.X), 0, 1), math.clamp(spot.Y / math.max(1, size.Y), 0, 1)
    end
    local function grab(edge, move)
        local button = Ui.new("TextButton", edge, {
            ["Size"] = UDim2.fromScale(1, 1),
            ["Text"] = "",
            ["ZIndex"] = 4,
        })
        button.InputBegan:Connect(function(input)
            if not Ui.isPress(input) then
                return
            end
            move()
            Window.pointer = {
                ["touch"] = input.UserInputType == Enum.UserInputType.Touch and input or nil,
                ["move"] = move,
            }
        end)
        return button
    end
    grab(squareEdge, function()
        local x, y = point(square)
        s, v = x, 1 - y
        show(true)
    end)
    grab(hueEdge, function()
        h = point(hue)
        show(true)
    end)
    local slide = grab(barEdge, function()
        Store.set(alpha, math.round(point(barEdge) * 100))
        fade(false)
    end)
    Ui.hover(slide, gloss, "BackgroundTransparency", function()
        return .72
    end, function()
        return .5
    end)
    Ui.hover(slide, percent, "TextColor3", function()
        return Theme.value
    end, function()
        return WHITE
    end)
    show(false)
    fade(true)
end

function Group.color(group, text, entries)
    local row = Group.row(group, 19)
    Ui.text(row, text, {
        ["Position"] = UDim2.fromOffset(0, -2),
        ["Size"] = UDim2.new(1, -70, 1, 0),
        ["TextColor3"] = Theme.label,
        ["TextXAlignment"] = Enum.TextXAlignment.Left,
    })
    for i, entry in ipairs(entries) do
        local key = entry[1]
        local edge = Ui.frame(row, BLACK, {
            ["AnchorPoint"] = Vector2.new(1, 0),
            ["Position"] = UDim2.new(1, -(#entries - i) * 29, 0, 3),
            ["Size"] = UDim2.fromOffset(24, 12),
        })
        local line = Ui.inset(edge, Theme.checkLine, 1)
        Ui.checker(Ui.inset(line, WHITE, 1), 20, 8)
        local swatch = Ui.inset(line, WHITE, 1)
        swatch.ZIndex = 2
        Ui.new("UIGradient", swatch, {
            ["Rotation"] = 90,
            ["Color"] = ColorSequence.new(WHITE, rgb(190, 190, 190)),
        })
        local button = Ui.new("TextButton", edge, {
            ["Size"] = UDim2.fromScale(1, 1),
            ["Text"] = "",
            ["ZIndex"] = 4,
        })
        button.Activated:Connect(function()
            if Popup.current and Popup.current.owner == edge then
                Popup.close()
                return
            end
            Binds.cancel()
            Group.picker(edge, key, text)
        end)
        Store.define(key, entry[2], function(value)
            swatch.BackgroundColor3 = Color3.fromHex(value)
        end)
        Store.define(key .. "Transparency", entry[3] or 0, function(value)
            swatch.BackgroundTransparency = value / 100
        end)
    end
    return row
end

function Group.dropdown(group, key, title, options, default)
    local edge, shine, button = Ui.field(group.frame, {
        ["Position"] = UDim2.fromOffset(7, 0),
        ["Size"] = UDim2.new(1, -14, 0, 18),
        ["ZIndex"] = 2,
    })
    Group.add(group, edge, 18, 2)
    Ui.text(shine, title, {
        ["Position"] = UDim2.fromOffset(6, 0),
        ["Size"] = UDim2.new(0.5, -6, 1, 0),
        ["TextColor3"] = Theme.caption,
        ["TextXAlignment"] = Enum.TextXAlignment.Left,
    })
    local choice = Ui.text(shine, "", {
        ["Size"] = UDim2.fromScale(1, 1),
        ["TextColor3"] = Theme.value,
    })
    local sign = Ui.text(shine, "+", {
        ["AnchorPoint"] = Vector2.new(1, 0),
        ["Position"] = UDim2.new(1, -5, 0, -1),
        ["Size"] = UDim2.fromOffset(10, 16),
        ["TextSize"] = 12,
        ["TextColor3"] = Theme.sign,
        ["TextXAlignment"] = Enum.TextXAlignment.Right,
    })
    button.Activated:Connect(function()
        if Popup.current and Popup.current.owner == edge then
            Popup.close()
            return
        end
        Binds.cancel()
        local list = type(options) == "function" and options() or options
        if #list == 0 then
            return
        end
        sign.Text = "–"
        Popup.open(edge, list, Settings[key], function(option)
            Store.set(key, option)
        end, function()
            sign.Text = "+"
        end)
    end)
    Store.define(key, default, function(value, instant)
        choice.Text = value
        if not instant then
            choice.TextTransparency = 1
            Ui.tween(choice, {["TextTransparency"] = 0})
        end
    end)
    return edge
end

function Group.press(shine, button, text, callback)
    local label = Ui.text(shine, text, {
        ["Size"] = UDim2.fromScale(1, 1),
        ["TextColor3"] = Theme.value,
    })
    button.Activated:Connect(function()
        Ui.tween(label, {["TextColor3"] = Theme.accent}, .08, nil, function()
            Ui.tween(label, {["TextColor3"] = Theme.value}, .25)
        end)
        callback()
    end)
end

function Group.button(group, text, callback)
    local edge, shine, button = Ui.field(group.frame, {
        ["Position"] = UDim2.fromOffset(7, 0),
        ["Size"] = UDim2.new(1, -14, 0, 18),
        ["ZIndex"] = 2,
    })
    Group.add(group, edge, 18, 3)
    Group.press(shine, button, text, callback)
    return button
end

function Group.textbox(group, placeholder)
    local edge, shine, button = Ui.field(group.frame, {
        ["Position"] = UDim2.fromOffset(7, 0),
        ["Size"] = UDim2.new(1, -14, 0, 18),
        ["ZIndex"] = 2,
    })
    Group.add(group, edge, 18, 3)
    button:Destroy()
    return Ui.new("TextBox", shine, {
        ["Position"] = UDim2.fromOffset(6, 0),
        ["Size"] = UDim2.new(1, -12, 1, 0),
        ["Text"] = "",
        ["PlaceholderText"] = placeholder,
        ["PlaceholderColor3"] = Theme.caption,
        ["TextColor3"] = Theme.value,
        ["TextXAlignment"] = Enum.TextXAlignment.Center,
        ["ClearTextOnFocus"] = false,
        ["ZIndex"] = 4,
    })
end

function Group.note(group, text, height)
    local holder = Ui.new("Frame", group.frame, {
        ["Position"] = UDim2.fromOffset(7, 0),
        ["Size"] = UDim2.new(1, -14, 0, height),
        ["BackgroundTransparency"] = 1,
        ["ZIndex"] = 2,
    })
    local label = Ui.text(holder, text, {
        ["Size"] = UDim2.fromScale(1, 1),
        ["TextColor3"] = Theme.dim,
        ["TextXAlignment"] = Enum.TextXAlignment.Left,
        ["TextYAlignment"] = Enum.TextYAlignment.Top,
        ["TextWrapped"] = true,
    })
    Group.add(group, holder, height, 3)
    return label
end

function Group.pair(group, leftText, leftCallback, rightText, rightCallback)
    local holder = Ui.new("Frame", group.frame, {
        ["Position"] = UDim2.fromOffset(7, 0),
        ["Size"] = UDim2.new(1, -14, 0, 18),
        ["BackgroundTransparency"] = 1,
        ["ZIndex"] = 2,
    })
    local function half(side, text, callback)
        local _, shine, button = Ui.field(holder, {
            ["AnchorPoint"] = Vector2.new(side, 0),
            ["Position"] = UDim2.fromScale(side, 0),
            ["Size"] = UDim2.new(0.5, -2, 1, 0),
        })
        Group.press(shine, button, text, callback)
    end
    half(0, leftText, leftCallback)
    half(1, rightText, rightCallback)
    return Group.add(group, holder, 18, 3)
end

function Group.mini(parent, text, position, width, callback)
    local _, shine, button = Ui.field(parent, {
        ["AnchorPoint"] = Vector2.new(1, 0),
        ["Position"] = position,
        ["Size"] = UDim2.fromOffset(width, 14),
    })
    Group.press(shine, button, text, callback)
end

function Group.list(group, rows, picked, extra)
    local height = rows * 18 + 2
    local edge = Ui.frame(group.frame, BLACK, {
        ["Position"] = UDim2.fromOffset(7, 0),
        ["Size"] = UDim2.new(1, -14, 0, height),
        ["ZIndex"] = 2,
    })
    Group.add(group, edge, height, 2)
    local body = Ui.inset(edge, Theme.pad, 1)
    local scroll = Ui.new("ScrollingFrame", body, {
        ["Size"] = UDim2.fromScale(1, 1),
        ["BackgroundTransparency"] = 1,
        ["CanvasSize"] = UDim2.new(),
        ["ScrollBarThickness"] = 0,
        ["ScrollingDirection"] = Enum.ScrollingDirection.Y,
        ["ZIndex"] = 3,
    })
    local empty = Ui.text(body, "No configs", {
        ["Size"] = UDim2.fromScale(1, 1),
        ["TextColor3"] = Theme.caption,
    })
    local list = {["picked"] = nil, ["rows"] = {}, ["labels"] = {}}
    local function paint()
        for name, label in pairs(list.labels) do
            Ui.tween(label, {["TextColor3"] = name == list.picked and Theme.accent or Theme.label})
        end
    end
    function list.set(names)
        for _, row in ipairs(list.rows) do
            row:Destroy()
        end
        table.clear(list.rows)
        table.clear(list.labels)
        if not table.find(names, list.picked) then
            list.picked = nil
        end
        empty.Visible = #names == 0
        for i, name in ipairs(names) do
            local row = Ui.new("TextButton", scroll, {
                ["Position"] = UDim2.fromOffset(0, (i - 1) * 18),
                ["Size"] = UDim2.new(1, 0, 0, 18),
                ["BackgroundColor3"] = Theme.rowHover,
                ["Text"] = "",
                ["ZIndex"] = 4,
            })
            local room = extra and extra(row, name) or 0
            local label = Ui.text(row, name, {
                ["Position"] = UDim2.fromOffset(6, 0),
                ["Size"] = UDim2.new(1, -12 - room, 1, 0),
                ["TextXAlignment"] = Enum.TextXAlignment.Left,
                ["TextColor3"] = name == list.picked and Theme.accent or Theme.label,
                ["TextTruncate"] = Enum.TextTruncate.AtEnd,
            })
            label.ZIndex = 5
            Ui.hover(row, row, "BackgroundTransparency", function()
                return 1
            end, function()
                return 0
            end)
            row.Activated:Connect(function()
                list.picked = name
                paint()
                picked(name)
            end)
            list.rows[i] = row
            list.labels[name] = label
        end
        scroll.CanvasSize = UDim2.fromOffset(0, #names * 18)
    end
    function list.pick(name)
        list.picked = name
        paint()
    end
    return list
end

Config.folder = FOLDER
Config.autoloadPath = FOLDER .. "/autoload.txt"
Config.memory = {}
Config.baseline = {}
Config.autoload = nil

function Config.disk()
    return type(writefile) == "function" and type(readfile) == "function" and type(listfiles) == "function"
        and type(isfolder) == "function" and type(makefolder) == "function"
end

function Config.path(name)
    return Config.folder .. "/" .. name .. ".json"
end

function Config.clean(text)
    return (text:gsub("[^%w%s_%-]", ""):match("^%s*(.-)%s*$"))
end

function Config.ensure()
    pcall(function()
        if not isfolder(FOLDER) then
            makefolder(FOLDER)
        end
        if not isfolder(Config.folder) then
            makefolder(Config.folder)
        end
    end)
end

function Config.names()
    local names = {}
    if not Config.disk() then
        for name in pairs(Config.memory) do
            table.insert(names, name)
        end
    else
        Config.ensure()
        pcall(function()
            for _, file in ipairs(listfiles(Config.folder)) do
                local name = file:match("([^/\\]+)%.json$")
                if name then
                    table.insert(names, name)
                end
            end
        end)
    end
    table.sort(names)
    return names
end

function Config.snapshot()
    local data = {}
    for key, value in pairs(Settings) do
        if not Store.skip[key] then
            data[key] = value
        end
    end
    return data
end

function Config.encode()
    return HttpService:JSONEncode(Config.snapshot())
end

function Config.mark()
    Config.baseline = Config.snapshot()
    if Config.status then
        Config.status()
    end
end

function Config.dirty()
    for key, value in pairs(Settings) do
        if not Store.skip[key] and Config.baseline[key] ~= value then
            return true
        end
    end
    return false
end

function Config.save(name)
    local data = Config.snapshot()
    data["savedAt"] = os.time()
    local text = HttpService:JSONEncode(data)
    if not Config.disk() then
        Config.memory[name] = text
        Config.mark()
        return true
    end
    Config.ensure()
    local ok = pcall(writefile, Config.path(name), text)
    if ok then
        Config.mark()
    end
    return ok
end

function Config.read(name)
    local text
    if Config.disk() then
        local ok, result = pcall(readfile, Config.path(name))
        text = ok and result or nil
    else
        text = Config.memory[name]
    end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(text)
    end)
    return ok and type(data) == "table" and data or nil
end

function Config.apply(data)
    Binds.cancel()
    local count = 0
    for key, value in pairs(data) do
        if Settings[key] ~= nil and not Store.skip[key] and type(Settings[key]) == type(value) then
            Store.set(key, value)
            count += 1
        end
    end
    return count
end

function Config.load(name)
    local data = Config.read(name)
    if not data then
        return false
    end
    Config.apply(data)
    Config.mark()
    return true
end

function Config.reset()
    Binds.cancel()
    for key, value in pairs(Store.defaults) do
        if not Store.skip[key] then
            Store.set(key, value)
        end
    end
    Config.mark()
end

function Config.remove(name)
    if not Config.disk() then
        Config.memory[name] = nil
    elseif type(delfile) == "function" then
        pcall(delfile, Config.path(name))
    end
end

function Config.loadAutoload()
    if Config.disk() then
        local ok, text = pcall(readfile, Config.autoloadPath)
        local name = ok and type(text) == "string" and Config.clean(text) or ""
        Config.autoload = name ~= "" and name or nil
    end
end

function Config.setAutoload(name)
    Config.autoload = name
    if Config.disk() then
        Config.ensure()
        pcall(writefile, Config.autoloadPath, name or "")
    end
end

local function clipboardSet(text)
    if type(setclipboard) == "function" then
        return pcall(setclipboard, text)
    end
    if type(toclipboard) == "function" then
        return pcall(toclipboard, text)
    end
    return false
end

local function clipboardGet()
    if type(getclipboard) == "function" then
        local ok, text = pcall(getclipboard)
        if ok and type(text) == "string" then
            return text
        end
    end
    return nil
end

Watermark.fps = 60

function Watermark.gameName()
    if Watermark.name then
        return Watermark.name
    end
    Watermark.name = "Loading"
    task.spawn(function()
        local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, game.PlaceId)
        if ok and type(info) == "table" and type(info.Name) == "string" then
            Watermark.name = info.Name
        else
            Watermark.name = "Unknown"
        end
    end)
    return Watermark.name
end

Watermark.tokens = {
    ["clock"] = function()
        return os.date("%H:%M:%S")
    end,
    ["date"] = function()
        return os.date("%d/%m/%Y")
    end,
    ["game"] = Watermark.gameName,
    ["fps"] = function()
        return math.floor(Watermark.fps + .5)
    end,
    ["ping"] = function()
        local ok, value = pcall(function()
            return StatsService.Network.ServerStatsItem["Data Ping"]:GetValue()
        end)
        return ok and math.floor(value + .5) or 0
    end,
    ["name"] = function()
        return LocalPlayer.Name
    end,
    ["display"] = function()
        return LocalPlayer.DisplayName
    end,
    ["players"] = function()
        return #Players:GetPlayers() .. "/" .. Players.MaxPlayers
    end,
    ["placeid"] = function()
        return game.PlaceId
    end,
    ["title"] = TITLE,
}

if type(Options.Tokens) == "table" then
    for token, value in pairs(Options.Tokens) do
        Watermark.tokens[tostring(token):lower()] = value
    end
end

function Watermark.format(text)
    return (tostring(text):gsub("{(%w+)}", function(token)
        local entry = Watermark.tokens[token:lower()]
        if entry == nil then
            return nil
        end
        if type(entry) == "function" then
            local ok, result = pcall(entry)
            entry = ok and result or "?"
        end
        return tostring(entry)
    end))
end

function Watermark.clamp()
    local frame = Watermark.frame
    if not frame then
        return
    end
    local view = Window.view()
    local width, height = frame.Size.X.Offset, frame.Size.Y.Offset
    local x = math.clamp(frame.Position.X.Offset, 0, math.max(0, view.X - width))
    local y = math.clamp(frame.Position.Y.Offset, 0, math.max(0, view.Y - height))
    frame.Position = UDim2.fromOffset(x, y)
end

function Watermark.resize()
    local frame, label = Watermark.frame, Watermark.label
    if not frame then
        return
    end
    frame.Size = UDim2.fromOffset(math.max(40, math.ceil(label.TextBounds.X) + 16), 20)
    Watermark.clamp()
end

function Watermark.build()
    local view = Window.view()
    local edge = Ui.frame(Window.screen, BLACK, {
        ["Name"] = "Watermark",
        ["Position"] = UDim2.fromOffset(math.floor(view.X / 2 - 60), 10),
        ["Size"] = UDim2.fromOffset(120, 20),
        ["Active"] = true,
        ["Visible"] = false,
    })
    local border = Ui.inset(edge, Theme.groupLine, 1)
    local fill = Ui.inset(border, Theme.fill, 1)
    Ui.frame(fill, Theme.accent, {
        ["Size"] = UDim2.new(1, 0, 0, 1),
    })
    Watermark.label = Ui.text(fill, "", {
        ["Size"] = UDim2.fromScale(1, 1),
        ["TextColor3"] = Theme.value,
    })
    Watermark.frame = edge
    Watermark.label:GetPropertyChangedSignal("TextBounds"):Connect(Watermark.resize)
    Window.drag(edge, edge, Watermark.clamp)
end

function Watermark.update()
    if not Watermark.frame or Settings.watermarkEnable ~= true then
        return
    end
    Watermark.label.Text = Watermark.format(Settings.watermarkText or "")
    Watermark.resize()
end

function Watermark.start()
    local elapsed = 0
    Ui.track(RunService.Heartbeat, function(delta)
        Watermark.fps += (1 / math.max(delta, 0.001) - Watermark.fps) * .05
        elapsed += delta
        if elapsed >= .25 then
            elapsed = 0
            Watermark.update()
        end
    end)
end

List.rows = {}
List.thumbs = {}

function List.stat(parent, title, y)
    Ui.text(parent, title, {
        ["Position"] = UDim2.fromOffset(7, y),
        ["Size"] = UDim2.new(0.5, -7, 0, 18),
        ["TextColor3"] = Theme.dim,
        ["TextXAlignment"] = Enum.TextXAlignment.Left,
    })
    return Ui.text(parent, "", {
        ["AnchorPoint"] = Vector2.new(1, 0),
        ["Position"] = UDim2.new(1, -7, 0, y),
        ["Size"] = UDim2.new(0.5, -7, 0, 18),
        ["TextColor3"] = Theme.value,
        ["TextXAlignment"] = Enum.TextXAlignment.Right,
    })
end

function Ui.panel(parent, title, props, root)
    local frame = Ui.frame(parent, BLACK, props)
    Ui.roots[frame] = root
    local fill = Ui.inset(frame, Theme.fill, 1)
    Ui.dots(fill)
    local holder, ring = Ui.bevel(fill, UDim2.fromOffset(4, 4), UDim2.new(1, -8, 1, -8))
    Ui.dots(ring, Theme.padDot)
    holder.BackgroundColor3 = Theme.pad
    Ui.dots(holder, Theme.padDot)
    local titleEdge = Ui.frame(holder, BLACK, {
        ["Size"] = UDim2.new(1, 0, 0, TITLE_HEIGHT + 2),
    })
    local titleBar = Ui.cell(titleEdge, UDim2.fromOffset(1, 1), UDim2.new(1, -2, 0, TITLE_HEIGHT))
    titleBar.Active = true
    Ui.text(titleBar, title, {
        ["Size"] = UDim2.fromScale(1, 1),
        ["FontFace"] = BOLD,
        ["TextColor3"] = Theme.title,
    })
    Window.drag(titleBar, Window.main, Window.clamp)
    local top = TITLE_HEIGHT + 2 + GAP
    local box, boxRing = Ui.bevel(holder, UDim2.fromOffset(0, top), UDim2.new(1, 0, 1, -top))
    Ui.dots(boxRing, Theme.padDot)
    local content = Ui.inset(box, Theme.fill, 1)
    Ui.dots(content)
    return frame, content, titleBar
end

function List.build()
    local dock, content, titleBar = Ui.panel(Window.main, PLAYER_TITLE, {
        ["Name"] = "Players",
        ["Position"] = UDim2.new(1, GAP, 0, 0),
        ["Size"] = UDim2.new(0, DOCK_WIDTH, 1, 0),
        ["Active"] = true,
    }, true)
    Window.dock = dock
    List.count = Ui.text(titleBar, "", {
        ["AnchorPoint"] = Vector2.new(1, 0),
        ["Position"] = UDim2.new(1, -8, 0, 0),
        ["Size"] = UDim2.new(0, 40, 1, 0),
        ["TextColor3"] = Theme.tab,
        ["TextXAlignment"] = Enum.TextXAlignment.Right,
    })

    local online = Ui.box(content, "", {
        ["Position"] = UDim2.fromOffset(5, 5),
        ["Size"] = UDim2.new(1, -10, 1, -10),
    })
    local _, searchShine, searchButton = Ui.field(online, {
        ["Position"] = UDim2.fromOffset(7, 7),
        ["Size"] = UDim2.new(1, -14, 0, 18),
    })
    searchButton:Destroy()
    List.search = Ui.new("TextBox", searchShine, {
        ["Position"] = UDim2.fromOffset(6, 0),
        ["Size"] = UDim2.new(1, -12, 1, 0),
        ["Text"] = "",
        ["PlaceholderText"] = "Search",
        ["PlaceholderColor3"] = Theme.caption,
        ["TextColor3"] = Theme.value,
        ["TextXAlignment"] = Enum.TextXAlignment.Center,
        ["ClearTextOnFocus"] = false,
        ["ZIndex"] = 4,
    })
    List.search:GetPropertyChangedSignal("Text"):Connect(function()
        List.redraw()
    end)
    List.scroll = Ui.new("ScrollingFrame", online, {
        ["Position"] = UDim2.fromOffset(7, 30),
        ["Size"] = UDim2.new(1, -14, 1, -37),
        ["BackgroundTransparency"] = 1,
        ["CanvasSize"] = UDim2.new(),
        ["ScrollBarThickness"] = 0,
        ["ScrollingDirection"] = Enum.ScrollingDirection.Y,
        ["ZIndex"] = 3,
    })

    List.clip = Ui.new("Frame", dock, {
        ["Name"] = "Profile",
        ["Position"] = UDim2.fromOffset(DOCK_WIDTH - 1, 0),
        ["Size"] = UDim2.fromOffset(0, CARD_HEIGHT),
        ["BackgroundTransparency"] = 1,
        ["ClipsDescendants"] = true,
        ["Visible"] = false,
    })
    local _, info = Ui.panel(List.clip, "Profile", {
        ["Size"] = UDim2.fromOffset(DOCK_WIDTH, CARD_HEIGHT),
        ["Active"] = true,
    })
    local profile = Ui.box(info, "", {
        ["Position"] = UDim2.fromOffset(5, 5),
        ["Size"] = UDim2.new(1, -10, 0, PROFILE_HEIGHT),
    })
    local avatarEdge = Ui.frame(profile, BLACK, {
        ["Position"] = UDim2.fromOffset(7, 7),
        ["Size"] = UDim2.fromOffset(44, 44),
    })
    List.avatar = Ui.new("ImageLabel", Ui.inset(avatarEdge, Theme.pad, 1), {
        ["Size"] = UDim2.fromScale(1, 1),
        ["BackgroundTransparency"] = 1,
        ["Image"] = "",
        ["ZIndex"] = 3,
    })
    List.name = Ui.text(profile, "", {
        ["Position"] = UDim2.fromOffset(58, 13),
        ["Size"] = UDim2.new(1, -65, 0, 14),
        ["TextColor3"] = WHITE,
        ["TextXAlignment"] = Enum.TextXAlignment.Left,
        ["TextTruncate"] = Enum.TextTruncate.AtEnd,
    })
    List.user = Ui.text(profile, "", {
        ["Position"] = UDim2.fromOffset(58, 29),
        ["Size"] = UDim2.new(1, -65, 0, 14),
        ["TextColor3"] = Theme.caption,
        ["TextXAlignment"] = Enum.TextXAlignment.Left,
        ["TextTruncate"] = Enum.TextTruncate.AtEnd,
    })
    local healthEdge
    healthEdge, List.bar, List.barColor = Ui.bar(profile, {
        ["Position"] = UDim2.fromOffset(7, 59),
        ["Size"] = UDim2.new(1, -14, 0, 16),
    })
    Ui.text(healthEdge, "Health", {
        ["Position"] = UDim2.fromOffset(6, -1),
        ["Size"] = UDim2.new(0.5, -6, 1, 0),
        ["TextColor3"] = WHITE,
        ["TextXAlignment"] = Enum.TextXAlignment.Left,
    })
    List.health = Ui.text(healthEdge, "", {
        ["AnchorPoint"] = Vector2.new(1, 0),
        ["Position"] = UDim2.new(1, -6, 0, -1),
        ["Size"] = UDim2.new(0.5, -6, 1, 0),
        ["TextColor3"] = WHITE,
        ["TextXAlignment"] = Enum.TextXAlignment.Right,
    })
    List.team = List.stat(profile, "Team", 83)
    List.age = List.stat(profile, "Account age", 101)

    List.redraw()
    local elapsed = 0
    Ui.track(RunService.Heartbeat, function(delta)
        elapsed += delta
        if elapsed >= .2 then
            elapsed = 0
            List.tick()
        end
    end)
    Ui.track(Players.PlayerAdded, function()
        List.redraw()
    end)
    Ui.track(Players.PlayerRemoving, function(player)
        List.redraw(player)
    end)
end

function List.sorted(gone)
    local list = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= gone then
            table.insert(list, player)
        end
    end
    table.sort(list, function(a, b)
        if a == LocalPlayer or b == LocalPlayer then
            return a == LocalPlayer
        end
        return a.DisplayName:lower() < b.DisplayName:lower()
    end)
    return list
end

function List.redraw(gone)
    for _, row in pairs(List.rows) do
        row.button:Destroy()
    end
    table.clear(List.rows)
    local all = List.sorted(gone)
    if List.picked and not table.find(all, List.picked) then
        List.picked = nil
    end
    local query = List.search.Text:lower()
    local list = {}
    for _, player in ipairs(all) do
        if query == "" or player.DisplayName:lower():find(query, 1, true) or player.Name:lower():find(query, 1, true) then
            table.insert(list, player)
        end
    end
    for i, player in ipairs(list) do
        local button = Ui.new("TextButton", List.scroll, {
            ["Position"] = UDim2.fromOffset(0, (i - 1) * 18),
            ["Size"] = UDim2.new(1, 0, 0, 18),
            ["BackgroundColor3"] = Theme.rowHover,
            ["Text"] = "",
            ["ZIndex"] = 4,
        })
        local label = Ui.text(button, player.DisplayName, {
            ["Position"] = UDim2.fromOffset(6, 0),
            ["Size"] = UDim2.new(1, -40, 1, 0),
            ["TextColor3"] = player == List.picked and WHITE or Theme.dim,
            ["TextXAlignment"] = Enum.TextXAlignment.Left,
            ["TextTruncate"] = Enum.TextTruncate.AtEnd,
        })
        label.ZIndex = 5
        if player == LocalPlayer then
            local tag = Ui.text(button, "You", {
                ["AnchorPoint"] = Vector2.new(1, 0),
                ["Position"] = UDim2.new(1, -6, 0, 0),
                ["Size"] = UDim2.new(0, 30, 1, 0),
                ["TextColor3"] = Theme.accent,
                ["TextXAlignment"] = Enum.TextXAlignment.Right,
            })
            tag.ZIndex = 5
        end
        Ui.hover(button, button, "BackgroundTransparency", function()
            return 1
        end, function()
            return 0
        end)
        button.Activated:Connect(function()
            List.picked = List.picked ~= player and player or nil
            List.paint()
            List.show()
        end)
        List.rows[player] = {["button"] = button, ["label"] = label}
    end
    List.scroll.CanvasSize = UDim2.fromOffset(0, #list * 18)
    List.count.Text = tostring(#all)
    List.show()
end

function List.paint()
    for player, row in pairs(List.rows) do
        Ui.tween(row.label, {["TextColor3"] = player == List.picked and WHITE or Theme.dim})
    end
end

function List.open(open)
    local clip = List.clip
    if List.opened == open then
        return
    end
    List.opened = open
    if open then
        clip.Visible = true
        Ui.tween(clip, {["Size"] = UDim2.fromOffset(DOCK_WIDTH, CARD_HEIGHT)}, .2)
    else
        Ui.tween(clip, {["Size"] = UDim2.fromOffset(0, CARD_HEIGHT)}, .14, Enum.EasingDirection.In, function()
            if not List.opened then
                clip.Visible = false
            end
        end)
    end
end

function List.show()
    local player = List.picked
    List.open(player ~= nil)
    if not player then
        List.shown = nil
        return
    end
    if List.shown ~= player then
        List.shown = player
        List.name.Text = player.DisplayName
        List.user.Text = "@" .. player.Name
        List.age.Text = player.AccountAge .. " days"
        local userId = player.UserId
        List.avatar.Image = List.thumbs[userId] or ""
        if not List.thumbs[userId] then
            task.spawn(function()
                local ok, image = pcall(Players.GetUserThumbnailAsync, Players, userId,
                    Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
                if ok and type(image) == "string" then
                    List.thumbs[userId] = image
                    if List.shown == player then
                        List.avatar.Image = image
                    end
                end
            end)
        end
    end
    List.tick()
end

function List.tick()
    local player = List.shown
    if not player then
        return
    end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local health = humanoid and humanoid.Health or 0
    local most = humanoid and humanoid.MaxHealth or 100
    local ratio = most > 0 and math.clamp(health / most, 0, 1) or 0
    List.health.Text = tostring(math.round(health))
    Ui.tween(List.bar, {["Size"] = UDim2.fromScale(ratio, 1)}, .2)
    Ui.tint(List.barColor, ratio < .5 and Theme.healthLow:Lerp(Theme.healthMid, ratio * 2)
        or Theme.healthMid:Lerp(Theme.healthHigh, (ratio - .5) * 2))
    List.team.Text = player.Team and player.Team.Name or "None"
end

local function buildSettings()
    local menu = Group.new(Tabs.page(SETTINGS_TAB, 1), 1, "Menu")
    Group.hotkey(menu, "menuKey", "Menu key", tostring(opt("MenuKey", "RightShift")))
    Group.button(menu, "Unload", function()
        Window.unload()
    end)

    local watermark = Group.new(Tabs.page(SETTINGS_TAB, 1), 1, "Watermark")
    Group.toggle(watermark, "watermarkEnable", "Enable", opt("Watermark", true) == true)
    Watermark.frame.Visible = Settings.watermarkEnable == true
    local watermarkBox = Group.textbox(watermark, "{Clock} {Date} {Game}")
    Store.define("watermarkText", tostring(opt("WatermarkText", "{Title} | {Name} | {Game} | {Clock}")), function(value)
        if watermarkBox.Text ~= value then
            watermarkBox.Text = value
        end
        Watermark.update()
    end)
    watermarkBox:GetPropertyChangedSignal("Text"):Connect(function()
        Store.set("watermarkText", watermarkBox.Text)
    end)
    Group.note(watermark, "{Clock} {Date} {Game} {Fps} {Ping} {Name} {Display} {Players} {PlaceId} {Title}", 38)

    local configs = Group.new(Tabs.page(SETTINGS_TAB, 1), 2, CONFIG_TITLE)
    local nameBox = Group.textbox(configs, "Name")
    nameBox.Text = "default"
    Group.dropdown(configs, "configSaved", "Saved", Config.names, "none")
    Store.skip["configSaved"] = true

    local autoloadLabel, dirtyLabel, ioBox
    local flashUntil = 0

    local function refreshStatus()
        if not autoloadLabel then
            return
        end
        autoloadLabel.Text = "autoload: " .. (Config.autoload or "none")
        if os.clock() >= flashUntil then
            local dirty = Config.dirty()
            dirtyLabel.Text = dirty and "unsaved changes" or "no unsaved changes"
            dirtyLabel.TextColor3 = dirty and Theme.accent or Theme.dim
        end
    end
    local function flash(message)
        flashUntil = os.clock() + 2.5
        dirtyLabel.Text = message
        dirtyLabel.TextColor3 = Theme.accent
        task.delay(2.6, refreshStatus)
    end
    local function target()
        local name = Config.clean(nameBox.Text)
        return name ~= "" and name or nil
    end
    local function exists(name)
        return name ~= nil and table.find(Config.names(), name) ~= nil
    end
    local function refresh()
        if not table.find(Config.names(), Settings.configSaved) then
            Store.set("configSaved", "none")
        end
        Config.loadAutoload()
        refreshStatus()
    end

    Group.pair(configs, "Save", function()
        local name = target() or "default"
        nameBox.Text = name
        if Config.save(name) then
            Store.set("configSaved", name)
            flash("saved " .. name)
        else
            flash("save failed")
        end
    end, "Load", function()
        local name = target()
        if not exists(name) then
            flash("pick a saved config")
            return
        end
        if Config.load(name) then
            Store.set("configSaved", name)
            flash("loaded " .. name)
        else
            flash("load failed")
        end
    end)
    Group.pair(configs, "Delete", function()
        local name = target()
        if not exists(name) then
            flash("pick a saved config")
            return
        end
        Config.remove(name)
        if Config.autoload == name then
            Config.setAutoload(nil)
        end
        nameBox.Text = ""
        Store.set("configSaved", "none")
        refresh()
        flash("deleted " .. name)
    end, "Refresh", function()
        refresh()
        flash("refreshed")
    end)
    Group.pair(configs, "Set Autoload", function()
        local name = target()
        if not exists(name) then
            flash("save it first")
            return
        end
        Config.setAutoload(name)
        refreshStatus()
        flash("autoload set")
    end, "Clear Autoload", function()
        Config.setAutoload(nil)
        refreshStatus()
        flash("autoload cleared")
    end)
    Group.pair(configs, "Copy", function()
        local text = Config.encode()
        ioBox.Text = text
        flash(clipboardSet(text) and "copied" or "exported to box")
    end, "Paste", function()
        local text = ioBox.Text
        if text:gsub("%s", "") == "" then
            text = clipboardGet() or ""
        end
        local ok, data = pcall(function()
            return HttpService:JSONDecode(text)
        end)
        if not ok or type(data) ~= "table" then
            flash("invalid config")
            return
        end
        local count = Config.apply(data)
        flash("pasted " .. count .. " settings")
    end)
    Group.button(configs, "Reset Defaults", function()
        Config.reset()
        flash("reset to defaults")
    end)
    autoloadLabel = Group.note(configs, "", 14)
    dirtyLabel = Group.note(configs, "", 14)
    ioBox = Group.textbox(configs, "Import / Export")

    Store.changed = function(key)
        if key == "configSaved" then
            if Settings.configSaved ~= "none" then
                nameBox.Text = Settings.configSaved
            end
            return
        end
        if key == "watermarkEnable" then
            Watermark.frame.Visible = Settings.watermarkEnable == true
            Watermark.update()
        end
        if not Store.skip[key] then
            refreshStatus()
        end
    end
    Config.status = refreshStatus
    Window.ready = function()
        refresh()
        Config.mark()
        local auto = Config.autoload
        if auto and Config.read(auto) then
            Config.load(auto)
            Store.set("configSaved", auto)
        end
    end
end

function Window.mobile()
    local camera = workspace.CurrentCamera
    local view = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local gui = Ui.new("ScreenGui", GuiRoot, {
        ["Name"] = "MobileToggle",
        ["ResetOnSpawn"] = false,
        ["IgnoreGuiInset"] = true,
        ["DisplayOrder"] = 91,
    })
    gui:SetAttribute("MenuOwner", NAME)
    Window.toggleGui = gui
    local button = Ui.new("TextButton", gui, {
        ["Name"] = "ToggleButton",
        ["Size"] = UDim2.fromOffset(100, 35),
        ["Position"] = UDim2.fromOffset(view.X - 120, view.Y - 120),
        ["BackgroundColor3"] = rgb(15, 15, 15),
        ["BackgroundTransparency"] = 0,
        ["TextColor3"] = WHITE,
        ["Text"] = Window.visible and "close" or "open",
        ["Font"] = Enum.Font.Gotham,
        ["TextSize"] = 14,
        ["Active"] = true,
    })
    Ui.new("UICorner", button, {["CornerRadius"] = UDim.new(0, 8)})
    Window.toggleButton = button

    local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
    local moved = 0
    local function clamp()
        local current = workspace.CurrentCamera
        local screen = current and current.ViewportSize or Vector2.new(1280, 720)
        button.Position = UDim2.fromOffset(
            math.clamp(button.Position.X.Offset, 0, math.max(0, screen.X - 100)),
            math.clamp(button.Position.Y.Offset, 0, math.max(0, screen.Y - 35))
        )
    end
    clamp()

    button.InputBegan:Connect(function(input)
        if Ui.isPress(input) then
            dragging = true
            moved = 0
            dragStart = input.Position
            startPos = button.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    button.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    Ui.track(UserInputService.InputChanged, function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            moved = delta.Magnitude
            button.Position = UDim2.fromOffset(startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y)
            clamp()
        end
    end)
    button.MouseButton1Click:Connect(function()
        if moved < 5 then
            Window.setVisible(not Window.visible)
        end
    end)
    if camera then
        Ui.track(camera:GetPropertyChangedSignal("ViewportSize"), clamp)
    end
end

local function shutdown()
    if Window.toggleGui then
        Window.toggleGui:Destroy()
        Window.toggleGui, Window.toggleButton = nil, nil
    end
    for _, connection in ipairs(Ui.connections) do
        connection:Disconnect()
    end
    table.clear(Ui.connections)
    Popup.current = nil
    Binds.waiting = nil
    if env[NAME .. "Unload"] == Window.unload then
        env[NAME .. "Unload"] = nil
    end
    if env[NAME .. "Active"] == Binds.active then
        env[NAME .. "Active"] = nil
    end
    table.clear(Binds.held)
end

Window.unload = function()
    if Window.screen and Window.screen.Parent then
        Window.screen:Destroy()
    end
end

Window.build()
Watermark.build()
Tabs.build()
buildSettings()
List.build()
Watermark.start()
if opt("MobileButton", IS_MOBILE) then
    Window.mobile()
end
local viewCamera = workspace.CurrentCamera
if viewCamera then
    Ui.track(viewCamera:GetPropertyChangedSignal("ViewportSize"), Window.rescale)
end

Ui.track(UserInputService.InputBegan, function(input, processed)
    if Binds.capture(input) then
        return
    end
    if Ui.isPress(input) then
        local point = UserInputService:GetMouseLocation() + Ui.origin()
        Popup.outside(point)
        Window.resize(input, point)
    end
    if not processed or not UserInputService:GetFocusedTextBox() then
        Binds.press(input)
    end
end)
Ui.track(UserInputService.InputChanged, function(input)
    local pointer = Window.pointer
    if pointer and (input.UserInputType == Enum.UserInputType.MouseMovement or input == pointer.touch) then
        pointer.move(input.Position)
    end
end)
Ui.track(UserInputService.InputEnded, function(input)
    Binds.release(input)
    local pointer = Window.pointer
    if pointer and (input.UserInputType == Enum.UserInputType.MouseButton1 or input == pointer.touch) then
        Window.pointer = nil
    end
end)
Ui.track(UserInputService.WindowFocusReleased, function()
    Window.pointer = nil
    table.clear(Binds.held)
end)
Window.screen.Destroying:Connect(shutdown)

env[NAME .. "Unload"] = Window.unload
env[NAME .. "Active"] = Binds.active
local GroupApi = {}
GroupApi.__index = GroupApi
for name, fn in pairs({
    ["Toggle"] = Group.toggle,
    ["Hotkey"] = Group.hotkey,
    ["Slider"] = Group.slider,
    ["Section"] = Group.section,
    ["Axes"] = Group.axes,
    ["Color"] = Group.color,
    ["Dropdown"] = Group.dropdown,
    ["Button"] = Group.button,
    ["Textbox"] = Group.textbox,
    ["Note"] = Group.note,
    ["Pair"] = Group.pair,
}) do
    GroupApi[name] = function(self, ...)
        return fn(self._group, ...)
    end
end

local PageApi = {}
PageApi.__index = PageApi

function PageApi:AddGroup(title, column, centered)
    return setmetatable({["_group"] = Group.new(self._page, column or 1, title, centered)}, GroupApi)
end

local api = {["Screen"] = Window.screen, ["Settings"] = Settings, ["Options"] = Options}
local ready = false

function api:Page(tab, sub)
    for m, entry in ipairs(PAGES) do
        if entry[1] == tab then
            local index = sub == nil and 1 or table.find(entry[2], sub)
            local page = index and Tabs.pages[m][index]
            assert(page, "sub tab not found: " .. tostring(tab) .. " / " .. tostring(sub))
            return setmetatable({["_page"] = page}, PageApi)
        end
    end
    error("tab not found: " .. tostring(tab))
end

function api:Ready()
    if ready then
        return
    end
    ready = true
    if Window.ready then
        Window.ready()
    end
    Window.openness.Value = 0
    Window.fade(true)
end

function api:Active(flag)
    return Binds.active(flag)
end

function api:SetVisible(visible)
    Window.setVisible(visible)
end

function api:SaveConfig(name)
    return Config.save(name)
end

function api:LoadConfig(name)
    return Config.load(name)
end

function api:Unload()
    Window.unload()
end

return api
end

return {
    ["new"] = create,
    ["Version"] = "1.0",
}
