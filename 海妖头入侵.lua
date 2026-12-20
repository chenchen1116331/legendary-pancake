-- Roblox 移动端自瞄 + 透视 + 建筑清理
local Players=game:GetService('Players')
local RunService=game:GetService('RunService')
local UIS=game:GetService('UserInputService')
local LP=Players.LocalPlayer
local ENV=(getgenv and getgenv()) or _G
local KEY='__MobileAimEsp'
if ENV[KEY] and ENV[KEY].unload then pcall(ENV[KEY].unload) end
local S={aimEnabled=false,espEnabled=false,teamCheck=true,fov=180,smooth=.18,prediction=.08,aimPart='Head',removeBuildings=false,flight=false,flight2=false,flightSpeed=55,vertical=0,speedEnabled=false,speedMode='WalkSpeed',speedValue=24,monsterSpeedEnabled=false,monsterSpeed=32,monsterFlight=false,monsterAim=false,antenna=false,infiniteSkills=false,infiniteAmmo=false,viewMode='默认',showFov=true,showBox=true,showHealth=true,showDistance=true,showTracer=true,showArrow=true,showChams=false,connections={},esp={},guiEsp={},highlights={},drawings={},buildingBackup={},unloaded=false,espClock=0,espInterval=.08,espBusy=false}
ENV[KEY]=S
S._cameraDefaults={cameraMode=LP.CameraMode,minZoom=LP.CameraMinZoomDistance,maxZoom=LP.CameraMaxZoomDistance}
local restoreBuildings
local function con(s,f)local c=s:Connect(f);table.insert(S.connections,c);return c end
local function buildFlightButtons()
 local gui=Instance.new('ScreenGui');gui.Name='HaiYaoTouFlight';gui.ResetOnSpawn=false;gui.IgnoreGuiInset=true
 local parent
 pcall(function() parent=(gethui and gethui()) or game:GetService('CoreGui') end)
 gui.Parent=parent or LP:WaitForChild('PlayerGui')
 local function make(label,pos,axis)
  local b=Instance.new('TextButton');b.Size=UDim2.fromOffset(58,58);b.Position=pos;b.AnchorPoint=Vector2.new(.5,.5);b.Text=label;b.TextScaled=true;b.TextColor3=Color3.new(1,1,1);b.BackgroundColor3=Color3.fromRGB(35,35,45);b.BackgroundTransparency=.15;b.Visible=false;b.Parent=gui
  local corner=Instance.new('UICorner',b);corner.CornerRadius=UDim.new(1,0)
  b.InputBegan:Connect(function(i)if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then S.vertical=axis end end)
  b.InputEnded:Connect(function(i)if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then if S.vertical==axis then S.vertical=0 end end end)
  return b
 end
 local up=make('▲',UDim2.fromScale(.86,.42),1);local down=make('▼',UDim2.fromScale(.86,.58),-1)
 local toggle1=make('普通飞行',UDim2.fromScale(.14,.43),0)
 local toggle2=make('CF 飞行',UDim2.fromScale(.14,.57),0)
 toggle1.Size=UDim2.fromOffset(120,42);toggle2.Size=UDim2.fromOffset(120,42)
 toggle1.MouseButton1Click:Connect(function()S.flight=not S.flight;if S.flight then S.flight2=false end end)
 toggle2.MouseButton1Click:Connect(function()S.flight2=not S.flight2;if S.flight2 then S.flight=false end end)
 local c=con(RunService.RenderStepped,function()
  local visible=not S.unloaded and (S.flight or S.flight2)
  up.Visible=S.flight and visible;down.Visible=S.flight and visible
  toggle1.Visible=visible;toggle2.Visible=visible
  toggle1.Text='普通飞行  '..(S.flight and '●' or '○');toggle2.Text='CF 飞行  '..(S.flight2 and '●' or '○')
  toggle1.BackgroundColor3=S.flight and Color3.fromRGB(40,150,95) or Color3.fromRGB(35,35,45)
  toggle2.BackgroundColor3=S.flight2 and Color3.fromRGB(40,150,95) or Color3.fromRGB(35,35,45)
 end)
 table.insert(S.drawings,gui)
