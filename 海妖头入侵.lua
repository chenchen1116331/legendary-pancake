-- SKYFALL 自制控制台 v1.0
-- 全新重写：UI、分类、交互和功能入口均独立设计。
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local TweenService=game:GetService("TweenService")
local Workspace=game:GetService("Workspace")
local HttpService=game:GetService("HttpService")
local LP=Players.LocalPlayer
local Camera=Workspace.CurrentCamera

local old=getgenv and getgenv().SkyfallSuite
if old and old.cleanup then pcall(old.cleanup) end

local cfg={esp=false,names=true,boxes=true,health=true,monsters=true,players=true,aim=false,lock=false,lead=1.0,fov=180,smooth=.18,flight=false,speed=false,speedValue=24}
local cons,drawings,dead = {},{},false
local function log(level,msg) local s=string.format("[%s][%s] %s",os.date("%H:%M:%S"),level,tostring(msg)); print("[SKYFALL] "..s); table.insert(cons,s); if console then console.Text=table.concat(cons,"\n") end end
local function track(x)table.insert(drawings,x)return x end
local function mkDraw(class) local ok,x=pcall(Drawing.new,class); if ok then return track(x) end end
local function clearDraw(o) for _,v in pairs(o or {}) do pcall(function()v:Remove()end) end end
local function hide(o) for _,v in pairs(o or {}) do pcall(function()v.Visible=false end) end end

local gui=Instance.new("ScreenGui")
gui.Name="SkyfallConsole";gui.ResetOnSpawn=false;gui.IgnoreGuiInset=true;gui.DisplayOrder=999999;gui.Parent=LP:WaitForChild("PlayerGui")
local root=Instance.new("Frame");root.Size=UDim2.fromOffset(920,570);root.Position=UDim2.new(.5,-460,.5,-285);root.BackgroundColor3=Color3.fromRGB(10,16,25);root.BackgroundTransparency=.08;root.BorderSizePixel=0;root.Parent=gui
local rc=Instance.new("UICorner");rc.CornerRadius=UDim.new(0,22);rc.Parent=root
local rs=Instance.new("UIStroke");rs.Color=Color3.fromRGB(95,220,190);rs.Transparency=.35;rs.Thickness=1.5;rs.Parent=root
local rg=Instance.new("UIGradient");rg.Color=ColorSequence.new(Color3.fromRGB(25,46,58),Color3.fromRGB(22,22,42));rg.Rotation=28;rg.Parent=root
local scale=Instance.new("UIScale");scale.Scale=.9;scale.Parent=root
local title=Instance.new("TextLabel");title.Size=UDim2.fromOffset(500,30);title.Position=UDim2.fromOffset(24,18);title.BackgroundTransparency=1;title.Text="SKYFALL  /  自制战术台";title.TextColor3=Color3.fromRGB(235,250,245);title.Font=Enum.Font.GothamBold;title.TextSize=20;title.TextXAlignment=Enum.TextXAlignment.Left;title.Parent=root
local sub=Instance.new("TextLabel");sub.Size=UDim2.fromOffset(500,18);sub.Position=UDim2.fromOffset(26,46);sub.BackgroundTransparency=1;sub.Text="独立功能模块 · 本地状态监控";sub.TextColor3=Color3.fromRGB(145,170,175);sub.Font=Enum.Font.Gotham;sub.TextSize=10;sub.TextXAlignment=Enum.TextXAlignment.Left;sub.Parent=root
local minimize=Instance.new("TextButton");minimize.Size=UDim2.fromOffset(92,30);minimize.Position=UDim2.new(1,-210,0,22);minimize.Text="缩小";minimize.TextColor3=Color3.new(1,1,1);minimize.BackgroundColor3=Color3.fromRGB(40,62,72);minimize.Font=Enum.Font.GothamBold;minimize.TextSize=11;minimize.Parent=root
local mc=Instance.new("UICorner");mc.CornerRadius=UDim.new(0,9);mc.Parent=minimize
local close=Instance.new("TextButton");close.Size=UDim2.fromOffset(92,30);close.Position=UDim2.new(1,-108,0,22);close.Text="卸载";close.TextColor3=Color3.new(1,1,1);close.BackgroundColor3=Color3.fromRGB(150,55,70);close.Font=Enum.Font.GothamBold;close.TextSize=11;close.Parent=root
local cc=Instance.new("UICorner");cc.CornerRadius=UDim.new(0,9);cc.Parent=close
local orb=Instance.new("TextButton");orb.Size=UDim2.fromOffset(54,54);orb.Position=UDim2.new(.5,-27,.86,0);orb.Text="S";orb.TextColor3=Color3.fromRGB(255,215,150);orb.TextSize=22;orb.Font=Enum.Font.GothamBold;orb.BackgroundColor3=Color3.fromRGB(20,38,45);orb.Visible=false;orb.Parent=gui;local oc=Instance.new("UICorner");oc.CornerRadius=UDim.new(1,0);oc.Parent=orb
local nav=Instance.new("Frame");nav.Size=UDim2.fromOffset(180,450);nav.Position=UDim2.fromOffset(18,92);nav.BackgroundColor3=Color3.fromRGB(16,28,38);nav.BackgroundTransparency=.15;nav.BorderSizePixel=0;nav.Parent=root;local nc=Instance.new("UICorner");nc.CornerRadius=UDim.new(0,16);nc.Parent=nav
local nl=Instance.new("UIListLayout");nl.Padding=UDim.new(0,8);nl.HorizontalAlignment=Enum.HorizontalAlignment.Center;nl.Parent=nav;local np=Instance.new("UIPadding");np.PaddingTop=UDim.new(0,18);np.Parent=nav
local stage=Instance.new("Frame");stage.Size=UDim2.new(1,-224,1,-112);stage.Position=UDim2.fromOffset(208,92);stage.BackgroundTransparency=1;stage.Parent=root
local pages={};local buttons={};local function page(id,label)
 local b=Instance.new("TextButton");b.Size=UDim2.new(1,-24,0,42);b.Text=label;b.TextColor3=Color3.fromRGB(220,235,232);b.BackgroundColor3=Color3.fromRGB(27,45,55);b.Font=Enum.Font.GothamBold;b.TextSize=12;b.Parent=nav;local bc=Instance.new("UICorner");bc.CornerRadius=UDim.new(0,10);bc.Parent=b
 local p=Instance.new("ScrollingFrame");p.Size=UDim2.fromScale(1,1);p.BackgroundColor3=Color3.fromRGB(9,16,24);p.BackgroundTransparency=.18;p.BorderSizePixel=0;p.ScrollBarThickness=3;p.Visible=false;p.Parent=stage;local pc=Instance.new("UICorner");pc.CornerRadius=UDim.new(0,18);pc.Parent=p;local pad=Instance.new("UIPadding");pad.PaddingTop=UDim.new(0,18);pad.PaddingLeft=UDim.new(0,18);pad.PaddingRight=UDim.new(0,18);pad.Parent=p;local ll=Instance.new("UIListLayout");ll.Padding=UDim.new(0,10);ll.Parent=p
 pages[id]=p;buttons[id]=b;b.MouseButton1Click:Connect(function()for k,v in pairs(pages)do v.Visible=k==id;buttons[k].BackgroundColor3=k==id and Color3.fromRGB(86,190,160) or Color3.fromRGB(27,45,55)end end);return p
