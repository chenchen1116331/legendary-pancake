-- ============================================================
-- 小法师 通用套件 v8.0
-- 兼容新旧海妖模型 + 每次启动功能默认关闭 + 强锁/自瞄/自追/预判 + 自动海妖透视 + 模型预览代码复制
-- ============================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local LP = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- 清理旧版
for _, fn in ipairs({
    function() return getgenv and getgenv().XiaoFaShiESP end,
    function() return _G.XiaoFaShiESP end,
}) do
    local reg = fn()
    if reg and reg.cleanup then pcall(reg.cleanup) end
end

-- ===== 默认配置（功能开关每次启动强制关闭，只记忆数值） =====
local DEFAULT_CONFIG = {
    enabled = false,         -- 每次启动默认关
    showName = true, showDistance = true,
    showHealth = true, showLine = true, showBox = true,
    showMonsters = true, showPlayers = true,
    aimbot = false, strongLock = false, homing = false, -- 每次启动默认关
    showFov = false,         -- 每次启动默认关
    aimFov = 180, aimSmooth = 0.18,
    aimOffsetY = 12, aimPart = "HornRoot",
    homingStrength = 0.35,
    trackProjectiles = false,
    predictStrength = 1.0,
    damageValue = 100,
}
local PERSIST_KEYS = {
    "aimFov", "aimSmooth", "aimOffsetY", "aimPart",
    "homingStrength", "predictStrength", "trackProjectiles", "showName",
    "showDistance", "showHealth", "showLine", "showBox",
    "showMonsters", "showPlayers",
}
local CONFIG_FILE = "XiaoFaShi_Config.json"

local function loadConfig()
    local cfg = {}
    for k, v in pairs(DEFAULT_CONFIG) do cfg[k] = v end
    pcall(function()
        if readfile and isfile and isfile(CONFIG_FILE) then
            local data = HttpService:JSONDecode(readfile(CONFIG_FILE))
            if type(data) == "table" then
                for _, k in ipairs(PERSIST_KEYS) do
                    if data[k] ~= nil then cfg[k] = data[k] end
                end
            end
        end
    end)
    -- 强制关闭本轮功能
    cfg.enabled = false
    cfg.aimbot = false
    cfg.strongLock = false
    cfg.homing = false
    cfg.showFov = false
    if (tonumber(cfg.aimSmooth) or 0.18) < 0.01 then cfg.aimSmooth = 0.18 end
    return cfg
end

local function saveConfig(cfg)
    local out = {}
    for _, k in ipairs(PERSIST_KEYS) do out[k] = cfg[k] end
    pcall(function()
        if writefile then writefile(CONFIG_FILE, HttpService:JSONEncode(out)) end
    end)
end

local config = loadConfig()

-- ===== 海妖头旧版独有功能（合并保留） =====
local legacy = {
    flight = false, flight2 = false, flightSpeed = 55, vertical = 0,
    speedEnabled = false, speedMode = "WalkSpeed", speedValue = 24,
    monsterSpeedEnabled = false, monsterSpeed = 32, monsterFlight = false,
    infiniteSkills = false, infiniteAmmo = false, viewMode = "默认",
    removeBuildings = false, buildingBackup = {}, cameraDefaults = nil,
}
legacy.cameraDefaults = {
    cameraMode = LP.CameraMode,
    minZoom = LP.CameraMinZoomDistance,
    maxZoom = LP.CameraMaxZoomDistance,
}

-- SKYFALL 自制视觉系统：不依赖任何外部 UI 参考；功能逻辑与界面完全分层。
local C = {
    panelGlass    = Color3.fromRGB(24, 24, 34),
    panelStroke   = Color3.fromRGB(90, 80, 160),
    accent        = Color3.fromRGB(255, 178, 92),
    accent2       = Color3.fromRGB(82, 220, 190),
    text          = Color3.fromRGB(240, 240, 250),
    textDim       = Color3.fromRGB(155, 155, 180),
    toggleOff     = Color3.fromRGB(48, 48, 64),
    toggleOn      = Color3.fromRGB(255, 178, 92),
    danger        = Color3.fromRGB(210, 65, 80),
    btn           = Color3.fromRGB(38, 48, 58),
    frostBg       = Color3.fromRGB(205, 198, 182),
    frostStroke   = Color3.fromRGB(255, 255, 255),
    espNameText   = Color3.fromRGB(250, 250, 255),
    espDistText   = Color3.fromRGB(80, 230, 255),
    healthBg      = Color3.fromRGB(40, 40, 52),
    healthFg      = Color3.fromRGB(90, 255, 150),
    healthFgLow   = Color3.fromRGB(255, 85, 95),
    healthHi      = Color3.fromRGB(255, 255, 255),
    playerLine    = Color3.fromRGB(130, 100, 255),
    playerGlow    = Color3.fromRGB(80, 220, 255),
    smallColor    = Color3.fromRGB(80, 255, 200),
    mediumColor   = Color3.fromRGB(255, 190, 80),
    largeColor    = Color3.fromRGB(255, 90, 170),
    giantColor    = Color3.fromRGB(255, 70, 70),
    fovColor      = Color3.fromRGB(80, 220, 255),
}

local SCENE_BLACKLIST = { "pinesmall", "pine", "tree", "bush", "grass", "plant", "foliage", "leaf", "emergencysiren", "heldgear" }
local PROJECTILE_KEYWORDS = { "bullet", "projectile", "arrow", "bolt", "shot", "missile", "grenade", "rocket", "beam", "knife", "dart" }

local drawings, connections, espObjects = {}, {}, {}
local scannedList, sirenTargets, monsterDrawList = {}, {}, {}
local lastSirenScan = 0
local selectedTarget = nil
local strongLockTarget = nil
local previewState = nil
local previewAngle = 0
local lastPositions = {}
local consoleLines, CONSOLE_MAX = {}, 120
local REMOTE_CONFIG_URL = ""

local function track(d) table.insert(drawings, d); return d end
local function safeSet(obj, prop, val) pcall(function() obj[prop] = val end) end
local function lower(s) return (s or ""):lower() end

local consoleBox
local function consoleLog(level, text)
    local line = string.format("[%s][%s] %s", os.date("%H:%M:%S"), tostring(level), tostring(text))
    table.insert(consoleLines, line)
    while #consoleLines > CONSOLE_MAX do table.remove(consoleLines, 1) end
    print("[小法师] " .. line)
    if consoleBox and consoleBox.Parent then consoleBox.Text = table.concat(consoleLines, "\n"); consoleBox.CursorPosition = -1 end
end
local function tryRemoteConfig(url)
    url = tostring(url or REMOTE_CONFIG_URL or "")
    if url == "" then consoleLog("INFO", "未设置远程配置地址"); return false end
    local ok, body = pcall(function() return HttpService:GetAsync(url, true) end)
    if not ok then consoleLog("ERROR", "联网失败: " .. tostring(body)); return false end
    local parsed, data = pcall(function() return HttpService:JSONDecode(body) end)
    if not parsed or type(data) ~= "table" then consoleLog("ERROR", "远程响应不是有效 JSON"); return false end
    for _, key in ipairs(PERSIST_KEYS) do if data[key] ~= nil then config[key] = data[key] end end
    saveConfig(config); consoleLog("INFO", "远程配置已加载"); return true
end

local function isSceneProp(model)
    if not model then return false end
    local low = lower(model.Name)
    for _, k in ipairs(SCENE_BLACKLIST) do if low:find(k, 1, true) then return true end end
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") then
            local dn = lower(d.Name)
            for _, k in ipairs(SCENE_BLACKLIST) do if dn:find(k, 1, true) then return true end end
        end
    end
    return false
end

local function isSirenModel(m)
    if not m or not m:IsA("Model") then return false end
    if isSceneProp(m) then return false end
    if m:FindFirstChildOfClass("Humanoid") then return false end
    local n = lower(m.Name)
    -- 排除旋翼机/炮模型名纯数字的
    if m:FindFirstChild("MainRotor") or m:FindFirstChild("TailRotor") then return false end
    -- 新模型
    if m:FindFirstChild("MediumEntity_body") or m:FindFirstChild("MediumEntity_head")
       or m:FindFirstChild("SmallEntity_body") or m:FindFirstChild("SmallEntity_head") then
        return true
    end
    -- 旧模型
    if m:FindFirstChild("Horns") and m:FindFirstChild("Body") then return true end
    if n:find("siren", 1, true) then
        local body = m:FindFirstChild("Body")
        if body and body:IsA("MeshPart") and body.Size.Y >= 50 then return true end
    end
    return false
end

local function getSirenBasePart(m)
    -- 优先寻找双音响之间的中间柱/连接件。
    local speakers = {}
    for _, d in ipairs(m:GetDescendants()) do
        if d:IsA("BasePart") then
            local n = lower(d.Name)
            if n:find("speaker", 1, true) or n:find("horn", 1, true) or n:find("音响", 1, true) or n:find("喇叭", 1, true) then
                table.insert(speakers, d)
            end
        end
    end
    if #speakers >= 2 then
        local midpoint = (speakers[1].Position + speakers[2].Position) / 2
        local best, bestDist = nil, math.huge
        for _, d in ipairs(m:GetDescendants()) do
            if d:IsA("BasePart") and d ~= speakers[1] and d ~= speakers[2] then
                local dist = (d.Position - midpoint).Magnitude
                if dist < bestDist then best, bestDist = d, dist end
            end
        end
        if best then return best end
    end
    if config.aimPart == "Head" then
        local h = m:FindFirstChild("MediumEntity_head")
            or m:FindFirstChild("SmallEntity_head")
            or m:FindFirstChild("Horns")
            or m:FindFirstChild("Head")
        if h and h:IsA("BasePart") then return h end
    elseif config.aimPart == "Body" then
        local b = m:FindFirstChild("MediumEntity_body")
            or m:FindFirstChild("SmallEntity_body")
            or m:FindFirstChild("Body")
        if b and b:IsA("BasePart") then return b end
    else
        local h = m:FindFirstChild("MediumEntity_head")
            or m:FindFirstChild("SmallEntity_head")
            or m:FindFirstChild("Horns")
        if h and h:IsA("BasePart") then return h end
    end
    return m:FindFirstChild("MediumEntity_head")
        or m:FindFirstChild("SmallEntity_head")
        or m:FindFirstChild("Horns")
        or m:FindFirstChild("MediumEntity_body")
        or m:FindFirstChild("SmallEntity_body")
        or m:FindFirstChild("Body")
        or m:FindFirstChild("RootPart")
        or m:FindFirstChildWhichIsA("BasePart")
end

local function getSirenVelocity(m)
    local part = m:FindFirstChild("MediumEntity_body")
        or m:FindFirstChild("SmallEntity_body")
        or m:FindFirstChild("Body")
        or m:FindFirstChild("RootPart")
        or m:FindFirstChildWhichIsA("BasePart")
    if not part then return Vector3.zero end
    local v = part.AssemblyLinearVelocity
    if v and v.Magnitude > 0.1 then return v end
    local prev = lastPositions[m]
    local now = os.clock()
    local pos = part.Position
    lastPositions[m] = {pos = pos, t = now}
    if prev and now - prev.t > 0.001 then
        local est = (pos - prev.pos) / (now - prev.t)
        if est.Magnitude > 0.1 and est.Magnitude < 500 then return est end
    end
    return Vector3.zero
end

local function getSirenAimPoint(m)
    local basePart = getSirenBasePart(m)
    if not basePart then return nil end
    -- 海妖头模型的两个音响之间是中间柱；以头部中心为基准略微上移，避免锁在身体。
    local offset = Vector3.new(0, math.abs(tonumber(config.aimOffsetY) or 0), 0)
    local basePos = basePart.Position + offset
    local vel = getSirenVelocity(m)
    if vel.Magnitude > 0.1 then
        local dist = (basePos - Camera.CFrame.Position).Magnitude
        local eta = 0.15 + dist / 3000
        local lead = vel * (eta * (tonumber(config.predictStrength) or 1))
        basePos = basePos + lead
    end
    return basePos
end