end
local function buildUI()
 -- WindUI 1.6.66（GitHub latest release）；失败时使用内置按钮面板。
 local ok,WindUI=pcall(function()
  return loadstring(game:HttpGet('https://github.com/Footagesus/WindUI/releases/download/1.6.66/main.lua'))()
 end)
 if ok and WindUI and WindUI.CreateWindow then
  local win=WindUI:CreateWindow({Title='海妖头入侵',Icon='crosshair',Folder='HaiYaoTou'})
  local home=win:Tab({Title='主页',Icon='home'})
  home:Toggle({Title='普通飞行',Value=false,Callback=function(v)S.flight=v end})
  home:Toggle({Title='飞行二（CF）',Value=false,Callback=function(v)S.flight2=v end})
  home:Slider({Title='飞行速度',Value={Min=10,Max=150,Default=S.flightSpeed},Step=1,Callback=function(v)S.flightSpeed=v end})
  home:Toggle({Title='移速修改',Value=false,Callback=function(v)S.speedEnabled=v end})
  home:Dropdown({Title='移速模式',Values={'WalkSpeed','CFrame','Velocity'},Value='WalkSpeed',Callback=function(v)S.speedMode=v end})
  home:Slider({Title='移速数值',Value={Min=8,Max=200,Default=S.speedValue},Step=1,Callback=function(v)S.speedValue=v end})
  home:Toggle({Title='海妖/警笛头专属移速',Value=false,Callback=function(v)S.monsterSpeedEnabled=v end})
  home:Slider({Title='怪物移速',Value={Min=8,Max=200,Default=S.monsterSpeed},Step=1,Callback=function(v)S.monsterSpeed=v end})
  home:Toggle({Title='怪物飞行',Value=false,Callback=function(v)S.monsterFlight=v end})
  home:Toggle({Title='无限技能',Value=false,Callback=function(v)S.infiniteSkills=v end})
  home:Toggle({Title='天线显示',Value=false,Callback=function(v)S.antenna=v end})
  home:Toggle({Title='无限子弹',Value=false,Callback=function(v)S.infiniteAmmo=v end})
  home:Dropdown({Title='视角模式',Values={'默认','强制第三人称','强制第一人称'},Value='默认',Callback=function(v)S.viewMode=v end})
  home:Button({Title='卸载',Callback=function()S.unload()end})
  local tab=win:Tab({Title='自瞄',Icon='crosshair'})
  tab:Toggle({Title='自瞄',Value=false,Callback=function(v)S.aimEnabled=v end})
  tab:Toggle({Title='队伍检查',Value=true,Callback=function(v)S.teamCheck=v end})
  tab:Slider({Title='FOV',Value={Min=60,Max=600,Default=S.fov},Callback=function(v)S.fov=v end})
  tab:Slider({Title='平滑',Value={Min=0.02,Max=1,Default=S.smooth},Step=0.01,Callback=function(v)S.smooth=v end})
  tab:Slider({Title='预测',Value={Min=0,Max=0.5,Default=S.prediction},Step=0.01,Callback=function(v)S.prediction=v end})
  tab:Toggle({Title='锁定怪物喇叭中杆',Value=false,Callback=function(v)S.monsterAim=v end})
  local espTab=win:Tab({Title='透视',Icon='eye'})
  espTab:Toggle({Title='透视',Value=false,Callback=function(v)S.espEnabled=v end})
  espTab:Toggle({Title='方框',Value=true,Callback=function(v)S.showBox=v end})
  espTab:Toggle({Title='血条',Value=true,Callback=function(v)S.showHealth=v end})
  espTab:Toggle({Title='距离',Value=true,Callback=function(v)S.showDistance=v end})
  espTab:Toggle({Title='连线',Value=true,Callback=function(v)S.showTracer=v end})
  espTab:Toggle({Title='穿墙高亮',Value=false,Callback=function(v)S.showChams=v end})
  espTab:Toggle({Title='显示 FOV 圈',Value=true,Callback=function(v)S.showFov=v end})
  local clearTab=win:Tab({Title='清除东西',Icon='trash-2'})
  clearTab:Toggle({Title='清除房屋和树木',Value=false,Callback=function(v)S.removeBuildings=v end})
  clearTab:Button({Title='恢复已清除对象',Callback=function()restoreBuildings()end})
  clearTab:Button({Title='卸载',Callback=function()S.unload()end})
  return
 end
 -- WindUI 拉取失败时的原生兜底按钮；所有开关仍默认关闭。
 local gui=Instance.new('ScreenGui');gui.Name='HaiYaoTouUI';gui.ResetOnSpawn=false
 pcall(function()gui.Parent=(gethui and gethui()) or game:GetService('CoreGui')end)
 if not gui.Parent then gui.Parent=LP:WaitForChild('PlayerGui') end
 local frame=Instance.new('Frame',gui);frame.Size=UDim2.fromOffset(250,190);frame.Position=UDim2.fromScale(.05,.2);frame.BackgroundColor3=Color3.fromRGB(25,25,32)
 local title=Instance.new('TextLabel',frame);title.Size=UDim2.new(1,0,0,28);title.Text='海妖头入侵';title.TextColor3=Color3.new(1,1,1);title.BackgroundTransparency=1
 local function button(text,y,fn)
  local b=Instance.new('TextButton',frame);b.Size=UDim2.new(1,-12,0,32);b.Position=UDim2.fromOffset(6,y);b.Text=text;b.TextColor3=Color3.new(1,1,1);b.BackgroundColor3=Color3.fromRGB(55,55,65);b.Activated:Connect(fn);return b
 end
 local a=button('自瞄：关',34,function()S.aimEnabled=not S.aimEnabled;a.Text='自瞄：'..(S.aimEnabled and '开' or '关')end)
 local e=button('透视：关',70,function()S.espEnabled=not S.espEnabled;e.Text='透视：'..(S.espEnabled and '开' or '关')end)
  local r=button('建筑清理：关',106,function()S.removeBuildings=not S.removeBuildings;r.Text='建筑清理：'..(S.removeBuildings and '开' or '关')end)
  button('恢复已清除建筑',142,function()restoreBuildings()end)
  button('卸载',178,function()S.unload()end)
 table.insert(S.drawings,gui)