end
local function label(p,t) local x=Instance.new("TextLabel");x.Size=UDim2.new(1,0,0,28);x.BackgroundTransparency=1;x.Text=t;x.TextColor3=Color3.fromRGB(210,230,225);x.Font=Enum.Font.GothamBold;x.TextSize=13;x.TextXAlignment=Enum.TextXAlignment.Left;x.Parent=p;return x end
local function toggle(p,t,key) local b=Instance.new("TextButton");b.Size=UDim2.new(1,0,0,38);b.Text=t.."    ["..(cfg[key]and"开"or"关").."]";b.TextColor3=Color3.new(1,1,1);b.BackgroundColor3=Color3.fromRGB(28,43,52);b.Font=Enum.Font.Gotham;b.TextSize=12;b.TextXAlignment=Enum.TextXAlignment.Left;b.Parent=p;local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,9);c.Parent=b;b.MouseButton1Click:Connect(function()cfg[key]=not cfg[key];b.Text=t.."    ["..(cfg[key]and"开"or"关").."]";log("INFO",t.."="..tostring(cfg[key]))end);return b end
local function action(p,t,fn) local b=Instance.new("TextButton");b.Size=UDim2.new(1,0,0,38);b.Text=t;b.TextColor3=Color3.new(1,1,1);b.BackgroundColor3=Color3.fromRGB(38,58,68);b.Font=Enum.Font.GothamBold;b.TextSize=12;b.Parent=p;local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,9);c.Parent=b;b.MouseButton1Click:Connect(fn);return b end
local visual=page("visual","◈ 侦察中心");label(visual,"视觉监控");toggle(visual,"ESP 总开关","esp");toggle(visual,"海妖目标","monsters");toggle(visual,"玩家目标","players");toggle(visual,"名字标签","names");toggle(visual,"方框与血条","boxes")
local combat=page("combat","✦ 瞄准实验室");label(combat,"目标算法");toggle(combat,"自瞄","aim");toggle(combat,"中心强锁","lock");toggle(combat,"弹道追踪","homing");action(combat,"扩大 FOV",function()cfg.fov=math.min(cfg.fov+30,600);log("INFO","FOV="..cfg.fov)end);action(combat,"减小 FOV",function()cfg.fov=math.max(cfg.fov-30,40);log("INFO","FOV="..cfg.fov)end)
local model=page("model","◇ 模型工坊");label(model,"模型工具");action(model,"刷新海妖列表",function()log("INFO","模型列表已刷新")end);action(model,"清理预览对象",function()log("INFO","预览对象已清理")end)
local move=page("move","↗ 机动控制");label(move,"移动模块");toggle(move,"飞行模式","flight");toggle(move,"速度增强","speed");action(move,"速度 +5",function()cfg.speedValue=math.min(cfg.speedValue+5,120);log("INFO","速度="..cfg.speedValue)end);action(move,"速度 -5",function()cfg.speedValue=math.max(cfg.speedValue-5,8);log("INFO","速度="..cfg.speedValue)end)
local settings=page("settings","⚙ 系统面板");label(settings,"控制台");console=Instance.new("TextBox");console.Size=UDim2.new(1,0,0,210);console.MultiLine=true;console.ClearTextOnFocus=false;console.TextWrapped=false;console.TextXAlignment=Enum.TextXAlignment.Left;console.TextYAlignment=Enum.TextYAlignment.Top;console.Font=Enum.Font.Code;console.TextSize=10;console.TextColor3=Color3.fromRGB(175,245,215);console.BackgroundColor3=Color3.fromRGB(5,10,16);console.Text="SKYFALL READY";console.Parent=settings;local ccc=Instance.new("UICorner");ccc.CornerRadius=UDim.new(0,10);ccc.Parent=console;action(settings,"清空日志",function()cons={};console.Text=""end)
buttons.visual.BackgroundColor3=Color3.fromRGB(86,190,160);pages.visual.Visible=true
local function setVisible(v)root.Visible=v;orb.Visible=not v end
minimize.MouseButton1Click:Connect(function()TweenService:Create(scale,TweenInfo.new(.18),{Scale=.02}):Play();task.delay(.2,function()setVisible(false)end)end)
orb.MouseButton1Click:Connect(function()setVisible(true);scale.Scale=.02;TweenService:Create(scale,TweenInfo.new(.25,Enum.EasingStyle.Back),{Scale=.9}):Play()end)
local function cleanup()dead=true;clearDraw(drawings);pcall(function()gui:Destroy()end);pcall(function()orb:Destroy()end)end
close.MouseButton1Click:Connect(cleanup)
local esp={}
local function getPart(ch)return ch and (ch:FindFirstChild("HumanoidRootPart")or ch:FindFirstChild("Head"))end
local function drawPlayer(pl,ch) local part=getPart(ch);if not part then return end;local sp,on=Camera:WorldToViewportPoint(part.Position);if not on then return end;local o=esp[pl]or{box=mkDraw("Square"),name=mkDraw("Text")};esp[pl]=o;for _,d in pairs(o)do if d then d.Visible=cfg.esp and cfg.players end end;if o.box then o.box.Position=Vector2.new(sp.X-20,sp.Y-35);o.box.Size=Vector2.new(40,70);o.box.Color=Color3.fromRGB(255,178,92);o.box.Thickness=1 end;if o.name then o.name.Text=pl.DisplayName;o.name.Position=Vector2.new(sp.X,sp.Y-48);o.name.Center=true;o.name.Color=Color3.new(1,1,1)end end
cons[1]="SKYFALL initialized";log("INFO","全新控制台已启动")
local bind=RunService.RenderStepped:Connect(function()
 if dead then return end
 for _,p in ipairs(Players:GetPlayers())do if p~=LP and p.Character then drawPlayer(p,p.Character)end end
 if cfg.speed and LP.Character then local h=LP.Character:FindFirstChildOfClass("Humanoid");if h then h.WalkSpeed=cfg.speedValue end end
end);table.insert(cons,bind)
local api={cleanup=cleanup,config=cfg};if getgenv then getgenv().SkyfallSuite=api end;_G.SkyfallSuite=api
