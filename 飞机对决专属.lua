-- 飞机对决专属辅助（PlaceId 91523653293303）
-- 基于数据包识别：Workspace.OtherPlanes.Missiles/Flares、Workspace.GunFx.Tracers、GameHud.MissileWarning/ThreatArcs。
-- 纯客户端显示与本地操控；所有功能默认关闭，不调用游戏 RemoteEvent/RemoteFunction。
local Players=game:GetService('Players')
local RunService=game:GetService('RunService')
local UIS=game:GetService('UserInputService')
local LP=Players.LocalPlayer
local ENV=(getgenv and getgenv()) or _G
local KEY='__PlaneDuelAssist91523653293303'
if ENV[KEY] and type(ENV[KEY].unload)=='function' then pcall(ENV[KEY].unload) end
local S={unloaded=false,connections={},planeEsp=false,missileEsp=false,flareEsp=false,aim=false,bulletTrack=false,teamCheck=true,fov=220,smooth=.2,radar=false,radarRange=6000,planeSpeed=false,speed=260,flight=false,flightSpeed=260,cfFlight=false,showHud=true,objects={},aimPart='Core',keys={}}
ENV[KEY]=S
local function con(sig,fn)local c=sig:Connect(fn);table.insert(S.connections,c);return c end
local function rootOf(m)
 if not m then return end
 if m:IsA('BasePart') then return m end
 return m.PrimaryPart or m:FindFirstChildWhichIsA('BasePart',true)
end
local function alivePlane(m)
 local r=rootOf(m);return r and r:IsDescendantOf(workspace)
end
local function isPlane(m)
 if not (m:IsA('Model') or m:IsA('BasePart')) then return false end
 local n=m.Name:lower()
 if n:find('missile') or n:find('flare') or n:find('tracer') or n:find('bullet') or n:find('fx_') then return false end
 if n:find('plane') or n:find('aircraft') or n:find('fighter') or n:find('jet') then return true end
 if m:IsA('Model') and (m:FindFirstChild('PlaneRig',true) or m:FindFirstChild('WingL',true) or m:FindFirstChild('wingL',true)) then return true end
 if m:IsA('Model') and rootOf(m) then
  if m:FindFirstChildWhichIsA('VehicleSeat',true) or m:FindFirstChildWhichIsA('Seat',true) then return true end
  local seat=m:FindFirstChild('Seat',true) or m:FindFirstChild('PilotSeat',true) or m:FindFirstChild('DriverSeat',true)
  if seat and seat:IsA('BasePart') then return true end
 end
 return false
end
local function ownPlane()
 local c=LP.Character
 local hum=c and c:FindFirstChildOfClass('Humanoid')
 local seat=hum and hum.SeatPart
 if seat then
   local a=seat:FindFirstAncestorOfClass('Model')
   if a and rootOf(a) then return a end
 end
 if c and isPlane(c) then return c end
 for _,o in ipairs(workspace:GetChildren()) do
  if isPlane(o) and (o:GetAttribute('OwnerUserId')==LP.UserId or o:GetAttribute('PilotUserId')==LP.UserId or o:GetAttribute('PlayerUserId')==LP.UserId) then return o end
 end
 return nil
end
local function planeList()
 local out={}
 local seen={}
 for _,o in ipairs(workspace:GetDescendants()) do
  if o:IsA('Model') and not seen[o] and isPlane(o) and alivePlane(o) then
   local parentModel=o.Parent and o.Parent:FindFirstAncestorOfClass('Model')
   if not parentModel or not isPlane(parentModel) then seen[o]=true;table.insert(out,o) end
  end
 end
 -- 该游戏的飞机模型名称可能是随机生成的；带座椅的模型也纳入候选。
 for _,o in ipairs(workspace:GetDescendants()) do
  if o:IsA('VehicleSeat') or o:IsA('Seat') then
   local m=o:FindFirstAncestorOfClass('Model')
   if m and not seen[m] and alivePlane(m) then seen[m]=true;table.insert(out,m) end
  end
 end
 return out
end
local function sliderNumber(v,default)
 if type(v)=='number' then return v end
 if type(v)=='table' then return tonumber(v.Value or v.Current or v[1]) or default end
 return default
end
local cam=workspace.CurrentCamera
local function colorFor(m)
 local owner=m:GetAttribute('OwnerUserId') or m:GetAttribute('PilotUserId') or m:GetAttribute('UserId')
 if owner==LP.UserId then return Color3.fromRGB(80,180,255) end
 return Color3.fromRGB(255,75,75)