local function classifySiren(model)
    local medBody = model:FindFirstChild("MediumEntity_body")
    local medHead = model:FindFirstChild("MediumEntity_head")
    local smBody = model:FindFirstChild("SmallEntity_body")
    local smHead = model:FindFirstChild("SmallEntity_head")
    if medBody or medHead then
        return {tier = "中型", label = "MEDIUM SIREN", color = C.mediumColor, glow = C.mediumColor}
    elseif smBody or smHead then
        return {tier = "小型", label = "SMALL SIREN", color = C.smallColor, glow = C.smallColor}
    end
    local body = model:FindFirstChild("Body")
    local horns = model:FindFirstChild("Horns")
    local s = body and body:IsA("BasePart") and body.Size or Vector3.new(40, 80, 20)
    local vol = s.X * s.Y * s.Z
    if s.Y >= 170 or vol > 220000 then
        return {tier = "巨型", label = "GIANT SIREN", color = C.giantColor, glow = C.giantColor}
    elseif s.X >= 80 or vol > 110000 then
        return {tier = "大型", label = "LARGE SIREN", color = C.largeColor, glow = C.largeColor}
    elseif s.Y >= 110 and horns then
        return {tier = "中型", label = "MEDIUM SIREN", color = C.mediumColor, glow = C.mediumColor}
    else
        return {tier = "小型", label = "SMALL SIREN", color = C.smallColor, glow = C.smallColor}
    end
end

local function getDisplayName(model)
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.DisplayName and hum.DisplayName ~= "" then return hum.DisplayName end
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("TextLabel") and d.Text and d.Text ~= "" then
            local l = lower(d.Text)
            if l:find("siren") or l:find("海妖") or l:find("头") then return d.Text end
        end
    end
    return model.Name
end

local function getPlayerTier()
    return {tier = "玩家", label = "PLAYER", color = C.playerLine, glow = C.playerGlow}
end

local function legacyCharacter()
    local c = LP.Character
    return c, c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
end

local function legacyIsMonster(m)
    if not m or not m:IsA("Model") then return false end
    return isSirenModel(m) or lower(m.Name):find("monster", 1, true) ~= nil
end

local function legacySpeedStep(dt)
    local c, hum, root = legacyCharacter()
    if not c or not hum or not root then return end
    local monster = legacyIsMonster(c)
    if legacy.monsterSpeedEnabled and monster then hum.WalkSpeed = legacy.monsterSpeed end
    if legacy.speedEnabled then
        if legacy.speedMode == "WalkSpeed" then
            hum.WalkSpeed = legacy.speedValue
        elseif legacy.speedMode == "Velocity" then
            local move = hum.MoveDirection
            if move.Magnitude > 0 then root.AssemblyLinearVelocity = Vector3.new(move.X * legacy.speedValue, root.AssemblyLinearVelocity.Y, move.Z * legacy.speedValue) end
        elseif legacy.speedMode == "CFrame" then
            local move = hum.MoveDirection
            if move.Magnitude > 0 then root.CFrame = root.CFrame + move * legacy.speedValue * dt end
        end
    end
end

local function legacyFlightStep()
    local c, hum, root = legacyCharacter()
    if not c or not hum or not root then return end
    if not legacy.flight and not legacy.flight2 and not legacy.monsterFlight then
        for _, n in ipairs({"__HaiYaoBV", "__HaiYaoBG", "__MonsterBV", "__MonsterBG"}) do local x = root:FindFirstChild(n); if x then x:Destroy() end end
        hum.PlatformStand = false; hum.AutoRotate = true; root.Anchored = false
        return
    end
    local camera = Workspace.CurrentCamera
    local move = hum.MoveDirection
    local look, right = camera.CFrame.LookVector, camera.CFrame.RightVector
    local flatLook = Vector3.new(look.X, 0, look.Z); local flatRight = Vector3.new(right.X, 0, right.Z)
    if flatLook.Magnitude > 0 then flatLook = flatLook.Unit end
    if flatRight.Magnitude > 0 then flatRight = flatRight.Unit end
    local forward = move:Dot(flatLook); local strafe = move:Dot(flatRight)
    local direction = look * forward + right * strafe
    if direction.Magnitude > 1 then direction = direction.Unit end
    local name = legacy.monsterFlight and "__Monster" or "__HaiYao"
    local bv = root:FindFirstChild(name .. "BV") or Instance.new("BodyVelocity", root); bv.Name = name .. "BV"; bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
    bv.Velocity = direction * (legacy.monsterFlight and legacy.monsterSpeed or legacy.flightSpeed) + Vector3.new(0, legacy.vertical * legacy.flightSpeed, 0)
    local bg = root:FindFirstChild(name .. "BG") or Instance.new("BodyGyro", root); bg.Name = name .. "BG"; bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6); bg.CFrame = CFrame.lookAt(root.Position, root.Position + look)
end

local function legacyCameraStep()
    if legacy.viewMode == "强制第一人称" then
        LP.CameraMode = Enum.CameraMode.LockFirstPerson
    elseif legacy.viewMode == "强制第三人称" then
        LP.CameraMode = Enum.CameraMode.Classic; LP.CameraMinZoomDistance = 8; LP.CameraMaxZoomDistance = 8
    elseif legacy.cameraDefaults then
        LP.CameraMode = legacy.cameraDefaults.cameraMode; LP.CameraMinZoomDistance = legacy.cameraDefaults.minZoom; LP.CameraMaxZoomDistance = legacy.cameraDefaults.maxZoom
    end
end

local function legacyValueStep()
    local c = LP.Character
    if not c then return end
    if legacy.infiniteSkills then
        for _, o in ipairs(c:GetDescendants()) do
            if o:IsA("NumberValue") or o:IsA("IntValue") then local n = lower(o.Name); if n:find("cooldown") or n:find("stamina") or n:find("energy") then pcall(function() o.Value = 0 end) end end
        end
    end
    if legacy.infiniteAmmo then
        for _, o in ipairs(c:GetDescendants()) do
            if o:IsA("NumberValue") or o:IsA("IntValue") then local n = lower(o.Name); if n:find("ammo") or n:find("bullet") or n:find("magazine") or n:find("clip") then pcall(function() o.Value = 999 end) end end
        end
    end
end

local function restoreLegacyBuildings()
    legacy.removeBuildings = false
    for _, obj in ipairs(legacy.buildingBackup) do if obj and not obj.Parent then pcall(function() obj.Parent = Workspace end) end end
    legacy.buildingBackup = {}
end

local function legacyClearBuildings()
    if not legacy.removeBuildings then return end
    for _, obj in ipairs(Workspace:GetChildren()) do
        if obj:IsA("Model") then
            local n = lower(obj.Name)
            local looksLike = n:find("house") or n:find("building") or n:find("wall") or n:find("roof") or n:find("tree") or n:find("plant") or n:find("bush") or n:find("房") or n:find("树")
            if looksLike and not obj:FindFirstChildOfClass("Humanoid") and not legacyIsMonster(obj) then
                local clone = obj:Clone(); clone.Parent = nil; table.insert(legacy.buildingBackup, clone); pcall(function() obj:Destroy() end)
            end
        end
    end
end

-- ===== 滑块 =====
local function makeSlider(parent, labelText, descText, minV, maxV, defaultV, yPos, onChange, isInt)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -20, 0, 50)
    row.Position = UDim2.new(0, 10, 0, yPos)
    row.BackgroundTransparency = 1
    row.Parent = parent

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 0, 15)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText .. ": " .. string.format(isInt and "%.0f" or "%.2f", defaultV)
    lbl.TextColor3 = C.text
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local desc = Instance.new("TextLabel")
    desc.Size = UDim2.new(1, 0, 0, 12)
    desc.Position = UDim2.new(0, 0, 0, 15)
    desc.BackgroundTransparency = 1
    desc.Text = descText or ""
    desc.TextColor3 = C.textDim
    desc.Font = Enum.Font.Gotham
    desc.TextSize = 9
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.TextWrapped = true
    desc.Parent = row

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, 0, 0, 8)
    track.Position = UDim2.new(0, 0, 0, 30)
    track.BackgroundColor3 = C.toggleOff
    track.BorderSizePixel = 0
    track.Parent = row
    local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(1, 0); tc.Parent = track

    local ratio = math.clamp((defaultV - minV) / (maxV - minV), 0, 1)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(ratio, 0, 1, 0)
    fill.BackgroundColor3 = C.accent
    fill.BorderSizePixel = 0
    fill.Parent = track
    local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(1, 0); fc.Parent = fill

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = UDim2.new(ratio, -7, 0.5, -7)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.BorderSizePixel = 0
    knob.Parent = track
    local kc = Instance.new("UICorner"); kc.CornerRadius = UDim.new(1, 0); kc.Parent = knob

    local dragging = false
    local function setFromX(x)
        local absX = track.AbsolutePosition.X
        local absW = math.max(track.AbsoluteSize.X, 1)
        local t = math.clamp((x - absX) / absW, 0, 1)
        local val = minV + (maxV - minV) * t
        fill.Size = UDim2.new(t, 0, 1, 0)
        knob.Position = UDim2.new(t, -7, 0.5, -7)
        lbl.Text = labelText .. ": " .. string.format(isInt and "%.0f" or "%.2f", val)
        onChange(val)
    end

    local hit = Instance.new("TextButton")
    hit.Size = UDim2.new(1, 0, 1, 0)
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.Parent = row
    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            setFromX(input.Position.X)
        end
    end)
    hit.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
            saveConfig(config)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            setFromX(input.Position.X)
        end
    end)
end

-- ===== UI =====
local gui = Instance.new("ScreenGui")
gui.Name = "XiaoFaShi_Suite"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.IgnoreGuiInset = true
gui.DisplayOrder = 1000000 -- 保证脚本界面位于其他界面之上
gui.Parent = LP:WaitForChild("PlayerGui")

local midScroll
local root = Instance.new("Frame")
root.Size = UDim2.new(0, 1040, 0, 680)
root.Position = UDim2.new(0.5, -520, 0.5, -340)
root.BackgroundTransparency = 1
root.Active = false
root.Draggable = false -- 禁止拖动，固定在屏幕中央
root.Parent = gui
local rootScale = Instance.new("UIScale")
rootScale.Scale = 0.82
rootScale.Parent = root

-- 3D-Float 风格：单层液态玻璃底壳，所有功能卡片在同一空间内展开。
local glassShell = Instance.new("Frame")
glassShell.Name = "LiquidGlassShell"
glassShell.Size = UDim2.fromScale(1, 1)
glassShell.BackgroundColor3 = Color3.fromRGB(22, 28, 38)
glassShell.BackgroundTransparency = 0.12
glassShell.BorderSizePixel = 0
glassShell.ZIndex = 0
glassShell.Parent = root
local shellCorner = Instance.new("UICorner")
shellCorner.CornerRadius = UDim.new(0, 26)
shellCorner.Parent = glassShell
local shellStroke = Instance.new("UIStroke")
shellStroke.Color = Color3.fromRGB(170, 255, 228)
shellStroke.Transparency = 0.35
shellStroke.Thickness = 1.5
shellStroke.Parent = glassShell
local shellGradient = Instance.new("UIGradient")
shellGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(42, 58, 78)),
    ColorSequenceKeypoint.new(0.52, Color3.fromRGB(20, 28, 42)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(38, 26, 62)),
})
shellGradient.Rotation = 28
shellGradient.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.08),
    NumberSequenceKeypoint.new(1, 0.28),
})
shellGradient.Parent = glassShell

-- 3D-Float 原版结构：左侧导航 + 右侧单一内容舞台 + 背景壁纸层。
local wallpaperStage = Instance.new("Frame")
wallpaperStage.Name = "WallpaperStage"
wallpaperStage.Size = UDim2.fromScale(1, 1)
wallpaperStage.BackgroundColor3 = Color3.fromRGB(30, 62, 70)
wallpaperStage.BackgroundTransparency = 0.72
wallpaperStage.BorderSizePixel = 0
wallpaperStage.ZIndex = 1
wallpaperStage.Parent = root
local stageCorner = Instance.new("UICorner")
stageCorner.CornerRadius = UDim.new(0, 26)
stageCorner.Parent = wallpaperStage
local stageGradient = Instance.new("UIGradient")
stageGradient.Color = ColorSequence.new(Color3.fromRGB(73, 184, 160), Color3.fromRGB(87, 57, 135))
stageGradient.Rotation = 125
stageGradient.Transparency = NumberSequence.new(0.72)
stageGradient.Parent = wallpaperStage
rootLimit = Instance.new("UISizeConstraint")
rootLimit.MinSize = Vector2.new(600, 360)
rootLimit.MaxSize = Vector2.new(1100, 760)
rootLimit.Parent = root

