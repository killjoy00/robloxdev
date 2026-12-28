--!nonstrict
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local GuiService=game:GetService("GuiService")
local UIS=game:GetService("UserInputService")
local C=require(RS:WaitForChild("PrincessShared"):WaitForChild("Content"))
local Theme=require(RS:WaitForChild("PrincessShared"):WaitForChild("Theme"))
local FirstVisit=require(RS:WaitForChild("PrincessShared"):WaitForChild("FirstVisit"))
require(script.Parent:WaitForChild("PoseDriver"))
local Cuddles=require(script.Parent:WaitForChild("Cuddles"))
local Models=require(script.Parent:WaitForChild("Models"))
local remotes=RS:WaitForChild("PrincessRemotes")
local req=remotes:WaitForChild("Request")
local event=remotes:WaitForChild("Update")
local requestCurrent=remotes:WaitForChild("Current")
local requestBoard=remotes:WaitForChild("Board")
local MarketplaceService=game:GetService("MarketplaceService")
local SocialService=game:GetService("SocialService")
local gui=Instance.new("ScreenGui")
gui.Name="PrincessPowerTD"
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.ResetOnSpawn=false
gui.Parent=Players.LocalPlayer:WaitForChild("PlayerGui")
local function hex(s) return Color3.fromHex((s:gsub("#",""))) end
local color={bg=hex("161629"),plate=hex("25233D"),card=hex("302B47"),line=hex("504163"),text=hex("FFEDF8"),
	muted=hex("D3C2E0"),pink=hex("EEAAD8"),gold=hex("F3CC89"),green=hex("A0E2C0"),warn=hex("FAC2A6"),dark=hex("25172D")}
local function make(klass,parent,props)
	local x=Instance.new(klass)
	for k,v in pairs(props or {}) do x[k]=v end
	x.Parent=parent
	return x
end
local function rounded(x,r,stroke)
	make("UICorner",x,{CornerRadius=UDim.new(0,r or 10)})
	-- Border mode: on a button, the default (Contextual) outlines the letters instead.
	if stroke then make("UIStroke",x,{Color=color.line,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border}) end
	return x
end
local function frame(parent,x,y,bg)
	return make("Frame",parent,{Size=x,Position=y,BackgroundColor3=bg or color.plate,BorderSizePixel=0})
end
local function label(parent,text,size,position,fs,ink,weight)
	return make("TextLabel",parent,{Size=size,Position=position,BackgroundTransparency=1,Text=text,
		FontFace=weight and Theme.bold or Theme.body,TextSize=fs+2,TextColor3=ink or color.text,TextWrapped=true})
end
local function button(parent,text,size,position,fn,primary)
	local b=rounded(make("TextButton",parent,{Size=size,Position=position,BorderSizePixel=0,Text=text,
		FontFace=Theme.display,TextSize=16,TextColor3=primary and color.dark or color.text,
		TextWrapped=true,BackgroundColor3=primary and color.pink or color.card,Selectable=true}),9,true)
	b.Activated:Connect(fn)
	return b
end
local function swatch(parent,size,pos,bg,rotation)
	local p=rounded(frame(parent,size,pos,bg),7)
	p.Rotation=rotation or 0
	return p
end
local function focus(b)
	if UIS:GetLastInputType()==Enum.UserInputType.Gamepad1 then GuiService.SelectedObject=b end
end
local root=frame(gui,UDim2.fromScale(1,1),UDim2.new(),color.bg)
local title=label(root,"PRINCESS POWER TD",UDim2.new(1,-28,0,42),UDim2.fromOffset(14,4),21,color.pink,true)
title.FontFace=Theme.display
local body=frame(root,UDim2.new(1,-24,1,-102),UDim2.fromOffset(12,51),color.bg)
local message=label(root,"",UDim2.new(1,-20,0,42),UDim2.new(0,10,1,-44),13,color.warn)
make("UICorner",root,{CornerRadius=UDim.new(0,14)})
-- Royal Dressing Room: between runs the princess walks the courtyard, and each
-- station opens the wardrobe as a side panel. This HUD shows when no panel is open.
local TweenService=game:GetService("TweenService")
local ProximityPromptService=game:GetService("ProximityPromptService")
local hud=rounded(frame(gui,UDim2.fromOffset(660,58),UDim2.fromOffset(0,6),color.plate),12,true)
-- Phones are short, so there the shortcuts sit in the empty strip beside Roblox's own
-- top buttons, and the panel shrinks to one slim line. Larger screens keep the full panel.
local strip=make("ScreenGui",Players.LocalPlayer:WaitForChild("PlayerGui"),{Name="PrincessTopStrip",ResetOnSpawn=false,
	ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.TopbarSafeInsets})
local function onPhone()
	local v=workspace.CurrentCamera.ViewportSize
	return v.Y<520 or v.X<700
end
hud.BackgroundTransparency=.12
hud.Visible=false
local hudTitle=label(hud,"",UDim2.new(1,-16,0,26),UDim2.fromOffset(8,4),16,color.pink,true)
-- Long names shrink the line to fit instead of losing its end.
hudTitle.TextScaled=true
make("UITextSizeConstraint",hudTitle,{MaxTextSize=16,MinTextSize=9})
local lobbyHint="Step on a glowing ring to try things on. Walk through the Mirror Portal to defend the castle."
local hudHint=label(hud,lobbyHint,UDim2.new(1,-16,0,22),UDim2.fromOffset(8,30),12,color.muted)
-- The phone's one line: a battle to join while there is one, how to start until she has
-- cleared a wave, and then what she has to spend.
local wideTitle,phoneTitle,phoneParty="","",nil
local function paintTitle()
	hudTitle.Text=if not onPhone() then wideTitle
		elseif phoneParty then phoneParty
		else phoneTitle