end
local function mark(m,txt,col)
 local r=rootOf(m);if not r then return end
 local b=S.objects[m]
 if not b then
  b=Instance.new('BillboardGui');b.Name='PlaneDuelESP';b.Size=UDim2.fromOffset(170,38);b.StudsOffset=Vector3.new(0,5,0);b.AlwaysOnTop=true;b.MaxDistance=20000;b.Adornee=r
  local l=Instance.new('TextLabel',b);l.Name='Text';l.Size=UDim2.fromScale(1,1);l.BackgroundTransparency=1;l.TextStrokeTransparency=0;l.TextScaled=true;l.Font=Enum.Font.SourceSansBold
  local pcallParent=pcall(function()b.Parent=(gethui and gethui()) or game:GetService('CoreGui') end);if not pcallParent then b.Parent=LP:WaitForChild('PlayerGui') end
  S.objects[m]=b
 end
 b.Adornee=r;b.Enabled=true;b.Text.Text=txt;b.Text.TextColor3=col
end
local function clearMarks(kind)
 for m,b in pairs(S.objects) do
  if not m or not m.Parent then pcall(function() b:Destroy() end);S.objects[m]=nil end
 end
end
local function espStep()
 cam=workspace.CurrentCamera or cam
 local seen={}
 if S.planeEsp then
  for _,m in ipairs(planeList()) do
   local r=rootOf(m);if r then local d=(cam.CFrame.Position-r.Position).Magnitude;mark(m,m.Name..'  '..math.floor(d)..'m',colorFor(m));seen[m]=true end end
 end
 local op=workspace:FindFirstChild('OtherPlanes')
 if S.missileEsp and op then for _,m in ipairs(op:FindFirstChild('Missiles') and op.Missiles:GetChildren() or {}) do local r=rootOf(m);if r then mark(m,'导弹  '..math.floor((cam.CFrame.Position-r.Position).Magnitude)..'m',Color3.fromRGB(255,170,40));seen[m]=true end end end
 if S.flareEsp and op then for _,m in ipairs(op:FindFirstChild('Flares') and op.Flares:GetChildren() or {}) do local r=rootOf(m);if r then mark(m,'诱饵',Color3.fromRGB(120,255,140));seen[m]=true end end end
 for m,b in pairs(S.objects) do if not seen[m] then b.Enabled=false end end
end
local function targetPlane()
 cam=workspace.CurrentCamera or cam
 local center=cam.ViewportSize/2;local best,bd=nil,S.fov
 for _,m in ipairs(planeList()) do
  if m~=ownPlane() and (not S.teamCheck or colorFor(m)~=Color3.fromRGB(80,180,255)) then local r=rootOf(m);local p,on=cam:WorldToViewportPoint(r.Position);if on then local d=(Vector2.new(p.X,p.Y)-center).Magnitude;if d<bd then best,bd=m,d end end end
 end
 return best
end
local function aimStep()
 if not S.aim then return end
 cam=workspace.CurrentCamera or cam
 local m=targetPlane();local r=m and rootOf(m);if not r then return end
 local cf=CFrame.new(cam.CFrame.Position,r.Position)
 cam.CFrame=cam.CFrame:Lerp(cf,math.clamp(1-S.smooth,0.02,.95))
end
local function localPlaneMotion()
 local p=ownPlane();local r=rootOf(p);if not r then return end
 if S.planeSpeed then r.AssemblyLinearVelocity=r.CFrame.LookVector*S.speed end
 if S.flight or S.cfFlight then
  local bv=r:FindFirstChild('__PlaneDuelBV') or Instance.new('BodyVelocity',r);bv.Name='__PlaneDuelBV';bv.MaxForce=Vector3.new(1e7,1e7,1e7)
  local bg=r:FindFirstChild('__PlaneDuelBG') or Instance.new('BodyGyro',r);bg.Name='__PlaneDuelBG';bg.MaxTorque=Vector3.new(1e7,1e7,1e7);bg.P=30000
  local cf=cam.CFrame;local dir=cf.LookVector
  if S.cfFlight then
   local x=(S.keys[Enum.KeyCode.D] and 1 or 0)-(S.keys[Enum.KeyCode.A] and 1 or 0)
   local y=(S.keys[Enum.KeyCode.Space] and 1 or 0)-(S.keys[Enum.KeyCode.LeftControl] and 1 or 0)
   dir=(cf.LookVector+cf.RightVector*x*.65+Vector3.yAxis*y*.65).Unit
  else dir=r.CFrame.LookVector end
  bv.Velocity=dir*S.flightSpeed;bg.CFrame=CFrame.lookAt(r.Position,r.Position+dir,cf.UpVector)
 else
  local bv=r:FindFirstChild('__PlaneDuelBV');if bv then bv:Destroy()end
  local bg=r:FindFirstChild('__PlaneDuelBG');if bg then bg:Destroy()end
 end
