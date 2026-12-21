--!nonstrict
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local GuiService=game:GetService("GuiService")
local UIS=game:GetService("UserInputService")
local C=require(RS:WaitForChild("PrincessShared"):WaitForChild("Content"))
local Theme=require(RS:WaitForChild("PrincessShared"):WaitForChild("Theme"))
require(script.Parent:WaitForChild("PoseDriver"))
local remotes=RS:WaitForChild("PrincessRemotes")
local req=remotes:WaitForChild("Request")
local event=remotes:WaitForChild("Update")
local requestCurrent=remotes:WaitForChild("Current")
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
local function centreHud() hud.Position=UDim2.fromOffset(math.floor((gui.AbsoluteSize.X-660)/2),6) end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(centreHud)
centreHud()
hud.BackgroundTransparency=.12
hud.Visible=false
local hudTitle=label(hud,"",UDim2.new(1,-16,0,26),UDim2.fromOffset(8,4),16,color.pink,true)
local lobbyHint="Step on a glowing ring to try things on. Walk through the Mirror Portal to defend the castle."
local hudHint=label(hud,lobbyHint,UDim2.new(1,-16,0,22),UDim2.fromOffset(8,30),12,color.muted)
local station=nil
local state={}
local mode=nil
local openTab="hero"
local selectedGear=nil
local refreshLobby, draw
local function send(action,id,arg)
	if state.busy then return end
	req:FireServer(action,id,arg)
end
local function layoutRoot()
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
-- (so a gown rack or dress form never sits between the camera and her).
local stationPos=nil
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
		end
		away=if away.Magnitude>.01 then away.Unit else Vector3.new(1,0,0)
		rootPart.CFrame=CFrame.lookAt(rootPart.Position,rootPart.Position+away)
		local right=(-away):Cross(Vector3.yAxis)
		local eye=rootPart.Position+away*10.5+Vector3.new(0,1.8,0)
		local focus=rootPart.Position+Vector3.new(0,.5,0)+right*2.3
		TweenService:Create(cam,TweenInfo.new(.5,Enum.EasingStyle.Sine),{CFrame=CFrame.lookAt(eye,focus)}):Play()
	else
		cam.CameraType=Enum.CameraType.Custom
		local hum=char and char:FindFirstChildOfClass("Humanoid")
		if hum then cam.CameraSubject=hum end
	end
end
local function openStation(key)
	if key=="begin" then send("begin"); return end
	station=key
	if key=="hero" or key=="tree" or key=="towers" or key=="pose" then openTab=key; selectedGear=nil else openTab="gear"; selectedGear=key end
	layoutRoot()
	refreshLobby()
	root.Visible=true
	hud.Visible=false
	frameCamera(true)
end
local function closeStation()
	station=nil
	layoutRoot()
	root.Visible=false
	hud.Visible=true
	frameCamera(false)
end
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
UIS.InputBegan:Connect(function(input,processed)
	if station and (input.KeyCode==Enum.KeyCode.Backspace or input.KeyCode==Enum.KeyCode.ButtonB) and not UIS:GetFocusedTextBox() then closeStation() end
end)
game:GetService("RunService").Heartbeat:Connect(function()
	closeButton.Visible=station~=nil and root.Visible
	if station then
		closeButton.Position=UDim2.new(1,-14,0,12)
		local char=Players.LocalPlayer.Character
		local rootPart=char and char:FindFirstChild("HumanoidRootPart")
		if rootPart and stationPos and ((rootPart.Position-stationPos)*Vector3.new(1,0,1)).Magnitude>16 then closeStation() end
	end
end)
local function unlock(p,id)
	local spec=C.gear[id]
	return not spec.unlock or p.nodes[spec.unlock]==true
end
local function shownId(p,slot)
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
local lobbyResize=nil
local function isShort()
	return root.AbsoluteSize.Y<400 and root.AbsoluteSize.X>440
end
local function applyChrome(short)
	title.Size=UDim2.new(1,-28,0,if short then 25 else 42)
	title.TextSize=if short then 20 else 26
	body.Position=UDim2.fromOffset(12,if short then 31 else 51)
	body.Size=UDim2.new(1,-24,1,if short then -61 else -102)
	message.Size=UDim2.new(1,-20,0,if short then 28 else 42)
	message.Position=UDim2.new(0,10,1,if short then -29 else -44)