end
-- Daily reward card: drops in under the top panel when today's reward is claimed, with a
-- row of seven gems for the streak. Tap it or wait to dismiss it.
local dailyShown=nil
local topCard=nil -- the card showing now: one at a time
local hideGift=nil -- puts the invite reward's card away for later, while it is showing
local nextCard -- shows the next card that is waiting; defined below
local function showDaily(d)
	local card=rounded(make("TextButton",gui,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,-140),Size=UDim2.fromOffset(380,124),
		BackgroundColor3=color.plate,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=30}),16)
	make("UIStroke",card,{Color=color.gold,Thickness=3,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
	local function line(text,y,size,ink,bold)
		local t=label(card,text,UDim2.new(1,-20,0,size+8),UDim2.fromOffset(10,y),size,ink,bold)
		t.ZIndex=31
		return t
	end
	line("Daily reward  •  Day "..d.streak..(if d.streak>=2 then " in a row!" else ""),8,16,color.gold,true)
	line("+"..d.stones.." Stitchstones"..(if (d.plans or 0)>0 then "  +"..d.plans.." Blueprint" else ""),34,18,color.text,true)
	local n=#C.daily
	for i=1,n do
		local on=i<=math.min(d.streak,n)
		local gem=make("Frame",card,{Size=UDim2.fromOffset(22,22),Position=UDim2.new(.5,(i-(n+1)/2)*30-11,0,70),
			BackgroundColor3=if on then (if i==n then color.gold else color.pink) else color.card,BorderSizePixel=0,Rotation=45,ZIndex=31})
		make("UICorner",gem,{CornerRadius=UDim.new(0,5)})
	end
	local newPet=d.pet and C.pets[d.pet]
	if newPet then
		line("New pet: "..newPet.name.." the "..newPet.kind.."! Find it under Pets in the wardrobe.",96,11,color.pink,true)
	else
		line(if d.streak>=n then "Top reward! Keep your streak going." else "Come back tomorrow for Day "..(d.streak+1).."!",96,11,color.muted)
	end
	TweenService:Create(card,TweenInfo.new(.45,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.new(.5,0,0,if onPhone() then 30 else 72)}):Play()
	topCard=card
	local gone=false
	local function close()
		if gone then return end
		gone=true
		topCard=nil
		nextCard()
		local t=TweenService:Create(card,TweenInfo.new(.3),{Position=UDim2.new(.5,0,0,-140)})
		t.Completed:Connect(function() card:Destroy() end)
		t:Play()
	end
	card.Activated:Connect(close)
	task.delay(7,close)
end
local station=nil
local state={}
local fashion=require(script.Parent:WaitForChild("Fashion"))
-- Invite friends to this server with Roblox's own prompt; hidden when she can't invite.
local canInvite=false
local function invite(from)
	if not canInvite then return end
	local options=Instance.new("ExperienceInviteOptions")
	options.PromptMessage="Come defend Moonrose Castle with me!"
	options.LaunchData=from or "invite_lobby" -- counted when a friend joins from it (see JoinSource)
	pcall(function() SocialService:PromptGameInvite(Players.LocalPlayer,options) end)
end
-- Shortcuts under the top panel, so nothing needs a walk across the hall.
local quick=make("Frame",gui,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,70),Size=UDim2.fromOffset(520,36),BackgroundTransparency=1,Visible=false})
make("UIListLayout",quick,{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Center,Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
local shortcut={}
local mode=nil
local openTab="hero"
-- Wardrobe section on show ("dress", "hair", "tiara", "shoes" or "charm"), the piece last
-- tapped in each, and the pose last tried.
local category="dress"
local picked={}
local pickedPose=nil
local refreshLobby, draw
local function send(action,id,arg)
	if state.busy then return end
	req:FireServer(action,id,arg)
end
-- The top panel shows in the Dressing Room, except beside an open panel or on the runway.
local onRunway=false
local firstLook=nil -- the first visit's cards, made below
local function choosing() return firstLook~=nil and firstLook.isOpen() end
local function showHud() hud.Visible=mode=="lobby" and state.profile~=nil and station==nil and not onRunway and not choosing() end
local function touchControls()
	-- An open panel or the first-look cards reach where a phone's thumbstick and jump
	-- button sit, so the touch controls hide.
	GuiService.TouchControlsEnabled=station==nil and not choosing()
end
local function layoutRoot()
	touchControls()
	if station then
		local w=math.clamp(math.floor(gui.AbsoluteSize.X*.42),320,460)
		w-=w%2
		root.AnchorPoint=Vector2.new(1,0)
		root.Size=UDim2.new(0,w,1,-12)
		root.Position=UDim2.new(1,-6,0,6)
		root.BackgroundTransparency=.04
	else
		root.AnchorPoint=Vector2.new()
		root.Size=UDim2.fromScale(1,1)
		root.Position=UDim2.new()
		root.BackgroundTransparency=0
	end
end
-- While a panel is open the princess turns to face back into the room and the camera
-- frames her from the front, left of the panel, with the station's displays behind her
-- (so a gown rack or dress form never sits between the camera and her). Drag to turn
-- around her and scroll (or tap Close-up) to zoom; hair and tiaras open in close-up.
local stationPos=nil
local camAway,camYaw,camZoom,camGoal,camSettle=nil,0,1,1,0
local function zoomFor()
	camGoal=if openTab=="gear" and (category=="hair" or category=="tiara") then .1 else 1
end
local function cameraTarget(rootPart)
	local away=CFrame.Angles(0,camYaw,0):VectorToWorldSpace(camAway)
	local right=(-away):Cross(Vector3.yAxis)
	local dist=4.6+6*camZoom
	local eye=rootPart.Position+away*dist+Vector3.new(0,1.75+.05*camZoom,0)
	local focus=rootPart.Position+Vector3.new(0,1.55-1.05*camZoom,0)+right*dist*.22
	return CFrame.lookAt(eye,focus)
end
-- Opened from a shortcut button, she could be standing anywhere: turn her toward the
-- first direction with room for the camera, so it never ends up inside a wall.
local function clearView(rootPart)
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances={rootPart.Parent}
	local start=rootPart.Position+Vector3.new(0,1.6,0)
	local first=-rootPart.CFrame.LookVector*Vector3.new(1,0,1)
	local best,bestRoom=first,0
	for _,turn in ipairs({0,45,-45,90,-90,135,-135,180}) do
		local dir=CFrame.Angles(0,math.rad(turn),0):VectorToWorldSpace(first)
		local hit=workspace:Spherecast(start,.8,dir*13,params)
		if not hit then return dir end
		if hit.Distance>bestRoom then best,bestRoom=dir,hit.Distance end
	end
	return best
end
local function frameCamera(open)
	local cam=workspace.CurrentCamera
	local char=Players.LocalPlayer.Character
	local rootPart=char and char:FindFirstChild("HumanoidRootPart")
	if open and rootPart then
		cam.CameraType=Enum.CameraType.Scriptable
		local away=-rootPart.CFrame.LookVector*Vector3.new(1,0,1)
		if stationPos then
			local d=(rootPart.Position-stationPos)*Vector3.new(1,0,1)
			if d.Magnitude>.5 then away=d end
		else away=clearView(rootPart) end
		away=if away.Magnitude>.01 then away.Unit else Vector3.new(1,0,0)
		rootPart.CFrame=CFrame.lookAt(rootPart.Position,rootPart.Position+away)
		camAway,camYaw,camZoom=away,0,camGoal
		camSettle=os.clock()+.5
		TweenService:Create(cam,TweenInfo.new(.5,Enum.EasingStyle.Sine),{CFrame=cameraTarget(rootPart)}):Play()
	else
		camAway=nil
		cam.CameraType=Enum.CameraType.Custom
		local hum=char and char:FindFirstChildOfClass("Humanoid")
		if hum then cam.CameraSubject=hum end
	end
end
-- The leaderboard's lists, fetched when its panel opens.
local board,boardAt=nil,0
local function loadBoard()
	if board and os.clock()-boardAt<20 then return end
	boardAt=os.clock()
	task.spawn(function()
		local ok,rows=pcall(function() return requestBoard:InvokeServer() end)
		board=if ok and rows then rows else (board or {failed=true})
		if station=="board" then refreshLobby() end
	end)
end
local function openStation(key)
	if key=="begin" then send("begin"); return end
	if key=="show" then req:FireServer("showJoin"); return end
	if key=="board" then loadBoard() end
	station=key
	if hideGift then hideGift() end
	if firstLook then firstLook.explore() end
	if key=="hero" or key=="tree" or key=="towers" or key=="pose" or key=="board" or key=="shop" then openTab=key else openTab="gear"; category=key; picked={} end
	pickedPose=nil
	zoomFor()
	layoutRoot()
	refreshLobby()
	root.Visible=true
	hud.Visible=false
	frameCamera(true)
end
local function closeStation()
	station=nil
	-- Try-ons go back on the rack when she leaves the mirror.
	if state.trying then send("try","none") end
	layoutRoot()
	root.Visible=false
	showHud()
	task.defer(nextCard)
	frameCamera(false)
end
local shortcuts={{"invite","Invite friends","Invite"},{"show","Fashion Show","Show"},{"board","Leaderboard","Ranks"},{"shop","Boutique","Shop"}}
for i,entry in ipairs(shortcuts) do
	local b=rounded(make("TextButton",quick,{LayoutOrder=i,Size=UDim2.fromOffset(122,36),BorderSizePixel=0,Text=entry[2],FontFace=Theme.display,TextSize=16,
		TextColor3=if i==1 then color.dark else color.text,BackgroundColor3=if i==1 then color.pink else color.plate,Selectable=true}),10,true)
	b.Activated:Connect(function()
		if entry[1]=="invite" then invite()
		else stationPos=nil; openStation(entry[1]) end
	end)
	shortcut[entry[1]]=b
end
local function layoutTop()
	local phone=onPhone()
	local width=if phone then math.min(400,gui.AbsoluteSize.X-16) else 660
	hud.Size=UDim2.fromOffset(width,if phone then 24 else 58)
	hud.Position=UDim2.fromOffset(math.floor((gui.AbsoluteSize.X-width)/2),if phone then 2 else 6)
	hudTitle.Size=if phone then UDim2.new(1,-16,1,-4) else UDim2.new(1,-16,0,26)
	hudTitle.Position=if phone then UDim2.fromOffset(8,2) else UDim2.fromOffset(8,4)
	hudHint.Visible=not phone
	quick.Parent=if phone then strip else gui
	quick.AnchorPoint=Vector2.new(.5,if phone then .5 else 0)
	quick.Position=if phone then UDim2.fromScale(.5,.5) else UDim2.new(.5,0,0,70)
	local w=if phone then math.clamp(math.floor((strip.AbsoluteSize.X-32)/4),44,112) else 122
	local h=if phone then math.clamp(strip.AbsoluteSize.Y-8,28,40) else 36
	quick.Size=UDim2.fromOffset(w*4+24,h)
	for _,entry in ipairs(shortcuts) do
		local b=shortcut[entry[1]]
		b.Size=UDim2.fromOffset(w,h)
		b.TextSize=if phone then 14 else 16
		b.Text=if w<104 then entry[3] else entry[2]
	end
	paintTitle()
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutTop)
strip:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutTop)
layoutTop()
shortcut.invite.Visible=false
task.spawn(function()
	local ok,can=pcall(function() return SocialService:CanSendGameInviteAsync(Players.LocalPlayer) end)
	canInvite=ok and can==true
	shortcut.invite.Visible=canInvite
end)
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local key=prompt:GetAttribute("Station")
	if type(key)=="string" and mode=="lobby" and state.profile then
		stationPos=if prompt.Parent and prompt.Parent:IsA("BasePart") then prompt.Parent.Position else nil
		openStation(key)
	end
