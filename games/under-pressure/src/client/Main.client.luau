local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local Workspace=game:GetService("Workspace")
local player=Players.LocalPlayer
local remotes=RS:WaitForChild("UnderPressure")
local command=remotes:WaitForChild("Command")
local event=remotes:WaitForChild("State")
local gui=Instance.new("ScreenGui");gui.Name="UnderPressureHUD";gui.ResetOnSpawn=false;gui.Parent=player:WaitForChild("PlayerGui")
local panel=Instance.new("Frame");panel.Name="DiveConsole";panel.AnchorPoint=Vector2.new(.5,1);panel.Position=UDim2.fromScale(.5,.98);panel.Size=UDim2.new(.94,0,0,228);panel.BackgroundColor3=Color3.fromRGB(8,27,42);panel.BackgroundTransparency=.04;panel.Parent=gui
local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,16);corner.Parent=panel
local limit=Instance.new("UISizeConstraint");limit.MaxSize=Vector2.new(700,228);limit.Parent=panel
local panelStroke=Instance.new("UIStroke");panelStroke.Color=Color3.fromRGB(74,131,149);panelStroke.Thickness=2;panelStroke.Parent=panel
local gradient=Instance.new("UIGradient");gradient.Color=ColorSequence.new(Color3.fromRGB(36,68,82),Color3.fromRGB(12,29,44));gradient.Rotation=90;gradient.Parent=panel
local function label(name,pos,size,textSize)
 local x=Instance.new("TextLabel");x.Name=name;x.Position=pos;x.Size=size;x.BackgroundTransparency=1;x.TextColor3=Color3.fromRGB(237,248,255);x.Font=Enum.Font.GothamBold;x.TextSize=textSize;x.TextWrapped=true;x.Parent=panel;return x
end
local title=label("Title",UDim2.fromScale(0,.01),UDim2.fromScale(1,.12),22);title.Text="under pressure.";title.TextColor3=Color3.fromRGB(233,248,229)
local depth=label("Depth",UDim2.fromScale(0,.13),UDim2.fromScale(1,.17),30)
local info=label("Info",UDim2.fromScale(0,.31),UDim2.fromScale(1,.15),17)
local status=label("Status",UDim2.fromScale(0,.46),UDim2.fromScale(1,.16),16)
depth.TextColor3=Color3.fromRGB(234,249,246)
info.TextColor3=Color3.fromRGB(146,224,220)
local track=Instance.new("Frame");track.Position=UDim2.fromScale(.05,.63);track.Size=UDim2.fromScale(.9,.035);track.BackgroundColor3=Color3.fromRGB(38,68,85);track.BorderSizePixel=0;track.Parent=panel
local trackCorner=Instance.new("UICorner");trackCorner.CornerRadius=UDim.new(1,0);trackCorner.Parent=track
local bar=Instance.new("Frame");bar.Size=UDim2.fromScale(0,1);bar.BackgroundColor3=Color3.fromRGB(255,181,69);bar.BorderSizePixel=0;bar.Parent=track
local barCorner=Instance.new("UICorner");barCorner.CornerRadius=UDim.new(1,0);barCorner.Parent=bar
local function button(text,x,color)
 local b=Instance.new("TextButton");b.Text=text;b.Position=UDim2.fromScale(x,.72);b.Size=UDim2.fromScale(.44,.22);b.BackgroundColor3=color;b.TextColor3=Color3.new(1,1,1);b.Font=Enum.Font.GothamBlack;b.TextScaled=true;b.AutoButtonColor=true;b.Parent=panel;local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,12);c.Parent=b;local stroke=Instance.new("UIStroke");stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;stroke.Color=Color3.fromRGB(186,225,225);stroke.Transparency=.4;stroke.Thickness=1.5;stroke.Parent=b;local g=Instance.new("UIGradient");g.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(165,185,195));g.Rotation=90;g.Parent=b;local limit=Instance.new("UITextSizeConstraint");limit.MaxTextSize=23;limit.MinTextSize=11;limit.Parent=b;return b