end
local function lobby()
	local p=state.profile
	local short=isShort()
	applyChrome(short)
	if not p then
		label(body,state.message or "Loading your wardrobe…",UDim2.new(1,-20,.35,0),UDim2.fromOffset(10,20),17,color.muted)
		if not state.busy then
			local retry=button(body,"Try again",UDim2.new(.56,0,0,48),UDim2.fromScale(.22,.6),function() send("load") end,true)
			focus(retry)
		end
		return
	end
	title.Text="PRINCESS POWER TD"
	local headH=if short then 58 else 82
	local tabH=if short then 34 else 42
	local playH=if short then 38 else 47
	local header=rounded(frame(body,UDim2.new(1,0,0,headH),UDim2.new(),color.plate),12)
	local face=rounded(make("ImageLabel",header,{Size=if short then UDim2.fromOffset(48,48) else UDim2.fromOffset(66,66),Position=UDim2.fromOffset(6,if short then 5 else 8),
		BackgroundColor3=color.card,BorderSizePixel=0,Image=headshot}),40)
	make("UIStroke",face,{Color=hex(C.heroes[p.hero].color):Lerp(color.gold,.5),Thickness=2})
	local hX=if short then 62 else 80
	local h=label(header,displayName.."  •  "..C.heroes[p.hero].name,UDim2.new(1,-hX-8,0,if short then 22 else 32),UDim2.fromOffset(hX,if short then 3 else 4),if short then 15 else 17,color.pink,true)
	h.TextXAlignment=Enum.TextXAlignment.Left
	local stats=label(header,string.format("%d Stitchstones   |   %d Blueprints%sBest run: %d of %d waves",p.stones,p.plans,if short then "   |   " else "\n",p.best,#C.waves),UDim2.new(1,-hX-8,0,if short then 28 else 39),UDim2.fromOffset(hX,if short then 26 else 35),if short then 12 else 13,color.muted)
	stats.TextXAlignment=Enum.TextXAlignment.Left
	local tabs={{"hero","Crown"},{"gear","Wardrobe"},{"pose","Poses"},{"towers","Towers"},{"tree","Workshop"}}
	local defaultFocus
	-- Tabs are sized in whole pixels so their text renders crisply.
	local tabW=math.floor((body.AbsoluteSize.X-4-(#tabs-1)*5)/#tabs)
	for i,entry in ipairs(tabs) do
		local b=button(body,entry[2],UDim2.fromOffset(tabW,tabH),UDim2.fromOffset(2+(i-1)*(tabW+5),headH+5),function()
			openTab=entry[1]; selectedGear=nil; refreshLobby()
		end,entry[1]==openTab)
		if entry[1]==openTab then defaultFocus=b end
	end
	local list=menuScroll(body,headH+tabH+11,playH+8)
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
		-- Victory poses: struck when the gate holds; try them on the Royal Runway.
		local head=row(list,108)
		copy(head,"Victory pose  •  "..C.poses[p.pose].name,22,4,color.pink,true)
		copy(head,"You'll strike this pose when you win.",22,28,color.muted)
		button(head,"Try it now",UDim2.new(1,-16,0,42),UDim2.fromOffset(8,58),function() send("strike") end,true)
		for _,id in ipairs(C.poseOrder) do
			local def=C.poses[id]
			local open=def.best<=p.best
			local r=row(list,100)
			copy(r,def.name,22,4,if open then color.text else color.muted,true)
			copy(r,def.text,22,28,color.muted)
			if open then
				button(r,if p.pose==id then "Chosen" else "Choose",UDim2.new(1,-16,0,38),UDim2.fromOffset(8,56),function()
					if p.pose~=id then send("pose",id) end
				end,p.pose==id)
			else
				copy(r,string.format("Unlocks when you clear %d waves in one run. Your best: %d.",def.best,p.best),36,58,color.gold,true)
			end
		end
	elseif openTab=="gear" then
		if not selectedGear then
			local desc=row(list,50)
			copy(desc,"Equip an item to use its power. Wear it as a look to change only how you look.",40,4,color.muted)
			for _,slot in ipairs(C.slots) do
				local r=row(list,58)
				local id=p.equip[slot]
				local spec=C.gear[id]
				local item=p.gear[id]
				local lookSpec=p.looks[slot] and C.gear[p.looks[slot]] or nil
				local name=if spec then spec.name else "Empty"
				if item then
					local styleTag=if item.style then " • "..(if slot=="tiara" then (if item.style=="reach" then "Wider" else "Quick") else (if item.style=="reach" then "Reach" else "Focus")) else ""
					name..=" (Level "..item.level..styleTag..")"
				end
				if lookSpec then name..="  |  Look: "..lookSpec.name end
				button(r,slot:sub(1,1):upper()..slot:sub(2).."  •  "..name,UDim2.new(1,-12,0,48),UDim2.fromOffset(6,5),function()
					selectedGear=slot; refreshLobby()
				end,false)
			end
		else
			local slot=selectedGear
			local bar=row(list,57)
			button(bar,"Back",UDim2.new(.27,-8,0,45),UDim2.fromOffset(4,6),function() selectedGear=nil; refreshLobby() end,false)
			button(bar,"Unequip",UDim2.new(.34,-8,0,45),UDim2.new(.27,4,0,6),function()
				if p.equip[slot]~="none" then send("equip","none",slot) end
			end,false)
			button(bar,"Clear look",UDim2.new(.39,-8,0,45),UDim2.new(.61,4,0,6),function()
				if p.looks[slot] then send("look","none",slot) end
			end,false)
			if slot=="dress" then
				-- Gown colour palettes: appearance only.
				local pal=row(list,92)
				copy(pal,"Gown color  •  "..(if p.tint then C.palettes[p.tint].name else "Original"),22,4,color.pink,true)
				local n=#C.paletteOrder+1
				for i=1,n do
					local id=C.paletteOrder[i]
					local palW=if pal.AbsoluteSize.X>10 then pal.AbsoluteSize.X else body.AbsoluteSize.X-14
					local cell=math.floor((palW-6)/n)
					local b=button(pal,if id then "" else "Original",UDim2.fromOffset(cell-6,40),UDim2.fromOffset(3+(i-1)*cell,38),function() send("tint",id or "none") end,false)
					if id then b.BackgroundColor3=hex(C.palettes[id].color) end
					local s=b:FindFirstChildOfClass("UIStroke")
					if s and p.tint==id then s.Color=color.gold; s.Thickness=3 end
				end
			end
			for _,id in ipairs(C.gearOrder) do
				local def=C.gear[id]
				if def.slot==slot then
					local owned=unlock(p,id)
					local item=p.gear[id]
					local lv=item and item.level or 0
					local canLevel=item and lv<3
					local r=row(list,if item then 242 else (if owned then 125 else 99))
					copy(r,def.name.."  •  "..(if def.power then "Power" else "Look only")..(if item then "  •  Level "..lv else ""),25,4,hex(def.color):Lerp(color.text,.32),true)
					copy(r,def.text,39,32,color.muted)
					if owned then
						button(r,if p.equip[slot]==id then "Equipped" else "Equip",UDim2.new(.5,-12,0,44),UDim2.fromOffset(8,73),function()
							if p.equip[slot]~=id then send("equip",id,slot) end
						end,p.equip[slot]==id)
						button(r,if p.looks[slot]==id then "Wearing as look" else "Wear as look",UDim2.new(.5,-12,0,44),UDim2.new(.5,4,0,73),function()
							send("look",if p.looks[slot]==id then "none" else id,slot)
						end,p.looks[slot]==id)
						if item then
							local nextText=if lv==1 then def.next else def.third
							copy(r,nextText,56,122,color.muted)
							if lv==1 then
								button(r,"Level up  •  3 Stitchstones",UDim2.new(1,-16,0,45),UDim2.fromOffset(8,186),function() send("level",id) end,p.stones>=3)
							else
								for index,style in ipairs({"reach","focus"}) do
									local text=if def.slot=="tiara" then (if style=="reach" then "Wider cast" else "Quick cast") else (if style=="reach" then "Reach" else "Focus")
									button(r,text..(if canLevel then "  •  5 Stitchstones" else (if item.style==style then "  ✓" else "")),UDim2.new(.5,-12,0,45),UDim2.new((index-1)*.5,8,0,186),
									function()
										if canLevel then send("level",id,style)
										elseif item.style~=style then send("style",id,style) end
									end,(if canLevel then p.stones>=5 else item.style==style))
								end
							end
						end
					else copy(r,"Unlock it at the Royal Workshop.",22,74,color.gold,true) end
				end
			end
		end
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
			if (d:IsA("TextButton") or d:IsA("TextLabel")) and parent and parent:IsA("GuiObject") and not parent:FindFirstChildOfClass("UIListLayout") then
				local size=d.AbsoluteSize
				local pos=d.AbsolutePosition-parent.AbsolutePosition
				d.AnchorPoint=Vector2.zero
				d.Size=UDim2.fromOffset(math.floor(size.X+.5),math.floor(size.Y+.5))
				d.Position=UDim2.fromOffset(math.floor(pos.X+.5),math.floor(pos.Y+.5))
			end
		end
	end)
end
refreshLobby=function()
	body:ClearAllChildren()
	lobby()
	snapPixels()
end

-- Matches play in the 3D castle; this script keeps the lobby menus.
local Match3D=require(script.Parent:WaitForChild("Match3D"))
local Sfx=require(script.Parent:WaitForChild("Sfx"))
local match3d=nil
local lastProfile=nil
local function profileKey(p)
	if not p then return "loading" end
	local a={p.hero,tostring(p.stones),tostring(p.plans),tostring(p.best)}
	for _,slot in ipairs(C.slots) do table.insert(a,p.equip[slot]..":"..(p.looks[slot] or "")) end
	for _,id in ipairs(C.gearOrder) do
		local v=p.gear[id]
		if v then table.insert(a,id..v.level..(v.style or "")) end
	end
	for _,id in ipairs(C.nodeOrder) do if p.nodes[id] then table.insert(a,id) end end
	table.insert(a,(p.tint or "").."|"..table.concat(p.loadout or {},",").."|"..(p.pose or ""))
	return table.concat(a,"/")
end
draw=function(data)
	if not data then return end
	state=data
	message.Text=data.message or ""
	if data.match then
		if lobbyResize then lobbyResize:Disconnect(); lobbyResize=nil end
		mode="match"
		root.Visible=false
		hud.Visible=false
		if station then station=nil; layoutRoot(); frameCamera(false) end
		if not match3d then match3d=Match3D.new(send) end
		match3d:render(data)
	else
		if match3d then match3d:destroy(); match3d=nil end
		local inRoom=data.profile~=nil
		if inRoom then Sfx.music("castle") end
		root.Visible=not inRoom or station~=nil
		hud.Visible=inRoom and station==nil
		if data.profile then
			local p=data.profile
			-- Co-op: a battle others are fighting can be joined through the Mirror Portal.
			local party=data.party or 0
			hudHint.Text=if party>0 then string.format("%d princess%s defending the castle. Walk through the Mirror Portal to join %s.",party,if party==1 then " is" else "es are",if party==1 then "her" else "them") else lobbyHint
			hudHint.TextColor3=if party>0 then color.pink else color.muted
			hudTitle.Text=string.format("Princess %s   •   %s   •   %d Stitchstones   •   %d Blueprints   •   Best run: %d of %d waves",displayName,C.heroes[p.hero].name,p.stones,p.plans,p.best,#C.waves)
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
	RunService.RenderStepped:Connect(function()
		if mode~="lobby" then return end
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
				elseif d:IsA("BasePart") and d:GetAttribute("Pulse") then table.insert(rings,d) end
			end
		end
		local t=os.clock()
		for _,s in ipairs(spinners) do
			local turn=CFrame.new(s.center+Vector3.new(0,math.sin(t*1.6+s.seed)*.12,0))*CFrame.Angles(0,t*s.speed,0)
			local cfs=table.create(#s.parts)
			for i,r in ipairs(s.rel) do cfs[i]=turn*r end
			workspace:BulkMoveTo(s.parts,cfs,Enum.BulkMoveMode.FireCFrameChanged)
		end
		local glow=.35+(math.sin(t*2.4)+1)*.15
		for _,r in ipairs(rings) do r.Transparency=glow end
	end)
end)
local receivedEvent=false
event.OnClientEvent:Connect(function(data)
	receivedEvent=true
	draw(data)
end)
local ok,initial=pcall(function() return requestCurrent:InvokeServer() end)
if not receivedEvent then
	if ok and initial then draw(initial) else draw({busy=false,message="Couldn't reach the game server. Try again."}) end
end