end)
-- A big close button that sits above everything in the panel; Backspace or gamepad B
-- also closes it, and so does walking away from the station.
local closeButton=rounded(make("TextButton",gui,{AnchorPoint=Vector2.new(1,0),Size=UDim2.fromOffset(112,44),BorderSizePixel=0,ZIndex=20,
	Text="Close",FontFace=Theme.display,TextSize=18,TextColor3=color.dark,BackgroundColor3=color.pink,Visible=false}),12)
closeButton.Activated:Connect(function() if station then closeStation() end end)
-- Viewing her: a Close-up button and a hint, top left (the thumbstick sits bottom left).
local viewBar=rounded(make("Frame",gui,{Size=UDim2.fromOffset(268,40),Position=UDim2.fromOffset(12,58),BackgroundColor3=color.plate,BackgroundTransparency=.15,BorderSizePixel=0,Visible=false}),12,true)
local viewHint=label(viewBar,"Drag to turn around her",UDim2.fromOffset(150,40),UDim2.fromOffset(8,0),11,color.muted)
viewHint.TextXAlignment=Enum.TextXAlignment.Left
local zoomButton=rounded(make("TextButton",viewBar,{Size=UDim2.fromOffset(100,30),Position=UDim2.fromOffset(162,5),BorderSizePixel=0,Text="Close-up",
	FontFace=Theme.bold,TextSize=14,TextColor3=color.dark,BackgroundColor3=color.pink,Selectable=true}),10)
zoomButton.Activated:Connect(function() camGoal=if camGoal>.5 then .1 else 1 end)
local dragging,dragX=nil,0
UIS.InputBegan:Connect(function(input,processed)
	if station and (input.KeyCode==Enum.KeyCode.Backspace or input.KeyCode==Enum.KeyCode.ButtonB) and not UIS:GetFocusedTextBox() then closeStation() end
	if station and not processed and (input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch) then
		dragging,dragX=input,input.Position.X
	end
end)
UIS.InputChanged:Connect(function(input,processed)
	if not station then return end
	if input.UserInputType==Enum.UserInputType.MouseWheel then
		if not processed then camGoal=math.clamp(camGoal-input.Position.Z*.15,0,1) end
	elseif dragging and (input==dragging or (dragging.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement)) then
		camYaw-=(input.Position.X-dragX)*.012
		dragX=input.Position.X
	elseif input.KeyCode==Enum.KeyCode.Thumbstick2 and math.abs(input.Position.X)>.2 then
		camYaw-=input.Position.X*.05
	end
end)
UIS.InputEnded:Connect(function(input)
	if dragging and (input==dragging or (input.UserInputType==Enum.UserInputType.MouseButton1 and dragging.UserInputType==Enum.UserInputType.MouseButton1)) then dragging=nil end
end)
game:GetService("RunService").RenderStepped:Connect(function(dt)
	viewBar.Visible=station~=nil and root.Visible
	if not (station and camAway) or os.clock()<camSettle then return end
	local char=Players.LocalPlayer.Character
	local rootPart=char and char:FindFirstChild("HumanoidRootPart")
	if not rootPart then return end
	camZoom+=(camGoal-camZoom)*math.min(1,dt*6)
	zoomButton.Text=if camGoal>.5 then "Close-up" else "Full look"
	local cam=workspace.CurrentCamera
	cam.CFrame=cam.CFrame:Lerp(cameraTarget(rootPart),math.min(1,dt*10))
end)
game:GetService("RunService").Heartbeat:Connect(function()
	closeButton.Visible=station~=nil and root.Visible
	-- The show's card takes the shortcuts' place while a show is on.
	quick.Visible=hud.Visible and fashion.phase~=nil and fashion.phase()=="idle"
	if station then
		-- On a short screen the panel has no header, so Close shrinks into the title row.
		local small=root.AbsoluteSize.Y<460
		closeButton.Size=if small then UDim2.fromOffset(84,26) else UDim2.fromOffset(112,44)
		closeButton.TextSize=if small then 14 else 18
		closeButton.Position=UDim2.new(1,-14,0,if small then 9 else 12)
		local char=Players.LocalPlayer.Character
		local rootPart=char and char:FindFirstChild("HumanoidRootPart")
		if rootPart and stationPos and ((rootPart.Position-stationPos)*Vector3.new(1,0,1)).Magnitude>16 then closeStation() end
	end
end)
local function unlock(p,id)
	local spec=C.gear[id]
	if spec.pass then return (state.passes or {})[spec.pass]==true end
	if spec.invite then return (p.circlet or 0)>0 end
	if spec.endless then return (p.endless or 0)>=spec.endless end
	return not spec.unlock or p.nodes[spec.unlock]==true
end
-- Boutique passes that exist on the experience. In Studio, the rest show as "coming soon"
-- so they can be tried on.
local function forSale(key)
	return C.passes[key].id>0 or state.isStudio==true
end
-- Roblox's own price for each pass, looked up once ("149 Robux").
local prices={}
local function price(key)
	local pass=C.passes[key]
	if pass.id<=0 then return "Coming soon" end
	if prices[key]==nil then
		prices[key]=false
		task.spawn(function()
			local ok,info=pcall(function() return MarketplaceService:GetProductInfoAsync(pass.id,Enum.InfoType.GamePass) end)
			if ok and info then
				prices[key]=if info.IsForSale and info.PriceInRobux then info.PriceInRobux.." Robux" else "Not on sale"
				if mode=="lobby" and state.profile then refreshLobby() end
			else task.delay(10,function() prices[key]=nil end) end
		end)
	end
	return prices[key] or "See price"
end
local function buy(key)
	local pass=C.passes[key]
	if pass.id>0 then MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer,pass.id) end
end
local function shownId(p,slot)
	local try=state.trying and C.gear[state.trying]
	if try and try.slot==slot then return state.trying end
	return p.looks[slot] or p.equip[slot]
end
local function shown(p,slot)
	return C.gear[shownId(p,slot)]
end
-- Your avatar's headshot for the wardrobe header, fetched once.
local headshot=""
task.spawn(function()
	local ok,image=pcall(function()
		return Players:GetUserThumbnailAsync(Players.LocalPlayer.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size150x150)
	end)
	if ok and image then
		headshot=image
		if refreshLobby and mode=="lobby" and state.profile then refreshLobby() end
	end
end)
local displayName=Players.LocalPlayer.DisplayName
local function row(list,height)
	return rounded(frame(list,UDim2.new(1,-8,0,height),UDim2.new(),color.plate),10)
end
local function copy(parent,text,lines,y,ink,bold)
	local t=label(parent,text,UDim2.new(1,-24,0,lines),UDim2.fromOffset(12,y),14,ink,bold)
	t.TextXAlignment=Enum.TextXAlignment.Left
	return t
end
local function menuScroll(parent,y,bottom)
	local scroll=make("ScrollingFrame",parent,{Size=UDim2.new(1,0,1,-y-bottom),Position=UDim2.fromOffset(0,y),
		BorderSizePixel=0,BackgroundTransparency=1,ScrollBarThickness=5,ScrollingDirection=Enum.ScrollingDirection.Y,
		CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,Selectable=false})
	make("UIListLayout",scroll,{SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,8)})
	return scroll