contentStage = Instance.new("Frame")
contentStage.Name = "SingleContentStage"
contentStage.Position = UDim2.fromOffset(226, 82)
contentStage.Size = UDim2.new(1, -250, 1, -104)
contentStage.BackgroundColor3 = Color3.fromRGB(8, 14, 23)
contentStage.BackgroundTransparency = 0.34
contentStage.BorderSizePixel = 0
contentStage.ZIndex = 8
contentStage.Parent = root
contentCorner = Instance.new("UICorner"); contentCorner.CornerRadius = UDim.new(0, 24); contentCorner.Parent = contentStage
contentStroke = Instance.new("UIStroke"); contentStroke.Color = Color3.fromRGB(170, 255, 228); contentStroke.Transparency = 0.78; contentStroke.Parent = contentStage
contentGradient = Instance.new("UIGradient"); contentGradient.Color = ColorSequence.new(Color3.fromRGB(26, 42, 57), Color3.fromRGB(15, 20, 35)); contentGradient.Rotation = 20; contentGradient.Transparency = NumberSequence.new(0.16); contentGradient.Parent = contentStage

deckHeader = Instance.new("Frame")
deckHeader.Name = "DeckHeader"
deckHeader.Size = UDim2.new(1, -40, 0, 52)
deckHeader.Position = UDim2.fromOffset(20, 18)
deckHeader.BackgroundTransparency = 1
deckHeader.ZIndex = 40
deckHeader.Parent = root
deckTitle = Instance.new("TextLabel")
deckTitle.Size = UDim2.new(0, 400, 0, 26); deckTitle.Position = UDim2.fromOffset(4, 0)
deckTitle.BackgroundTransparency = 1; deckTitle.Text = "SKYFALL / 自制战术台"
deckTitle.TextColor3 = C.text; deckTitle.Font = Enum.Font.GothamBold; deckTitle.TextSize = 20
deckTitle.TextXAlignment = Enum.TextXAlignment.Left; deckTitle.Parent = deckHeader
deckSubtitle = Instance.new("TextLabel")
deckSubtitle.Size = UDim2.new(0, 420, 0, 18); deckSubtitle.Position = UDim2.fromOffset(6, 28)
deckSubtitle.BackgroundTransparency = 1; deckSubtitle.Text = "自定义功能中枢  •  实时状态"
deckSubtitle.TextColor3 = C.textDim; deckSubtitle.Font = Enum.Font.Gotham; deckSubtitle.TextSize = 10
deckSubtitle.TextXAlignment = Enum.TextXAlignment.Left; deckSubtitle.Parent = deckHeader
deckStatus = Instance.new("TextLabel")
deckStatus.Size = UDim2.new(0, 260, 0, 24); deckStatus.Position = UDim2.new(1, -270, 0, 4)
deckStatus.BackgroundColor3 = Color3.fromRGB(70, 46, 26); deckStatus.BackgroundTransparency = 0.08
deckStatus.Text = "●  自制系统在线"; deckStatus.TextColor3 = Color3.fromRGB(255, 210, 145)
deckStatus.Font = Enum.Font.GothamBold; deckStatus.TextSize = 11; deckStatus.Parent = deckHeader
dsc = Instance.new("UICorner"); dsc.CornerRadius = UDim.new(1, 0); dsc.Parent = deckStatus

local miniBtn = Instance.new("TextButton")
miniBtn.Size = UDim2.new(0, 86, 0, 34)
miniBtn.Position = UDim2.new(0.5, -43, 0.08, 0)
miniBtn.BackgroundColor3 = C.panelGlass
miniBtn.BackgroundTransparency = 0.08
miniBtn.Text = "通用"
miniBtn.TextColor3 = C.text
miniBtn.Font = Enum.Font.GothamBold
miniBtn.TextSize = 14
miniBtn.Visible = false
miniBtn.Active = false
miniBtn.Draggable = false
miniBtn.Parent = gui
local miniCorner = Instance.new("UICorner"); miniCorner.CornerRadius = UDim.new(1, 0); miniCorner.Parent = miniBtn
local miniStroke = Instance.new("UIStroke"); miniStroke.Color = C.accent; miniStroke.Thickness = 1.5; miniStroke.Parent = miniBtn

local animating = false
local function playOpenAnimation()
    if animating then return end
    animating = true
    root.Visible = true
    rootScale.Scale = 0.82
    local tw = TweenService:Create(rootScale, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
    tw.Completed:Connect(function() animating = false end)
    tw:Play()
end
local function minimizeUI()
    if animating then return end
    animating = true
    local tw = TweenService:Create(rootScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.82})
    tw.Completed:Connect(function() root.Visible = false; miniBtn.Visible = true; animating = false end)
    tw:Play()
end
local function restoreUI() miniBtn.Visible = false; playOpenAnimation() end
miniBtn.MouseButton1Click:Connect(restoreUI)

-- 顶部中央操作区：缩小/卸载不再占用左侧功能栏。
local topActions = Instance.new("Frame")
topActions.Size = UDim2.new(0, 300, 0, 30); topActions.Position = UDim2.new(0.5, -150, 0, 6)
topActions.BackgroundTransparency = 1; topActions.ZIndex = 20; topActions.Parent = root
topActions.Visible = true
topActions.Position = UDim2.new(1, -320, 0, 18)
topActions.Size = UDim2.new(0, 300, 0, 30)
topActions.ZIndex = 45
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -24, 0, 32); tabBar.Position = UDim2.new(0, 12, 0, 36); tabBar.BackgroundTransparency = 1; tabBar.ZIndex = 20; tabBar.Visible = false; tabBar.Parent = root
local tabLayout = Instance.new("UIListLayout"); tabLayout.FillDirection = Enum.FillDirection.Horizontal; tabLayout.Padding = UDim.new(0, 5); tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center; tabLayout.Parent = tabBar
local tabs = {}
local function makeTab(label)
    local b = Instance.new("TextButton"); b.Size = UDim2.new(0, 132, 0, 28); b.Text = label; b.TextColor3 = C.text; b.BackgroundColor3 = C.btn; b.Font = Enum.Font.GothamBold; b.TextSize = 10; b.ZIndex = 21; b.Parent = tabBar
    local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0, 7); cr.Parent = b; table.insert(tabs, b); return b
end
local tabVisual = makeTab("透视")
local tabCombat = makeTab("战斗")
local tabModel = makeTab("模型代码")
local tabMove = makeTab("移动工具")
local tabSettings = makeTab("设置")
local topMin = Instance.new("TextButton"); topMin.Size = UDim2.new(0.31, 0, 1, 0); topMin.Text = "−  缩小窗口"; topMin.TextColor3 = C.text; topMin.BackgroundColor3 = C.btn; topMin.Font = Enum.Font.GothamBold; topMin.TextSize = 11; topMin.Parent = topActions
local topMinCorner = Instance.new("UICorner"); topMinCorner.CornerRadius = UDim.new(0, 7); topMinCorner.Parent = topMin
local topAnim = Instance.new("TextButton"); topAnim.Size = UDim2.new(0.31, 0, 1, 0); topAnim.Position = UDim2.new(0.345, 0, 0, 0); topAnim.Text = "入场动画"; topAnim.TextColor3 = C.text; topAnim.BackgroundColor3 = C.toggleOn; topAnim.Font = Enum.Font.GothamBold; topAnim.TextSize = 11; topAnim.Parent = topActions
local topAnimCorner = Instance.new("UICorner"); topAnimCorner.CornerRadius = UDim.new(0, 7); topAnimCorner.Parent = topAnim
local topUnload = Instance.new("TextButton"); topUnload.Size = UDim2.new(0.31, 0, 1, 0); topUnload.Position = UDim2.new(0.69, 0, 0, 0); topUnload.Text = "删除脚本 UI"; topUnload.TextColor3 = Color3.new(1,1,1); topUnload.BackgroundColor3 = C.danger; topUnload.Font = Enum.Font.GothamBold; topUnload.TextSize = 11; topUnload.Parent = topActions
local topUnloadCorner = Instance.new("UICorner"); topUnloadCorner.CornerRadius = UDim.new(0, 7); topUnloadCorner.Parent = topUnload
local moveCategory = Instance.new("TextButton")
moveCategory.Size = UDim2.new(0, 74, 0, 24); moveCategory.Position = UDim2.new(0, -82, 0, 3); moveCategory.Text = "移动工具"; moveCategory.TextColor3 = C.text; moveCategory.BackgroundColor3 = C.btn; moveCategory.Font = Enum.Font.GothamBold; moveCategory.TextSize = 10; moveCategory.Parent = topActions
local moveCategoryCorner = Instance.new("UICorner"); moveCategoryCorner.CornerRadius = UDim.new(0, 7); moveCategoryCorner.Parent = moveCategory
topMin.MouseButton1Click:Connect(minimizeUI)
topAnim.MouseButton1Click:Connect(playOpenAnimation)
moveCategory.MouseButton1Click:Connect(function()
    midScroll.CanvasPosition = Vector2.new(0, math.max(0, midScroll.AbsoluteCanvasSize.Y - midScroll.AbsoluteSize.Y))
end)

local panels = {}
local function selectTab(which)
    -- 全新单舞台导航：一次只显示一个页面，并同步左侧玻璃胶囊状态。
    for key, p in pairs(panels) do p.Visible = key == which end
    for _, b in ipairs(tabs) do b.BackgroundColor3 = C.btn end
    if which == "visual" then tabVisual.BackgroundColor3 = C.toggleOn elseif which == "combat" then tabCombat.BackgroundColor3 = C.toggleOn elseif which == "model" then tabModel.BackgroundColor3 = C.toggleOn elseif which == "move" then tabMove.BackgroundColor3 = C.toggleOn elseif which == "settings" then tabSettings.BackgroundColor3 = C.toggleOn end
    local names = {visual = "侦察中心", combat = "瞄准实验室", model = "模型工坊", move = "机动控制", settings = "系统面板"}
    if deckTitle then deckTitle.Text = "AETHER / " .. (names[which] or "FLIGHT DECK") end
    if sideBar then
        for _, b in ipairs(sideBar:GetChildren()) do
            if b:IsA("TextButton") then
                b.BackgroundColor3 = (b.Name == "Side_" .. which) and Color3.fromRGB(76, 190, 160) or Color3.fromRGB(35, 48, 64)
                b.TextColor3 = (b.Name == "Side_" .. which) and Color3.fromRGB(10, 30, 30) or C.text
            end
        end
    end
end
tabVisual.MouseButton1Click:Connect(function() selectTab("visual") end)
tabCombat.MouseButton1Click:Connect(function() selectTab("combat") end)
tabModel.MouseButton1Click:Connect(function() selectTab("model") end)
tabMove.MouseButton1Click:Connect(function() selectTab("move"); task.defer(function() if midScroll then midScroll.CanvasPosition = Vector2.new(0, 600) end end) end)
tabSettings.MouseButton1Click:Connect(function() selectTab("settings"); task.defer(function() if midScroll then midScroll.CanvasPosition = Vector2.new(0, 0) end end) end)