end
local escape=button("ESCAPE",.05,Color3.fromRGB(97,189,151))
local stay=button("STAY",.51,Color3.fromRGB(227,132,139))
local Effects=require(script.Parent:WaitForChild("Effects"))
local fx=Effects.new()
local Cinematics=require(script.Parent:WaitForChild("Cinematics"))
local cinematic=Cinematics.new(fx.root)
local s=nil
local seq=0
local selected=nil
local key=""
local reduced=Instance.new("TextButton");reduced.Name="MotionToggle";reduced.AnchorPoint=Vector2.new(1,0);reduced.Position=UDim2.new(1,-12,0,12);reduced.Size=UDim2.fromOffset(76,32);reduced.BackgroundColor3=Color3.fromRGB(18,48,64);reduced.TextColor3=Color3.fromRGB(220,246,247);reduced.Text="FX on";reduced.Font=Enum.Font.GothamBold;reduced.TextSize=13;reduced.Parent=gui;local rc=Instance.new("UICorner");rc.Parent=reduced
reduced.Activated:Connect(function()Effects.setReduced(fx,not fx.reduced);reduced.Text=fx.reduced and "FX low" or "FX on" end)
local banner=Instance.new("TextLabel");banner.Name="ResolutionBanner";banner.AnchorPoint=Vector2.new(.5,0);banner.Position=UDim2.fromScale(.5,.14);banner.Size=UDim2.new(.9,0,0,52);banner.BackgroundTransparency=1;banner.TextColor3=Color3.fromRGB(255,224,148);banner.TextStrokeTransparency=.35;banner.Font=Enum.Font.GothamBlack;banner.TextScaled=true;banner.Visible=false;banner.Parent=gui;local bc=Instance.new("UITextSizeConstraint");bc.MaxTextSize=34;bc.Parent=banner
local bannerKey=""
local zone=Instance.new("TextLabel");zone.Name="OceanZone";zone.Position=UDim2.fromOffset(12,12);zone.Size=UDim2.fromOffset(126,32);zone.BackgroundColor3=Color3.fromRGB(12,37,53);zone.BackgroundTransparency=.1;zone.TextColor3=Color3.fromRGB(155,235,220);zone.Font=Enum.Font.GothamBold;zone.TextSize=11;zone.Text="SUNLIT WATERS";zone.Parent=gui;local zc=Instance.new("UICorner");zc.CornerRadius=UDim.new(0,8);zc.Parent=zone
local summary=label("RoundResult",UDim2.fromScale(.05,.72),UDim2.fromScale(.9,.2),19);summary.TextColor3=Color3.fromRGB(255,213,130);summary.Visible=false
local id=tostring(player.UserId)
local Social=require(script.Parent:WaitForChild("SocialUI"));local social=Social.new(gui,command,id)
local Audio=require(script.Parent:WaitForChild("DiveAudio"));local audio=Audio.new()
local soundToggle=Instance.new("TextButton");soundToggle.Name="SoundToggle";soundToggle.Position=UDim2.new(1,-171,0,12);soundToggle.Size=UDim2.fromOffset(76,32);soundToggle.BackgroundColor3=Color3.fromRGB(18,48,64);soundToggle.TextColor3=Color3.fromRGB(220,246,247);soundToggle.Font=Enum.Font.GothamBold;soundToggle.TextSize=12;soundToggle.Text="Sound on";soundToggle.Parent=gui;local sc=Instance.new("UICorner");sc.Parent=soundToggle;soundToggle.Activated:Connect(function()audio.muted=not audio.muted;soundToggle.Text=audio.muted and "Sound off" or "Sound on" end)
local function me()
 if s then for _,p in ipairs(s.players) do if p.id==id then return p end end end