end
local function cam()return workspace.CurrentCamera end
local function char(p)return p and p.Character end
local function hum(c)return c and c:FindFirstChildOfClass('Humanoid')end
local function part(c)return c and(c:FindFirstChild(S.aimPart)or c:FindFirstChild('Head')or c:FindFirstChild('HumanoidRootPart'))end
local monsterAimPart
local function alive(p)local c=char(p);local h=hum(c);local q=c and (part(c) or (monsterAimPart and monsterAimPart(c)));return c and q and (not h or h.Health>0)end
local function enemy(p)return p~=LP and alive(p)end
local function aimEnemy(p)return enemy(p) and (not S.teamCheck or not LP.Team or not p.Team or LP.Team~=p.Team)end
local function isMonsterModel(m)
 if not m or not m:IsA('Model') then return false end
 local n=m.Name:lower()
 if n:find('siren') or n:find('speaker') or n:find('警笛') or n:find('海妖') or n:find('怪物') or n:find('monster') then return true end
 local horns=0
 for _,d in ipairs(m:GetDescendants()) do
  if d:IsA('BasePart') then
   local dn=d.Name:lower()
   if dn:find('speaker') or dn:find('horn') or dn:find('喇叭') then horns=horns+1 end
  end
 end
 return horns>=1
end
local function findMonsterModel()
 local my=char(LP)
 if my and isMonsterModel(my) then return my end
 for _,m in ipairs(workspace:GetDescendants()) do
  if m:IsA('Model') and isMonsterModel(m) and (m:FindFirstChildOfClass('Humanoid') or m:FindFirstChild('HumanoidRootPart')) then return m end
 end
end
local function aimPartForCharacter(c)
 if not c then return nil end
 if isMonsterModel(c) then return monsterAimPart(c) end
 return part(c)
end
monsterAimPart=function(m)
 if not m then return nil end
 local speakers={}
 for _,d in ipairs(m:GetDescendants()) do
  if d:IsA('BasePart') then
   local n=d.Name:lower()
   if n:find('speaker') or n:find('horn') or n:find('喇叭') then table.insert(speakers,d) end
  end
 end
 if #speakers>=2 then
  local midpoint=(speakers[1].Position+speakers[2].Position)/2
  local best,dist=nil,math.huge
  for _,d in ipairs(m:GetDescendants()) do if d:IsA('BasePart') then local x=(d.Position-midpoint).Magnitude;if x<dist then best,dist=d,x end end end
  if best then return best end
 end
 return m:FindFirstChild('Head') or m:FindFirstChild('HumanoidRootPart') or m.PrimaryPart