end
-- Dress-up tiles: a grid of cards with a colour (or picture) circle, a name and a short
-- status line. The piece she's wearing gets a gold outline.
local function grid(list,cellH)
	local w=body.AbsoluteSize.X-14
	local cols=if w>=300 then 3 else 2
	local g=make("Frame",list,{Size=UDim2.new(1,-8,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1})
	make("UIGridLayout",g,{CellSize=UDim2.fromOffset(math.floor((w-(cols-1)*6)/cols),cellH),CellPadding=UDim2.fromOffset(6,6),SortOrder=Enum.SortOrder.LayoutOrder})
	return g
end
local function tile(parent,order,name,sub,subInk,dotColor,worn,locked,onTap,image,glyph)
	local b=rounded(make("TextButton",parent,{LayoutOrder=order,Text="",AutoButtonColor=not locked,BorderSizePixel=0,
		BackgroundColor3=if worn then color.card:Lerp(color.pink,.2) else color.card,Selectable=true}),12)
	make("UIStroke",b,{Color=if worn then color.gold else color.line,Thickness=if worn then 3 else 1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
	local dot=make(if image then "ImageLabel" else "Frame",b,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,8),Size=UDim2.fromOffset(38,38),
		BackgroundColor3=dotColor,BackgroundTransparency=if locked then .6 else 0,BorderSizePixel=0})
	if image then dot.Image=image; dot.ImageTransparency=if locked then .6 else 0 end
	make("UICorner",dot,{CornerRadius=UDim.new(1,0)})
	make("UIStroke",dot,{Color=Color3.new(1,1,1),Transparency=.4,Thickness=1.5})
	if glyph then label(dot,glyph,UDim2.fromScale(1,1),UDim2.new(),16,color.dark,true) end
	if locked then label(dot,"🔒",UDim2.fromScale(1,1),UDim2.new(),14,color.text,true) end
	local n=label(b,name,UDim2.new(1,-8,0,32),UDim2.fromOffset(4,48),11,if locked then color.muted else color.text,true)
	n.TextYAlignment=Enum.TextYAlignment.Top
	label(b,sub,UDim2.new(1,-6,0,14),UDim2.new(0,3,1,-18),9,subInk or color.muted)
	b.Activated:Connect(onTap)
	return b
end
-- A little 3D portrait of a pet (its plush mesh once loaded) in a ViewportFrame, facing
-- the viewer. spin: it turns side to side. shadow: a dark silhouette, for pets not met yet.
local spinning=setmetatable({},{__mode="k"})
game:GetService("RunService").RenderStepped:Connect(function()
	local t=os.clock()
	for m in pairs(spinning) do
		if m.Parent then m:PivotTo(CFrame.Angles(0,math.sin(t*.8)*.7,0)) else spinning[m]=nil end
	end
end)
local function petView(parent,id,size,position,spin,shadow,outfit)
	local vf=make("ViewportFrame",parent,{Size=size,Position=position,BackgroundTransparency=1,ZIndex=0,
		Ambient=Color3.fromRGB(200,188,205),LightColor=Color3.new(1,1,1),LightDirection=Vector3.new(-.4,-1,.6),
		ImageColor3=if shadow then Color3.fromRGB(70,55,85) else Color3.new(1,1,1)})
	local m=Models.pet(id)
	m:PivotTo(CFrame.identity)
	m.Parent=vf
	local box,ext=m:GetBoundingBox()
	if outfit and outfit~="none" then
		Models.petOutfit(m,id,outfit)
		ext*=1.3
	end
	local cam=make("Camera",vf,{FieldOfView=30})
	vf.CurrentCamera=cam
	local dist=math.max(ext.X,ext.Y,ext.Z)*.5/math.tan(math.rad(15))*1.1
	cam.CFrame=CFrame.lookAt(box.Position+Vector3.new(.3,.2,-1).Unit*dist,box.Position)
	if spin then spinning[m]=true end
	return vf
end
-- A row of colour circles; the chosen one has a gold ring.
local function swatchRow(list,titleText,entries,current,onPick)
	local w=body.AbsoluteSize.X-30
	local per=math.max(1,math.floor((w+6)/38))
	local lines=math.ceil(#entries/per)
	local r=row(list,34+lines*38)
	copy(r,titleText,20,5,color.pink,true)
	local g=make("Frame",r,{Size=UDim2.new(1,-16,0,lines*38),Position=UDim2.fromOffset(8,30),BackgroundTransparency=1})
	make("UIGridLayout",g,{CellSize=UDim2.fromOffset(32,32),CellPadding=UDim2.fromOffset(6,6),SortOrder=Enum.SortOrder.LayoutOrder})
	for i,e in ipairs(entries) do
		local on=e.id==current
		local b=make("TextButton",g,{LayoutOrder=i,Text=e.text or "",BackgroundColor3=e.color,BorderSizePixel=0,TextSize=10,FontFace=Theme.bold,TextColor3=color.dark,Selectable=true})
		make("UICorner",b,{CornerRadius=UDim.new(1,0)})
		make("UIStroke",b,{Color=if on then color.gold else Color3.new(1,1,1),Thickness=if on then 3 else 1,Transparency=if on then 0 else .5,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
		b.Activated:Connect(function() if not on then onPick(e.id) end end)
	end
end
local poseColors={"F5B3D6","F3CC89","BBA6F2","9FD8F0","F7A3B8"}
local poseGlyphs={"♥","♪","★","✿","♡"} -- glyphs the UI font has
local lobbyResize=nil
local function isShort()
	return root.AbsoluteSize.Y<400 and root.AbsoluteSize.X>440 or (station~=nil and root.AbsoluteSize.Y<460)
end
local function applyChrome(short)
	-- While a station panel is open the Close button sits top right: keep the title clear of it.
	title.Size=UDim2.new(1,if station then -150 else -28,0,if short then 25 else 42)
	title.TextXAlignment=if station then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	title.TextSize=if short then 20 else 26
	body.Position=UDim2.fromOffset(12,if short then 31 else 51)
	body.Size=UDim2.new(1,-24,1,if short then -61 else -102)
	message.Size=UDim2.new(1,-20,0,if short then 28 else 42)
	message.Position=UDim2.new(0,10,1,if short then -29 else -44)
end
local function lobby()
	local p=state.profile
	local short=isShort()
	local tileH=if short then 92 else 98
	applyChrome(short)
	if not p then
		label(body,state.message or "Loading your wardrobe…",UDim2.new(1,-20,.35,0),UDim2.fromOffset(10,20),17,color.muted)
		if not state.busy then
			local retry=button(body,"Try again",UDim2.new(.56,0,0,48),UDim2.fromScale(.22,.6),function() send("load") end,true)
			focus(retry)
		end
		return
	end
	title.Text=if station then "DRESSING ROOM" else "PRINCESS POWER TD"
	-- A station panel on a short screen (a phone in landscape) drops the avatar header so
	-- the tiles have room; the Level up buttons still say what they cost.
	local tiny=station~=nil and root.AbsoluteSize.Y<460
	local headH=if tiny then -5 elseif short then 58 else 82
	local tabH=if short then 34 else 42
	local playH=if short then 38 else 47
	local header=rounded(frame(body,UDim2.new(1,0,0,math.max(headH,0)),UDim2.new(),color.plate),12)
	header.Visible=not tiny
	local face=rounded(make("ImageLabel",header,{Size=if short then UDim2.fromOffset(48,48) else UDim2.fromOffset(66,66),Position=UDim2.fromOffset(6,if short then 5 else 8),
		BackgroundColor3=color.card,BorderSizePixel=0,Image=headshot}),40)
	make("UIStroke",face,{Color=hex(C.heroes[p.hero].color):Lerp(color.gold,.5),Thickness=2})
	local hX=if short then 62 else 80
	local h=label(header,displayName.."  •  "..C.heroes[p.hero].name,UDim2.new(1,-hX-8,0,if short then 22 else 32),UDim2.fromOffset(hX,if short then 3 else 4),if short then 15 else 17,color.pink,true)
	h.TextXAlignment=Enum.TextXAlignment.Left
	local bestText=if (p.endless or 0)>0 then "Best: Endless wave "..p.endless else string.format("Best run: %d of %d waves",p.best,#C.waves)
	local stats=label(header,string.format("%d Stitchstones   |   %d Blueprints%s%s",p.stones,p.plans,if short then "   |   " else "\n",bestText),UDim2.new(1,-hX-8,0,if short then 28 else 39),UDim2.fromOffset(hX,if short then 26 else 35),if short then 12 else 13,color.muted)
	stats.TextXAlignment=Enum.TextXAlignment.Left
	local tabs={{"hero","Crown"},{"gear","Wardrobe"},{"pose","Poses"},{"towers","Towers"},{"tree","Workshop"}}
	local defaultFocus
	-- Tabs are sized in whole pixels so their text renders crisply.
	local tabW=math.floor((body.AbsoluteSize.X-4-(#tabs-1)*5)/#tabs)
	local tabText=if tabW<80 then 13 else 16
	for i,entry in ipairs(tabs) do
		local b=button(body,entry[2],UDim2.fromOffset(tabW,tabH),UDim2.fromOffset(2+(i-1)*(tabW+5),headH+5),function()
			openTab=entry[1]; pickedPose=nil; zoomFor(); refreshLobby()
		end,entry[1]==openTab)
		b.TextSize=tabText
		if entry[1]==openTab then defaultFocus=b end
	end
	local listTop=headH+tabH+11
	if openTab=="gear" then
		-- Wardrobe sections, like a dress-up game's racks: tap one to see its pieces.
		local cats={{"dress","Gowns"},{"hair","Hair"},{"tiara","Tiaras"},{"shoes","Slippers"},{"charm","Charms"},{"pet","Pets"}}
		local pillH=if short then 28 else 32
		local pillW=math.floor((body.AbsoluteSize.X-4-(#cats-1)*4)/#cats)
		for i,entry in ipairs(cats) do
			local on=entry[1]==category
			local b=rounded(make("TextButton",body,{Size=UDim2.fromOffset(pillW,pillH),Position=UDim2.fromOffset(2+(i-1)*(pillW+4),listTop),BorderSizePixel=0,
				Text=entry[2],FontFace=Theme.bold,TextSize=if pillW<62 then 11 elseif short then 13 else 15,TextColor3=if on then color.dark else color.text,
				BackgroundColor3=if on then color.gold else color.plate,Selectable=true}),pillH//2,not on)
			b.Activated:Connect(function()
				if category~=entry[1] then category=entry[1]; zoomFor(); refreshLobby() end
			end)
		end
		listTop+=pillH+6
	end
	local list=menuScroll(body,listTop,playH+8)
	list.Name=openTab..(if openTab=="gear" then category else "")
	if openTab=="hero" then
		local intro=row(list,44)
		copy(intro,"Your crown changes how you play.",34,4,color.muted)
		for _,id in ipairs(C.heroOrder) do
			local def=C.heroes[id]
			local open=(def.best or 0)<=p.best
			local r=row(list,116)
			copy(r,def.name,23,5,if open then hex(def.color):Lerp(color.text,.48) else color.muted,true)
			copy(r,def.detail,41,28,color.muted)
			if open then
				button(r,if id==p.hero then "Wearing" else "Wear the "..def.name,UDim2.new(1,-18,0,41),UDim2.fromOffset(9,71),
					function() if id~=p.hero then send("hero",id) end end,id==p.hero)
			else
				copy(r,string.format("Unlocks when you clear %d waves in one run. Your best: %d.",def.best,p.best),36,72,color.gold,true)
			end
		end
	elseif openTab=="pose" then
		-- Victory poses: tap one to see her strike it, then keep the one you like.
		local pick=if pickedPose and C.poses[pickedPose] then pickedPose else p.pose
		local def=C.poses[pick]
		local open=def.best<=p.best
		local head=row(list,106)
		copy(head,def.name..(if pick==p.pose then "  •  Your victory pose" else ""),22,4,color.pink,true)
		copy(head,def.text,22,28,color.muted)
		if not open then
			copy(head,string.format("Unlocks when you clear %d waves in one run. Your best: %d.",def.best,p.best),40,56,color.gold,true)
		elseif pick==p.pose then
			button(head,"Strike it again",UDim2.new(1,-16,0,42),UDim2.fromOffset(8,56),function() send("strike",pick) end,false)
		else
			button(head,"Make it my victory pose",UDim2.new(1,-16,0,42),UDim2.fromOffset(8,56),function() send("pose",pick) end,true)
		end
		local g=grid(list,tileH)
		for i,id in ipairs(C.poseOrder) do
			local d=C.poses[id]
			local unlocked=d.best<=p.best
			tile(g,i,d.name,if not unlocked then "Clear "..d.best.." waves" elseif id==p.pose then "Victory pose" else "Tap to try",
				if id==p.pose then color.gold else nil,hex(poseColors[i] or "EEAAD8"),id==pick,not unlocked,function()
					pickedPose=id
					if unlocked then send("strike",id) end
					refreshLobby()
				end,nil,poseGlyphs[i])
		end
	elseif openTab=="gear" then
		if category=="pet" then
			-- Pets: tap one you've met to bring it along; the card below levels it up.
			local function howToMeet(def)
				if def.best then return if def.best>=#C.waves then "Win the campaign" else "Clear "..def.best.." waves" end
				return def.streak.."-day streak"
			end
			local g=grid(list,tileH)
			for i,id in ipairs(C.petOrder) do
				local def=C.pets[id]
				local level=p.pets[id]
				local b=tile(g,i,def.name.." the "..def.kind,if not level then howToMeet(def) elseif p.pet==id then "Your pet" else "Tap to bring",
					if p.pet==id then color.gold else nil,hex(def.color),p.pet==id,not level,function()
						picked.pet=id
						if level and p.pet~=id then send("pet",id) end
						refreshLobby()
					end)
				-- The pet itself peeks out of its circle (a silhouette until you've met it).
				local dot=b:FindFirstChildWhichIsA("Frame")
				dot.BackgroundTransparency=.55
				petView(dot,id,UDim2.fromScale(1.6,1.6),UDim2.fromScale(-.3,-.45),false,not level)
			end
			local pick=if picked.pet and C.pets[picked.pet] then picked.pet else p.pet
			local def=C.pets[pick]
			local level=p.pets[pick]
			local r=row(list,if level==1 then 162 else 98)
			petView(r,pick,UDim2.fromOffset(88,88),UDim2.new(1,-94,0,5),true,not level,if level then (if state.trying and C.petOutfits[state.trying] then state.trying else p.petOutfit) else nil)
			local function short(t,lines) t.Size=UDim2.new(1,-112,0,lines) end
			short(copy(r,def.name.." the "..def.kind..(if level then "  •  Level "..level else ""),24,4,hex(def.color):Lerp(color.text,.4),true),24)
			short(copy(r,def.text,40,30,color.muted),40)
			if not level then
				short(copy(r,C.petUnlock(pick).." to meet "..def.name..".",22,70,color.gold,true),22)
			elseif level==1 then
				short(copy(r,def.next,22,70,color.muted),22)
				button(r,"Level up  •  "..C.petLevelCost.." Stitchstones",UDim2.new(1,-16,0,44),UDim2.fromOffset(8,106),function() send("petLevel",pick) end,p.stones>=C.petLevelCost)
			else
				short(copy(r,if p.pet==pick then "Top level. "..def.name.." is following you." else "Top level.",22,70,color.gold,true),22)
			end
			-- Outfits for whichever pet is with her: just for looks.
			local head=row(list,30)
			copy(head,"Pet outfits",22,4,color.pink,true)
			local og=grid(list,tileH)
			local wearing=if state.trying and C.petOutfits[state.trying] then state.trying else p.petOutfit
			for i,id in ipairs(C.petOutfitOrder) do
				local def=C.petOutfits[id]
				if not def.pass or forSale(def.pass) then
					local owned=not def.pass or (state.passes or {})[def.pass]==true
					tile(og,i,def.name,if id==wearing then (if owned then "Wearing" else "Trying on") elseif owned then "Tap to wear" else "Boutique: try it",if id==wearing then color.gold else nil,
						hex(def.color),id==wearing,false,function()
							if id==wearing then return end
							send(if owned then "petOutfit" else "try",id)
						end)
				end
			end
			if not (state.passes or {}).petoutfits and forSale("petoutfits") then
				local r=row(list,60)
				button(r,"See outfits in the Royal Boutique",UDim2.new(1,-16,0,44),UDim2.fromOffset(8,8),function() openTab="shop"; zoomFor(); refreshLobby() end)
			end
		elseif category=="hair" then
			-- Hairstyles and hair colours: just for looks, tap to wear.
			local g=grid(list,tileH)
			local tint=hex(C.hairColors[p.hairColor].color)
			for i,id in ipairs(C.hairOrder) do
				local d=C.hairstyles[id]
				local unlocked=d.best<=p.best
				tile(g,i,d.name,if not unlocked then "Clear "..d.best.." waves" elseif id==p.hair then "Wearing" else "Tap to wear",
					if id==p.hair then color.pink else nil,tint,id==p.hair,not unlocked,function()
						if unlocked and id~=p.hair then send("hair",id) end
					end,if id=="own" then headshot else nil)
			end
			local entries={}
			for _,id in ipairs(C.hairColorOrder) do table.insert(entries,{id=id,color=hex(C.hairColors[id].color)}) end
			swatchRow(list,"Hair color  •  "..C.hairColors[p.hairColor].name..(if p.hair=="own" then "  (pick a style to use it)" else ""),entries,p.hairColor,function(id) send("hairColor",id) end)
		else
			local slot=category
			local pick=if picked[slot] and C.gear[picked[slot]] then picked[slot] else shownId(p,slot)
			if pick=="none" or not C.gear[pick] then pick=nil end
			if slot=="dress" then
				-- Gown colour palettes: appearance only.
				local dress=shown(p,"dress")
				local entries={{id="none",color=if dress then hex(dress.color) else color.pink,text="Orig"}}
				for _,id in ipairs(C.paletteOrder) do table.insert(entries,{id=id,color=hex(C.palettes[id].color)}) end
				swatchRow(list,"Gown color  •  "..(if p.tint then C.palettes[p.tint].name else "Original"),entries,p.tint or "none",function(id) send("tint",id) end)
			end
			-- Every piece for this part of the outfit: tap one to put it on.
			local g=grid(list,tileH)
			local wearing=shownId(p,slot)
			local order=0
			for _,id in ipairs(C.gearOrder) do
				local def=C.gear[id]
				if def.slot==slot and (not def.pass or forSale(def.pass)) then
					order+=1
					local owned=unlock(p,id)
					local sub,ink
					if def.pass and not owned then sub=if id==wearing then "Trying on" else "Boutique: try it"
					elseif def.invite and not owned then sub="Invite a friend"
					elseif def.endless and not owned then sub="Endless wave "..def.endless
					elseif not owned then sub="Locked"
					elseif p.equip[slot]==id then sub,ink="★ Your power",color.gold
					elseif def.power then sub,ink="★ Power",color.gold:Lerp(color.muted,.4)
					else sub="Just for looks" end
					tile(g,order,def.name,sub,ink,hex(def.color),id==wearing,not owned and not def.pass,function()
						picked[slot]=id
						if def.pass and not owned then
							if id~=wearing then send("try",id) end
						elseif owned and id~=wearing then
							send("look",if id==p.equip[slot] then "none" else id,slot)
						end
						refreshLobby()
					end)
				end
			end
			-- Below the tiles, the piece you last tapped: what it does, and its power and upgrades.
			if pick then
				local def=C.gear[pick]
				local owned=unlock(p,pick)
				local item=p.gear[pick]
				local lv=item and item.level or 0
				local using=p.equip[slot]==pick
				local power=def.power and owned
				local sale=def.pass and not owned
				local gift=def.invite and not owned
				local h=if gift then (if canInvite then 170 else 118) elseif power then (if using and item then 212 else 150) elseif sale then 150 else 98
				local r=row(list,h)
				copy(r,def.name..(if item then "  •  Level "..lv else ""),24,4,hex(def.color):Lerp(color.text,.32),true)
				copy(r,def.text,40,30,color.muted)
				local current=C.gear[p.equip[slot]]
				local status=if sale then "A Royal Boutique gown: "..price(def.pass).."."
					elseif gift then "Invite a friend who's new here. When they clear their first wave, you both get one."
					elseif not owned and def.endless then "Clear wave "..def.endless.." in Endless Night. Your best: "..(if (p.endless or 0)>0 then p.endless else p.best).."."
					elseif not owned then "Unlock it at the Royal Workshop."
					elseif not def.power then "Just for looks: wear it with any power."
					elseif using then "★ Your "..slot.." power in battle"..(if item and item.style then "  •  "..(if slot=="tiara" then (if item.style=="reach" then "Wider cast" else "Quick cast") else (if item.style=="reach" then "Reach" else "Focus")) else "")
					else "Its power is off. Your power now: "..(if current then current.name else "none").."."
				copy(r,status,if gift then 42 else 22,70,if using then color.gold else (if owned then color.muted else color.gold),using or not owned)
				if gift then
					if canInvite then button(r,"Invite a friend",UDim2.new(1,-16,0,44),UDim2.fromOffset(8,118),function() invite("invite_circlet") end,true) end
				elseif sale then
					button(r,if C.passes[def.pass].id>0 then "Get it  •  "..price(def.pass) else "Coming soon",UDim2.new(1,-16,0,44),UDim2.fromOffset(8,98),function() buy(def.pass) end,C.passes[def.pass].id>0)
				elseif power and not using then
					button(r,"Use its power in battle",UDim2.new(1,-16,0,44),UDim2.fromOffset(8,98),function() send("equip",pick,slot) end,true)
				elseif power and item then
					copy(r,if lv==1 then def.next else (def.third or ""),40,94,color.muted)
					if lv==1 then
						button(r,"Level up  •  3 Stitchstones",UDim2.new(1,-16,0,44),UDim2.fromOffset(8,158),function() send("level",pick) end,p.stones>=3)
					else
						local canLevel=lv<3
						for index,st in ipairs({"reach","focus"}) do
							local text=if slot=="tiara" then (if st=="reach" then "Wider cast" else "Quick cast") else (if st=="reach" then "Reach" else "Focus")
							button(r,text..(if canLevel then "  •  5 Stitchstones" else (if item.style==st then "  ✓" else "")),UDim2.new(.5,-12,0,44),UDim2.new((index-1)*.5,8,0,158),
							function()
								if canLevel then send("level",pick,st)
								elseif item.style~=st then send("style",pick,st) end
							end,(if canLevel then p.stones>=5 else item.style==st))
						end
					end
				end
			end
		end
	elseif openTab=="shop" then
		-- Royal Boutique: looks only. Try everything on first; Roblox shows the price and asks
		-- before anything is bought.
		local intro=row(list,52)
		copy(intro,"Royal Boutique",22,4,color.pink,true)
		copy(intro,"Looks only, never power. Free to try on.",20,27,color.muted)
		local passes=state.passes or {}
		for _,key in ipairs(C.passOrder) do
			if forSale(key) then
				local pass=C.passes[key]
				local owned=passes[key]==true
				local r=row(list,if pass.outfits then 176 else 128)
				copy(r,pass.name,23,5,color.text,true)
				copy(r,pass.text,40,29,color.muted)
				local function pair(y,left,onLeft,leftOn,right,onRight,rightOn)
					button(r,left,UDim2.new(.5,-12,0,44),UDim2.new(0,8,0,y),onLeft,leftOn)
					button(r,right,UDim2.new(.5,-12,0,44),UDim2.new(.5,4,0,y),onRight,rightOn)
				end
				if pass.gear then
					local slot=C.gear[pass.gear].slot
					local on=shownId(p,slot)==pass.gear
					if owned then
						button(r,if on then "Wearing  •  Take it off" else "Wear it",UDim2.new(1,-16,0,44),UDim2.fromOffset(8,76),function() send("look",if on then "none" else pass.gear,slot) end,not on)
					else
						pair(76,if on then "Take it off" else "Try it on",function() send("try",if on then "none" else pass.gear) end,not on and pass.id<=0,
							price(key),function() buy(key) end,pass.id>0)
					end
				else
					local wearing=if state.trying and C.petOutfits[state.trying] then state.trying else p.petOutfit
					for i,id in ipairs(pass.outfits) do
						local on=wearing==id
						local b=button(r,C.petOutfits[id].name..(if on then "  ✓" else ""),UDim2.new(1/3,-8,0,40),UDim2.new((i-1)/3,if i==1 then 8 elseif i==2 then 5 else 2,0,74),function()
							if owned then send("petOutfit",if on then "none" else id) else send("try",if on then "none" else id) end
						end,on)
						b.TextSize=13
					end
					if owned then copy(r,"Yours! Tap one to put it on your pet.",22,128,color.gold,true)
					else button(r,price(key),UDim2.new(1,-16,0,44),UDim2.fromOffset(8,122),function() buy(key) end,pass.id>0) end
				end
			end
		end
	elseif openTab=="board" then
		-- Hall of Nights: the best waves among her friends and worldwide.
		local intro=row(list,52)
		copy(intro,"Hall of Nights",22,4,color.pink,true)
		copy(intro,"The highest wave each princess has cleared.",20,27,color.muted)
		local function section(name,rows,empty)
			local n=if rows and #rows>0 then #rows else 1
			local r=row(list,34+n*26)
			copy(r,name,22,5,color.gold,true)
			if not rows or #rows==0 then copy(r,if rows then empty elseif board then "Couldn't load this list. Try again in a minute." else "Loading…",24,31,color.muted); return end
			for i,e in ipairs(rows) do
				local mine=e.id==Players.LocalPlayer.UserId
				local ink=if mine then color.pink elseif i==1 then color.gold else color.text
				local t=copy(r,i..".  "..e.name,24,31+(i-1)*26,ink,true)
				t.Size=UDim2.new(1,-110,0,24)
				t.TextWrapped=false
				t.TextTruncate=Enum.TextTruncate.AtEnd
				local s=copy(r,"Wave "..e.score,24,31+(i-1)*26,ink,true)
				s.Size=UDim2.new(1,-24,0,24)
				s.TextXAlignment=Enum.TextXAlignment.Right
			end
		end
		local lists=board or {}
		if board and board.live==false then
			local r=row(list,44)
			copy(r,"Studio test: only princesses in this server are listed.",34,5,color.warn)
		end
		section("Friends",lists.friends,"Win a wave to start the list, then invite your friends!")
		section("Worldwide",lists.global,"Be the first princess on the board!")
		if canInvite then
			local reward=(p.circlet or 0)==0
			local r=row(list,if reward then 104 else 60)
			if reward then copy(r,"When a friend who's new here clears their first wave, you both get the Forget-Me-Not Circlet.",40,6,color.muted) end
			button(r,"Invite friends",UDim2.new(1,-16,0,44),UDim2.fromOffset(8,if reward then 52 else 8),function() invite("invite_board") end,true)
		end
		local head=row(list,96)
		copy(head,"Endless Night looks",22,4,color.pink,true)
		copy(head,"Win the campaign, then keep going. Clear wave 20 for the Night Star Tiara, 25 for the Nightfall Gown and 30 for the Aurora Gown.",60,28,color.muted)
	elseif openTab=="towers" then
		-- Tower loadout: the towers the princess brings into the next run.
		local head=row(list,58)
		copy(head,string.format("Your towers: %d of %d",#p.loadout,C.loadoutSize),22,4,color.pink,true)
		copy(head,string.format("Pick up to %d towers to bring into battle.",C.loadoutSize),22,28,color.muted)
		for _,fam in ipairs(C.familyOrder) do
			local famHead=row(list,30)
			copy(famHead,C.families[fam].name.." towers",22,4,hex(C.families[fam].color),true)
			for _,id in ipairs(C.towerOrder) do
				local def=C.towers[id]
				if def.family==fam then
					local owned=not def.unlock or p.nodes[def.unlock]
					local inLoadout=table.find(p.loadout,id)~=nil
					local r=row(list,if owned then 120 else 96)
					copy(r,def.name.."  •  "..def.cost.." crowns",22,4,hex(def.color):Lerp(color.text,.3),true)
					copy(r,def.text,40,28,color.muted)
					if owned then
						button(r,if inLoadout then "Bringing it  •  Remove" else "Bring this tower",UDim2.new(1,-16,0,40),UDim2.fromOffset(8,72),function()
							send("loadout",id,if inLoadout then "remove" else "add")
						end,inLoadout)
					else
						copy(r,"Unlock it at the Royal Workshop ("..C.tree[def.unlock].name..").",22,70,color.gold,true)
					end
				end
			end
		end
	else
		for _,id in ipairs(C.nodeOrder) do
			local node=C.tree[id]
			local owned=p.nodes[id]
			local need=node.need and not p.nodes[node.need]
			local r=row(list,123)
			copy(r,node.branch.."  ›  "..node.name,25,4,color.gold,true)
			copy(r,node.text,42,30,color.muted)
			local caption=if owned then "Unlocked" elseif need then "Unlock "..C.tree[node.need].name.." first" else "Unlock  •  "..node.cost.." Blueprints"
			button(r,caption,UDim2.new(1,-16,0,44),UDim2.fromOffset(8,74),function()
				if not owned and not need then send("buy",id) end
			end,not owned and not need and p.plans>=node.cost)
		end
	end
	button(body,"Defend the castle",UDim2.new(1,0,0,playH),UDim2.new(0,0,1,-playH-3),function() send("begin") end,true)
	focus(defaultFocus)
end
-- Snap every button and label in the panel to whole pixels once it's laid out: text that
-- lands between pixels renders blurry. Rows laid out by a UIListLayout keep their layout.
local snapToken=0
local function snapPixels()
	snapToken+=1
	local token=snapToken
	task.defer(function()
		game:GetService("RunService").Heartbeat:Wait()
		if token~=snapToken then return end
		for _,d in ipairs(body:GetDescendants()) do
			local parent=d.Parent
			if (d:IsA("TextButton") or d:IsA("TextLabel")) and parent and parent:IsA("GuiObject") and not parent:FindFirstChildWhichIsA("UIGridStyleLayout") then
				local size=d.AbsoluteSize
				local pos=d.AbsolutePosition-parent.AbsolutePosition
				d.AnchorPoint=Vector2.zero
				d.Size=UDim2.fromOffset(math.floor(size.X+.5),math.floor(size.Y+.5))
				d.Position=UDim2.fromOffset(math.floor(pos.X+.5),math.floor(pos.Y+.5))
			end
		end
	end)
end
-- Rebuilding keeps each list's scroll position, so trying on a piece low in a list
-- doesn't jump back to the top.
local scrollMemory={}
refreshLobby=function()
	local old=body:FindFirstChildWhichIsA("ScrollingFrame")
	if old then scrollMemory[old.Name]=old.CanvasPosition end
	body:ClearAllChildren()
	lobby()
	local new=body:FindFirstChildWhichIsA("ScrollingFrame")
	local at=new and scrollMemory[new.Name]
	if at then
		task.defer(function()
			game:GetService("RunService").Heartbeat:Wait()
			if new.Parent then new.CanvasPosition=at end
		end)
	end
	snapPixels()
end

-- Matches play in the 3D castle; this script keeps the lobby menus.
local Match3D=require(script.Parent:WaitForChild("Match3D"))
local Sfx=require(script.Parent:WaitForChild("Sfx"))
local match3d=nil
local lastProfile=nil
-- The invite reward's card, once: after any other card, and never over a panel, the runway
-- or the first-look cards. Closing it, or putting the circlet on, saves that she has seen it.
local giftShown=false
nextCard=function()
	local p=state.profile
	if giftShown or topCard or mode~="lobby" or not p or p.circlet~=1 or station or onRunway or choosing() then return end
	giftShown=true
	local small=onPhone()
	local blue=hex(C.gear.forgetmenot.color)
	local card=rounded(make("Frame",gui,{Name="GiftCard",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,-170),Size=UDim2.fromOffset(380,146),
		BackgroundColor3=color.plate,BorderSizePixel=0,ZIndex=30,Active=true}),16)
	make("UIStroke",card,{Color=blue,Thickness=3,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
	for _,l in ipairs({{"New tiara: Forget-Me-Not Circlet",10,18,color.gold,true,24},{"An invited friend cleared their first wave, so you each get one. Wear them together!",36,13,color.text,false,36}}) do
		local t=label(card,l[1],UDim2.new(1,-28,0,l[6]),UDim2.fromOffset(14,l[2]),l[3],l[4],l[5])
		t.TextWrapped=true
		t.ZIndex=31
	end
	topCard=card
	local function close()
		if topCard~=card then return end
		topCard,hideGift=nil,nil
		local t=TweenService:Create(card,TweenInfo.new(.3),{Position=UDim2.new(.5,0,0,-170)})
		t.Completed:Connect(function() card:Destroy() end)
		t:Play()
	end
	hideGift=function() giftShown=false; close() end
	local wear=button(card,"Put it on",UDim2.new(.5,-18,0,44),UDim2.fromOffset(12,88),function() send("look","forgetmenot","tiara"); close() end,true)
	local later=button(card,"Later",UDim2.new(.5,-18,0,44),UDim2.new(.5,6,0,88),function() send("seen","circlet"); close() end)
	wear.ZIndex,later.ZIndex=31,31
	TweenService:Create(card,TweenInfo.new(.45,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.new(.5,0,0,if small then 30 else 72)}):Play()
end
local function profileKey(p)
	if not p then return "loading" end
	local a={tostring(p.circlet),p.hero,tostring(p.stones),tostring(p.plans),tostring(p.best),tostring(p.endless),p.petOutfit or "",state.trying or ""}
	for _,key in ipairs(C.passOrder) do table.insert(a,tostring((state.passes or {})[key]==true)) end
	for _,slot in ipairs(C.slots) do table.insert(a,p.equip[slot]..":"..(p.looks[slot] or "")) end
	for _,id in ipairs(C.gearOrder) do
		local v=p.gear[id]
		if v then table.insert(a,id..v.level..(v.style or "")) end
	end
	for _,id in ipairs(C.nodeOrder) do if p.nodes[id] then table.insert(a,id) end end
	table.insert(a,(p.tint or "").."|"..table.concat(p.loadout or {},",").."|"..(p.pose or "").."|"..(p.hair or "").."|"..(p.hairColor or "").."|"..(p.pet or ""))
	for _,id in ipairs(C.petOrder) do table.insert(a,id..tostring(p.pets and p.pets[id] or 0)) end
	return table.concat(a,"/")
end
firstLook=require(script.Parent:WaitForChild("FirstLook")).start({gui=gui,color=color,make=make,rounded=rounded,label=label,
	pick=function(id) req:FireServer("firstLook",id) end,
	changed=function() showHud(); touchControls(); nextCard() end,
	idle=function() return mode=="lobby" and station==nil and not onRunway and fashion.phase~=nil and fashion.phase()=="idle" end})
draw=function(data)
	if not data then return end
	state=data
	message.Text=data.message or ""
	if data.match then
		if lobbyResize then lobbyResize:Disconnect(); lobbyResize=nil end
		mode="match"
		if hideGift then hideGift() end
		firstLook.close()
		root.Visible=false
		hud.Visible=false
		if station then station=nil; layoutRoot(); frameCamera(false) end
		if not match3d then match3d=Match3D.new(send) end
		match3d:render(data)
	else
		if match3d then match3d:destroy(); match3d=nil end
		local inRoom=data.profile~=nil
		if inRoom then Sfx.music("castle") end
		if inRoom and FirstVisit.showDaily(data,dailyShown) then
			dailyShown=data.daily.day
			showDaily(data.daily)
		end
		task.defer(nextCard)
		root.Visible=not inRoom or station~=nil
		if inRoom then firstLook.update(data,data.party or 0) end
		hud.Visible=inRoom and station==nil and not onRunway and not choosing()
		if data.profile then
			local p=data.profile
			-- Co-op: a battle others are fighting can be joined through the Mirror Portal.
			local party=data.party or 0
			hudHint.Text=if party>0 then string.format("%d princess%s defending the castle. Walk through the Mirror Portal to join %s.",party,if party==1 then " is" else "es are",if party==1 then "her" else "them") else lobbyHint
			hudHint.TextColor3=if party>0 then color.pink else color.muted
			phoneParty=if party>0 then string.format("%d princess%s in battle: join at the Mirror Portal",party,if party==1 then "" else "es") else nil
			phoneTitle=if p.best<1 then "Step on a glowing ring, or walk through the Mirror Portal to battle"
				else string.format("%d Stitchstones   •   %d Blueprints   •   Best wave: %d",p.stones,p.plans,math.max(p.best,p.endless or 0))
			wideTitle=string.format("Princess %s   •   %s   •   %d Stitchstones   •   %d Blueprints   •   %s",displayName,C.heroes[p.hero].name,p.stones,p.plans,
				"Best wave: "..math.max(p.best,p.endless or 0))
			paintTitle()
			local sale=false
			for _,key in ipairs(C.passOrder) do if forSale(key) then sale=true end end
			shortcut.shop.Visible=sale
		end
		local key=profileKey(data.profile)..tostring(data.busy)
		if mode~="lobby" or key~=lastProfile then
			mode="lobby"
			lastProfile=key
			refreshLobby()
			if not lobbyResize then
				local wasShort=isShort()
				local pending=false
				lobbyResize=root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
					if mode=="lobby" and not pending then
						pending=true
						task.delay(.15,function()
							pending=false
							wasShort=isShort()
							if mode=="lobby" then refreshLobby() end
						end)
					end
				end)
			end
		end
	end
end
-- Dressing Room displays: models with a "Spin" attribute turn and bob gently, and the
-- station rings pulse. Only while in the lobby; parts may stream in late, so the list
-- is gathered again whenever the room gains parts.
local RunService=game:GetService("RunService")
local spinners,rings,dirty={},{},true
task.spawn(function()
	local room=workspace:WaitForChild("MoonroseCastle"):WaitForChild("DressingRoom")
	room.DescendantAdded:Connect(function() dirty=true end)
	local portal=room:WaitForChild("PortalMirror")
	RunService.RenderStepped:Connect(function()
		if mode~="lobby" then return end
		-- She arrives just inside the Mirror Portal, so her camera starts behind its glass. Clear
		-- the glass from that side, or her first look at the hall is tinted pink.
		local behind=portal.CFrame:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position).Z>-.5
		portal.LocalTransparencyModifier=if behind then 1 else 0
		if dirty then
			dirty=false
			spinners,rings={},{}
			for _,d in ipairs(room:GetChildren()) do
				if d:IsA("Model") and d:GetAttribute("Spin") then
					local center=d:GetBoundingBox().Position
					local parts,rel={},{}
					for _,p in ipairs(d:GetDescendants()) do
						if p:IsA("BasePart") then table.insert(parts,p); table.insert(rel,CFrame.new(center):ToObjectSpace(p.CFrame)) end
					end
					table.insert(spinners,{center=center,parts=parts,rel=rel,speed=math.rad(d:GetAttribute("Spin")),seed=#spinners})
				elseif d:IsA("BasePart") and d:GetAttribute("Pulse") then
					for _,edge in ipairs(d:GetDescendants()) do if edge:IsA("UIStroke") then table.insert(rings,edge) end end
				end
			end
		end
		local t=os.clock()
		for _,s in ipairs(spinners) do
			local turn=CFrame.new(s.center+Vector3.new(0,math.sin(t*1.6+s.seed)*.12,0))*CFrame.Angles(0,t*s.speed,0)
			local cfs=table.create(#s.parts)
			for i,r in ipairs(s.rel) do cfs[i]=turn*r end
			workspace:BulkMoveTo(s.parts,cfs,Enum.BulkMoveMode.FireCFrameChanged)
		end
		local glow=(math.sin(t*2.4)+1)*.2
		for _,r in ipairs(rings) do r.Transparency=glow end
	end)
end)
fashion.start({gui=gui,onPhone=onPhone,color=color,make=make,rounded=rounded,label=label,remote=remotes:WaitForChild("Show"),
	inLobby=function() return mode=="lobby" and state.profile~=nil and not choosing() end,station=function() return station end,closeStation=closeStation,
	runway=function(on) if on~=onRunway then onRunway=on; showHud(); nextCard() end end,
	ask=function(action,id) req:FireServer(action,id) end,celebrate=function() Sfx.play("victory") end})
-- Pets can be cuddled while she is free in the Dressing Room.
task.spawn(Cuddles.start,{ask=function(action,id) req:FireServer(action,id) end,
	free=function() return mode=="lobby" and state.profile~=nil and station==nil and not onRunway and not choosing() and not topCard end})
local receivedEvent=false
event.OnClientEvent:Connect(function(data)
	receivedEvent=true
	draw(data)
end)
local ok,initial=pcall(function() return requestCurrent:InvokeServer() end)
if not receivedEvent then
	if ok and initial then draw(initial) else draw({busy=false,message="Couldn't reach the game server. Try again."}) end
end
