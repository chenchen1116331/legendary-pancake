--[=[
    3D 液态玻璃 UI 空壳 v1.0
    仅包含界面，不包含游戏功能。
    可作为 Roblox LocalScript 使用；功能页通过 registerPage() 注入。
]=]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LP = Players.LocalPlayer
local PlayerGui = LP:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "LiquidGlass3DUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 1000000
gui.Parent = PlayerGui

local root = Instance.new("Frame")
root.Name = "Root"
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.Position = UDim2.fromScale(0.5, 0.5)
root.Size = UDim2.fromOffset(760, 500)
root.BackgroundTransparency = 1
root.Parent = gui

local scale = Instance.new("UIScale")
scale.Scale = 0.82
scale.Parent = root

local shell = Instance.new("Frame")
shell.Name = "LiquidGlassShell"
shell.Size = UDim2.fromScale(1, 1)
shell.BackgroundColor3 = Color3.fromRGB(18, 24, 36)
shell.BackgroundTransparency = 0.08
shell.BorderSizePixel = 0
shell.Parent = root
local shellCorner = Instance.new("UICorner")
shellCorner.CornerRadius = UDim.new(0, 28)
shellCorner.Parent = shell
local shellStroke = Instance.new("UIStroke")
shellStroke.Color = Color3.fromRGB(180, 255, 230)
shellStroke.Transparency = 0.28
shellStroke.Thickness = 1.5
shellStroke.Parent = shell
local gradient = Instance.new("UIGradient")
gradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(50, 70, 92)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(20, 28, 42)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(58, 34, 82)),
})
gradient.Rotation = 28
gradient.Parent = shell

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 0, 42)
title.Position = UDim2.fromOffset(20, 14)
title.BackgroundTransparency = 1
title.Text = "LIQUID GLASS  •  3D FLOAT"
title.TextColor3 = Color3.fromRGB(235, 255, 248)
title.Font = Enum.Font.GothamBold
title.TextSize = 17
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = root

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(1, -40, 0, 20)
subtitle.Position = UDim2.fromOffset(20, 48)
subtitle.BackgroundTransparency = 1
subtitle.Text = "模块化界面空壳 · 可自由注入你的功能"
subtitle.TextColor3 = Color3.fromRGB(150, 180, 190)
subtitle.Font = Enum.Font.Gotham
subtitle.TextSize = 10
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.Parent = root

local content = Instance.new("Frame")
content.Name = "Content"
content.Size = UDim2.new(1, -32, 1, -142)
content.Position = UDim2.fromOffset(16, 78)
content.BackgroundTransparency = 1
content.Parent = root

local pages = {}
local tabs = {}
local currentPage

local function createPage(name)
    local page = Instance.new("ScrollingFrame")
    page.Name = name .. "Page"
    page.Size = UDim2.fromScale(1, 1)
    page.BackgroundColor3 = Color3.fromRGB(10, 16, 25)
    page.BackgroundTransparency = 0.28
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 2
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.CanvasSize = UDim2.new()
    page.Visible = false
    page.Parent = content
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 18)
    c.Parent = page
    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 14)
    pad.PaddingBottom = UDim.new(0, 14)
    pad.PaddingLeft = UDim.new(0, 14)
    pad.PaddingRight = UDim.new(0, 14)
    pad.Parent = page
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 8)
    layout.Parent = page
    pages[name] = page
    return page
end

local function makeTab(name, label, index)
    local button = Instance.new("TextButton")
    button.Name = name .. "Tab"
    button.Size = UDim2.new(0.2, -6, 1, 0)
    button.BackgroundColor3 = Color3.fromRGB(35, 45, 62)
    button.BackgroundTransparency = 0.18
    button.Text = label
    button.TextColor3 = Color3.fromRGB(190, 220, 222)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 10
    button.LayoutOrder = index
    button.Parent = tabBar
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 12)
    c.Parent = button
    tabs[name] = button
    button.MouseButton1Click:Connect(function()
        for key, page in pairs(pages) do
            page.Visible = key == name
            tabs[key].BackgroundColor3 = key == name and Color3.fromRGB(76, 190, 160) or Color3.fromRGB(35, 45, 62)
            tabs[key].TextColor3 = key == name and Color3.fromRGB(12, 28, 28) or Color3.fromRGB(190, 220, 222)
        end
        currentPage = name
    end)
    return button
end

tabBar = Instance.new("Frame")
tabBar.Name = "BottomTabs"
tabBar.Size = UDim2.new(1, -32, 0, 48)
tabBar.Position = UDim2.new(0, 16, 1, -62)
tabBar.BackgroundTransparency = 1
tabBar.Parent = root
local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
tabLayout.Padding = UDim.new(0, 7)
tabLayout.Parent = tabBar

local function registerPage(name, label)
    createPage(name)
    makeTab(name, label, #tabs + 1)
    return pages[name]
end

local function addText(page, text)
    local item = Instance.new("TextLabel")
    item.Size = UDim2.new(1, 0, 0, 34)
    item.BackgroundTransparency = 1
    item.Text = text
    item.TextColor3 = Color3.fromRGB(210, 230, 232)
    item.Font = Enum.Font.Gotham
    item.TextSize = 12
    item.TextWrapped = true
    item.TextXAlignment = Enum.TextXAlignment.Left
    item.Parent = page
    return item
end

local function show()
    root.Visible = true
    scale.Scale = 0.82
    TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
end

local function hide()
    local tw = TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.82})
    tw.Completed:Connect(function() root.Visible = false end)
    tw:Play()
end

-- 空闲呼吸与微弱 3D 摆动，不启用拖动。
local phase = 0
RunService.RenderStepped:Connect(function(dt)
    if not root.Visible then return end
    phase = phase + dt
    local tiltX = math.sin(phase * 0.65) * 1.2
    local tiltY = math.cos(phase * 0.52) * 1.5
    root.Rotation = tiltX
    shellStroke.Transparency = 0.3 + math.sin(phase * 1.4) * 0.06
    gradient.Offset = Vector2.new(math.sin(phase * 0.18) * 0.08, 0)
end)

-- 示例空页面；替换或继续 registerPage() 即可扩展。
local visual = registerPage("visual", "视觉")
local combat = registerPage("combat", "战斗")
local model = registerPage("model", "模型")
local move = registerPage("move", "移动")
local settings = registerPage("settings", "设置")
addText(visual, "这里放视觉类功能")
addText(combat, "这里放战斗类功能")
addText(model, "这里放模型类功能")
addText(move, "这里放移动类功能")
addText(settings, "这里放界面与主题设置")

-- 默认打开视觉页。
for key, page in pairs(pages) do
    page.Visible = key == "visual"
    tabs[key].BackgroundColor3 = key == "visual" and Color3.fromRGB(76, 190, 160) or Color3.fromRGB(35, 45, 62)
    tabs[key].TextColor3 = key == "visual" and Color3.fromRGB(12, 28, 28) or Color3.fromRGB(190, 220, 222)
end
currentPage = "visual"
show()

_G.LiquidGlass3DUI = {
    gui = gui,
    root = root,
    pages = pages,
    registerPage = registerPage,
    addText = addText,
    show = show,
    hide = hide,
}
