--!nonstrict
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local TweenService=game:GetService("TweenService")
local GuiService=game:GetService("GuiService")
local UIS=game:GetService("UserInputService")
local C=require(RS:WaitForChild("PrincessShared"):WaitForChild("Content"))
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
	if stroke then make("UIStroke",x,{Color=color.line,Thickness=1}) end
	return x
end
local function frame(parent,x,y,bg)
	return make("Frame",parent,{Size=x,Position=y,BackgroundColor3=bg or color.plate,BorderSizePixel=0})
end
local function label(parent,text,size,position,fs,ink,weight)
	return make("TextLabel",parent,{Size=size,Position=position,BackgroundTransparency=1,Text=text,
		Font=weight and Enum.Font.GothamBold or Enum.Font.Gotham,TextSize=fs,TextColor3=ink or color.text,TextWrapped=true})
end
local function button(parent,text,size,position,fn,primary)
	local b=rounded(make("TextButton",parent,{Size=size,Position=position,BorderSizePixel=0,Text=text,
		Font=Enum.Font.GothamBold,TextSize=13,TextColor3=primary and color.dark or color.text,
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
local body=frame(root,UDim2.new(1,-24,1,-102),UDim2.fromOffset(12,51),color.bg)
local message=label(root,"",UDim2.new(1,-20,0,42),UDim2.new(0,10,1,-44),13,color.warn)
local state={}
local mode=nil
local openTab="hero"
local selectedGear=nil
local selectedTower="archer"
local toolMode="place"
local confirmRetreat=false
local previewPad=nil
local inspectPad=nil
local refreshLobby, draw, renderMatch
local matchUI=nil
local function send(action,id,arg)
	if state.busy then return end
	req:FireServer(action,id,arg)
end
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
local function dressDoll(parent,p)
	parent:ClearAllChildren()
	local tiaraId,gownId,shoeId,charmId=shownId(p,"tiara"),shownId(p,"dress"),shownId(p,"shoes"),shownId(p,"charm")
	local tiara,gown,shoes,charm=C.gear[tiaraId],C.gear[gownId],C.gear[shoeId],C.gear[charmId]
	local hair=hex(C.heroes[p.hero].color)
	swatch(parent,UDim2.fromScale(.54,.68),UDim2.fromScale(.23,.12),hair)
	local gownCol=gown and hex(gown.color) or color.card
	swatch(parent,UDim2.fromScale(.50,.36),UDim2.fromScale(.25,.45),gownCol,10)
	swatch(parent,UDim2.fromScale(.46,.39),UDim2.fromScale(.27,.43),gownCol,-12)
	if gown then
		-- Skirt trim & bodice accent distinguish each dress silhouette.
		local trim=gownCol:Lerp(color.text,if gownId=="starlight" or gownId=="moon" then .45 else .25)
		swatch(parent,UDim2.fromScale(.54,.075),UDim2.fromScale(.23,.74),trim)
		swatch(parent,UDim2.fromScale(.30,.12),UDim2.fromScale(.35,.46),trim)
	end
	swatch(parent,UDim2.fromScale(.35,.31),UDim2.fromScale(.325,.20),hex("FBD6CF"))
	swatch(parent,UDim2.fromScale(.06,.05),UDim2.fromScale(.41,.35),color.dark)
	swatch(parent,UDim2.fromScale(.06,.05),UDim2.fromScale(.55,.35),color.dark)
	if tiara then
		local tCol=hex(tiara.color)
		swatch(parent,UDim2.fromScale(.42,.09),UDim2.fromScale(.29,.14),tCol)
		if tiaraId=="frost" then
			swatch(parent,UDim2.fromScale(.17,.17),UDim2.fromScale(.415,.05),tCol:Lerp(color.text,.35),45)
			swatch(parent,UDim2.fromScale(.10,.10),UDim2.fromScale(.30,.085),tCol,45)
			swatch(parent,UDim2.fromScale(.10,.10),UDim2.fromScale(.60,.085),tCol,45)
		elseif tiaraId=="petal" then
			swatch(parent,UDim2.fromScale(.13,.13),UDim2.fromScale(.31,.085),tCol:Lerp(color.text,.2))
			swatch(parent,UDim2.fromScale(.14,.14),UDim2.fromScale(.43,.065),tCol)
			swatch(parent,UDim2.fromScale(.13,.13),UDim2.fromScale(.56,.085),tCol:Lerp(color.text,.2))
		else
			swatch(parent,UDim2.fromScale(.16,.16),UDim2.fromScale(.42,.062),tCol,45)
			swatch(parent,UDim2.fromScale(.09,.12),UDim2.fromScale(.31,.085),tCol,-20)
			swatch(parent,UDim2.fromScale(.09,.12),UDim2.fromScale(.60,.085),tCol,20)
		end
	end
	if charm then
		local cCol=hex(charm.color)
		swatch(parent,UDim2.fromScale(.14,.13),UDim2.fromScale(.43,.53),cCol,if charmId=="brooch" then 0 else 45)
		swatch(parent,UDim2.fromScale(.07,.065),UDim2.fromScale(.465,.56),cCol:Lerp(color.text,.55))
	end
	local shoeH=if shoeId=="boots" then .125 else .085
	local shoeY=if shoeId=="boots" then .795 else .83
	swatch(parent,UDim2.fromScale(.18,shoeH),UDim2.fromScale(.29,shoeY),shoes and hex(shoes.color) or color.dark)
	swatch(parent,UDim2.fromScale(.18,shoeH),UDim2.fromScale(.52,shoeY),shoes and hex(shoes.color) or color.dark)
end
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
	title.TextSize=if short then 16 else 21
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
		label(body,state.message or "Opening the wardrobe…",UDim2.new(1,-20,.35,0),UDim2.fromOffset(10,20),17,color.muted)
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
	local doll=frame(header,if short then UDim2.fromOffset(44,52) else UDim2.fromOffset(62,72),UDim2.fromOffset(6,3),color.plate)
	dressDoll(doll,p)
	local hX=if short then 58 else 75
	local h=label(header,p.hero.."  •  Wardrobe",UDim2.new(1,-hX-8,0,if short then 22 else 32),UDim2.fromOffset(hX,if short then 3 else 4),if short then 15 else 17,color.pink,true)
	h.TextXAlignment=Enum.TextXAlignment.Left
	local stats=label(header,string.format("%d Stitchstones   |   %d Blueprints%sBest: %d / 6 waves",p.stones,p.plans,if short then "   |   " else "\n",p.best),UDim2.new(1,-hX-8,0,if short then 28 else 39),UDim2.fromOffset(hX,if short then 26 else 35),if short then 12 else 13,color.muted)
	stats.TextXAlignment=Enum.TextXAlignment.Left
	local tabs={{"hero","Princess"},{"gear","Wardrobe"},{"tree","Workshop"}}
	local defaultFocus
	for i,entry in ipairs(tabs) do
		local b=button(body,entry[2],UDim2.new(1/3,-5,0,tabH),UDim2.new((i-1)/3,2,0,headH+5),function()
			openTab=entry[1]; selectedGear=nil; refreshLobby()
		end,entry[1]==openTab)
		if entry[1]==openTab then defaultFocus=b end
	end
	local list=menuScroll(body,headH+tabH+11,playH+8)
	if openTab=="hero" then
		for _,id in ipairs(C.heroOrder) do
			local def=C.heroes[id]
			local r=row(list,116)
			copy(r,def.name,23,5,hex(def.color):Lerp(color.text,.48),true)
			copy(r,def.detail,41,28,color.muted)
			button(r,if id==p.hero then "Selected" else "Play as "..id,UDim2.new(1,-18,0,41),UDim2.fromOffset(9,71),
				function() if id~=p.hero then send("hero",id) end end,id==p.hero)
		end
	elseif openTab=="gear" then
		if not selectedGear then
			local desc=row(list,50)
			copy(desc,"Equip a power, or wear an unlocked piece just for its look.",40,4,color.muted)
			for _,slot in ipairs(C.slots) do
				local r=row(list,58)
				local id=p.equip[slot]
				local spec=C.gear[id]
				local item=p.gear[id]
				local lookSpec=p.looks[slot] and C.gear[p.looks[slot]] or nil
				local name=if spec then spec.name else "Empty"
				if item then
					local styleTag=if item.style then " • "..(if slot=="tiara" then (if item.style=="reach" then "Wider" else "Quick") else (if item.style=="reach" then "Reach" else "Focus")) else ""
					name..=" (L"..item.level..styleTag..")"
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
			for _,id in ipairs(C.gearOrder) do
				local def=C.gear[id]
				if def.slot==slot then
					local owned=unlock(p,id)
					local item=p.gear[id]
					local lv=item and item.level or 0
					local canLevel=item and lv<3
					local r=row(list,if item then 242 else (if owned then 125 else 99))
					copy(r,def.name.."  •  "..(if def.power then "Power" else "Cosmetic")..(if item then " L"..lv else ""),25,4,hex(def.color):Lerp(color.text,.32),true)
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
									button(r,text..(if canLevel then " · 5 stones" else (if item.style==style then " ✓" else "")),UDim2.new(.5,-12,0,45),UDim2.new((index-1)*.5,8,0,186),
									function()
										if canLevel then send("level",id,style)
										elseif item.style~=style then send("style",id,style) end
									end,(if canLevel then p.stones>=5 else item.style==style))
								end
							end
						end
					else copy(r,"Locked in the Royal Workshop",22,74,color.gold,true) end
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
			local caption=if owned then "Unlocked" elseif need then "Requires "..C.tree[node.need].name else "Unlock  •  "..node.cost.." Blueprints"
			button(r,caption,UDim2.new(1,-16,0,44),UDim2.fromOffset(8,74),function()
				if not owned and not need then send("buy",id) end
			end,not owned and not need and p.plans>=node.cost)
		end
	end
	button(body,"Defend Moonrose Castle",UDim2.new(1,0,0,playH),UDim2.new(0,0,1,-playH-3),function() send("begin") end,true)
	focus(defaultFocus)
end
refreshLobby=function()
	body:ClearAllChildren()
	lobby()
end
local function px(pos) return .075+pos*.85 end
local function py(lane,pos)
	local base=if lane==1 then .39 else .68
	return base+(.535-base)*math.clamp((pos-.83)/.17,0,1)
end
local function updatePost(p)
	local ui=matchUI
	local lane,pos=C.pad(p)
	ui.doll.Position=UDim2.fromScale(px(pos),py(lane,pos)+(if lane==1 then .105 else -.105))
end
local function drawRoad()
	local ui=matchUI
	if not ui or not ui.board.Parent then return end
	for _,v in ipairs(ui.roads) do v.line:Destroy() end
	table.clear(ui.roads)
	local w,h=ui.board.AbsoluteSize.X,ui.board.AbsoluteSize.Y
	if w<=0 or h<=0 then return end
	local function segment(lane,u,v)
		local ax,ay,bx,by=px(u)*w,py(lane,u)*h,px(v)*w,py(lane,v)*h
		local dx,dy=bx-ax,by-ay
		local span=math.sqrt(dx*dx+dy*dy)
		local line=frame(ui.board,UDim2.fromOffset(span+6,15),UDim2.fromOffset((ax+bx)/2,(ay+by)/2),hex("665075"))
		line.AnchorPoint=Vector2.new(.5,.5)
		line.Rotation=math.deg(math.atan2(dy,dx))
		line.ZIndex=1
		table.insert(ui.roads,{lane=lane,line=line})
	end
	for lane=1,2 do segment(lane,0,.83); segment(lane,.83,1) end
end
local function isTowerUnlocked(id)
	local t=C.towers[id]
	return t~=nil and (not t.unlock or (state.profile and state.profile.nodes[t.unlock]==true))
end
local function setMode(new,tower)
	confirmRetreat=false
	if tower then
		if not isTowerUnlocked(tower) then
			message.Text="Unlock Glass Guard in the Royal Workshop."
			return
		end
		selectedTower=tower
	end
	if new=="cast" and toolMode=="cast" and state.match then
		send("cast",state.match.post)
		return
	end
	toolMode=new
	previewPad=nil
	inspectPad=nil
	renderMatch()
end
local function setupMatch()
	confirmRetreat=false
	previewPad=nil
	inspectPad=nil
	toolMode="place"
	selectedTower="archer"
	local hud=rounded(frame(body,UDim2.new(1,0,0,54),UDim2.new(),color.plate),10)
	local head=label(hud,"",UDim2.new(1,-12,1,0),UDim2.fromOffset(6,0),17,color.gold,true)
	local board=rounded(frame(body,UDim2.new(1,0,1,-188),UDim2.fromOffset(0,60),hex("211F3A")),13,true)
	board.ClipsDescendants=true
	local note=label(board,"",UDim2.new(1,-12,0,46),UDim2.fromOffset(6,1),13,color.text,true)
	note.ZIndex=3
	local bossBar=rounded(frame(board,UDim2.new(.64,0,0,18),UDim2.new(.18,0,0,38),hex("322347")),6,true)
	bossBar.Visible=false
	bossBar.ZIndex=4
	local bossFill=rounded(frame(bossBar,UDim2.fromScale(1,1),UDim2.new(),hex("F09EEF")),6)
	bossFill.ZIndex=4
	local bossText=label(bossBar,"",UDim2.fromScale(1,1),UDim2.new(),11,color.dark,true)
	bossText.ZIndex=5
	local upperTag=label(board,"UPPER",UDim2.fromOffset(48,16),UDim2.fromScale(.055,.30),10,color.muted,true)
	upperTag.AnchorPoint=Vector2.new(.5,.5)
	upperTag.ZIndex=2
	local lowerTag=label(board,"LOWER",UDim2.fromOffset(48,16),UDim2.fromScale(.055,.77),10,color.muted,true)
	lowerTag.AnchorPoint=Vector2.new(.5,.5)
	lowerTag.ZIndex=2
	local gate=label(board,"GATE",UDim2.fromOffset(45,30),UDim2.fromScale(.927,.535),11,color.text,true)
	rounded(gate,6,true)
	gate.BackgroundTransparency=0
	gate.BackgroundColor3=hex("4B3E63")
	gate.AnchorPoint=Vector2.new(.5,.5)
	gate.ZIndex=3
	local gateBg=rounded(frame(gate,UDim2.new(1,-6,0,4),UDim2.new(0,3,1,-5),color.dark),2)
	gateBg.ZIndex=4
	local gateFill=rounded(frame(gateBg,UDim2.fromScale(1,1),UDim2.new(),color.green),2)
	gateFill.ZIndex=4
	local area=rounded(frame(board,UDim2.new(.2,0,0,22),UDim2.new(),hex("7E5AA3")),5)
	area.BackgroundTransparency=.42
	area.Visible=false
	area.AnchorPoint=Vector2.new(.5,.5)
	area.ZIndex=2
	local doll=frame(board,UDim2.fromOffset(37,45),UDim2.new(),color.bg)
	doll.BackgroundTransparency=1
	doll.AnchorPoint=Vector2.new(.5,.5)
	doll.ZIndex=4
	local pads={}
	local padStrokes={}
	for i=1,C.padCount do
		local lane,pos=C.pad(i)
		local b=button(board,"+",UDim2.fromOffset(46,44),UDim2.fromScale(px(pos),py(lane,pos)+(if lane==1 then -.14 else .14)),function()
			confirmRetreat=false
			local m=state.match
			local hasTower=m and m.towers[tostring(i)]~=nil
			if toolMode=="move" then send("move",i)
			elseif toolMode=="cast" then send("cast",i)
			elseif hasTower then
				previewPad=nil
				inspectPad=if inspectPad==i then nil else i
				renderMatch()
			elseif previewPad==i then send("place",i,selectedTower)
			else
				inspectPad=nil
				previewPad=i
				renderMatch()
			end
		end,false)
		b.AnchorPoint=Vector2.new(.5,.5)
		b.ZIndex=3
		pads[i]=b
		padStrokes[i]=b:FindFirstChildOfClass("UIStroke")
	end
	for i,b in ipairs(pads) do
		local lane=C.pad(i)
		local count=#C.padPositions
		local col=(i-1)%count+1
		if col>1 then b.NextSelectionLeft=pads[i-1] end
		if col<count then b.NextSelectionRight=pads[i+1] end
		if lane==1 then b.NextSelectionDown=pads[i+count] else b.NextSelectionUp=pads[i-count] end
	end
	local controls=rounded(frame(body,UDim2.new(1,0,0,122),UDim2.new(0,0,1,-122),color.plate),10)
	local towers={}
	for i,id in ipairs(C.towerOrder) do
		towers[id]=button(controls,"",UDim2.new(.25,-6,0,45),UDim2.new((i-1)*.25,3,0,3),function() setMode("place",id) end,false)
	end
	local actions={}
	local caps={"Move","Tiara","Next wave","Retreat"}
	for i,cap in ipairs(caps) do
		actions[i]=button(controls,cap,UDim2.new(.25,-6,0,45),UDim2.new((i-1)*.25,3,0,52),function()
			if i==1 then setMode("move")
			elseif i==2 then setMode("cast")
			elseif i==3 then
				confirmRetreat=false
				if inspectPad and toolMode=="place" then send("upgrade",inspectPad)
				elseif previewPad and toolMode=="place" then send("place",previewPad,selectedTower)
				else send("wave") end
			else
				if inspectPad and toolMode=="place" then
					confirmRetreat=false
					send("sell",inspectPad)
				elseif confirmRetreat then send("retreat")
				else confirmRetreat=true; renderMatch() end
			end
		end,false)
	end
	local hint=label(controls,"",UDim2.new(1,-12,0,21),UDim2.fromOffset(6,98),11,color.muted)
	matchUI={hud=head,board=board,note=note,bossBar=bossBar,bossFill=bossFill,bossText=bossText,gateFill=gateFill,
		pads=pads,padStrokes=padStrokes,towers=towers,doll=doll,area=area,roads={},beams={},enemy={},actions=actions,hint=hint,controls=controls}
	board:GetPropertyChangedSignal("AbsoluteSize"):Connect(drawRoad)
	task.defer(drawRoad)
	local function resize()
		local short=isShort()
		root.BackgroundColor3=color.bg
		applyChrome(short)
		local sidebar=if short then math.clamp(math.floor(body.AbsoluteSize.X*.36),172,220) else 0
		hud.Size=if short then UDim2.new(1,-sidebar-7,0,32) else UDim2.new(1,0,0,54)
		head.TextSize=if short then 13 else 17
		board.Position=UDim2.fromOffset(0,if short then 36 else 60)
		board.Size=if short then UDim2.new(1,-sidebar-7,1,-36) else UDim2.new(1,0,1,-188)
		note.Size=UDim2.new(1,-12,0,if short then 29 else 46)
		note.TextSize=if short then 10 else 13
		bossBar.Position=UDim2.new(.18,0,0,if short then 26 else 40)
		controls.Size=if short then UDim2.new(0,sidebar,1,0) else UDim2.new(1,0,0,122)
		controls.Position=if short then UDim2.new(1,-sidebar,0,0) else UDim2.new(0,0,1,-122)
		for i,id in ipairs(C.towerOrder) do
			towers[id].Size=UDim2.new(if short then .5 else .25,-6,0,44)
			towers[id].Position=if short then UDim2.new((i-1)%2*.5,3,0,3+math.floor((i-1)/2)*46) else UDim2.new((i-1)*.25,3,0,3)
			actions[i].Size=towers[id].Size
			actions[i].Position=if short then UDim2.new((i-1)%2*.5,3,0,96+math.floor((i-1)/2)*46) else UDim2.new((i-1)*.25,3,0,52)
		end
		hint.Position=UDim2.fromOffset(6,if short then 187 else 98)
		hint.Visible=not short or controls.AbsoluteSize.Y>=210
		doll.Size=if short then UDim2.fromOffset(23,30) else UDim2.fromOffset(37,45)
		drawRoad()
	end
	matchUI.resize=root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	focus(pads[1])
end
renderMatch=function()
	local m=state.match
	if m and (m.phase=="won" or m.phase=="lost" or (previewPad and m.towers[tostring(previewPad)])) then previewPad=nil end
	if m and (m.phase=="won" or m.phase=="lost" or (inspectPad and not m.towers[tostring(inspectPad)])) then inspectPad=nil end
	local ui=matchUI
	if not m or not ui then return end
	local inspected=if inspectPad and toolMode=="place" then m.towers[tostring(inspectPad)] else nil
	title.Text="MOONROSE CASTLE"
	local leftText=if m.phase=="wave" and m.waveRemaining and m.waveRemaining>0 then string.format(" (%d left)",m.waveRemaining) else ""
	ui.hud.Text=string.format("Wave %d / 6%s   •   Gate %d / %d   •   %d crowns",math.max(1,m.wave),leftText,m.gate,m.maxGate,m.crowns)
	local gateRatio=math.clamp(m.gate/math.max(1,m.maxGate),0,1)
	ui.gateFill.Size=UDim2.fromScale(gateRatio,1)
	ui.gateFill.BackgroundColor3=if gateRatio>.5 then color.green elseif gateRatio>.25 then color.gold else color.warn
	if m.phase=="first" then ui.note.Text="Place a tower to start wave one."
	elseif m.alarm then ui.note.Text="MIRROR COPY  •  "..(if m.alarm.lane==1 then "upper" else "lower").." lane in "..m.alarm.seconds.."s"
	elseif m.phase=="build" then
		local bonusText=if m.lastWaveBonus and m.lastWaveBonus>0 then "  •  Mirror +"..m.lastWaveBonus.." crowns" else ""
		ui.note.Text=C.waves[m.wave+1].note.."  "..m.breakTime.."s"..bonusText
	else ui.note.Text=C.waves[m.wave].note end
	ui.note.TextColor3=if m.alarm then color.warn else color.text
	if m.boss and m.phase=="wave" then
		ui.bossBar.Visible=true
		local ratio=math.clamp(m.boss.hp/math.max(1,m.boss.maxHp),0,1)
		ui.bossFill.Size=UDim2.fromScale(ratio,1)
		ui.bossText.Text=string.format("MIRROR WITCH   %d / %d",math.ceil(m.boss.hp),m.boss.maxHp)
	else
		ui.bossBar.Visible=false
	end
	for _,r in ipairs(ui.roads) do
		r.line.BackgroundColor3=if m.alarm and m.alarm.lane==r.lane then hex("9E587D") else hex("665075")
	end
	for id,x in pairs(ui.towers) do
		local t=C.towers[id]
		local unlocked=isTowerUnlocked(id)
		local canAfford=unlocked and m.crowns>=t.cost
		local selected=toolMode=="place" and not inspected and selectedTower==id
		x.Text=t.name.."\n"..(if not unlocked then "LOCKED" else t.cost.." crowns")
		x.BackgroundColor3=if selected then color.pink else color.card
		x.TextColor3=if selected then color.dark elseif canAfford then color.text else color.muted
	end
	local equipped=state.profile.equip.tiara
	local tiara=C.gear[equipped]
	ui.actions[1].Text=if m.move>0 then "Move\n"..math.ceil(m.move).."s" else "Move"
	ui.actions[2].Text=if not tiara or not tiara.power then "No power" elseif m.cast>0 then "Tiara\n"..math.ceil(m.cast).."s" elseif toolMode=="cast" then "Cast\nnow" else "Tiara"
	if inspected then
		local spec=C.towers[inspected.kind]
		local isMax=(inspected.tier or 1)>=2
		local canUpgrade=not isMax and m.crowns>=spec.upgradeCost
		ui.actions[3].Text=if isMax then "Max tier" else "Upgrade\n"..spec.upgradeCost.." cr"
		ui.actions[3].BackgroundColor3=if canUpgrade then color.gold else color.card
		ui.actions[3].TextColor3=if canUpgrade then color.dark else color.muted
		ui.actions[4].Text="Sell\n+"..C.sellRefund(inspected.kind,inspected.tier).." cr"
		ui.actions[4].BackgroundColor3=color.warn
		ui.actions[4].TextColor3=color.dark
	else
		ui.actions[3].Text=if previewPad then "Place\n"..C.towers[selectedTower].cost elseif m.phase=="build" then "Next wave\n"..m.breakTime.."s" else "Next wave"
		ui.actions[3].BackgroundColor3=if previewPad or m.phase=="build" then color.pink else color.card
		ui.actions[3].TextColor3=if previewPad or m.phase=="build" then color.dark else color.text
		ui.actions[4].Text=if confirmRetreat then "Confirm\nretreat" else "Retreat"
		ui.actions[4].BackgroundColor3=if confirmRetreat then color.warn else color.card
		ui.actions[4].TextColor3=if confirmRetreat then color.dark else color.text
	end
	for i=1,2 do
		local selected=(i==1 and toolMode=="move") or (i==2 and toolMode=="cast")
		ui.actions[i].BackgroundColor3=if selected then color.pink else color.card
		ui.actions[i].TextColor3=if selected then color.dark else color.text
	end
	if inspected then
		local spec=C.towers[inspected.kind]
		ui.hint.Text=string.format("%s T%d  •  %s",spec.name,inspected.tier or 1,if (inspected.tier or 1)<2 then spec.tier2.note else "Max tier. Tap Sell to reposition.")
	else
		ui.hint.Text=if toolMode=="cast" then "Tap your royal post or Cast now to trigger your tiara."
			elseif toolMode=="move" then "Tap a post to move your princess there."
			elseif previewPad then "Lane "..C.pad(previewPad).."  •  Tap again or Place. "..C.towers[selectedTower].text
			else C.towers[selectedTower].text
	end
	local plPost,ppPost=C.pad(m.post)
	for i,b in ipairs(ui.pads) do
		local t=m.towers[tostring(i)]
		local isPost=(i==m.post)
		local isLinger=(m.lingerPost==i)
		local laneI,posI=C.pad(i)
		local isBootsBoost=m.bootsSettled and (isPost or (m.bootsReach and laneI==plPost and math.abs(posI-ppPost)<=.24))
		if t then
			local spec=C.towers[t.kind]
			local tierTag=if (t.tier or 1)>=2 then " T2" else ""
			b.Text=spec.name:gsub(" ","\n")..tierTag..(if isBootsBoost then " ★" else "")
			b.TextSize=10
			b.BackgroundColor3=if t.flash then color.text else hex(spec.color)
			b.TextColor3=color.dark
		else
			b.Text=if (toolMode=="move" or toolMode=="cast") and isPost then "Here" else "+"
			b.TextSize=if b.Text=="+" then 20 else 12
			b.BackgroundColor3=if previewPad==i then hex("B774A6") elseif isPost then hex("674D83") else color.card
			b.TextColor3=color.text
		end
		local stroke=ui.padStrokes[i]
		if stroke then
			if inspectPad==i or previewPad==i then
				stroke.Color=color.gold
				stroke.Thickness=2.5
			elseif isPost then
				stroke.Color=if toolMode=="cast" then color.gold else color.pink
				stroke.Thickness=2.5
			elseif isLinger then
				stroke.Color=hex("B59CF0")
				stroke.Thickness=2
			elseif t and (t.tier or 1)>=2 then
				stroke.Color=color.gold
				stroke.Thickness=1.5
			else
				stroke.Color=color.line
				stroke.Thickness=1
			end
		end
		-- The princess's own post is always a usable absolute target, even occupied.
		b.BorderSizePixel=0
	end
	if not ui.doll:FindFirstChildWhichIsA("Frame") then dressDoll(ui.doll,state.profile) end
	updatePost(m.post)
	local areaPad=if m.pulse and m.pulsePost then m.pulsePost elseif inspected then inspectPad elseif previewPad and not m.pulse then previewPad else m.post
	local pl,pp=C.pad(areaPad)
	ui.area.Visible=toolMode=="cast" or m.pulse~=nil or previewPad~=nil or inspected~=nil
	local coverage=if m.pulse or toolMode=="cast" then m.radius elseif inspected then C.towerStats(inspected.kind,inspected.tier).range else C.towers[selectedTower].range
	ui.area.Position=UDim2.fromScale(px(pp),py(pl,pp))
	ui.area.Size=UDim2.new(coverage*1.70,0,0,23)
	ui.area.BackgroundColor3=if m.pulse=="frost" then hex("91E6FF") elseif m.pulse=="thorn" then hex("A1D888") elseif inspected then color.gold else hex("9173A8")
	local alive={}
	local enemyById={}
	for _,e in ipairs(m.enemies) do
		alive[e.id]=true
		enemyById[e.id]=e
		local token=ui.enemy[e.id]
		local def=C.enemy[e.kind]
		local dst=UDim2.fromScale(px(e.pos),py(e.lane,e.pos))
		if not token then
			local s=if e.kind=="witch" then 31 else 23
			local x=rounded(frame(ui.board,UDim2.fromOffset(s,s),dst,hex(def.color)),7)
			x.AnchorPoint=Vector2.new(.5,.5)
			x.ZIndex=5
			local health=rounded(frame(x,UDim2.new(1,0,0,4),UDim2.new(0,0,1,0),color.green),2)
			health.ZIndex=5
			local symbol=label(x,"",UDim2.fromScale(1,1),UDim2.new(),12,color.dark,true)
			symbol.ZIndex=6
			token={body=x,health=health,symbol=symbol}
			ui.enemy[e.id]=token
		end
		local statusColor=if e.status=="root" then hex("A1E591") elseif e.status=="frost" then hex("8FE4ED") elseif e.status=="slow" then hex("B7E5D0") else hex(def.color)
		token.body.BackgroundColor3=if e.flash then color.text else statusColor
		token.body.Rotation=if e.kind=="witch" then 45 elseif e.kind=="armor" then 12 else 0
		token.symbol.Rotation=-token.body.Rotation
		token.symbol.Text=({runner="R",armor="A",shade="S",witch="W",echo="E"})[e.kind] or ""
		token.health.Size=UDim2.new(math.clamp(e.hp,0,1),0,0,4)
		if token.tween then token.tween:Cancel() end
		token.tween=TweenService:Create(token.body,TweenInfo.new(.16,Enum.EasingStyle.Linear),{Position=dst})
		token.tween:Play()
	end
	for id,token in pairs(ui.enemy) do
		if not alive[id] then
			if token.tween then token.tween:Cancel() end
			token.body:Destroy()
			ui.enemy[id]=nil
		end
	end
	for _,beam in ipairs(ui.beams) do beam:Destroy() end
	table.clear(ui.beams)
	local bw,bh=ui.board.AbsoluteSize.X,ui.board.AbsoluteSize.Y
	if bw>0 and bh>0 then
		for padStr,t in pairs(m.towers) do
			if t.flash and t.target and enemyById[t.target] then
				local padNum=tonumber(padStr)
				local target=enemyById[t.target]
				if padNum then
					local tl,tp=C.pad(padNum)
					local ax,ay=px(tp)*bw,(py(tl,tp)+(if tl==1 then -.14 else .14))*bh
					local bx,by=px(target.pos)*bw,py(target.lane,target.pos)*bh
					local dx,dy=bx-ax,by-ay
					local span=math.sqrt(dx*dx+dy*dy)
					if span>4 then
						local width=(if t.kind=="mage" then 4 else 2)+(if (t.tier or 1)>=2 then 1 else 0)
						local beam=frame(ui.board,UDim2.fromOffset(span,width),UDim2.fromOffset((ax+bx)/2,(ay+by)/2),hex(C.towers[t.kind].color))
						beam.AnchorPoint=Vector2.new(.5,.5)
						beam.Rotation=math.deg(math.atan2(dy,dx))
						beam.BackgroundTransparency=.2
						beam.ZIndex=4
						table.insert(ui.beams,beam)
					end
				end
			end
		end
	end
	if m.phase=="lost" or m.phase=="won" then
		if not ui.result then
			local box=rounded(frame(ui.board,UDim2.new(.78,0,0,164),UDim2.fromScale(.5,.52),color.plate),14,true)
			box.AnchorPoint=Vector2.new(.5,.5)
			box.ZIndex=6
			local txt=label(box,if m.phase=="won" then "THE GATE HOLDS!" else "REGROUP IN THE WARDROBE",UDim2.new(1,-12,0,34),UDim2.fromOffset(6,6),16,color.pink,true)
			txt.ZIndex=7
			local detail=label(box,string.format("%d of 6 waves cleared  •  Gate %d / %d",m.cleared,m.gate,m.maxGate),UDim2.new(1,-12,0,22),UDim2.fromOffset(6,40),13,color.muted)
			detail.ZIndex=7
			local rewardLine=label(box,"Saving progress…",UDim2.new(1,-16,0,42),UDim2.fromOffset(8,64),13,color.gold,true)
			rewardLine.ZIndex=7
			ui.rewardLine=rewardLine
			ui.result=button(box,"Saving…",UDim2.new(1,-22,0,43),UDim2.fromOffset(11,112),function()
				if state.rewarded or state.settleBlocked then send("return") end
			end,true)
			ui.result.ZIndex=7
		end
		local canReturn=state.rewarded or state.settleBlocked
		if ui.rewardLine then
			if state.lastReward then
				local r=state.lastReward
				local line=string.format("+%d Stitchstones",r.stones)
				if r.plans>0 then line..=string.format("   •   +%d Blueprints",r.plans) end
				if r.milestones and #r.milestones>0 then line..="\n"..table.concat(r.milestones,"  •  ") end
				ui.rewardLine.Text=line
				ui.rewardLine.TextColor3=color.gold
			elseif state.settleBlocked then
				ui.rewardLine.Text=state.message or "This run was replaced by a newer session."
				ui.rewardLine.TextColor3=color.warn
			else
				ui.rewardLine.Text="Saving progress…"
				ui.rewardLine.TextColor3=color.muted
			end
		end
		ui.result.Text=if canReturn then "Back to Wardrobe" else "Saving progress…"
		if canReturn and not ui.resultFocused then focus(ui.result); ui.resultFocused=true end
	end
end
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
	return table.concat(a,"/")
end
draw=function(data)
	if not data then return end
	state=data
	message.Text=data.message or ""
	if data.match then
		if lobbyResize then lobbyResize:Disconnect(); lobbyResize=nil end
		if mode~="match" then
			mode="match"
			body:ClearAllChildren()
			setupMatch()
		end
		renderMatch()
	else
		local key=profileKey(data.profile)..tostring(data.busy)
		if mode~="lobby" or key~=lastProfile then
			mode="lobby"
			lastProfile=key
			if matchUI and matchUI.resize then matchUI.resize:Disconnect() end
			matchUI=nil
			refreshLobby()
			if not lobbyResize then
				local wasShort=isShort()
				lobbyResize=root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
					if mode=="lobby" then
						local nowShort=isShort()
						if nowShort~=wasShort then
							wasShort=nowShort
							refreshLobby()
						end
					end
				end)
			end
		end
	end
end
UIS.InputBegan:Connect(function(input,consumed)
	if consumed or not state.match then return end
	local keys={[Enum.KeyCode.One]="archer",[Enum.KeyCode.Two]="hedge",[Enum.KeyCode.Three]="mage",[Enum.KeyCode.Four]="guard"}
	if keys[input.KeyCode] then setMode("place",keys[input.KeyCode])
	elseif input.KeyCode==Enum.KeyCode.M then setMode("move")
	elseif input.KeyCode==Enum.KeyCode.F then setMode("cast")
	elseif input.KeyCode==Enum.KeyCode.U and inspectPad then confirmRetreat=false; send("upgrade",inspectPad)
	elseif input.KeyCode==Enum.KeyCode.X and inspectPad then confirmRetreat=false; send("sell",inspectPad)
	elseif input.KeyCode==Enum.KeyCode.Escape then
		confirmRetreat=false; previewPad=nil; inspectPad=nil; renderMatch()
	elseif input.KeyCode==Enum.KeyCode.Space then
		confirmRetreat=false
		if toolMode=="cast" then send("cast",state.match.post)
		elseif inspectPad then send("upgrade",inspectPad)
		elseif previewPad then send("place",previewPad,selectedTower)
		elseif state.match.phase=="build" then send("wave") end end
end)
local receivedEvent=false
event.OnClientEvent:Connect(function(data)
	receivedEvent=true
	draw(data)
end)
local ok,initial=pcall(function() return requestCurrent:InvokeServer() end)
if not receivedEvent then
	if ok and initial then draw(initial) else draw({busy=false,message="Couldn’t connect. Try the wardrobe again."}) end
end