end
local function speedStep(dt)
 local c=char(LP);local h=hum(c);local root=c and c:FindFirstChild('HumanoidRootPart')
 if not c or not h or not root then return end
 local monster=isMonsterModel(c)
 if S.monsterSpeedEnabled and monster then h.WalkSpeed=S.monsterSpeed end
  if not S.speedEnabled and not (S.monsterFlight and monster) then return end
 if S.speedMode=='WalkSpeed' then
  h.WalkSpeed=S.speedValue
 elseif S.speedMode=='Velocity' then
  local move=h.MoveDirection
  if move.Magnitude>0 then root.AssemblyLinearVelocity=Vector3.new(move.X*S.speedValue,root.AssemblyLinearVelocity.Y,move.Z*S.speedValue) end
 elseif S.speedMode=='CFrame' then
  local move=h.MoveDirection
  if move.Magnitude>0 then root.CFrame=root.CFrame+move*S.speedValue*dt end
 end
  if S.monsterFlight and monster then
   local camera=cam();local move=h.MoveDirection
   local forward=move:Dot(camera.CFrame.LookVector);local right=move:Dot(camera.CFrame.RightVector)
   local dir=camera.CFrame.LookVector*forward+camera.CFrame.RightVector*right
   if dir.Magnitude>1 then dir=dir.Unit end
   local bv=root:FindFirstChild('__MonsterBV') or Instance.new('BodyVelocity',root);bv.Name='__MonsterBV';bv.MaxForce=Vector3.new(1e6,1e6,1e6);bv.Velocity=dir*S.monsterSpeed+Vector3.new(0,S.vertical*S.monsterSpeed,0)
   local bg=root:FindFirstChild('__MonsterBG') or Instance.new('BodyGyro',root);bg.Name='__MonsterBG';bg.MaxTorque=Vector3.new(1e6,1e6,1e6);bg.CFrame=CFrame.lookAt(root.Position,root.Position+camera.CFrame.LookVector)
  else
   local bv=root:FindFirstChild('__MonsterBV');if bv then bv:Destroy()end
   local bg=root:FindFirstChild('__MonsterBG');if bg then bg:Destroy()end
  end
end
local function cameraModeStep()
 if S.viewMode=='强制第一人称' then
  LP.CameraMode=Enum.CameraMode.LockFirstPerson
 elseif S.viewMode=='强制第三人称' then
  LP.CameraMode=Enum.CameraMode.Classic
  LP.CameraMinZoomDistance=8
  LP.CameraMaxZoomDistance=8
 else
  LP.CameraMode=S._cameraDefaults.cameraMode
  LP.CameraMinZoomDistance=S._cameraDefaults.minZoom
  LP.CameraMaxZoomDistance=S._cameraDefaults.maxZoom
 end
end
local function skillStep()
 if not S.infiniteSkills then return end
 local c=char(LP);if not c then return end
 for _,o in ipairs(c:GetDescendants()) do
  if o:IsA('NumberValue') or o:IsA('IntValue') then
   local n=o.Name:lower();if n:find('cooldown') or n:find('cd') or n:find('stamina') or n:find('energy') then pcall(function()o.Value=0 end)end
  end
 end
 for _,n in ipairs({'Cooldown','SkillCooldown','AbilityCooldown','Stamina','Energy'}) do pcall(function()c:SetAttribute(n,0)end) end
end
local function ammoStep()
 if not S.infiniteAmmo then return end
 local c=char(LP);if not c then return end
 for _,o in ipairs(c:GetDescendants()) do
  if o:IsA('IntValue') or o:IsA('NumberValue') then
   local n=o.Name:lower();if n:find('ammo') or n:find('bullet') or n:find('magazine') or n:find('clip') then pcall(function()o.Value=999 end)end
  end
 end
