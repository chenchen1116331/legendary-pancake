-- Roblox 移动端自瞄 + 透视 + 建筑清理
local Players=game:GetService('Players')
local RunService=game:GetService('RunService')
local UIS=game:GetService('UserInputService')
local LP=Players.LocalPlayer
local ENV=(getgenv and getgenv()) or _G
local KEY='__MobileAimEsp'
if ENV[KEY] and ENV[KEY].unload then pcall(ENV[KEY].unload) end
local S={aimEnabled=false,espEnabled=false,teamCheck=true,fov=180,smooth=.18,prediction=.08,aimPart='Head',removeBuildings=false,flight=false,flight2=false,flightSpeed=55,vertical=0,speedEnabled=false,speedMode='WalkSpeed',speedValue=24,monsterSpeedEnabled=false,monsterSpeed=32,monsterFlight=false,monsterAim=false,viewMode='默认',showFov=true,showBox=true,showHealth=true,showDistance=true,showTracer=true,showArrow=true,showChams=false,connections={},esp={},guiEsp={},drawings={},buildingBackup={},unloaded=false}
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
 local c=con(RunService.RenderStepped,function()local visible=S.flight and not S.unloaded;up.Visible=visible;down.Visible=visible end)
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
  home:Toggle({Title='锁定怪物喇叭中杆',Value=false,Callback=function(v)S.monsterAim=v end})
  home:Button({Title='恢复已清除建筑',Callback=function()restoreBuildings()end})
  home:Dropdown({Title='视角模式',Values={'默认','强制第三人称','强制第一人称'},Value='默认',Callback=function(v)S.viewMode=v end})
  home:Button({Title='卸载',Callback=function()S.unload()end})
  local tab=win:Tab({Title='功能',Icon='settings-2'})
  tab:Toggle({Title='自瞄',Value=false,Callback=function(v)S.aimEnabled=v end})
  tab:Toggle({Title='透视',Value=false,Callback=function(v)S.espEnabled=v end})
  tab:Toggle({Title='删除建筑（保留地板/玩家/NPC）',Value=false,Callback=function(v)S.removeBuildings=v end})
  tab:Toggle({Title='队伍检查',Value=true,Callback=function(v)S.teamCheck=v end})
  tab:Toggle({Title='显示 FOV 圈',Value=true,Callback=function(v)S.showFov=v end})
  tab:Slider({Title='FOV',Value={Min=60,Max=600,Default=S.fov},Callback=function(v)S.fov=v end})
  tab:Slider({Title='平滑',Value={Min=0.02,Max=1,Default=S.smooth},Step=0.01,Callback=function(v)S.smooth=v end})
  tab:Slider({Title='预测',Value={Min=0,Max=0.5,Default=S.prediction},Step=0.01,Callback=function(v)S.prediction=v end})
  tab:Toggle({Title='方框',Value=true,Callback=function(v)S.showBox=v end})
  tab:Toggle({Title='血条',Value=true,Callback=function(v)S.showHealth=v end})
  tab:Toggle({Title='距离',Value=true,Callback=function(v)S.showDistance=v end})
  tab:Toggle({Title='连线',Value=true,Callback=function(v)S.showTracer=v end})
  tab:Toggle({Title='屏幕外箭头',Value=true,Callback=function(v)S.showArrow=v end})
  tab:Toggle({Title='高亮材质',Value=false,Callback=function(v)S.showChams=v end})
  tab:Button({Title='卸载',Callback=function()S.unload()end})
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
local function alive(p)local c=char(p);local h=hum(c);return c and h and h.Health>0 and part(c)end
local function enemy(p)return p~=LP and alive(p)and(not S.teamCheck or not LP.Team or not p.Team or LP.Team~=p.Team)end
local function isMonsterModel(m)
 if not m or not m:IsA('Model') then return false end
 local n=m.Name:lower()
 return n:find('siren') or n:find('speaker') or n:find('警笛') or n:find('海妖') or n:find('怪物') or n:find('monster')
end
local function findMonsterModel()
 local my=char(LP)
 if my and isMonsterModel(my) then return my end
 for _,m in ipairs(workspace:GetDescendants()) do
  if m:IsA('Model') and isMonsterModel(m) and (m:FindFirstChildOfClass('Humanoid') or m:FindFirstChild('HumanoidRootPart')) then return m end
 end