sideBar = Instance.new("Frame")
sideBar.Name = "GlassSidebar"
sideBar.Size = UDim2.new(0, 186, 1, -104)
sideBar.Position = UDim2.fromOffset(20, 82)
sideBar.BackgroundColor3 = Color3.fromRGB(13, 22, 34)
sideBar.BackgroundTransparency = 0.18
sideBar.BorderSizePixel = 0
sideBar.ZIndex = 35
sideBar.Parent = root
local sideCorner = Instance.new("UICorner"); sideCorner.CornerRadius = UDim.new(0, 20); sideCorner.Parent = sideBar
local sideStroke = Instance.new("UIStroke"); sideStroke.Color = Color3.fromRGB(160, 235, 220); sideStroke.Transparency = 0.55; sideStroke.Parent = sideBar
local sideAccent = Instance.new("Frame")
sideAccent.Size = UDim2.new(0, 3, 1, -32); sideAccent.Position = UDim2.fromOffset(8, 16)
sideAccent.BackgroundColor3 = C.accent; sideAccent.BorderSizePixel = 0; sideAccent.Parent = sideBar
local sideAccentCorner = Instance.new("UICorner"); sideAccentCorner.CornerRadius = UDim.new(1, 0); sideAccentCorner.Parent = sideAccent
local sideTitle = Instance.new("TextLabel")
sideTitle.Size = UDim2.new(1, -24, 0, 44); sideTitle.Position = UDim2.fromOffset(12, 12)
sideTitle.BackgroundTransparency = 1; sideTitle.Text = "SKYFALL\n自制控制台"
sideTitle.TextColor3 = C.text; sideTitle.Font = Enum.Font.GothamBold; sideTitle.TextSize = 16
sideTitle.TextXAlignment = Enum.TextXAlignment.Left; sideTitle.Parent = sideBar
local sideLayout = Instance.new("UIListLayout")
sideLayout.Padding = UDim.new(0, 8); sideLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
sideLayout.Parent = sideBar
local sidePad = Instance.new("UIPadding"); sidePad.PaddingTop = UDim.new(0, 74); sidePad.Parent = sideBar
for _, data in ipairs({{"visual", "◈ 侦察中心"}, {"combat", "✦ 瞄准实验室"}, {"model", "◇ 模型工坊"}, {"move", "↗ 机动控制"}, {"settings", "⚙ 系统面板"}}) do
    local key, label = data[1], data[2]
    local b = Instance.new("TextButton")
    b.Name = "Side_" .. key; b.Size = UDim2.new(1, -20, 0, 42)
    b.BackgroundColor3 = Color3.fromRGB(21, 32, 42); b.BackgroundTransparency = 0.05
    b.Text = label; b.TextColor3 = C.text; b.Font = Enum.Font.GothamBold; b.TextSize = 12
    b.ZIndex = 36; b.Parent = sideBar
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 8); bc.Parent = b
    b.MouseButton1Click:Connect(function()
        for _, other in ipairs(sideBar:GetChildren()) do if other:IsA("TextButton") then other.BackgroundColor3 = Color3.fromRGB(35, 48, 64) end end
        b.BackgroundColor3 = C.toggleOn
        selectTab(key)
    end)
end
task.defer(function() selectTab("visual") end)

-- 右下角拖拽柄：窗口可自由伸缩。
local resizeHandle = Instance.new("TextButton")
resizeHandle.Size = UDim2.new(0, 22, 0, 22); resizeHandle.Position = UDim2.new(1, -24, 1, -24); resizeHandle.Text = ""; resizeHandle.Visible = false; resizeHandle.Active = false; resizeHandle.BackgroundTransparency = 1; resizeHandle.ZIndex = 30; resizeHandle.Parent = root
local resizing, resizeStart, sizeStart = false, nil, nil
resizeHandle.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then resizing = true; resizeStart = input.Position; sizeStart = root.AbsoluteSize end
end)
resizeHandle.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then resizing = false end
end)
UserInputService.InputChanged:Connect(function(input)
    if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - resizeStart
        root.Size = UDim2.fromOffset(math.clamp(sizeStart.X + delta.X, 600, 1100), math.clamp(sizeStart.Y + delta.Y, 360, 760))
    end
end)

local function makePanel(x, w, titleText, subText)
    local p = Instance.new("Frame")
    p.Size = UDim2.new(0, w, 1, -68)
    p.Position = UDim2.new(0, x, 0, 68)
    p.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    p.BackgroundTransparency = 1
    p.BorderSizePixel = 0
    p.Active = false
    p.Parent = contentStage
    local h = Instance.new("Frame")
    h.Size = UDim2.new(1, 0, 0, 42)
    h.BackgroundColor3 = Color3.fromRGB(36, 32, 58)
    h.BorderSizePixel = 0
    h.Visible = false
    h.Parent = p
    local hm = Instance.new("Frame")
    hm.Size = UDim2.new(1, 0, 0, 12); hm.Position = UDim2.new(0, 0, 1, -12)
    hm.BackgroundColor3 = Color3.fromRGB(36, 32, 58); hm.BorderSizePixel = 0; hm.Parent = h
    local t = Instance.new("TextLabel")
    t.Size = UDim2.new(1, -24, 1, 0); t.Position = UDim2.new(0, 14, 0, 0)
    t.BackgroundTransparency = 1; t.Text = titleText; t.TextColor3 = C.text
    t.Font = Enum.Font.GothamBold; t.TextSize = 15; t.TextXAlignment = Enum.TextXAlignment.Left; t.Parent = h
    local s = Instance.new("TextLabel")
    s.Size = UDim2.new(1, -24, 0, 10); s.Position = UDim2.new(0, 14, 1, -12)
    s.BackgroundTransparency = 1; s.Text = subText; s.TextColor3 = C.textDim
    s.Font = Enum.Font.Gotham; s.TextSize = 8; s.TextXAlignment = Enum.TextXAlignment.Left; s.Parent = h
    return p
end

local panelL = makePanel(0, 210, "透视分类", "ESP / 玩家 / 海妖")
local panelM = makePanel(216, 250, "战斗分类", "自瞄 / 强锁 / 预判")
local panelR = makePanel(472, 280, "模型分类", "查看 / 预览 / 复制代码")
local panelMove = makePanel(0, 250, "移动工具", "飞行 / 移速 / 场景")
local panelSettings = makePanel(256, 210, "设置中心", "界面 / 动画 / 快捷操作")
-- 参考 3D-Float：左侧导航 + 右侧单一内容舞台，五页不再互相重叠。
for _, p in ipairs({panelL, panelM, panelR, panelMove, panelSettings}) do
    p.Position = UDim2.fromOffset(0, 0)
    p.Size = UDim2.fromScale(1, 1)
end
panels.visual, panels.combat, panels.model, panels.move, panels.settings = panelL, panelM, panelR, panelMove, panelSettings
for _, p in pairs(panels) do p.Visible = false end

-- 左栏
local listL = Instance.new("Frame")
listL.Size = UDim2.new(1, -20, 1, -120); listL.Position = UDim2.new(0, 10, 0, 52)
listL.BackgroundTransparency = 1; listL.Parent = panelL
local layL = Instance.new("UIListLayout"); layL.Padding = UDim.new(0, 6); layL.Parent = listL

local function makeToggle(parent, labelText, key, order, save)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 30); row.BackgroundTransparency = 1; row.LayoutOrder = order; row.Parent = parent
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -60, 1, 0); label.Position = UDim2.new(0, 8, 0, 0)
    label.BackgroundTransparency = 1; label.Text = labelText; label.TextColor3 = C.text
    label.Font = Enum.Font.Gotham; label.TextSize = 12; label.TextXAlignment = Enum.TextXAlignment.Left; label.Parent = row
    local sw = Instance.new("Frame")
    sw.Size = UDim2.new(0, 42, 0, 20); sw.Position = UDim2.new(1, -46, 0.5, -10)
    sw.BackgroundColor3 = config[key] and C.toggleOn or C.toggleOff; sw.BorderSizePixel = 0; sw.Parent = row
    local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(1, 0); sc.Parent = sw
    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = config[key] and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255); knob.BorderSizePixel = 0; knob.Parent = sw
    local kc = Instance.new("UICorner"); kc.CornerRadius = UDim.new(1, 0); kc.Parent = knob
    local hit = Instance.new("TextButton")
    hit.Size = UDim2.new(1, 0, 1, 0); hit.BackgroundTransparency = 1; hit.Text = ""; hit.Parent = row
    hit.MouseButton1Click:Connect(function()
        config[key] = not config[key]
        sw.BackgroundColor3 = config[key] and C.toggleOn or C.toggleOff
        local tp = config[key] and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
        TweenService:Create(knob, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = tp}):Play()
        if key == "strongLock" and not config[key] then strongLockTarget = nil end
        if key == "enabled" and not config[key] then hideAllESP() end
        if key == "_legacyFlight" then legacy.flight = config[key] end
        if key == "_legacyFlight2" then legacy.flight2 = config[key] end
        if key == "_legacySpeed" then legacy.speedEnabled = config[key] end
        if key == "_legacyMonsterSpeed" then legacy.monsterSpeedEnabled = config[key] end
        if key == "_legacyMonsterFlight" then legacy.monsterFlight = config[key] end
        if key == "_legacySkills" then legacy.infiniteSkills = config[key] end
        if key == "_legacyAmmo" then legacy.infiniteAmmo = config[key] end
        if key == "_legacyClear" then legacy.removeBuildings = config[key] end
        if save then saveConfig(config) end
    end)
end

for i, d in ipairs({
    {"ESP 总开关", "enabled"},
    {"名字（磨砂沙色）", "showName"},
    {"距离（纯文字）", "showDistance"},
    {"血条", "showHealth"},
    {"角色/海妖连线", "showLine"},
    {"方框角标", "showBox"},
    {"显示海妖怪物", "showMonsters"},
    {"显示玩家角色", "showPlayers"},
}) do makeToggle(listL, d[1], d[2], i, true) end

local bottomRow = Instance.new("Frame")
bottomRow.Size = UDim2.new(1, -20, 0, 34); bottomRow.Position = UDim2.new(0, 10, 1, -44)
bottomRow.BackgroundTransparency = 1; bottomRow.Visible = false; bottomRow.Parent = panelL

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0.48, 0, 1, 0); minBtn.BackgroundColor3 = C.btn; minBtn.TextColor3 = C.text
minBtn.Text = "缩小"; minBtn.Font = Enum.Font.GothamBold; minBtn.TextSize = 12; minBtn.Parent = bottomRow
local minc = Instance.new("UICorner"); minc.CornerRadius = UDim.new(0, 8); minc.Parent = minBtn
minBtn.MouseButton1Click:Connect(minimizeUI)

local unloadBtn = Instance.new("TextButton")
unloadBtn.Size = UDim2.new(0.48, 0, 1, 0); unloadBtn.Position = UDim2.new(0.52, 0, 0, 0)
unloadBtn.BackgroundColor3 = C.danger; unloadBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
unloadBtn.Text = "删除/卸载"; unloadBtn.Font = Enum.Font.GothamBold; unloadBtn.TextSize = 12; unloadBtn.Parent = bottomRow
local unc = Instance.new("UICorner"); unc.CornerRadius = UDim.new(0, 8); unc.Parent = unloadBtn

-- 中栏滚动
midScroll = Instance.new("ScrollingFrame")
midScroll.Size = UDim2.new(1, -12, 1, -52); midScroll.Position = UDim2.new(0, 6, 0, 48)
midScroll.BackgroundTransparency = 1; midScroll.BorderSizePixel = 0
midScroll.ScrollBarThickness = 3; midScroll.CanvasSize = UDim2.new(0, 0, 0, 930)
midScroll.Parent = panelM

local sectionAim = Instance.new("TextLabel")
sectionAim.Size = UDim2.new(1, -16, 0, 16); sectionAim.Position = UDim2.new(0, 6, 0, 2)
sectionAim.BackgroundTransparency = 1; sectionAim.Text = "AUTO SIREN AIM / STRONG LOCK / PREDICT"
sectionAim.TextColor3 = C.textDim; sectionAim.Font = Enum.Font.GothamBold; sectionAim.TextSize = 10
sectionAim.TextXAlignment = Enum.TextXAlignment.Left; sectionAim.Parent = midScroll

local aimToggleFrame = Instance.new("Frame")
aimToggleFrame.Size = UDim2.new(1, -16, 0, 170); aimToggleFrame.Position = UDim2.new(0, 6, 0, 20)
aimToggleFrame.BackgroundTransparency = 1; aimToggleFrame.Parent = midScroll
local layAim = Instance.new("UIListLayout"); layAim.Padding = UDim.new(0, 4); layAim.Parent = aimToggleFrame

makeToggle(aimToggleFrame, "自瞄（仅锁海妖）", "aimbot", 1, true)
makeToggle(aimToggleFrame, "强锁（FOV中心最近死锁）", "strongLock", 2, true)
makeToggle(aimToggleFrame, "自追模式（弹道锁海妖）", "homing", 3, true)
makeToggle(aimToggleFrame, "弹道追踪（本地物理）", "trackProjectiles", 4, true)
makeToggle(aimToggleFrame, "显示 FOV 圈", "showFov", 5, true)

