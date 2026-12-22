-- SKYFALL WindUI Edition
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local HttpService=game:GetService("HttpService")
local Workspace=game:GetService("Workspace")
local LP=Players.LocalPlayer
local ENV=(getgenv and getgenv()) or _G
local KEY="__SkyfallWindUI"
if ENV[KEY] and ENV[KEY].cleanup then pcall(ENV[KEY].cleanup) end
local State={dead=false,esp=false,aim=false,lock=false,homing=false,players=true,monsters=true,showNames=true,showBoxes=true,speed=false,speedValue=24,fov=180,smooth=.18,connections={},drawings={}}
ENV[KEY]=State
local function log(level,msg) print(string.format("[SKYFALL][%s] %s",level,tostring(msg))) end
local function conn(sig,fn)local c=sig:Connect(fn);table.insert(State.connections,c);return c end
local function getRoot(ch)return ch and (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("Head"))end
local function getTarget()
 local cam=Workspace.CurrentCamera;local vp=cam.ViewportSize;local center=Vector2.new(vp.X/2,vp.Y/2);local best,bd=nil,State.fov
 for _,p in ipairs(Players:GetPlayers())do if p~=LP and p.Character then local r=getRoot(p.Character);if r then local s,on=cam:WorldToViewportPoint(r.Position);local d=(Vector2.new(s.X,s.Y)-center).Magnitude;if on and d<bd then best,bd=r,d end end end end
 return best
end
local function aimStep()
 if not State.aim and not State.lock then return end
 local r=getTarget();if not r then return end
 local cam=Workspace.CurrentCamera;local cf=CFrame.lookAt(cam.CFrame.Position,r.Position);cam.CFrame=cam.CFrame:Lerp(cf,math.clamp(1-State.smooth,.02,.9))
end
local function espStep()
 if not State.esp then return end
 for _,p in ipairs(Players:GetPlayers())do
  if p~=LP and p.Character then
   local r=getRoot(p.Character);if r then
    local s,on=Workspace.CurrentCamera:WorldToViewportPoint(r.Position)
    local obj=State.drawings[p]
    if Drawing and not obj then obj={box=Drawing.new("Square"),text=Drawing.new("Text")};State.drawings[p]=obj;obj.box.Filled=false;obj.box.Thickness=1;obj.text.Center=true;obj.text.Outline=true end
    if obj then obj.box.Visible=on and State.showBoxes;obj.text.Visible=on and State.showNames;obj.box.Position=Vector2.new(s.X-20,s.Y-35);obj.box.Size=Vector2.new(40,70);obj.box.Color=Color3.fromRGB(255,178,92);obj.text.Position=Vector2.new(s.X,s.Y-48);obj.text.Text=p.DisplayName;obj.text.Color=Color3.new(1,1,1)end
   end
  end
 end
end
local ok,WindUI=pcall(function()return loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/download/1.6.66/main.lua"))()end)
if not ok or not WindUI or not WindUI.CreateWindow then warn("[SKYFALL] WindUI 加载失败，请检查 HttpGet");return end
local win=WindUI:CreateWindow({Title="SKYFALL 自制控制台",Icon="layout-dashboard",Folder="SkyfallSuite"})
local visual=win:Tab({Title="侦察中心",Icon="eye"})
visual:Toggle({Title="ESP 总开关",Value=false,Callback=function(v)State.esp=v end})
visual:Toggle({Title="显示玩家",Value=true,Callback=function(v)State.players=v end})
visual:Toggle({Title="显示名字",Value=true,Callback=function(v)State.showNames=v end})
visual:Toggle({Title="显示方框",Value=true,Callback=function(v)State.showBoxes=v end})
local combat=win:Tab({Title="瞄准实验室",Icon="crosshair"})
combat:Toggle({Title="自瞄",Value=false,Callback=function(v)State.aim=v end})
combat:Toggle({Title="中心强锁",Value=false,Callback=function(v)State.lock=v end})
combat:Toggle({Title="弹道追踪",Value=false,Callback=function(v)State.homing=v end})
combat:Slider({Title="FOV 半径",Value={Min=40,Max=600,Default=180},Step=10,Callback=function(v)State.fov=tonumber(v)or 180 end})
combat:Slider({Title="平滑",Value={Min=.02,Max=1,Default=.18},Step=.01,Callback=function(v)State.smooth=tonumber(v)or .18 end})
local move=win:Tab({Title="机动控制",Icon="move"})
move:Toggle({Title="速度增强",Value=false,Callback=function(v)State.speed=v end})
move:Slider({Title="速度值",Value={Min=8,Max=120,Default=24},Step=1,Callback=function(v)State.speedValue=tonumber(v)or 24 end})
local settings=win:Tab({Title="系统面板",Icon="settings"})
settings:Button({Title="打印状态",Callback=function()log("INFO","WindUI 控制台在线")end})
settings:Button({Title="卸载脚本",Callback=function()State.cleanup()end})
conn(RunService.RenderStepped,function()if not State.dead then pcall(aimStep);pcall(espStep);if State.speed and LP.Character then local h=LP.Character:FindFirstChildOfClass("Humanoid");if h then h.WalkSpeed=State.speedValue end end end end)
function State.cleanup()if State.dead then return end;State.dead=true;for _,c in ipairs(State.connections)do pcall(function()c:Disconnect()end)end;for _,o in pairs(State.drawings)do for _,d in pairs(o)do pcall(function()d:Remove()end)end end;State.drawings={};pcall(function()if WindUI.Destroy then WindUI:Destroy()end end);ENV[KEY]=nil end
log("INFO","WindUI 已加载")