end
local function monsterAimPart(m)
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
 if not S.speedEnabled then
  if S.monsterFlight and monster then root.AssemblyLinearVelocity=Vector3.new(root.AssemblyLinearVelocity.X,S.monsterSpeed,root.AssemblyLinearVelocity.Z) end
  return
 end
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
  root.AssemblyLinearVelocity=Vector3.new(root.AssemblyLinearVelocity.X,S.monsterSpeed,root.AssemblyLinearVelocity.Z)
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
local function flightStep(dt)
 local c=char(LP);local h=hum(c);local root=c and c:FindFirstChild('HumanoidRootPart');local camera=cam()
 if not root or not h then return end
 -- 飞行关闭时移除约束并恢复物理，避免角色停在空中无法移动。
 if not S.flight and not S.flight2 then
  local bv=root:FindFirstChild('__HaiYaoBV');if bv then pcall(function()bv:Destroy()end)end
  local bg=root:FindFirstChild('__HaiYaoBG');if bg then pcall(function()bg:Destroy()end)end
  S.vertical=0
  if h.PlatformStand then h.PlatformStand=false end
  if h:GetState()==Enum.HumanoidStateType.Physics then pcall(function()h:ChangeState(Enum.HumanoidStateType.GettingUp)end)end
  return
 end
 local move=h.MoveDirection
 if S.flight then
  local bv=root:FindFirstChild('__HaiYaoBV') or Instance.new('BodyVelocity',root);bv.Name='__HaiYaoBV';bv.MaxForce=Vector3.new(1e5,1e5,1e5);bv.Velocity=move*S.flightSpeed+Vector3.new(0,S.vertical*S.flightSpeed,0)
  local bg=root:FindFirstChild('__HaiYaoBG') or Instance.new('BodyGyro',root);bg.Name='__HaiYaoBG';bg.MaxTorque=Vector3.new(1e5,1e5,1e5);bg.CFrame=CFrame.lookAt(root.Position,root.Position+camera.CFrame.LookVector)
 elseif S.flight2 then
  local bv=root:FindFirstChild('__HaiYaoBV');if bv then pcall(function()bv:Destroy()end)end
  local bg=root:FindFirstChild('__HaiYaoBG');if bg then pcall(function()bg:Destroy()end)end
  -- 飞行二使用相机朝向：前后跟随镜头俯仰，左右跟随镜头水平旋转。
  local forward=move:Dot(camera.CFrame.LookVector)
  local right=move:Dot(camera.CFrame.RightVector)
  local direction=camera.CFrame.LookVector*forward+camera.CFrame.RightVector*right
  if direction.Magnitude>1 then direction=direction.Unit end
  root.CFrame=root.CFrame+direction*S.flightSpeed*dt
 end
end
local function fovCircle()
 if not S.drawings.fov and Drawing then local d=Drawing.new('Circle');d.Thickness=2;d.NumSides=64;d.Filled=false;d.Color=Color3.fromRGB(255,255,255);S.drawings.fov=d end
 local d=S.drawings.fov;if d then local vp=cam().ViewportSize;d.Position=Vector2.new(vp.X/2,vp.Y/2);d.Radius=S.fov;d.Visible=S.showFov and S.aimEnabled end
end
local function ensureGuiEsp(p,root)
 local g=S.guiEsp[p]
 if g and g.Parent then return g end
 local pg=LP:FindFirstChildOfClass('PlayerGui');if not pg then return nil end
 local bill=Instance.new('BillboardGui');bill.Name='HaiYaoESP_'..p.UserId;bill.Size=UDim2.fromOffset(150,70);bill.StudsOffset=Vector3.new(0,3,0);bill.AlwaysOnTop=true;bill.Enabled=false;bill.Adornee=root;bill.Parent=pg
 local label=Instance.new('TextLabel',bill);label.Name='Info';label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1;label.TextColor3=Color3.fromRGB(255,80,80);label.TextStrokeTransparency=0;label.TextScaled=true;label.Font=Enum.Font.SourceSansBold
 S.guiEsp[p]=bill;return bill
end
local function hideGuiEsp(p)
 local g=S.guiEsp[p];if g then g.Enabled=false end
end
restoreBuildings=function()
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
  local function isHouse(o)
   if not o:IsA('Model') then return false end
   local n=o.Name:lower()
   return n:find('house') or n:find('building') or n:find('home') or n:find('wall') or n:find('roof') or n:find('门') or n:find('房') or n:find('屋') or n:find('建筑')
  end
 local function sweep(container)
  for _,o in ipairs(container:GetChildren()) do
   if not isActor(o) then
     if o:IsA('Model') and isHouse(o) then
      if not S.buildingBackup[o] then
       local clone=o:Clone();clone.Parent=nil;S.buildingBackup[o]=clone
      end
      pcall(function() o:Destroy() end)
     elseif o:IsA('Folder') then
     -- 模型内若含地板，仅删除建筑子项，保留地板；否则删除整个建筑模型。
     local hasFloor=false
     for _,d in ipairs(o:GetDescendants()) do
      if d:IsA('BasePart') and isFloor(d) then hasFloor=true break end
     end
     if hasFloor then sweep(o) else pcall(function() o:Destroy() end) end
    end
   end
  end
 end
 sweep(workspace)