end
local function active() local p=me();return s and s.phase=="dive" and p and p.status=="aboard" and Workspace:GetServerTimeNow()<s.deadline end
local function update(new)
 s=new
 Effects.update(fx,s)
 cinematic:update(s);social:update(s);Audio.update(audio,s)
 local k=tostring(s.match)..":"..tostring(s.round)..":"..tostring(s.turn)..":"..s.phase
 if k~=key then key=k;seq=s.ownChoice and s.ownChoice.seq or 0;selected=s.ownChoice and s.ownChoice.choice or nil end
 local p=me()
 local trips={"Kelp Carnival","Coral Crossing","Sunken Snack Bar","Jellyfish Parade","Midnight Canyon","Deep Trouble"}
 zone.Text=s.phase=="lobby" and "READY ROOM" or trips[math.clamp(s.round,1,6)]
 summary.Visible=s.phase=="break" or s.phase=="dive" and p and p.status=="escaped" or false
 summary.Text=p and p.status=="lost" and "0 POINTS • HULL FAILURE" or "+"..tostring(p and p.earned or 0).." POINTS BANKED"
 local aboard=0
 local ready=#s.players
 local eventKey=tostring(s.match)..":"..tostring(s.round)..":"..tostring(s.last and s.last.depth or 0)..":"..tostring(s.last and s.last.imploded or false)
 if eventKey~=bannerKey then
  bannerKey=eventKey;banner.Visible=false
  if s.last and (s.last.imploded or #s.last.escaped>0) then
   banner.Text=s.last.imploded and "HULL FAILURE!" or tostring(#s.last.escaped).." PODS LAUNCHED";banner.TextTransparency=0;banner.Visible=true
   task.delay(1.8,function()if bannerKey==eventKey then banner.Visible=false end end)
  end
 end
 for _,other in ipairs(s.players) do if other.status=="aboard" then aboard+=1 end end
 info.Text="DIVE "..s.round.."/6   |   "..(s.phase=="lobby" and ready or aboard).." crew   |   "..(p and p.total or 0).." pts"
 if s.phase=="lobby" or s.phase=="finished" then
  stay.Visible=s.host==id;escape.Visible=s.host==id and s.phase=="lobby"
  stay.Text=s.phase=="finished" and "REMATCH" or "START"
  escape.Text="ADD 7 BOTS"
  if s.phase=="finished" then
   local best=-1
   for _,other in ipairs(s.players) do if other.status~="spectator" then best=math.max(best,other.total) end end
   local winners={}
   for _,other in ipairs(s.players) do if other.total==best and other.status~="spectator" then table.insert(winners,other.name) end end
   status.Text="Winners: "..table.concat(winners,", ")
  else status.Text=s.autoStartAt and "Crew ready • starting shortly" or "Choose your animal • at least 3 crew" end
 elseif s.phase=="break" then stay.Visible=false;escape.Visible=false;status.Text=s.last and s.last.imploded and "HULL FAILURE!" or "All escaped!"
 else
  stay.Visible=p and p.status=="aboard" or false;escape.Visible=stay.Visible
  stay.Text="STAY  ▼  "..(s.nextPoints and tostring(s.nextPoints) or "RISK")
  escape.Text="ESCAPE  ▲  "..s.points.." pts"
  status.Text=p and p.status=="aboard" and (aboard==1 and "YOU ARE THE LAST ABOARD" or "Risk the next depth?") or "Watching live • cheer or taunt in Chatter"
 end
end
local function choose(choice)
 if not active() then return end
 seq+=1
 local n=seq;local k=key;local m,r,t=s.match,s.round,s.turn
 selected=choice;Audio.play(audio,1.2,.16)
 task.spawn(function()
  local ok,accepted=pcall(function()return command:InvokeServer("choose",m,r,t,choice,n)end)
  if key==k and n==seq and (not ok or not accepted) then selected=nil end
 end)
end
stay.Activated:Connect(function()
 if not s then return end
 if s.phase=="lobby" or s.phase=="finished" then task.spawn(function()pcall(function()command:InvokeServer("start")end)end) else choose("stay") end
end)
escape.Activated:Connect(function()
 if s and s.phase=="lobby" then task.spawn(function()pcall(function()command:InvokeServer("practice")end)end) else choose("escape") end
end)
event.OnClientEvent:Connect(update)
local initial=command:InvokeServer("state")
if initial then update(initial) end
RunService.RenderStepped:Connect(function()
 if not s then return end
 Effects.frame(fx)
 local remain=math.max(0,s.deadline-Workspace:GetServerTimeNow())
 local fraction=s.deadline>s.started and math.clamp(1-remain/(s.deadline-s.started),0,1) or 0
 local liveDepth=s.phase=="dive" and s.depth+fraction*100 or s.depth
 cinematic:frame(fx.reduced,liveDepth);Audio.frame(audio,s,remain);social:frame()
 local camera=Workspace.CurrentCamera;if camera then
  local t=fx.reduced and 0 or os.clock();local viewport=camera.ViewportSize
  local aspect=math.max(.35,viewport.X/math.max(1,viewport.Y))
  local distance=math.max(52,37/(math.tan(math.rad(34))*aspect)+12)
  local aim=Vector3.new(0,aspect<.85 and 5 or 8,-8)
  local solo=s.phase=="dive" and #cinematic.seats==1
  local focusSeat=solo and cinematic.seats[1] or nil
  if not focusSeat and social.watching and social.focus then for _,seat in ipairs(cinematic.seats) do if seat.player.id==social.focus then focusSeat=seat;break end end end
  if focusSeat then local seat=focusSeat;aim=Vector3.new(seat.x,seat.y+2*seat.scale,seat.z);distance=math.max(13,6*seat.scale/(math.tan(math.rad(34))*aspect)+3) end
  camera.CameraType=Enum.CameraType.Scriptable;camera.FieldOfView=68
  local pos=focusSeat and (aim+Vector3.new(0,2.3,distance)) or Vector3.new(0,14.5,-8+distance)
  camera.CFrame=CFrame.lookAt(pos+Vector3.new(math.sin(t*.35)*.15,math.sin(t*.6)*.06,0),aim);camera.Focus=CFrame.new(aim)
 end
 depth.Text=s.phase=="dive" and string.format("%dm  /  %.1fs",math.floor(s.depth+fraction*100),remain) or s.phase=="break" and string.format("Next dive %.1fs",remain) or "READY ROOM"
 bar.Size=UDim2.fromScale(fraction,1)
 bar.BackgroundColor3=remain<1.7 and s.phase=="dive" and Color3.fromRGB(250,117,79) or Color3.fromRGB(255,190,75)
 if s.phase=="dive" then local allowed=active()==true;stay.Active=allowed;escape.Active=allowed else stay.Active=true;escape.Active=true end
 if s.phase=="dive" then
  stay.BackgroundColor3=selected=="stay" and Color3.fromRGB(249,180,175) or Color3.fromRGB(227,132,139)
  escape.BackgroundColor3=selected=="escape" and Color3.fromRGB(154,230,186) or Color3.fromRGB(97,189,151)
  panel.BackgroundColor3=Color3.fromRGB(32+math.floor(s.depth/25),45,57)
  panelStroke.Color=s.depth>=500 and Color3.fromRGB(234,130,75) or Color3.fromRGB(74,131,149)
 end
end)