end
local function bulletTrackStep()
 if not S.bulletTrack then return end
 local target=targetPlane();local tr=target and rootOf(target);if not tr then return end
 local function steer(o)
  if not o:IsA('BasePart') or not o:IsDescendantOf(workspace) then return end
  local n=o.Name:lower();if not (n:find('bullet') or n:find('shell') or n:find('projectile') or n:find('tracer')) then return end
  if (o.Position-tr.Position).Magnitude>5000 then return end
  local v=o.AssemblyLinearVelocity;local sp=math.max(v.Magnitude,300);o.AssemblyLinearVelocity=(tr.Position-o.Position).Unit*sp
 end
 for _,o in ipairs(workspace:GetDescendants()) do pcall(steer,o) end
end
local uiOk,WindUI=pcall(function()
 return loadstring(game:HttpGet('https://github.com/Footagesus/WindUI/releases/download/1.6.66/main.lua'))()
end)
if not uiOk or not WindUI or not WindUI.CreateWindow then warn('WindUI 加载失败：请检查网络或执行器的 HttpGet 支持');return end
local win=WindUI:CreateWindow({Title='飞机对决专属',Icon='plane',Folder='PlaneDuel91523653293303'})
local espTab=win:Tab({Title='飞机透视',Icon='eye'})
espTab:Toggle({Title='飞机透视',Value=false,Callback=function(v)S.planeEsp=v end})
espTab:Toggle({Title='雷达模式',Value=false,Callback=function(v)S.radar=v end})
espTab:Slider({Title='雷达范围',Value={Min=500,Max=12000,Default=S.radarRange},Step=100,Callback=function(v)S.radarRange=sliderNumber(v,S.radarRange) end})
local combatTab=win:Tab({Title='战斗辅助',Icon='crosshair'})
combatTab:Toggle({Title='飞机自瞄',Value=false,Callback=function(v)S.aim=v end})
combatTab:Toggle({Title='队伍检查',Value=true,Callback=function(v)S.teamCheck=v end})
combatTab:Slider({Title='自瞄范围',Value={Min=80,Max=800,Default=S.fov},Step=10,Callback=function(v)S.fov=sliderNumber(v,S.fov) end})
combatTab:Slider({Title='自瞄平滑',Value={Min=0.02,Max=1,Default=S.smooth},Step=.01,Callback=function(v)S.smooth=sliderNumber(v,S.smooth) end})
combatTab:Toggle({Title='子弹追踪',Value=false,Callback=function(v)S.bulletTrack=v end})
local flightTab=win:Tab({Title='飞行控制',Icon='wind'})
flightTab:Toggle({Title='本地加速',Value=false,Callback=function(v)S.planeSpeed=v end})
flightTab:Toggle({Title='普通飞行',Value=false,Callback=function(v)S.flight=v end})
flightTab:Toggle({Title='CF 驾驶飞行',Value=false,Callback=function(v)S.cfFlight=v end})
flightTab:Slider({Title='飞机速度',Value={Min=80,Max=1200,Default=S.speed},Step=10,Callback=function(v)local n=sliderNumber(v,S.speed);S.speed=n;S.flightSpeed=n end})
local missileTab=win:Tab({Title='导弹系统',Icon='target'})
missileTab:Toggle({Title='导弹预警',Value=false,Callback=function(v)S.missileEsp=v end})
missileTab:Toggle({Title='诱饵显示',Value=false,Callback=function(v)S.flareEsp=v end})
local setTab=win:Tab({Title='设置',Icon='settings'})
setTab:Button({Title='卸载脚本',Callback=function()if type(S.unload)=='function' then S.unload() end end})
con(UIS.InputBegan,function(i,g)if not g then S.keys[i.KeyCode]=true end end)
con(UIS.InputEnded,function(i)S.keys[i.KeyCode]=nil end)
con(RunService.RenderStepped,function()if not S.unloaded then pcall(espStep);pcall(aimStep);pcall(bulletTrackStep);pcall(localPlaneMotion)end end)
function S.unload()if S.unloaded then return end;S.unloaded=true;for _,c in ipairs(S.connections)do pcall(function()c:Disconnect()end)end;for _,b in pairs(S.objects)do pcall(function()b:Destroy()end)end;pcall(function()if WindUI and WindUI.Destroy then WindUI:Destroy()end end)end