end
local function nearest()
 local c=cam();local vp=c.ViewportSize;local center=Vector2.new(vp.X/2,vp.Y/2);local best,bd=nil,S.fov
 for _,p in ipairs(Players:GetPlayers())do if enemy(p)then local q=part(char(p));local pos,on=c:WorldToViewportPoint(q.Position+(q.AssemblyLinearVelocity or Vector3.zero)*S.prediction);if on then local d=(Vector2.new(pos.X,pos.Y)-center).Magnitude;if d<bd then best,bd=p,d end end end end
 return best
end
local function aim()
 if not S.aimEnabled then return end
 local c=cam();local monster=S.monsterAim and monsterAimPart(findMonsterModel())
 if monster then c.CFrame=c.CFrame:Lerp(CFrame.lookAt(c.CFrame.Position,monster.Position),S.smooth);return end
 local p=nearest();if not p then return end
 local q=part(char(p));local target=q.Position+(q.AssemblyLinearVelocity or Vector3.zero)*S.prediction;c.CFrame=c.CFrame:Lerp(CFrame.lookAt(c.CFrame.Position,target),S.smooth)
end
local function esp()
 for _,p in ipairs(Players:GetPlayers())do
   local e=S.esp[p]
   if not S.espEnabled or not enemy(p) then
    if e then for _,d in pairs(e) do pcall(function()d.Visible=false end) end end
    hideGuiEsp(p)
   else
    local q=part(char(p));if q then local v,on=cam():WorldToViewportPoint(q.Position);if on then -- executor Drawing optional
    local root=char(p):FindFirstChild('HumanoidRootPart') or q
    local gui=ensureGuiEsp(p,root)
    if gui then gui.Enabled=true;local hp=hum(char(p));gui.Info.Text=p.Name..(S.showDistance and (' '..math.floor((cam().CFrame.Position-q.Position).Magnitude/3)..'m') or '') end
    if not S.esp[p] and Drawing then local t=Drawing.new('Text');t.Size=13;t.Center=true;t.Outline=true;local b=Drawing.new('Square');b.Thickness=1;b.Filled=false;local l=Drawing.new('Line');local hbar=Drawing.new('Line');S.esp[p]={text=t,box=b,line=l,health=hbar} end
   local e=S.esp[p];if e then local root=char(p):FindFirstChild('HumanoidRootPart');local top=char(p):FindFirstChild('Head');local _,bot=cam():WorldToViewportPoint(root and root.Position or q.Position);local _,head=cam():WorldToViewportPoint(top and top.Position or q.Position);local height=math.abs(bot.Y-head.Y)*2;local width=height*.55;e.text.Visible=S.showDistance or true;e.text.Position=Vector2.new(v.X,v.Y-25);e.text.Text=p.Name..(S.showDistance and (' '..math.floor((cam().CFrame.Position-q.Position).Magnitude/3)..'m') or '');e.text.Color=Color3.new(1,.2,.2);e.box.Visible=S.showBox;e.box.Position=Vector2.new(v.X-width/2,head.Y);e.box.Size=Vector2.new(width,height);e.box.Color=Color3.new(1,.2,.2);e.line.Visible=S.showTracer;e.line.From=Vector2.new(cam().ViewportSize.X/2,cam().ViewportSize.Y);e.line.To=Vector2.new(v.X,bot.Y);e.line.Color=e.box.Color;local hp=hum(char(p));e.health.Visible=S.showHealth;e.health.From=Vector2.new(v.X-width/2-4,bot.Y);e.health.To=Vector2.new(v.X-width/2-4,bot.Y-height*((hp and hp.Health/(hp.MaxHealth>0 and hp.MaxHealth or 100))or 0));e.health.Color=Color3.new(0,1,0)end
   elseif e then for _,d in pairs(e) do pcall(function()d.Visible=false end) end end
   hideGuiEsp(p)
   else
    if e then for _,d in pairs(e) do pcall(function()d.Visible=false end) end end
   end
  end
 end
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
 for _,o in ipairs(S.drawings)do pcall(function()o:Destroy()end)end
 S.drawings={}
end
S.unload=unload
pcall(buildUI)
pcall(buildFlightButtons)
con(RunService.RenderStepped,function(dt)if not S.unloaded then pcall(clearBuildings);pcall(cameraModeStep);pcall(speedStep,dt);pcall(flightStep,dt);pcall(fovCircle);pcall(aim);pcall(esp)end end)
con(Players.PlayerRemoving,function(p)if S.esp[p]then pcall(function()S.esp[p]:Remove()end);S.esp[p]=nil end end)