end
local function flightStep(dt)
 local c=char(LP);local h=hum(c);local root=c and c:FindFirstChild('HumanoidRootPart');local camera=cam()
 if not root or not h then return end
 -- 飞行关闭时移除约束并恢复物理，避免角色停在空中无法移动。
  if not S.flight and not S.flight2 then
  local bv=root:FindFirstChild('__HaiYaoBV');if bv then pcall(function()bv:Destroy()end)end
  local bg=root:FindFirstChild('__HaiYaoBG');if bg then pcall(function()bg:Destroy()end)end
  S.vertical=0
  if h.PlatformStand then h.PlatformStand=false end
   h.AutoRotate=true
   root.Anchored=false
  if h:GetState()==Enum.HumanoidStateType.Physics then pcall(function()h:ChangeState(Enum.HumanoidStateType.GettingUp)end)end
  return
 end
 local move=h.MoveDirection
  if S.flight then
   root.Anchored=false
  local bv=root:FindFirstChild('__HaiYaoBV') or Instance.new('BodyVelocity',root);bv.Name='__HaiYaoBV';bv.MaxForce=Vector3.new(1e5,1e5,1e5);bv.Velocity=move*S.flightSpeed+Vector3.new(0,S.vertical*S.flightSpeed,0)
  local bg=root:FindFirstChild('__HaiYaoBG') or Instance.new('BodyGyro',root);bg.Name='__HaiYaoBG';bg.MaxTorque=Vector3.new(1e5,1e5,1e5);bg.CFrame=CFrame.lookAt(root.Position,root.Position+camera.CFrame.LookVector)
  elseif S.flight2 then
   -- CF 飞行：不锚定角色，保留工具/动画输入，并用速度约束实现三维视角移动。
   root.Anchored=false
   h.PlatformStand=false
   h.AutoRotate=false
  local look=camera.CFrame.LookVector
  local right=camera.CFrame.RightVector
  local flatLook=Vector3.new(look.X,0,look.Z)
  local flatRight=Vector3.new(right.X,0,right.Z)
  if flatLook.Magnitude>0 then flatLook=flatLook.Unit end
  if flatRight.Magnitude>0 then flatRight=flatRight.Unit end
  -- MoveDirection 是游戏原生摇杆输入；用水平基向量提取前后/左右轴，
  -- 再把前后轴乘以完整的 LookVector，从而支持抬头、低头的三维飞行。
   local forward=move:Dot(flatLook)
   local strafe=move:Dot(flatRight)
   -- 兼容移动端摇杆在角色被锁定时的微小输入。
   if math.abs(forward)<0.01 and math.abs(strafe)<0.01 and move.Magnitude>0 then
    forward=move.Magnitude
   end
  local direction=look*forward+right*strafe
  if direction.Magnitude>1 then direction=direction.Unit end
   local bv=root:FindFirstChild('__HaiYaoBV') or Instance.new('BodyVelocity',root);bv.Name='__HaiYaoBV';bv.MaxForce=Vector3.new(1e6,1e6,1e6);bv.Velocity=direction*S.flightSpeed
   local bg=root:FindFirstChild('__HaiYaoBG') or Instance.new('BodyGyro',root);bg.Name='__HaiYaoBG';bg.MaxTorque=Vector3.new(1e6,1e6,1e6);bg.P=2e4;bg.CFrame=CFrame.lookAt(root.Position,root.Position+look)
 end
end
local function fovCircle()
 if not S.drawings.fov and Drawing then local d=Drawing.new('Circle');d.Thickness=2;d.NumSides=64;d.Filled=false;d.Color=Color3.fromRGB(255,255,255);S.drawings.fov=d end
 local d=S.drawings.fov;if d then local vp=cam().ViewportSize;d.Position=Vector2.new(vp.X/2,vp.Y/2);d.Radius=S.fov;d.Visible=S.showFov and S.aimEnabled end
end
local function ensureGuiEsp(p,root)
 local g=S.guiEsp[p]
 if g and g.Parent then g.Adornee=root;return g end
 local pg=LP:FindFirstChildOfClass('PlayerGui');if not pg then return nil end
 local bill=Instance.new('BillboardGui');bill.Name='HaiYaoESP_'..p.UserId;bill.Size=UDim2.fromOffset(150,70);bill.StudsOffset=Vector3.new(0,3,0);bill.AlwaysOnTop=true;bill.Enabled=false;bill.Adornee=root;bill.Parent=pg
 local label=Instance.new('TextLabel',bill);label.Name='Info';label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1;label.TextColor3=Color3.fromRGB(255,80,80);label.TextStrokeTransparency=0;label.TextScaled=true;label.Font=Enum.Font.SourceSansBold
 local antenna=Instance.new('Frame',bill);antenna.Name='Antenna';antenna.AnchorPoint=Vector2.new(.5,1);antenna.Position=UDim2.fromScale(.5,0);antenna.Size=UDim2.fromOffset(2,70);antenna.BackgroundColor3=Color3.fromRGB(255,220,70);antenna.Visible=false
  S.guiEsp[p]=bill;return bill
