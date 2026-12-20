-- Roblox 移动端自瞄 + 透视 + 建筑清理
local Players=game:GetService('Players')
local RunService=game:GetService('RunService')
local UIS=game:GetService('UserInputService')
local LP=Players.LocalPlayer
local ENV=(getgenv and getgenv()) or _G
local KEY='__MobileAimEsp'
if ENV[KEY] and ENV[KEY].unload then pcall(ENV[KEY].unload) end
local S={aimEnabled=false,espEnabled=false,teamCheck=true,fov=180,smooth=.18,prediction=.08,aimPart='Head',removeBuildings=false,connections={},esp={},drawings={},unloaded=false}
ENV[KEY]=S
local function con(s,f)local c=s:Connect(f);table.insert(S.connections,c);return c end
local function buildUI()
 -- WindUI 1.6.66（GitHub latest release）；失败时使用内置按钮面板。
 local ok,WindUI=pcall(function()
  return loadstring(game:HttpGet('https://github.com/Footagesus/WindUI/releases/download/1.6.66/main.lua'))()
 end)
 if ok and WindUI and WindUI.CreateWindow then
  local win=WindUI:CreateWindow({Title='海妖头入侵',Icon='crosshair',Folder='HaiYaoTou'})
  local tab=win:Tab({Title='功能',Icon='settings-2'})
  tab:Toggle({Title='自瞄',Value=false,Callback=function(v)S.aimEnabled=v end})
  tab:Toggle({Title='透视',Value=false,Callback=function(v)S.espEnabled=v end})
  tab:Toggle({Title='删除建筑（保留地板/玩家/NPC）',Value=false,Callback=function(v)S.removeBuildings=v end})
  tab:Toggle({Title='队伍检查',Value=true,Callback=function(v)S.teamCheck=v end})
  tab:Slider({Title='FOV',Value={Min=60,Max=600,Default=S.fov},Callback=function(v)S.fov=v end})
  tab:Slider({Title='平滑',Value={Min=0.02,Max=1,Default=S.smooth},Step=0.01,Callback=function(v)S.smooth=v end})
  tab:Slider({Title='预测',Value={Min=0,Max=0.5,Default=S.prediction},Step=0.01,Callback=function(v)S.prediction=v end})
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
 button('卸载',142,function()S.unload()end)
 table.insert(S.drawings,gui)
end
local function cam()return workspace.CurrentCamera end
local function char(p)return p and p.Character end
local function hum(c)return c and c:FindFirstChildOfClass('Humanoid')end
local function part(c)return c and(c:FindFirstChild(S.aimPart)or c:FindFirstChild('Head')or c:FindFirstChild('HumanoidRootPart'))end
local function alive(p)local c=char(p);local h=hum(c);return c and h and h.Health>0 and part(c)end
local function enemy(p)return p~=LP and alive(p)and(not S.teamCheck or not LP.Team or not p.Team or LP.Team~=p.Team)end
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
  -- 兜底：包含 Humanoid 的模型视为 NPC，保留其完整层级。
  if o:IsA('Model') and o:FindFirstChildOfClass('Humanoid') then return true end
  return false
 end
 local function sweep(container)
  for _,o in ipairs(container:GetChildren()) do
   if not isActor(o) then
    if o:IsA('BasePart') then
     if not isFloor(o) then pcall(function() o:Destroy() end) end
    elseif o:IsA('Model') or o:IsA('Folder') then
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
 local p=nearest();if not p then return end
 local q=part(char(p));local c=cam();local target=q.Position+(q.AssemblyLinearVelocity or Vector3.zero)*S.prediction;c.CFrame=c.CFrame:Lerp(CFrame.lookAt(c.CFrame.Position,target),S.smooth)
end
local function esp()
 if not S.espEnabled then return end
 for _,p in ipairs(Players:GetPlayers())do if enemy(p)then local q=part(char(p));if q then local v,on=cam():WorldToViewportPoint(q.Position);if on then -- executor Drawing optional
   if not S.esp[p] and Drawing then local t=Drawing.new('Text');t.Size=13;t.Center=true;t.Outline=true;S.esp[p]=t end
   if S.esp[p]then S.esp[p].Visible=true;S.esp[p].Position=Vector2.new(v.X,v.Y-25);S.esp[p].Text=p.Name;S.esp[p].Color=Color3.new(1,0.2,0.2)end
  elseif S.esp[p]then S.esp[p].Visible=false end end end end
end
local function unload()
 S.unloaded=true
 for _,c in ipairs(S.connections)do pcall(function()c:Disconnect()end)end
 for _,d in pairs(S.esp)do pcall(function()d:Remove()end)end
 S.esp={}
 for _,o in ipairs(S.drawings)do pcall(function()o:Destroy()end)end
 S.drawings={}
end
S.unload=unload
pcall(buildUI)
con(RunService.RenderStepped,function()if not S.unloaded then pcall(clearBuildings);pcall(aim);pcall(esp)end end)
con(Players.PlayerRemoving,function(p)if S.esp[p]then pcall(function()S.esp[p]:Remove()end);S.esp[p]=nil end end)
