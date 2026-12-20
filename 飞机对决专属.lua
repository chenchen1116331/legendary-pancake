-- 飞机对决专属辅助（PlaceId 91523653293303）
-- 基于数据包识别：Workspace.OtherPlanes.Missiles/Flares、Workspace.GunFx.Tracers、GameHud.MissileWarning/ThreatArcs。
-- 纯客户端显示与本地操控；所有功能默认关闭，不调用游戏 RemoteEvent/RemoteFunction。
local Players=game:GetService('Players')
local RunService=game:GetService('RunService')
local UIS=game:GetService('UserInputService')
local LP=Players.LocalPlayer
local ENV=(getgenv and getgenv()) or _G
local KEY='__PlaneDuelAssist91523653293303'
if ENV[KEY] and ENV[KEY].unload then pcall(ENV[KEY].unload) end
local S={unload=false,connections={},planeEsp=false,missileEsp=false,flareEsp=false,aim=false,bulletTrack=false,teamCheck=true,fov=220,smooth=.2,radar=false,radarRange=6000,planeSpeed=false,speed=260,flight=false,flightSpeed=260,cfFlight=false,showHud=true,objects={},aimPart='Core',keys={}}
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
 return m:IsA('Model') and rootOf(m) and #m:GetDescendants()>8 and (m:FindFirstChildWhichIsA('Seat',true)~=nil)
end
local function ownPlane()
 local c=LP.Character
 if c and isPlane(c) then return c end
 for _,o in ipairs(workspace:GetChildren()) do
  if isPlane(o) and (o:GetAttribute('OwnerUserId')==LP.UserId or o:GetAttribute('PilotUserId')==LP.UserId or o:GetAttribute('PlayerUserId')==LP.UserId) then return o end
 end
 return nil
end
local function planeList()
 local out={}
 for _,o in ipairs(workspace:GetChildren()) do if isPlane(o) and alivePlane(o) then table.insert(out,o) end end
 local op=workspace:FindFirstChild('OtherPlanes')
 if op then for _,o in ipairs(op:GetChildren()) do if o:IsA('Model') and isPlane(o) and alivePlane(o) then table.insert(out,o) end end end
 return out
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
 local center=cam.ViewportSize/2;local best,bd=nil,S.fov
 for _,m in ipairs(planeList()) do
  if m~=ownPlane() and (not S.teamCheck or colorFor(m)~=Color3.fromRGB(80,180,255)) then local r=rootOf(m);local p,on=cam:WorldToViewportPoint(r.Position);if on then local d=(Vector2.new(p.X,p.Y)-center).Magnitude;if d<bd then best,bd=m,d end end end
 end
 return best
end
local function aimStep()
 if not S.aim then return end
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
local gui=Instance.new('ScreenGui');gui.Name='PlaneDuelAssist';gui.ResetOnSpawn=false;gui.IgnoreGuiInset=true
local parent;pcall(function()parent=(gethui and gethui()) or game:GetService('CoreGui')end);gui.Parent=parent or LP:WaitForChild('PlayerGui')
local panel=Instance.new('Frame',gui);panel.Size=UDim2.fromOffset(230,340);panel.Position=UDim2.fromScale(.03,.22);panel.BackgroundColor3=Color3.fromRGB(20,24,34);panel.BackgroundTransparency=.08
local title=Instance.new('TextLabel',panel);title.Size=UDim2.new(1,0,0,36);title.Text='✈ 飞机对决  |  客户端';title.TextColor3=Color3.fromRGB(180,220,255);title.TextScaled=true;title.BackgroundTransparency=1
local layout=Instance.new('UIListLayout',panel);layout.Padding=UDim.new(0,4);layout.SortOrder=Enum.SortOrder.LayoutOrder;layout.HorizontalAlignment=Enum.HorizontalAlignment.Center
local function btn(text,fn)
 local b=Instance.new('TextButton',panel);b.Size=UDim2.new(1,-14,0,30);b.Text=text;b.TextScaled=true;b.TextColor3=Color3.new(1,1,1);b.BackgroundColor3=Color3.fromRGB(42,48,64);b.AutoButtonColor=true;b.MouseButton1Click:Connect(function()fn(b)end);return b
end
local function toggle(label,key)
 return btn(label..'：关',function(b)S[key]=not S[key];b.Text=label..'：'..(S[key] and '开' or '关');b.BackgroundColor3=S[key] and Color3.fromRGB(38,120,82) or Color3.fromRGB(42,48,64)end)
end
toggle('飞机透视','planeEsp');toggle('导弹预警','missileEsp');toggle('诱饵显示','flareEsp');toggle('飞机自瞄','aim');toggle('雷达','radar');toggle('本地加速','planeSpeed');toggle('本地飞行','flight')
btn('自瞄范围：220',function()S.fov=(S.fov==220 and 350) or (S.fov==350 and 500) or 220 end)
btn('隐藏面板',function()panel.Visible=false end)
local open=Instance.new('TextButton',gui);open.Size=UDim2.fromOffset(46,46);open.Position=UDim2.fromScale(.03,.16);open.Text='✈';open.TextScaled=true;open.Visible=false;open.BackgroundColor3=Color3.fromRGB(35,70,110);open.MouseButton1Click:Connect(function()panel.Visible=true;open.Visible=false end)
con(UIS.InputBegan,function(i,g)if not g and i.KeyCode==Enum.KeyCode.RightShift then panel.Visible=not panel.Visible;open.Visible=not panel.Visible end end)
con(UIS.InputBegan,function(i,g)if not g then S.keys[i.KeyCode]=true end end)
con(UIS.InputEnded,function(i)S.keys[i.KeyCode]=nil end)
toggle('子弹追踪','bulletTrack');toggle('CF驾驶飞行','cfFlight')
btn('飞机速度：260',function(b)S.speed=(S.speed==260 and 420) or (S.speed==420 and 700) or 260;S.flightSpeed=S.speed;b.Text='飞机速度：'..S.speed end)
con(RunService.RenderStepped,function()if not S.unload then pcall(espStep);pcall(aimStep);pcall(bulletTrackStep);pcall(localPlaneMotion)end end)
function S.unload()S.unload=true;for _,c in ipairs(S.connections)do pcall(function()c:Disconnect()end)end;for _,b in pairs(S.objects)do pcall(function()b:Destroy()end)end;pcall(function()gui:Destroy()end)end