end
local function ensureHighlight(p,c)
 local h=S.highlights[p]
 if h and h.Parent then h.Adornee=c;return h end
 if not c then return nil end
 h=Instance.new('Highlight');h.Name='HaiYaoESPHighlight_'..p.UserId;h.Adornee=c;h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop;h.FillColor=Color3.fromRGB(255,70,70);h.FillTransparency=.82;h.OutlineColor=Color3.fromRGB(255,220,80);h.OutlineTransparency=0;h.Enabled=false
 local pg=LP:FindFirstChildOfClass('PlayerGui');h.Parent=pg or game:GetService('CoreGui');S.highlights[p]=h;return h
end
local function hideGuiEsp(p)
 local g=S.guiEsp[p];if g then g.Enabled=false end
 local h=S.highlights[p];if h then h.Enabled=false end
end
restoreBuildings=function()
 S.removeBuildings=false
 for _,o in ipairs(S.buildingBackup) do
  if o and not o.Parent then pcall(function()o.Parent=workspace end) end
 end
 S.buildingBackup={}
end
local function clearBuildings()
 if not S.removeBuildings then return end
 local function isFloor(o)
  local n=o.Name:lower()
  return n:find('floor') or n:find('ground') or n:find('baseplate') or n:find('terrain')
 end
  local function isActor(o)
  if o:IsA('Terrain') then return true end
  for _,p in ipairs(Players:GetPlayers())do
   local c=char(p)
   if c and (o==c or o:IsDescendantOf(c)) then return true end
  end
   -- 包含 Humanoid 的模型、海妖头/警笛头等怪物模型全部保留。
   if o:IsA('Model') and o:FindFirstChildOfClass('Humanoid') then return true end
   if o:IsA('Model') and isMonsterModel(o) then return true end
   return false
  end
   local function isHouseOrTree(o)
    if not o:IsA('Model') then return false end
    local n=o.Name:lower()
    return n:find('house') or n:find('building') or n:find('home') or n:find('wall') or n:find('roof') or n:find('tree') or n:find('plant') or n:find('bush') or n:find('门') or n:find('房') or n:find('屋') or n:find('建筑') or n:find('树')
   end
 local function sweep(container)
  for _,o in ipairs(container:GetChildren()) do
   if not isActor(o) then
      if o:IsA('Model') and isHouseOrTree(o) then
      local clone=o:Clone();clone.Parent=nil;table.insert(S.buildingBackup,clone)
      pcall(function() o:Destroy() end)
     end
   end
  end
 end
 sweep(workspace)
end
local function nearest()
 local c=cam();local vp=c.ViewportSize;local center=Vector2.new(vp.X/2,vp.Y/2);local best,bd=nil,S.fov
   for _,p in ipairs(Players:GetPlayers())do if aimEnemy(p)then local q=aimPartForCharacter(char(p));if q then local pos,on=c:WorldToViewportPoint(q.Position+(q.AssemblyLinearVelocity or Vector3.zero)*S.prediction);if on then local d=(Vector2.new(pos.X,pos.Y)-center).Magnitude;if d<bd then best,bd=p,d end end end end end
 return best
end
local function aim()
 if not S.aimEnabled then return end
 local c=cam();local monster=S.monsterAim and monsterAimPart(findMonsterModel())
 if monster then c.CFrame=c.CFrame:Lerp(CFrame.lookAt(c.CFrame.Position,monster.Position),S.smooth);return end
 local p=nearest();if not p then return end
 local q=aimPartForCharacter(char(p));if not q then return end
 local target=q.Position+(q.AssemblyLinearVelocity or Vector3.zero)*S.prediction;c.CFrame=c.CFrame:Lerp(CFrame.lookAt(c.CFrame.Position,target),S.smooth)