makeSlider(midScroll, "FOV 半径", "圈内目标才生效：屏幕中心到准星半径像素", 40, 600, config.aimFov, 164, function(v) config.aimFov = math.floor(v) end, true)
makeSlider(midScroll, "平滑强度 (0.01~10)", "算法：α=1-e^(-强度×Δt×60)，越大越快，10≈瞬锁", 0.01, 10.0, config.aimSmooth, 218, function(v) config.aimSmooth = v end, false)
makeSlider(midScroll, "预判强度 (0~3)", "算法：瞄准点=位置+速度×(0.15+距离/3000)×预判强度", 0.0, 3.0, config.predictStrength, 272, function(v) config.predictStrength = v end, false)
makeSlider(midScroll, "自追强度 (0.05~1)", "算法：弹道速度每帧向锁定点插值混合比例", 0.05, 1.0, config.homingStrength, 326, function(v) config.homingStrength = v end, false)
makeSlider(midScroll, "瞄准上移 (px)", "锁定音响中间柱后向上微调，避免锁到身体", 0, 80, config.aimOffsetY, 380, function(v) config.aimOffsetY = math.floor(v) end, true)

local partBtn = Instance.new("TextButton")
partBtn.Size = UDim2.new(1, -16, 0, 26); partBtn.Position = UDim2.new(0, 6, 0, 436)
partBtn.BackgroundColor3 = C.btn; partBtn.TextColor3 = C.text
partBtn.Text = "瞄准部位: " .. config.aimPart .. "（HornRoot头柱/Head头/Body身）"
partBtn.Font = Enum.Font.GothamBold; partBtn.TextSize = 10; partBtn.Parent = midScroll
local pbc = Instance.new("UICorner"); pbc.CornerRadius = UDim.new(0, 6); pbc.Parent = partBtn
partBtn.MouseButton1Click:Connect(function()
    local order = {"HornRoot", "Head", "Body"}
    local idx = 1
    for i, v in ipairs(order) do if v == config.aimPart then idx = i end end
    idx = idx % #order + 1
    config.aimPart = order[idx]
    partBtn.Text = "瞄准部位: " .. config.aimPart .. "（HornRoot头柱/Head头/Body身）"
    saveConfig(config)
end)

local scanBtn = Instance.new("TextButton")
scanBtn.Size = UDim2.new(0, 138, 0, 26); scanBtn.Position = UDim2.new(0, 6, 0, 468)
scanBtn.BackgroundColor3 = C.btn; scanBtn.TextColor3 = C.text
scanBtn.Text = "刷新海妖列表"; scanBtn.Font = Enum.Font.GothamBold; scanBtn.TextSize = 11; scanBtn.Parent = midScroll
local sbc = Instance.new("UICorner"); sbc.CornerRadius = UDim.new(0, 6); sbc.Parent = scanBtn

local targetAimBtn = Instance.new("TextButton")
targetAimBtn.Size = UDim2.new(0, 138, 0, 26); targetAimBtn.Position = UDim2.new(0, 150, 0, 468)
targetAimBtn.BackgroundColor3 = C.btn; targetAimBtn.TextColor3 = C.text
targetAimBtn.Text = "设为优先强锁"; targetAimBtn.Font = Enum.Font.GothamBold; targetAimBtn.TextSize = 11; targetAimBtn.Parent = midScroll
local tac = Instance.new("UICorner"); tac.CornerRadius = UDim.new(0, 6); tac.Parent = targetAimBtn

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -16, 0, 100); scroll.Position = UDim2.new(0, 6, 0, 504)
scroll.BackgroundColor3 = Color3.fromRGB(18, 18, 26); scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 3; scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y; scroll.Parent = midScroll
local scc = Instance.new("UICorner"); scc.CornerRadius = UDim.new(0, 8); scc.Parent = scroll
local scl = Instance.new("UIListLayout"); scl.Padding = UDim.new(0, 4); scl.Parent = scroll

local legacyTitle = Instance.new("TextLabel")
legacyTitle.Size = UDim2.new(1, -16, 0, 18); legacyTitle.Position = UDim2.new(0, 6, 0, 48)
legacyTitle.BackgroundTransparency = 1; legacyTitle.Text = "移动 / 视角 / 场景工具（旧版功能）"
legacyTitle.TextColor3 = C.textDim; legacyTitle.Font = Enum.Font.GothamBold; legacyTitle.TextSize = 10; legacyTitle.TextXAlignment = Enum.TextXAlignment.Left; legacyTitle.Parent = panelMove

local legacyFrame = Instance.new("Frame")
legacyFrame.Size = UDim2.new(1, -16, 0, 150); legacyFrame.Position = UDim2.new(0, 6, 0, 70); legacyFrame.BackgroundTransparency = 1; legacyFrame.Parent = panelMove
local legacyLayout = Instance.new("UIListLayout"); legacyLayout.Padding = UDim.new(0, 3); legacyLayout.Parent = legacyFrame
for i, d in ipairs({
    {"普通飞行", "_legacyFlight"}, {"CF 视角飞行", "_legacyFlight2"},
    {"移速修改", "_legacySpeed"}, {"怪物专属移速", "_legacyMonsterSpeed"},
    {"怪物飞行", "_legacyMonsterFlight"}, {"无限技能值", "_legacySkills"},
    {"无限弹药值", "_legacyAmmo"}, {"清除房屋和树木", "_legacyClear"},
}) do config[d[2]] = false; makeToggle(legacyFrame, d[1], d[2], i, false) end

local restoreLegacyBtn = Instance.new("TextButton")
restoreLegacyBtn.Size = UDim2.new(1, -16, 0, 26); restoreLegacyBtn.Position = UDim2.new(0, 6, 0, 226)
restoreLegacyBtn.BackgroundColor3 = C.btn; restoreLegacyBtn.TextColor3 = C.text; restoreLegacyBtn.Text = "恢复已清除对象"
restoreLegacyBtn.Font = Enum.Font.GothamBold; restoreLegacyBtn.TextSize = 10; restoreLegacyBtn.Parent = panelMove
local rlc = Instance.new("UICorner"); rlc.CornerRadius = UDim.new(0, 6); rlc.Parent = restoreLegacyBtn
restoreLegacyBtn.MouseButton1Click:Connect(restoreLegacyBuildings)

local viewModeBtn = Instance.new("TextButton")
viewModeBtn.Size = UDim2.new(1, -16, 0, 26); viewModeBtn.Position = UDim2.new(0, 6, 0, 194)
viewModeBtn.BackgroundColor3 = C.btn; viewModeBtn.TextColor3 = C.text; viewModeBtn.Text = "视角模式: 默认"
viewModeBtn.Font = Enum.Font.GothamBold; viewModeBtn.TextSize = 10; viewModeBtn.Parent = panelMove
local vmc = Instance.new("UICorner"); vmc.CornerRadius = UDim.new(0, 6); vmc.Parent = viewModeBtn
viewModeBtn.MouseButton1Click:Connect(function()
    local modes = {"默认", "强制第三人称", "强制第一人称"}; local idx = 1
    for i, v in ipairs(modes) do if v == legacy.viewMode then idx = i end end
    idx = idx % #modes + 1; legacy.viewMode = modes[idx]; viewModeBtn.Text = "视角模式: " .. legacy.viewMode
end)

-- 设置分类：动画开关与固定布局说明，和移动工具完全分离。
local settingsTitle = Instance.new("TextLabel")
settingsTitle.Size = UDim2.new(1, -16, 0, 18); settingsTitle.Position = UDim2.new(0, 8, 0, 48)
settingsTitle.BackgroundTransparency = 1; settingsTitle.Text = "界面设置"; settingsTitle.TextColor3 = C.textDim
settingsTitle.Font = Enum.Font.GothamBold; settingsTitle.TextSize = 10; settingsTitle.Parent = panelSettings
local animBtn = Instance.new("TextButton")
animBtn.Size = UDim2.new(1, -16, 0, 30); animBtn.Position = UDim2.new(0, 8, 0, 76)
animBtn.BackgroundColor3 = C.toggleOn; animBtn.TextColor3 = C.text; animBtn.Text = "播放缩放入场动画"
animBtn.Font = Enum.Font.GothamBold; animBtn.TextSize = 10; animBtn.Parent = panelSettings
local animCorner = Instance.new("UICorner"); animCorner.CornerRadius = UDim.new(0, 7); animCorner.Parent = animBtn
animBtn.MouseButton1Click:Connect(playOpenAnimation)
local fixedInfo = Instance.new("TextLabel")
fixedInfo.Size = UDim2.new(1, -16, 0, 60); fixedInfo.Position = UDim2.new(0, 8, 0, 116)
fixedInfo.BackgroundTransparency = 1; fixedInfo.Text = "窗口：固定居中\n层级：最高显示\n分类：五栏独立展开\n拖动：已关闭"
fixedInfo.TextColor3 = C.textDim; fixedInfo.Font = Enum.Font.Gotham; fixedInfo.TextSize = 10
fixedInfo.TextXAlignment = Enum.TextXAlignment.Left; fixedInfo.Parent = panelSettings

local remoteUrlBox = Instance.new("TextBox")
remoteUrlBox.Size = UDim2.new(1, -16, 0, 30); remoteUrlBox.Position = UDim2.new(0, 8, 0, 188)
remoteUrlBox.BackgroundColor3 = Color3.fromRGB(15, 20, 30); remoteUrlBox.TextColor3 = C.text
remoteUrlBox.PlaceholderText = "HTTPS 远程 JSON 配置地址（可选）"; remoteUrlBox.Text = REMOTE_CONFIG_URL
remoteUrlBox.ClearTextOnFocus = false; remoteUrlBox.Font = Enum.Font.Code; remoteUrlBox.TextSize = 10
remoteUrlBox.Parent = panelSettings
local rub = Instance.new("UICorner"); rub.CornerRadius = UDim.new(0, 7); rub.Parent = remoteUrlBox
local remoteLoadBtn = Instance.new("TextButton")
remoteLoadBtn.Size = UDim2.new(0.48, -4, 0, 28); remoteLoadBtn.Position = UDim2.new(0, 8, 0, 226)
remoteLoadBtn.BackgroundColor3 = C.btn; remoteLoadBtn.TextColor3 = C.text; remoteLoadBtn.Text = "加载远程配置"
remoteLoadBtn.Font = Enum.Font.GothamBold; remoteLoadBtn.TextSize = 10; remoteLoadBtn.Parent = panelSettings
local rlbc = Instance.new("UICorner"); rlbc.CornerRadius = UDim.new(0, 7); rlbc.Parent = remoteLoadBtn
remoteLoadBtn.MouseButton1Click:Connect(function() REMOTE_CONFIG_URL = remoteUrlBox.Text; tryRemoteConfig(REMOTE_CONFIG_URL) end)
local clearConsoleBtn = Instance.new("TextButton")
clearConsoleBtn.Size = UDim2.new(0.48, -4, 0, 28); clearConsoleBtn.Position = UDim2.new(0.52, 0, 0, 226)
clearConsoleBtn.BackgroundColor3 = C.btn; clearConsoleBtn.TextColor3 = C.text; clearConsoleBtn.Text = "清空控制台"
clearConsoleBtn.Font = Enum.Font.GothamBold; clearConsoleBtn.TextSize = 10; clearConsoleBtn.Parent = panelSettings
local cccb = Instance.new("UICorner"); cccb.CornerRadius = UDim.new(0, 7); cccb.Parent = clearConsoleBtn
clearConsoleBtn.MouseButton1Click:Connect(function() consoleLines = {}; if consoleBox then consoleBox.Text = "" end end)
consoleBox = Instance.new("TextBox")
consoleBox.Size = UDim2.new(1, -16, 0, 150); consoleBox.Position = UDim2.new(0, 8, 0, 264)
consoleBox.BackgroundColor3 = Color3.fromRGB(8, 12, 18); consoleBox.TextColor3 = Color3.fromRGB(185, 245, 215)
consoleBox.Text = "[控制台] 等待日志..."; consoleBox.MultiLine = true; consoleBox.TextWrapped = false
consoleBox.TextXAlignment = Enum.TextXAlignment.Left; consoleBox.TextYAlignment = Enum.TextYAlignment.Top
consoleBox.ClearTextOnFocus = false; consoleBox.Font = Enum.Font.Code; consoleBox.TextSize = 9; consoleBox.Parent = panelSettings
local cbc2 = Instance.new("UICorner"); cbc2.CornerRadius = UDim.new(0, 8); cbc2.Parent = consoleBox

