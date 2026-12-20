-- Roblox 移动端自瞄 + 透视 + 建筑清理
local Players=game:GetService('Players')
local RunService=game:GetService('RunService')
local UIS=game:GetService('UserInputService')
local LP=Players.LocalPlayer
local ENV=(getgenv and getgenv()) or _G
local KEY='__MobileAimEsp'
if ENV[KEY] and ENV[KEY].unload then pcall(ENV[KEY].unload) end
local S={aimEnabled=true,espEnabled=true,teamCheck=true,fov=180,smooth=.18,prediction=.08,aimPart='Head',removeBuildings=true,connections={},esp={},drawings={},unloaded=false}
ENV[KEY]=S
local function con(s,f)local c=s:Connect(f);table.insert(S.connections,c);return c end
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
end
S.unload=unload
con(RunService.RenderStepped,function()if not S.unloaded then pcall(clearBuildings);pcall(aim);pcall(esp)end end)
con(Players.PlayerRemoving,function(p)if S.esp[p]then pcall(function()S.esp[p]:Remove()end);S.esp[p]=nil end end)