end
 local function esp()
  if S.espBusy then return end
  local now=os.clock()
  if now-S.espClock<S.espInterval then return end
  S.espClock=now
  S.espBusy=true
  local seen={}
 for _,p in ipairs(Players:GetPlayers()) do
  seen[p]=true
  local e=S.esp[p]; local c=char(p); local q=c and part(c)
  if not S.espEnabled or not alive(p) or not q then
   if e then for _,d in pairs(e) do pcall(function() d.Visible=false end) end end
   hideGuiEsp(p)
  else
   local root=c:FindFirstChild('HumanoidRootPart') or q
   local gui=ensureGuiEsp(p,root); local hi=ensureHighlight(p,c)
   local v,on=cam():WorldToViewportPoint(q.Position)
   local color=(LP.Team and p.Team and LP.Team==p.Team) and Color3.fromRGB(80,170,255) or Color3.fromRGB(255,75,75)
   if gui then gui.Enabled=true;gui.Info.Text=p.Name..(S.showDistance and (' '..math.floor((cam().CFrame.Position-q.Position).Magnitude/3)..'m') or '');gui.Info.TextColor3=color;gui.Antenna.Visible=S.antenna end
   if hi then hi.Enabled=S.showChams end
   if not S.esp[p] and Drawing then
    local t=Drawing.new('Text');t.Size=13;t.Center=true;t.Outline=true
    local b=Drawing.new('Square');b.Thickness=1;b.Filled=false
    local l=Drawing.new('Line');local hb=Drawing.new('Line')
    S.esp[p]={text=t,box=b,line=l,health=hb};e=S.esp[p]
   end
   if e and on then
    local top=c:FindFirstChild('Head') or q
    local _,bot=cam():WorldToViewportPoint(root.Position);local _,head=cam():WorldToViewportPoint(top.Position)
    local height=math.max(12,math.abs(bot.Y-head.Y)*2);local width=height*.55
    e.text.Visible=true;e.text.Position=Vector2.new(v.X,v.Y-25);e.text.Text=p.Name;e.text.Color=color
    e.box.Visible=S.showBox;e.box.Position=Vector2.new(v.X-width/2,head.Y);e.box.Size=Vector2.new(width,height);e.box.Color=color
    e.line.Visible=S.showTracer;e.line.From=Vector2.new(cam().ViewportSize.X/2,cam().ViewportSize.Y);e.line.To=Vector2.new(v.X,bot.Y);e.line.Color=e.box.Color
    local hp=hum(c);local ratio=hp and math.clamp(hp.Health/math.max(hp.MaxHealth,1),0,1) or 0
    e.health.Visible=S.showHealth;e.health.From=Vector2.new(v.X-width/2-4,bot.Y);e.health.To=Vector2.new(v.X-width/2-4,bot.Y-height*ratio);e.health.Color=Color3.new(0,1,0)
   elseif e then for _,d in pairs(e) do pcall(function() d.Visible=false end) end end
  end
 end
 for p in pairs(S.guiEsp) do if not seen[p] then hideGuiEsp(p) end end
  for p in pairs(S.highlights) do if not seen[p] then pcall(function() S.highlights[p]:Destroy() end);S.highlights[p]=nil end end
  S.espBusy=false
  end
 local function unload()
 S.unloaded=true
 pcall(function()
  LP.CameraMode=S._cameraDefaults.cameraMode
  LP.CameraMinZoomDistance=S._cameraDefaults.minZoom
  LP.CameraMaxZoomDistance=S._cameraDefaults.maxZoom
 end)
 for _,c in ipairs(S.connections)do pcall(function()c:Disconnect()end)end
 for _,e in pairs(S.esp)do for _,d in pairs(e)do pcall(function()d:Remove()end)end end
 S.esp={}
 for _,g in pairs(S.guiEsp)do pcall(function()g:Destroy()end)end
 S.guiEsp={}
 for _,h in pairs(S.highlights)do pcall(function()h:Destroy()end)end
 S.highlights={}
 for _,o in ipairs(S.drawings)do pcall(function()o:Destroy()end)end
 S.drawings={}
end
S.unload=unload
pcall(buildUI)
pcall(buildFlightButtons)
con(RunService.RenderStepped,function(dt)if not S.unloaded then pcall(clearBuildings);pcall(cameraModeStep);pcall(speedStep,dt);pcall(skillStep);pcall(ammoStep);pcall(flightStep,dt);pcall(fovCircle);pcall(aim);pcall(esp)end end)
con(Players.PlayerRemoving,function(p)if S.esp[p]then pcall(function()S.esp[p]:Remove()end);S.esp[p]=nil end end)