-- 右栏
local previewFrame = Instance.new("ViewportFrame")
previewFrame.Size = UDim2.new(1, -20, 0, 270); previewFrame.Position = UDim2.new(0, 10, 0, 52)
previewFrame.BackgroundColor3 = Color3.fromRGB(16, 16, 24); previewFrame.BorderSizePixel = 0
previewFrame.Ambient = Color3.fromRGB(200, 200, 220); previewFrame.LightColor = Color3.fromRGB(255, 255, 255)
previewFrame.Parent = panelR
local pfc = Instance.new("UICorner"); pfc.CornerRadius = UDim.new(0, 10); pfc.Parent = previewFrame

local modelToggle = Instance.new("TextButton")
modelToggle.Size = UDim2.new(0, 52, 0, 22); modelToggle.Position = UDim2.new(1, -60, 0, 10)
modelToggle.BackgroundColor3 = C.btn; modelToggle.TextColor3 = C.text; modelToggle.Text = "收起"
modelToggle.Font = Enum.Font.GothamBold; modelToggle.TextSize = 10; modelToggle.ZIndex = 5; modelToggle.Parent = panelR
local mtc = Instance.new("UICorner"); mtc.CornerRadius = UDim.new(0, 6); mtc.Parent = modelToggle
local modelOpen = true

local modelInfo = Instance.new("TextLabel")
modelInfo.Name = "ModelInfo"
modelInfo.Size = UDim2.new(1, -20, 0, 56); modelInfo.Position = UDim2.new(0, 10, 0, 326)
modelInfo.BackgroundTransparency = 1; modelInfo.Text = "选中海妖后可查看外观与复制代码"
modelInfo.TextColor3 = C.textDim; modelInfo.Font = Enum.Font.Gotham; modelInfo.TextSize = 10
modelInfo.TextXAlignment = Enum.TextXAlignment.Left; modelInfo.TextYAlignment = Enum.TextYAlignment.Top
modelInfo.TextWrapped = true; modelInfo.Parent = panelR

local copySelBtn = Instance.new("TextButton")
copySelBtn.Size = UDim2.new(0.48, 0, 0, 28); copySelBtn.Position = UDim2.new(0, 10, 0, 386)
copySelBtn.BackgroundColor3 = C.btn; copySelBtn.TextColor3 = C.text
copySelBtn.Text = "复制选中模型代码"; copySelBtn.Font = Enum.Font.GothamBold; copySelBtn.TextSize = 10; copySelBtn.Parent = panelR
local csc = Instance.new("UICorner"); csc.CornerRadius = UDim.new(0, 6); csc.Parent = copySelBtn

local copyAllBtn = Instance.new("TextButton")
copyAllBtn.Size = UDim2.new(0.48, 0, 0, 28); copyAllBtn.Position = UDim2.new(0.52, 0, 0, 386)
copyAllBtn.BackgroundColor3 = C.btn; copyAllBtn.TextColor3 = C.text
copyAllBtn.Text = "复制全部代码"; copyAllBtn.Font = Enum.Font.GothamBold; copyAllBtn.TextSize = 10; copyAllBtn.Parent = panelR
local cac = Instance.new("UICorner"); cac.CornerRadius = UDim.new(0, 6); cac.Parent = copyAllBtn

local codeBox = Instance.new("TextBox")
codeBox.Size = UDim2.new(1, -20, 0, 172); codeBox.Position = UDim2.new(0, 10, 0, 420)
codeBox.BackgroundColor3 = Color3.fromRGB(14, 14, 20); codeBox.TextColor3 = Color3.fromRGB(210, 240, 220)
codeBox.PlaceholderText = "模型 Lua 代码显示在此，可全选复制"
codeBox.Text = ""; codeBox.MultiLine = true; codeBox.TextWrapped = true
codeBox.TextXAlignment = Enum.TextXAlignment.Left; codeBox.TextYAlignment = Enum.TextYAlignment.Top
codeBox.Font = Enum.Font.Code; codeBox.TextSize = 9; codeBox.ClearTextOnFocus = false
codeBox.Parent = panelR
local cbc = Instance.new("UICorner"); cbc.CornerRadius = UDim.new(0, 8); cbc.Parent = codeBox
modelToggle.MouseButton1Click:Connect(function()
    modelOpen = not modelOpen
    previewFrame.Visible = modelOpen; modelInfo.Visible = modelOpen; copySelBtn.Visible = modelOpen; copyAllBtn.Visible = modelOpen; codeBox.Visible = modelOpen
    modelToggle.Text = modelOpen and "收起" or "展开"
end)

-- ===== FOV 圈 =====
local fovLines = {}
local FOV_SEGMENTS = 48
for i = 1, FOV_SEGMENTS do
    local ln = track(Drawing.new("Line"))
    safeSet(ln, "Thickness", 1.2)
    safeSet(ln, "Color", C.fovColor)
    safeSet(ln, "Transparency", 0.35)
    safeSet(ln, "Visible", false)
    fovLines[i] = ln
end

local function updateFovCircle(vp)
    local visible = config.enabled and config.showFov and (config.aimbot or config.strongLock or config.homing)
    local cx, cy = vp.X / 2, vp.Y / 2
    local r = config.aimFov
    for i = 1, FOV_SEGMENTS do
        local ln = fovLines[i]
        if visible then
            local a1 = (i - 1) / FOV_SEGMENTS * math.pi * 2
            local a2 = i / FOV_SEGMENTS * math.pi * 2
            safeSet(ln, "From", Vector2.new(cx + math.cos(a1) * r, cy + math.sin(a1) * r))
            safeSet(ln, "To", Vector2.new(cx + math.cos(a2) * r, cy + math.sin(a2) * r))
            safeSet(ln, "Visible", true)
        else
            safeSet(ln, "Visible", false)
        end
    end
end

-- ===== 预览与代码导出 =====
local function normalizeClone(clone)
    for _, d in ipairs(clone:GetDescendants()) do
        if d:IsA("BasePart") then pcall(function() d.Anchored = true end)
        elseif d:IsA("Highlight") then d:Destroy()
        elseif d:IsA("BillboardGui") or d:IsA("SurfaceGui") then pcall(function() d.Enabled = false end)
        end
    end
    local cf, size
    local ok = pcall(function() cf, size = clone:GetBoundingBox() end)
    if ok and cf and size then
        local center = cf.Position
        for _, d in ipairs(clone:GetDescendants()) do
            if d:IsA("BasePart") then d.CFrame = d.CFrame - center end
        end
        return size
    end
    local body = clone:FindFirstChild("Body") or clone:FindFirstChild("MediumEntity_body") or clone:FindFirstChild("SmallEntity_body")
    if body and body:IsA("BasePart") then
        local offset = body.Position
        for _, d in ipairs(clone:GetDescendants()) do
            if d:IsA("BasePart") then d.CFrame = d.CFrame - offset end
        end
        return body.Size
    end
    return Vector3.new(4, 4, 4)
end

local function refreshPreview(model)
    selectedTarget = model
    for _, ch in ipairs(previewFrame:GetChildren()) do
        if ch:IsA("WorldModel") or ch:IsA("Camera") then ch:Destroy() end
    end
    previewState = nil
    local wm = Instance.new("WorldModel"); wm.Parent = previewFrame
    local ok, clone = pcall(function() return model:Clone() end)
    if ok and clone then
        clone.Parent = wm
        local size = normalizeClone(clone)
        local maxDim = math.max(size.X, size.Y, size.Z, 1)
        local cam = Instance.new("Camera"); cam.FieldOfView = 40; cam.Parent = previewFrame
        previewFrame.CurrentCamera = cam
        previewState = {
            clone = clone,
            radius = maxDim * 1.55,
            height = size.Y,
            lookY = size.Y * 0.06,
        }
    end
    local disp = getDisplayName(model)
    local tier = isSirenModel(model) and classifySiren(model) or getPlayerTier()
    modelInfo.Text = string.format("名称: %s\n分级: %s (%s)\n部件数: %d",
        disp, tier.tier, tier.label, #model:GetDescendants())
end

local function vec3Str(v) return string.format("Vector3.new(%.3f, %.3f, %.3f)", v.X, v.Y, v.Z) end
local function colStr(c) return string.format("Color3.fromRGB(%d, %d, %d)", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255)) end
local function enumStr(enumItem)
    local s = tostring(enumItem)
    local parts = {}
    for p in s:gmatch("[^.]+") do table.insert(parts, p) end
    return parts[#parts]
end

local function exportModelCode(model)
    local lines = {}
    table.insert(lines, "local model = Instance.new(\"Model\")")
    table.insert(lines, string.format("model.Name = %q", model.Name))
    table.insert(lines, "model.Parent = workspace")
    local baseCf = CFrame.new()
    local okBB, cfBB = pcall(function() return model:GetBoundingBox() end)
    if okBB and cfBB then baseCf = cfBB end
    local inv = baseCf:Inverse()

    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") then
            local var = "p" .. tostring(math.random(100000, 999999))
            table.insert(lines, string.format("local %s = Instance.new(%q)", var, d.ClassName))
            table.insert(lines, string.format("%s.Name = %q", var, d.Name))
            table.insert(lines, string.format("%s.Anchored = true", var))
            table.insert(lines, string.format("%s.Size = %s", var, vec3Str(d.Size)))
            table.insert(lines, string.format("%s.Color = %s", var, colStr(d.Color)))
            table.insert(lines, string.format("%s.Material = Enum.Material.%s", var, enumStr(d.Material)))
            table.insert(lines, string.format("%s.Transparency = %.3f", var, d.Transparency))
            if d:IsA("MeshPart") then
                table.insert(lines, string.format("%s.MeshId = %q", var, d.MeshId))
                if d.TextureID and d.TextureID ~= "" then
                    table.insert(lines, string.format("%s.TextureID = %q", var, d.TextureID))
                end
            end
            if d:IsA("Part") and d.Shape then
                table.insert(lines, string.format("%s.Shape = Enum.PartType.%s", var, enumStr(d.Shape)))
            end
            local rel = inv * d.CFrame
            table.insert(lines, string.format("%s.CFrame = CFrame.new(%.3f, %.3f, %.3f) * CFrame.Angles(%.4f, %.4f, %.4f)",
                var, rel.X, rel.Y, rel.Z,
                math.rad(d.Orientation.X), math.rad(d.Orientation.Y), math.rad(d.Orientation.Z)))
            table.insert(lines, string.format("%s.Parent = model", var))
        elseif d:IsA("Humanoid") then
            table.insert(lines, "local hum = Instance.new(\"Humanoid\")")
            table.insert(lines, string.format("hum.DisplayName = %q", d.DisplayName or ""))
            table.insert(lines, string.format("hum.MaxHealth = %.1f", d.MaxHealth))
            table.insert(lines, string.format("hum.Health = %.1f", d.Health))
            table.insert(lines, "hum.Parent = model")
        end
    end
    return table.concat(lines, "\n")
end

local function setClipboard(text)
    pcall(function() if setclipboard then setclipboard(text) end end)
    codeBox.Text = text
end

copySelBtn.MouseButton1Click:Connect(function()
    if not selectedTarget then modelInfo.Text = "请先在中栏选择海妖"; return end
    setClipboard(exportModelCode(selectedTarget))
    modelInfo.Text = "已复制选中模型代码"
end)

copyAllBtn.MouseButton1Click:Connect(function()
    local list = (#scannedList > 0) and scannedList or monsterDrawList
    if #list == 0 then modelInfo.Text = "当前没有海妖模型"; return end
    local chunks = {}
    for i, m in ipairs(list) do
        if i > 15 then break end
        table.insert(chunks, "-- ===== " .. i .. ": " .. m.Name .. " =====")
        table.insert(chunks, exportModelCode(m))
    end
    setClipboard(table.concat(chunks, "\n\n"))
    modelInfo.Text = string.format("已复制前 %d 个海妖模型代码", math.min(#list, 15))
end)

-- ===== 实时海妖探测 =====
local function refreshSirenList()
    local allSirens = {}
    local seen = {}
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("Model") and isSirenModel(d) then
            if not seen[d] then seen[d] = true; table.insert(allSirens, d) end
        end
    end
    table.sort(allSirens, function(a, b) return a.Name < b.Name end)
    monsterDrawList = allSirens
    scannedList = allSirens
    local targets = {}
    for _, m in ipairs(allSirens) do
        local pt = getSirenAimPoint(m)
        if pt then table.insert(targets, {model = m, point = pt}) end
    end
    sirenTargets = targets
end

local function rebuildListUI()
    for _, ch in ipairs(scroll:GetChildren()) do
        if ch:IsA("TextButton") then ch:Destroy() end
    end
    for _, m in ipairs(scannedList) do
        local disp = getDisplayName(m)
        local tier = classifySiren(m)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -8, 0, 26); btn.BackgroundColor3 = C.btn; btn.TextColor3 = tier.color
        btn.Text = string.format("[%s] %s", tier.tier, disp)
        btn.Font = Enum.Font.Gotham; btn.TextSize = 10; btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.Parent = scroll
        local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 6); bc.Parent = btn
        btn.MouseButton1Click:Connect(function()
            for _, c in ipairs(scroll:GetChildren()) do if c:IsA("TextButton") then c.BackgroundColor3 = C.btn end end
            btn.BackgroundColor3 = C.toggleOn
            refreshPreview(m)
        end)
    end
    modelInfo.Text = string.format("当前海妖模型：%d 个（新旧模型自动兼容）", #scannedList)
end

scanBtn.MouseButton1Click:Connect(function()
    refreshSirenList()
    rebuildListUI()
end)

targetAimBtn.MouseButton1Click:Connect(function()
    if selectedTarget then
        config.strongLock = true
        strongLockTarget = selectedTarget
        saveConfig(config)
        modelInfo.Text = "已设为优先强锁: " .. getDisplayName(selectedTarget)
    end
end)

-- ===== 清理 =====
local function cleanup()
    legacy.flight = false; legacy.flight2 = false; legacy.monsterFlight = false; legacy.removeBuildings = false
    restoreLegacyBuildings()
    pcall(function()
        LP.CameraMode = legacy.cameraDefaults.cameraMode
        LP.CameraMinZoomDistance = legacy.cameraDefaults.minZoom
        LP.CameraMaxZoomDistance = legacy.cameraDefaults.maxZoom
    end)
    local _, _, rootPart = legacyCharacter()
    if rootPart then
        for _, n in ipairs({"__HaiYaoBV", "__HaiYaoBG", "__MonsterBV", "__MonsterBG"}) do local x = rootPart:FindFirstChild(n); if x then x:Destroy() end end
    end
    for _, d in ipairs(drawings) do pcall(function() d:Remove() end) end
    drawings = {}
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    connections = {}
    if gui and gui.Parent then gui:Destroy() end
    _G.XiaoFaShiESP = nil
    if getgenv then getgenv().XiaoFaShiESP = nil end
end
unloadBtn.MouseButton1Click:Connect(cleanup)
topUnload.MouseButton1Click:Connect(cleanup)

-- ===== ESP 对象 =====
local function makeCornerLines()
    local t = {}
    for i = 1, 8 do t[i] = track(Drawing.new("Line")) end
    for i = 1, 8 do safeSet(t[i], "Thickness", 1.5); safeSet(t[i], "Visible", false) end
    return t
end
local function makeMarker()
    local m = {}
    for i = 1, 3 do m[i] = track(Drawing.new("Line")) end
    for i = 1, 3 do safeSet(m[i], "Thickness", 2); safeSet(m[i], "Visible", false) end
    return m
end
local function makeESP()
    return {
        corners = makeCornerLines(),
        marker = makeMarker(),
        nameBg = track(Drawing.new("Square")),
        nameBorder = track(Drawing.new("Square")),
        name = track(Drawing.new("Text")),
        dist = track(Drawing.new("Text")),
        healthBg = track(Drawing.new("Square")),
        healthFg = track(Drawing.new("Square")),
        healthHi = track(Drawing.new("Square")),
        line = track(Drawing.new("Line")),
    }
end

local function initESP(o)
    safeSet(o.nameBg, "Filled", true); safeSet(o.nameBg, "Color", C.frostBg); safeSet(o.nameBg, "Transparency", 0.45); safeSet(o.nameBg, "Visible", false)
    safeSet(o.nameBorder, "Filled", false); safeSet(o.nameBorder, "Color", C.frostStroke); safeSet(o.nameBorder, "Thickness", 1); safeSet(o.nameBorder, "Transparency", 0.6); safeSet(o.nameBorder, "Visible", false)
    safeSet(o.name, "Size", 13); safeSet(o.name, "Center", true); safeSet(o.name, "Outline", true); safeSet(o.name, "OutlineColor", Color3.fromRGB(25, 25, 30)); safeSet(o.name, "Color", C.espNameText); safeSet(o.name, "Visible", false)
    safeSet(o.dist, "Size", 12); safeSet(o.dist, "Center", true); safeSet(o.dist, "Outline", true); safeSet(o.dist, "OutlineColor", Color3.fromRGB(25, 25, 30)); safeSet(o.dist, "Color", C.espDistText); safeSet(o.dist, "Visible", false)
    safeSet(o.healthBg, "Filled", true); safeSet(o.healthBg, "Color", C.healthBg); safeSet(o.healthBg, "Visible", false)
    safeSet(o.healthFg, "Filled", true); safeSet(o.healthFg, "Color", C.healthFg); safeSet(o.healthFg, "Visible", false)
    safeSet(o.healthHi, "Filled", true); safeSet(o.healthHi, "Color", C.healthHi); safeSet(o.healthHi, "Visible", false)
    safeSet(o.line, "Thickness", 1); safeSet(o.line, "Transparency", 0.55); safeSet(o.line, "Visible", false)
end

local function ensureESP(owner)
    if not espObjects[owner] then
        espObjects[owner] = makeESP()
        initESP(espObjects[owner])
    end
    return espObjects[owner]
end

local function hideESP(o)
    if not o then return end
    for i = 1, 8 do safeSet(o.corners[i], "Visible", false) end
    for i = 1, 3 do safeSet(o.marker[i], "Visible", false) end
    safeSet(o.nameBg, "Visible", false); safeSet(o.nameBorder, "Visible", false); safeSet(o.name, "Visible", false)
    safeSet(o.dist, "Visible", false)
    safeSet(o.healthBg, "Visible", false); safeSet(o.healthFg, "Visible", false); safeSet(o.healthHi, "Visible", false)
    safeSet(o.line, "Visible", false)
end

-- 彻底释放一个实体的 Drawing，避免死亡/离场后残留在屏幕上。
local function destroyESP(owner)
    local o = espObjects[owner]
    if not o then return end
    for _, arr in pairs(o) do
        if type(arr) == "table" then
            for _, d in ipairs(arr) do pcall(function() d:Remove() end) end
        else
            pcall(function() arr:Remove() end)
        end
    end
    espObjects[owner] = nil
end

local function hideAllESP()
    for _, o in pairs(espObjects) do hideESP(o) end
end

local function setCorner(c, x1, y1, x2, y2, visible, col, glow)
    local w = 10
    safeSet(c[1], "From", Vector2.new(x1, y1)); safeSet(c[1], "To", Vector2.new(x1 + w, y1))
    safeSet(c[2], "From", Vector2.new(x1, y1)); safeSet(c[2], "To", Vector2.new(x1, y1 + w))
    safeSet(c[3], "From", Vector2.new(x2, y1)); safeSet(c[3], "To", Vector2.new(x2 - w, y1))
    safeSet(c[4], "From", Vector2.new(x2, y1)); safeSet(c[4], "To", Vector2.new(x2, y1 + w))
    safeSet(c[5], "From", Vector2.new(x1, y2)); safeSet(c[5], "To", Vector2.new(x1 + w, y2))
    safeSet(c[6], "From", Vector2.new(x1, y2)); safeSet(c[6], "To", Vector2.new(x1, y2 - w))
    safeSet(c[7], "From", Vector2.new(x2, y2)); safeSet(c[7], "To", Vector2.new(x2 - w, y2))
    safeSet(c[8], "From", Vector2.new(x2, y2)); safeSet(c[8], "To", Vector2.new(x2, y2 - w))
    for i = 1, 8 do
        safeSet(c[i], "Color", (i % 2 == 0) and glow or col)
        safeSet(c[i], "Visible", visible)
    end
end

local function setMarker(m, cx, topY, visible, col)
    local w = 6
    safeSet(m[1], "From", Vector2.new(cx - w, topY - 8)); safeSet(m[1], "To", Vector2.new(cx, topY - 16))
    safeSet(m[2], "From", Vector2.new(cx, topY - 16));     safeSet(m[2], "To", Vector2.new(cx + w, topY - 8))
    safeSet(m[3], "From", Vector2.new(cx - w, topY - 8));  safeSet(m[3], "To", Vector2.new(cx + w, topY - 8))
    for i = 1, 3 do safeSet(m[i], "Color", col); safeSet(m[i], "Visible", visible) end
end

local function drawEntity(owner, rootPart, displayName, tier, dist, vp)
    local sp, onScreen = Camera:WorldToViewportPoint(rootPart.Position)
    if not (onScreen and dist < 2500) then
        local o = espObjects[owner]
        if o then hideESP(o) end
        return
    end
    local o = ensureESP(owner)
    local height = math.clamp(1500 / dist, 28, 250)
    local width = height * 0.55
    local x1, y1 = sp.X - width / 2, sp.Y - height / 2
    local x2, y2 = x1 + width, y1 + height

    setCorner(o.corners, x1, y1, x2, y2, config.enabled and config.showBox, tier.color, tier.glow)
    setMarker(o.marker, sp.X, y1, config.enabled, tier.color)

    local showName = config.enabled and config.showName
    safeSet(o.name, "Visible", showName)
    safeSet(o.name, "Text", displayName)
    safeSet(o.name, "Position", Vector2.new(sp.X, y1 - 28))
    if showName then
        local tb = nil
        pcall(function() tb = o.name.TextBounds end)
        local nw = tb and math.ceil(tb.X) + 10 or math.clamp(#displayName * 7 + 14, 36, 180)
        local nh = tb and math.ceil(tb.Y) + 4 or 18
        local bgX, bgY = sp.X - nw / 2, y1 - 30 - nh / 2 + 4
        safeSet(o.nameBg, "Visible", true); safeSet(o.nameBg, "Size", Vector2.new(nw, nh)); safeSet(o.nameBg, "Position", Vector2.new(bgX, bgY))
        safeSet(o.nameBorder, "Visible", true); safeSet(o.nameBorder, "Size", Vector2.new(nw, nh)); safeSet(o.nameBorder, "Position", Vector2.new(bgX, bgY))
    else
        safeSet(o.nameBg, "Visible", false); safeSet(o.nameBorder, "Visible", false)
    end

    local showDist = config.enabled and config.showDistance
    safeSet(o.dist, "Visible", showDist)
    if showDist then
        safeSet(o.dist, "Text", string.format("%.0fm", dist))
        safeSet(o.dist, "Position", Vector2.new(sp.X, y2 + 5))
    end

    safeSet(o.healthBg, "Visible", false)
    safeSet(o.healthFg, "Visible", false)
    safeSet(o.healthHi, "Visible", false)

    safeSet(o.line, "Visible", config.enabled and config.showLine)
    safeSet(o.line, "Color", tier.color)
    safeSet(o.line, "From", Vector2.new(vp.X / 2, vp.Y))
    safeSet(o.line, "To", Vector2.new(sp.X, y1 + height / 2))
end

local function drawPlayer(player, char, hrp, hum, dist, vp)
    local sp, onScreen = Camera:WorldToViewportPoint(hrp.Position)
    if not (onScreen and dist < 2500) then
        local o = espObjects[player]
        if o then hideESP(o) end
        return
    end
    local o = ensureESP(player)
    local height = math.clamp(1500 / dist, 28, 250)
    local width = height * 0.55
    local x1, y1 = sp.X - width / 2, sp.Y - height / 2
    local x2, y2 = x1 + width, y1 + height
    local tier = getPlayerTier()
    setCorner(o.corners, x1, y1, x2, y2, config.enabled and config.showBox, tier.color, tier.glow)
    setMarker(o.marker, sp.X, y1, config.enabled, tier.color)

    local showName = config.enabled and config.showName
    safeSet(o.name, "Visible", showName)
    safeSet(o.name, "Text", player.DisplayName)
    safeSet(o.name, "Position", Vector2.new(sp.X, y1 - 28))
    if showName then
        local tb = nil
        pcall(function() tb = o.name.TextBounds end)
        local nw = tb and math.ceil(tb.X) + 10 or math.clamp(#player.DisplayName * 7 + 14, 36, 180)
        local nh = tb and math.ceil(tb.Y) + 4 or 18
        local bgX, bgY = sp.X - nw / 2, y1 - 30 - nh / 2 + 4
        safeSet(o.nameBg, "Visible", true); safeSet(o.nameBg, "Size", Vector2.new(nw, nh)); safeSet(o.nameBg, "Position", Vector2.new(bgX, bgY))
        safeSet(o.nameBorder, "Visible", true); safeSet(o.nameBorder, "Size", Vector2.new(nw, nh)); safeSet(o.nameBorder, "Position", Vector2.new(bgX, bgY))
    else
        safeSet(o.nameBg, "Visible", false); safeSet(o.nameBorder, "Visible", false)
    end

    local showDist = config.enabled and config.showDistance
    safeSet(o.dist, "Visible", showDist)
    if showDist then
        safeSet(o.dist, "Text", string.format("%.0fm", dist))
        safeSet(o.dist, "Position", Vector2.new(sp.X, y2 + 5))
    end

    local showHealth = config.enabled and config.showHealth and hum ~= nil
    if hum then
        local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        local barW, barX, barY, barH = 5, x1 - 12, y1, height
        safeSet(o.healthBg, "Visible", showHealth); safeSet(o.healthBg, "Size", Vector2.new(barW, barH)); safeSet(o.healthBg, "Position", Vector2.new(barX, barY))
        safeSet(o.healthFg, "Visible", showHealth); safeSet(o.healthFg, "Size", Vector2.new(barW, barH * ratio)); safeSet(o.healthFg, "Position", Vector2.new(barX, barY + barH * (1 - ratio)))
        safeSet(o.healthFg, "Color", (ratio < 0.35) and C.healthFgLow or C.healthFg)
        safeSet(o.healthHi, "Visible", showHealth); safeSet(o.healthHi, "Size", Vector2.new(1, barH * ratio)); safeSet(o.healthHi, "Position", Vector2.new(barX, barY + barH * (1 - ratio)))
    else
        safeSet(o.healthBg, "Visible", false); safeSet(o.healthFg, "Visible", false); safeSet(o.healthHi, "Visible", false)
    end

    safeSet(o.line, "Visible", config.enabled and config.showLine)
    safeSet(o.line, "Color", tier.color)
    safeSet(o.line, "From", Vector2.new(vp.X / 2, vp.Y))
    safeSet(o.line, "To", Vector2.new(sp.X, y1 + height / 2))
end

-- ===== 强锁/目标选择 =====
local function findCenterNearestSiren()
    local vp = Camera.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    local bestModel, bestPt, bestDist = nil, nil, math.huge
    for _, item in ipairs(sirenTargets) do
        local m = item.model
        if m and m.Parent then
            local pt = getSirenAimPoint(m)
            if pt then
                local sp, on = Camera:WorldToViewportPoint(pt)
                if on then
                    local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                    if d <= config.aimFov and d < bestDist then
                        bestDist = d; bestModel = m; bestPt = pt
                    end
                end
            end
        end
    end
    return bestModel, bestPt
end

local function getStrongLockTarget()
    if strongLockTarget and strongLockTarget.Parent and isSirenModel(strongLockTarget) then
        local pt = getSirenAimPoint(strongLockTarget)
        if pt then
            local sp, on = Camera:WorldToViewportPoint(pt)
            if on and (Vector2.new(sp.X, sp.Y) - Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)).Magnitude <= config.aimFov then
                return strongLockTarget, pt
            end
        end
    end
    local m, pt = findCenterNearestSiren()
    strongLockTarget = m
    return m, pt
end

local function getNormalAimTarget()
    if selectedTarget and selectedTarget.Parent and isSirenModel(selectedTarget) then
        local pt = getSirenAimPoint(selectedTarget)
        if pt then return selectedTarget, pt end
    end
    local siren, sirenPt = findCenterNearestSiren()
    if siren then return siren, sirenPt end
    local vp = Camera.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    local best, bestPt, bestDist = nil, nil, math.huge
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LP and player.Character then
            local char = player.Character
            local hum = char:FindFirstChildOfClass("Humanoid")
            local part = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
            if hum and hum.Health > 0 and part then
                local pos = part.Position + part.AssemblyLinearVelocity * (0.15 + (part.Position - Camera.CFrame.Position).Magnitude / 3000) * (tonumber(config.predictStrength) or 1)
                local sp, on = Camera:WorldToViewportPoint(pos)
                local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                if on and d <= config.aimFov and d < bestDist then best, bestPt, bestDist = char, pos, d end
            end
        end
    end
    return best, bestPt
end

-- ===== 自追 =====
local function isProjectile(part)
    if not part or not part:IsA("BasePart") then return false end
    local l = lower(part.Name)
    for _, k in ipairs(PROJECTILE_KEYWORDS) do if l:find(k, 1, true) then return true end end
    if part.AssemblyLinearVelocity and part.AssemblyLinearVelocity.Magnitude > 5 then
        local player = Players:GetPlayerFromCharacter(part:FindFirstAncestorOfClass("Model"))
        if not player then return true end
    end
    return false
end

local function applyHomingToProjectile(part, targetPos)
    if not part or not part.Parent then return end
    local dir = targetPos - part.Position
    if dir.Magnitude < 0.01 then return end
    dir = dir.Unit
    local speed = math.max(part.AssemblyLinearVelocity.Magnitude, 60)
    local newVel = dir * speed
    local strength = math.clamp(config.homingStrength, 0.05, 1)
    local blended = part.AssemblyLinearVelocity:Lerp(newVel, strength)
    pcall(function()
        part.AssemblyLinearVelocity = blended
        local bv = part:FindFirstChildOfClass("BodyVelocity")
        if bv then bv.Velocity = blended end
        local lv = part:FindFirstChildOfClass("LinearVelocity")
        if lv then lv.VectorVelocity = blended end
    end)
end

local function updateHoming()
    if not (config.homing and config.trackProjectiles) then return end
    local _, pt = getStrongLockTarget()
    if not pt then return end
    local char = LP.Character
    local origin = char and char:FindFirstChild("HumanoidRootPart") and char.HumanoidRootPart.Position or Camera.CFrame.Position
    local nearestProj, nearestDist = nil, 260
    local bestTargetDist = math.huge
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("BasePart") and isProjectile(d) then
            local dist = (d.Position - origin).Magnitude
            local targetDist = (d.Position - pt).Magnitude
            if dist < nearestDist and targetDist < bestTargetDist then nearestDist = dist; bestTargetDist = targetDist; nearestProj = d end
        end
    end
    if nearestProj then applyHomingToProjectile(nearestProj, pt) end
end

local function installRemoteDiagnostics()
    local net = ReplicatedStorage and ReplicatedStorage:FindFirstChild("_Net")
    if not net then return end
    for _, name in ipairs({"AimAll", "ShotFar", "SirenThrow", "RocketStick", "Boom", "ContractFx"}) do
        local ev = net:FindFirstChild(name)
        if ev and (ev:IsA("RemoteEvent") or ev:IsA("UnreliableRemoteEvent")) then
            pcall(function()
                ev.OnClientEvent:Connect(function(...)
                    consoleLog("NET", name .. " 收到事件（仅记录，不修改服务器数据）")
                end)
            end)
        end
    end
end

-- ===== 主渲染 =====
local uiPhase = 0
local function render(dt)
    uiPhase = uiPhase + dt
    if root and root.Visible then
        -- 固定位置但保留轻微 3D 呼吸感，不响应拖动。
        root.Rotation = math.sin(uiPhase * 0.55) * 0.7
        rootScale.Scale = 1 + math.sin(uiPhase * 0.8) * 0.008
        wallpaperStage.Position = UDim2.fromOffset(math.sin(uiPhase * 0.4) * 2, math.cos(uiPhase * 0.35) * 2)
        if glassShell then
            shellStroke.Transparency = 0.30 + math.sin(uiPhase * 1.2) * 0.05
            shellGradient.Offset = Vector2.new(math.sin(uiPhase * 0.16) * 0.06, 0)
        end
    end
    local camPos = Camera.CFrame.Position
    local vp = Camera.ViewportSize

    if os.clock() - lastSirenScan > 0.35 then
        lastSirenScan = os.clock()
        refreshSirenList()
    end

    updateFovCircle(vp)

    -- 旧版独有功能共用当前 RenderStepped，避免额外高频循环。
    legacyCameraStep()
    legacySpeedStep(dt)
    legacyFlightStep()
    legacyValueStep()
    legacyClearBuildings()

    if not config.enabled then
        hideAllESP()
        return
    end

    if config.strongLock then
        local _, pt = getStrongLockTarget()
        if modelInfo and modelInfo.Parent then
            modelInfo.Text = pt and "目标状态：已锁定海妖" or "目标状态：未找到（调整视角或扩大 FOV）"
        end
        if pt then
            local alpha = 1 - math.exp(-(config.aimSmooth * dt * 60))
            alpha = math.clamp(alpha, 0, 1)
            Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, pt), alpha)
        end
    elseif config.aimbot then
        local _, pt = getNormalAimTarget()
        if modelInfo and modelInfo.Parent then
            modelInfo.Text = pt and "目标状态：已找到海妖" or "目标状态：未找到（调整视角或扩大 FOV）"
        end
        if pt then
            local alpha = 1 - math.exp(-(config.aimSmooth * dt * 60))
            alpha = math.clamp(alpha, 0, 1)
            Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, pt), alpha)
        end
    end

    updateHoming()

    if previewState and previewState.clone and previewState.clone.Parent then
        previewAngle = previewAngle + 0.012
        local r = previewState.radius or 10
        local h = previewState.height or 4
        local cam = previewFrame.CurrentCamera
        if cam then
            local camPos3 = Vector3.new(math.sin(previewAngle) * r, h * 0.22, math.cos(previewAngle) * r)
            cam.CFrame = CFrame.new(camPos3, Vector3.new(0, previewState.lookY or 0, 0))
        end
    end

    if config.showPlayers then
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LP then
                local char = player.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if hrp and hum and hum.Health > 0 then
                    local dist = (hrp.Position - camPos).Magnitude
                    drawPlayer(player, char, hrp, hum, dist, vp)
                else
                    destroyESP(player)
                end
            end
        end
    else
        for p, o in pairs(espObjects) do if p:IsA("Player") then hideESP(o) end end
    end

    if config.showMonsters then
        for _, m in ipairs(monsterDrawList) do
            if m and m.Parent and m:IsA("Model") then
                local root = getSirenBasePart(m)
                if root then
                    local dist = (root.Position - camPos).Magnitude
                    drawEntity(m, root, getDisplayName(m), classifySiren(m), dist, vp)
                else
                    destroyESP(m)
                end
            end
        end
    else
        for m, o in pairs(espObjects) do
            if m:IsA("Model") and not Players:GetPlayerFromCharacter(m) then hideESP(o) end
        end
    end

    -- 兜底清理：模型被销毁或脱离 Workspace 时立即释放对应绘图对象。
    for owner in pairs(espObjects) do
        if owner:IsA("Player") then
            if owner ~= LP and (not owner.Parent or not owner.Character or not owner.Character.Parent) then
                destroyESP(owner)
            end
        elseif not owner.Parent then
            destroyESP(owner)
        end
    end
end

local lastFrame = os.clock()
connections[#connections + 1] = RunService.RenderStepped:Connect(function()
    local now = os.clock()
    local dt = math.clamp(now - lastFrame, 0.001, 0.05)
    lastFrame = now
    local ok, err = xpcall(function() render(dt) end, debug.traceback)
    if not ok then consoleLog("ERROR", err) end
end)

connections[#connections + 1] = Players.PlayerRemoving:Connect(function(player)
    destroyESP(player)
    if selectedTarget == player.Character then selectedTarget = nil end
    if strongLockTarget == player.Character then strongLockTarget = nil end
end)

refreshSirenList()
rebuildListUI()
installRemoteDiagnostics()

_G.XiaoFaShiESP = { cleanup = cleanup, config = config }
if getgenv then getgenv().XiaoFaShiESP = _G.XiaoFaShiESP end
task.defer(playOpenAnimation) -- 启动时自动播放一次缩放入场动画
consoleLog("INFO", "已加载：新旧海妖兼容 / 侧栏 UI / 远程配置 / 错误控制台")
