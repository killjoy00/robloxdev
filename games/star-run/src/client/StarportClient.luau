-- Player-local UI, animation and transition layer over the replicated walkable station.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Prompts=game:GetService("ProximityPromptService")
local UIS=game:GetService("UserInputService")
local GuiService=game:GetService("GuiService")
local Nav=require(script.Parent:WaitForChild("StarportNav"))
local Panels=require(script.Parent:WaitForChild("StarportCareer"))
local Gallery=require(script.Parent:WaitForChild("StarportGallery"))
local Career=require(RS:WaitForChild("Shared"):WaitForChild("Career"))
local shared=RS:WaitForChild("Shared")
local Layout=require(shared:WaitForChild("StarportLayout"))
local Typography=require(shared:WaitForChild("Typography"))
local Fit=require(shared:WaitForChild("ScreenFit"))
local Cinematics=require(shared:WaitForChild("StationCinematics"))
local Campaign=require(shared:WaitForChild("Campaign"))
local Meta=require(shared:WaitForChild("Meta"))
local Progression=require(shared:WaitForChild("Progression"))
local Choices=require(shared:WaitForChild("Choices"))
local Art=require(shared:WaitForChild("ShipArt"))
local Client={}
Client.__index=Client
local cyan=Color3.fromRGB(100,232,250)
local amber=Color3.fromRGB(255,198,104)
local mint=Color3.fromRGB(111,238,184)
local white=Color3.fromRGB(235,245,255)
local muted=Color3.fromRGB(176,201,221)
local dark=Color3.fromRGB(15,27,43)
local function new(class,parent,props)
    local o=Instance.new(class);for k,v in pairs(props) do o[k]=v end;o.Parent=parent;return o
end
local function rounded(o,c)
    new("UICorner",o,{CornerRadius=UDim.new(0,10)})
    new("UIStroke",o,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=c or cyan,Transparency=.48,Thickness=1})
end
local function text(parent,pos,size,t,color,max,font)
    local l=new("TextLabel",parent,{Position=pos,Size=size,Text=t,TextColor3=color or white,Font=font or Enum.Font.SourceSansBold,TextScaled=false,TextSize=max or 18,TextWrapped=true,BackgroundTransparency=1})
    return Typography.set(l,max or 18)
end
local function button(parent,pos,size,t,fn,color)
    local b=new("TextButton",parent,{Position=pos,Size=size,Text=t,TextColor3=color or white,Font=Enum.Font.SourceSansBold,TextScaled=false,TextSize=17,TextWrapped=true,BackgroundColor3=dark,BackgroundTransparency=0,BorderSizePixel=0})
    rounded(b,color);b.Activated:Connect(fn);return Typography.set(b,17)
end
local function frame(parent,pos,size)
    return new("Frame",parent,{Position=pos,Size=size,BackgroundTransparency=1,BorderSizePixel=0})
end
local function ready(s)
    return s and not s.loading and not s.busy and not s.blocked and not s.run
end
function Client.new(root,openExisting,send,settings,cue)
    local self=setmetatable({root=root,openExisting=openExisting,send=send,settings=settings,cue=cue,panel=false,clock=0,animations={},traffic={},simIndex=1,best=0,courseBest=nil,courseLast=nil},Client)
    -- Cover the station behind the top bar and notch insets during a flight.
    self.backdrop=new("ScreenGui",Players.LocalPlayer:WaitForChild("PlayerGui"),{Name="StarRunBackdrop",ResetOnSpawn=false,DisplayOrder=5,ScreenInsets=Enum.ScreenInsets.None,Enabled=false})
    new("Frame",self.backdrop,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(7,13,28),BorderSizePixel=0})
    -- Covers the menus while the save loads, so a new pilot's first sight is the fight.
    self.cover=new("ScreenGui",Players.LocalPlayer:WaitForChild("PlayerGui"),{Name="StarRunLoading",ResetOnSpawn=false,DisplayOrder=30,ScreenInsets=Enum.ScreenInsets.None})
    local sheet=new("Frame",Fit.attach(self.cover),{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(7,13,28),BorderSizePixel=0,Active=true})
    text(sheet,UDim2.new(.1,0,.5,-46),UDim2.new(.8,0,0,46),"Star/Run",cyan,38)
    text(sheet,UDim2.new(.1,0,.5,6),UDim2.new(.8,0,0,28),"Loading your ship...",white,18,Enum.Font.SourceSans)
    local gui=new("ScreenGui",Players.LocalPlayer:WaitForChild("PlayerGui"),{Name="StarportOneHUD",ResetOnSpawn=false,DisplayOrder=15,Enabled=false})
    self.gui=gui
    local canvas=Fit.attach(gui)
    self.hud=frame(canvas,UDim2.fromScale(0,0),UDim2.fromScale(1,1))
    -- The station's physical signage and launch action already provide context.
    -- Only show a small status chip when an exceptional state needs attention.
    self.status=text(self.hud,UDim2.fromOffset(0,12),UDim2.fromOffset(210,30),"Connecting...",white,14,Enum.Font.SourceSans)
    new("UISizeConstraint",self.status,{MaxSize=Vector2.new(210,30)})
    self.status.BackgroundColor3=dark;self.status.BackgroundTransparency=.08;self.status.TextWrapped=false
    self.status.TextTruncate=Enum.TextTruncate.AtEnd;self.status.Visible=false
    rounded(self.status,Color3.fromRGB(86,116,140))
    self.cores=text(self.hud,UDim2.new(.5,-194,0,44),UDim2.fromOffset(120,42),"CORES 0",white,16)
    self.cores.BackgroundColor3=dark;new("UICorner",self.cores,{CornerRadius=UDim.new(0,8)})
    self.mapButton=button(self.hud,UDim2.new(.5,-66,0,44),UDim2.fromOffset(132,42),"Directory",function() self:openCustom("map") end,white);Typography.set(self.mapButton,16)
    self.nextStep=button(self.hud,UDim2.new(.5,74,0,44),UDim2.fromOffset(120,42),"Upgrades",function()
        if not Layout.available(self.state) then return end
        local goal=Progression.starter(self.state.profile,Meta)
        self:catalog("upgrades",goal and goal.id)
    end,amber);Typography.set(self.nextStep,16,12);self.nextStep.Visible=false
    self.shop=button(self.hud,UDim2.new(.5,150,0,44),UDim2.fromOffset(64,42),"Shop",function() self:openCustom("shop") end,mint);Typography.set(self.shop,16,13);self.shop.Visible=false
    local function header()
        local w=Fit.width(self.hud)
        if w<=0 then return end
        if self.convoy then self.convoy.Position=UDim2.new(.5,math.clamp(w*.48,168,328)/2-54,1,-18) end
        local rects=Layout.hudHeader(w,Fit.height(self.hud))
        for key,control in pairs({status=self.status,cores=self.cores,directory=self.mapButton,upgrades=self.nextStep,shop=self.shop}) do
            local r=rects[key]
            control.Position=UDim2.fromOffset(r.x,r.y);control.Size=UDim2.fromOffset(r.w,r.h)
        end
        -- In the corner layout the count sits over bright ceiling lamps.
        self.cores.BackgroundTransparency=rects.cores.y>rects.directory.y and .2 or 1
    end
    Fit.changed(self.hud,header);header()
    self.quick=button(self.hud,UDim2.new(.5,0,1,-18),UDim2.new(.48,0,0,60),"START RUN",function() self:launchPrimary() end,Color3.fromRGB(9,31,43))
    self.quick.AnchorPoint=Vector2.new(.5,1);self.quick.BackgroundColor3=cyan;Typography.set(self.quick,19,15);self.quick.TextWrapped=false;self.quick.TextTruncate=Enum.TextTruncate.AtEnd
    new("UISizeConstraint",self.quick,{MinSize=Vector2.new(168,60),MaxSize=Vector2.new(328,60)})
    self.convoy=button(self.hud,UDim2.new(.5,0,1,-18),UDim2.fromOffset(116,60),"Convoy",function()
        self:openCustom("coop")
    end,mint)
    self.convoy.AnchorPoint=Vector2.new(0,1)
    Typography.set(self.convoy,17,13)
    self.tip=text(self.hud,UDim2.new(.5,0,1,-86),UDim2.new(.76,0,0,42),"",white,16,Enum.Font.SourceSans)
    self.tip.AnchorPoint=Vector2.new(.5,1);self.tip.BackgroundColor3=dark;self.tip.BackgroundTransparency=.05;self.tip.Visible=false
    new("UISizeConstraint",self.tip,{MaxSize=Vector2.new(510,42)});rounded(self.tip,Color3.fromRGB(86,116,140))
    self.courseHud=new("Frame",self.hud,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,1,-175),Size=UDim2.new(.55,0,0,70),BackgroundColor3=dark,BackgroundTransparency=.12,BorderSizePixel=0,Visible=false})
    new("UISizeConstraint",self.courseHud,{MaxSize=Vector2.new(420,70)});rounded(self.courseHud,Color3.fromRGB(180,149,255))
    self.courseTitle=text(self.courseHud,UDim2.fromScale(.03,.03),UDim2.fromScale(.94,.45),"GRAVITY HOP",Color3.fromRGB(180,149,255),19)
    self.courseStatus=text(self.courseHud,UDim2.fromScale(.03,.51),UDim2.fromScale(.94,.42),"",white,15)
    self.nav=Nav.new(canvas,self.hud,function(id) self:track(id) end,function() self:close() end)
    Panels.attach(self)
    self.back=button(canvas,UDim2.new(0,14,1,-62),UDim2.fromOffset(146,48),"BACK TO PORT",function() self:close() end,white)
    self.back.Visible=false
    self.modal=new("Frame",canvas,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.50),Size=UDim2.fromScale(.94,.90),BackgroundColor3=dark,BorderSizePixel=0,Visible=false})
    new("UISizeConstraint",self.modal,{MaxSize=Vector2.new(660,630)});rounded(self.modal,Color3.fromRGB(111,150,170))
    self.modalTitle=text(self.modal,UDim2.fromOffset(18,10),UDim2.new(1,-88,0,54),"",white,22);self.modalTitle.TextXAlignment=Enum.TextXAlignment.Left
    button(self.modal,UDim2.new(1,-60,0,12),UDim2.fromOffset(44,44),"X",function() self:close() end,white)
    self.bodyScroll=new("ScrollingFrame",self.modal,{Position=UDim2.fromOffset(18,72),Size=UDim2.new(1,-36,1,-250),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,ScrollBarImageColor3=muted,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y,ClipsDescendants=true})
    self.body=text(self.bodyScroll,UDim2.fromOffset(0,0),UDim2.new(1,-12,0,0),"",white,18,Enum.Font.SourceSans)
    self.body.AutomaticSize=Enum.AutomaticSize.Y;self.body.TextXAlignment=Enum.TextXAlignment.Left;self.body.TextYAlignment=Enum.TextYAlignment.Top
    Typography.fixed(self.body,16)
    self.buttons={}
    for i=1,3 do
        local b=button(self.modal,UDim2.new(0,18,1,-(4-i)*56-10),UDim2.new(1,-36,0,48),"",function() local f=self.handlers and self.handlers[i];if f then f() end end,white)
        self.buttons[i]=b
    end
    self.grid=Gallery.new(self.modal)
    self.streak=new("Frame",self.modal,{Name="Streak",Position=UDim2.fromOffset(18,70),Size=UDim2.new(1,-36,0,58),BackgroundTransparency=1,Visible=false})
    self.streakCells={}
    for i=1,7 do
        local cell=new("Frame",self.streak,{Position=UDim2.new((i-1)/7,2,0,1),Size=UDim2.new(1/7,-4,1,-2),BackgroundColor3=Color3.fromRGB(31,49,69),BorderSizePixel=0})
        rounded(cell,Color3.fromRGB(86,116,140))
        self.streakCells[i]={frame=cell,stroke=cell:FindFirstChildOfClass("UIStroke"),day=text(cell,UDim2.fromScale(0,.05),UDim2.fromScale(1,.42),"",muted,14,Enum.Font.SourceSans),cores=text(cell,UDim2.fromScale(0,.47),UDim2.fromScale(1,.45),"",white,17)}
    end
    self.arcadeArea=new("Frame",self.modal,{Position=UDim2.fromOffset(18,124),Size=UDim2.new(1,-36,1,-144),BackgroundColor3=Color3.fromRGB(9,20,37),Visible=false,ClipsDescendants=true,BorderSizePixel=0});rounded(self.arcadeArea,cyan)
    self.target=button(self.arcadeArea,UDim2.fromScale(.2,.2),UDim2.fromScale(.22,.27),"TAP",function() self:hit() end,mint)
    self.cinema=new("Frame",canvas,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(5,10,21),BackgroundTransparency=1,Visible=false,BorderSizePixel=0})
    self.cinemaTitle=text(self.cinema,UDim2.new(.06,0,0,10),UDim2.new(.88,0,0,32),"",cyan,23)
    self.cinemaTitle.TextXAlignment=Enum.TextXAlignment.Left;Typography.fixed(self.cinemaTitle,21)
    self.cinemaCaption=text(self.cinema,UDim2.new(.06,0,1,-63),UDim2.new(.70,-20,0,38),"",white,17)
    self.cinemaCaption.BackgroundColor3=dark;self.cinemaCaption.BackgroundTransparency=.10;rounded(self.cinemaCaption,Color3.fromRGB(86,116,140))
    Typography.fixed(self.cinemaCaption,16)
    self.skip=button(self.cinema,UDim2.new(1,-96,1,-63),UDim2.fromOffset(84,38),"Skip",function() self:skipCinema() end,white)
    self.cinemaRail=new("Frame",self.cinema,{Position=UDim2.new(.06,0,1,-18),Size=UDim2.new(.88,0,0,3),BackgroundColor3=dark,BorderSizePixel=0})
    self.cinemaProgress=new("Frame",self.cinemaRail,{Size=UDim2.fromScale(0,1),BackgroundColor3=cyan,BorderSizePixel=0})
    task.spawn(function()
        local event=RS:WaitForChild("StarportTraffic",15)
        if event then event.OnClientEvent:Connect(function(kind,id,userId)
            if userId~=Players.LocalPlayer.UserId then self:flyby(kind,id) end
        end) end
    end)
    task.spawn(function()
        local ok,controls=pcall(function() return require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls() end)
        if ok then self.controls=controls;self:visibility() end
    end)
    Prompts.PromptTriggered:Connect(function(prompt,who)
        if who and who~=Players.LocalPlayer then return end
        local id=prompt:GetAttribute("StarportId")
        if id and self.gui.Enabled and not self.panel and not self.custom and not self.transition then self:open(id) end
    end)
    UIS.InputBegan:Connect(function(input,processed)
        if processed or not self.gui.Enabled then return end
        if self.hud.Visible and input.KeyCode==Enum.KeyCode.Return then self:launchPrimary();return end
        if input.KeyCode==Enum.KeyCode.Escape or input.KeyCode==Enum.KeyCode.ButtonB then
            if self.transition then self:skipCinema() elseif self.panel or self.custom then self:close() end
        end
    end)
    return self
end
function Client:visibility()
    local s=self.state
    local loading=not s or s.loading or s.blocked
    local flight=s and s.run~=nil
    self.cover.Enabled=not s or s.loading==true or (flight and s.run.firstFlight==true and s.unsavedStart==true and s.busy==true)
    local inPort=not loading and not flight
    local cinema=self.transition~=nil
    -- The flight screen covers the station, so its scenery is not drawn then.
    -- The deck itself stays in place for the returning avatar.
    local port=workspace:FindFirstChild("StarportOne")
    self.scenery=self.scenery or port and port:FindFirstChild("Structure")
    local home=not flight and port or nil
    if self.scenery and self.scenery.Parent~=home then self.scenery.Parent=home end
    self.root.Visible=(not cinema) and (loading or flight or (inPort and self.panel))
    self.gui.Enabled=cinema or inPort
    self.backdrop.Enabled=self.root.Visible and flight==true
    self.hud.Visible=inPort and not self.panel and not self.custom and not cinema
    self.back.Visible=inPort and self.panel and not cinema
    if self.menuChanged then self.menuChanged(self.back.Visible) end
    self.modal.Visible=inPort and self.custom~=nil and self.custom~="map" and not cinema
    self.nav:visible(inPort and self.custom=="map" and not cinema,self.hud.Visible)
    self.cinema.Visible=cinema
    Prompts.Enabled=inPort and not cinema and not self.panel and not self.custom
    local moving=inPort and not cinema and not self.panel and not self.custom
    if self.controls and self.moving~=moving then
        self.moving=moving
        if moving then self.controls:Enable() else self.controls:Disable() end
    end
end
function Client:close()
    if self.transition then return end
    self:leaveInspection()
    self:clearStylePreview()
    self.panel=false;self.custom=nil;self.arcadeEnd=nil;self.arcadeArea.Visible=false
    self:scan()
    self:visibility()
    if UIS.GamepadEnabled and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(self.gui) then GuiService.SelectedObject=nil end
end
function Client:track(id)
    self:leaveInspection();self:clearStylePreview()
    self.nav:select(id)
    self.custom=nil;self.panel=false;self.arcadeEnd=nil
    self:scan()
    self:visibility()
    if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(self.gui) then GuiService.SelectedObject=nil end
    if id then self.cue("card",.24,1.3) end
end
function Client:open(id)
    if not self.state or self.state.run or self.state.loading or self.state.blocked or self.transition then return end
    if id=="launch" then self:launchPrimary();return end
    local tab,key=Layout.resolve(id,Campaign.Ships,Meta.Pilots,Choices.Artifacts)
    if id=="liftUp" or id=="liftDown" then self.send("elevator",id);return end
    if id=="observatory" then self:openCustom("observatory");return end
    if id=="observatorySecret" then self:openCustom("observatorySecret");return end
    if not tab then return end
    if tab=="rivals" and not key then tab="intelligence" end
    self.cue("card",.3,1.18)
    if self.nav.dest and self.nav.dest.id==id then self.nav:select(nil) end
    if self.state.suspended and not Panels.Kinds[tab] and tab~="records" and tab~="arcade" and tab~="secret" then tab="recovery";key=nil end
    if (tab=="fleet" or tab=="pilots" or tab=="artifacts") and key then
        self:inspect(tab,key)
    elseif tab=="fleet" or tab=="pilots" or tab=="upgrades" or tab=="rivals" or tab=="artifacts" or (tab=="recovery" and self.state.suspended) then
        self:catalog(tab,key)
    else self:openCustom(tab) end
end
function Client:gallery(spec)
    self.modalTitle.Text=spec.title;self.body.Text="";self.handlers={};self.arcadeArea.Visible=false;self.streak.Visible=false
    self.bodyScroll.Visible=false
    for _,b in ipairs(self.buttons) do b.Visible=false end
    self.grid:show(spec)
end
function Client:showStreak(cells)
    self.streak.Visible=cells~=nil
    if not cells then return end
    local low=Fit.height(self.modal)<360
    self.streak.Position=UDim2.fromOffset(18,low and 60 or 70);self.streak.Size=UDim2.new(1,-36,0,low and 42 or 58)
    local top=low and 108 or 138
    self.bodyScroll.Position=UDim2.fromOffset(18,top);self.bodyScroll.Size=UDim2.new(1,-36,1,self.bodyScroll.Size.Y.Offset+72-top)
    for i,cell in ipairs(cells) do
        local c=self.streakCells[i]
        c.day.Text="Day "..cell.day;c.cores.Text=cell.done and "Done" or "+"..cell.cores
        c.cores.TextColor3=cell.done and mint or cell.now and amber or white
        c.stroke.Color=cell.now and amber or Color3.fromRGB(86,116,140);c.stroke.Thickness=cell.now and 2 or 1;c.stroke.Transparency=cell.now and 0 or .48
    end
end
function Client:content(title,body,options)
    self.grid:hide();self.streak.Visible=false
    self.bodyScroll.Visible=true;self.bodyScroll.Position=UDim2.fromOffset(18,72)
    if self.modalTitle.Text~=title then self.bodyScroll.CanvasPosition=Vector2.zero end
    self.modalTitle.Text=title;self.body.Text=body;self.handlers={};self.arcadeArea.Visible=false
    local count=math.min(#(options or {}),3)
    -- Short phone panels pair the secondary buttons so the text stays visible.
    local paired=count>1 and Fit.height(self.modal)<360
    local rows=paired and count-1 or count
    local top=count==2 and 1 or 2 -- the first button that shares a row
    self.bodyScroll.Size=UDim2.new(1,-36,1,-(84+rows*56))
    for i,b in ipairs(self.buttons) do
        local o=options and options[i];b.Visible=o~=nil;b.Text=o and o[1] or "";self.handlers[i]=o and o[2]
        local half=paired and i>=top
        local right=half and i==count
        b.Size=half and UDim2.new(.5,-21,0,48) or UDim2.new(1,-36,0,48)
        b.Position=UDim2.new(right and .5 or 0,right and 3 or 18,1,-(half and 1 or rows-i+1)*56-10)
        b.BackgroundColor3=i==1 and cyan or Color3.fromRGB(31,49,69);b.TextColor3=i==1 and Color3.fromRGB(9,31,43) or white
    end
end
function Client:catalog(tab,key)
    self:clearStylePreview()
    self:leaveInspection()
    self.custom=nil;self.panel=true
    self.openExisting(tab,key)
    self:visibility()
end
function Client:leaveInspection()
    if self.inspection then
        if self.inspection.focus then
            -- Put the player's own view back, or the camera keeps the ship's angle.
            local camera=workspace.CurrentCamera
            if camera and self.ownView then camera.CFrame=self.ownView end
            self:restoreCamera()
        end
        self.ownView=nil
        self.inspection=nil
        self.modal.Position=UDim2.fromScale(.5,.50);self.modal.Size=UDim2.fromScale(.94,.90)
    end
end
function Client:inspect(tab,key)
    self:clearStylePreview()
    if self.transition or not self.state or self.state.suspended or self.state.run then return end
    self:leaveInspection()
    self.panel=false;self.custom="inspect";self.arcadeEnd=nil
    local focus=tab=="fleet" and self:showShip(key)
    self.inspection={tab=tab,key=key,focus=focus and focus:IsA("Model") and focus or nil,start=self.clock}
    self:renderInspection()
    self:visibility()
    if string.find(tostring(UIS:GetLastInputType()),"Gamepad",1,true) then GuiService.SelectedObject=self.buttons[1] end
end
function Client:renderInspection()
    local i=self.inspection;local s=self.state
    if not i or not s then return end
    local tab,key=i.tab,i.key
    local p=s.profile
    local opts={}
    local function option(title,fn) table.insert(opts,{title,fn}) end
    local function send(action,value) self.send(action,value) end
    local can=not s.busy and not s.pendingPurchase and not s.loading and not s.blocked
    local title,body
    if tab=="fleet" then
        local ship=Campaign.Ships[key];local owned=Campaign.owned(p,key)
        title=ship.name.." · "..ship.role
        local status=owned and "" or ship.unlock
        if ship.stat and not owned then status=status..string.format(" (%d/%d)",math.min(ship.target,p.stats[ship.stat] or 0),ship.target) end
        local pilot=Meta.Pilots[s.selectedPilot or "rookie"]
        local artifact=Choices.Artifacts[s.selectedArtifact or "standard"]
        body=string.format("%d hull · %d shield\n%s\n%s\nPilot: %s\nArtifact: %s\nCores: %d",ship.hull,ship.shield,ship.description,status~="" and status.."\n" or "",pilot.name,artifact.name,p.cores)
        if not s.profile.firstFlightSeen then body=body.."\nFirst Flight always uses the Vanguard." end
        if can and owned then
            option(p.firstFlightSeen and "START RUN" or "START FIRST FLIGHT",function() self:depart("launchShip",key) end)
            if s.selectedShip~=key then option("MAKE THIS MY SHIP",function() send("selectShip",key) end)
            else option("TRY IT IN THE SIMULATOR",function() self:depart("simulate",key) end) end
        elseif can and not owned then
            if ship.cost and p.cores>=ship.cost then option("BUY FOR "..ship.cost.." CORES",function() send("buyShip",key) end) end
            option("TRY IT IN THE SIMULATOR",function() self:depart("simulate",key) end)
        end
        option("ALL SHIPS",function() self:catalog(tab,key) end)
    elseif tab=="pilots" then
        local spec=Meta.Pilots[key];local owned=Meta.pilotOwned(p,key)
        title=spec.name;body=spec.trait.."\n\n"..spec.description.."\n\n"..(owned and (s.selectedPilot==key and "Flying with you" or "") or spec.unlock..(spec.purchase and "\nCores: "..p.cores or ""))
        if can and owned and s.selectedPilot~=key then option("SELECT",function() send("selectPilot",key) end)
        elseif can and not owned and spec.purchase and p.cores>=spec.cost then option("BUY FOR "..spec.cost.." CORES",function() send("buyPilot",key) end) end
        option("ALL PILOTS",function() self:catalog(tab,key) end)
        option("CLOSE",function() self:close() end)
    else
        local spec=Choices.Artifacts[key];local owned=Choices.owned(p,key)
        title=spec.name;body=spec.description.."\n\n"..(owned and (s.selectedArtifact==key and "Equipped" or "") or "Beat the Last Custodian in the Silent Archive to unlock it.")
        if can and owned and s.selectedArtifact~=key then option("EQUIP",function() send("selectArtifact",key) end) end
        option("ALL ARTIFACTS",function() self:catalog(tab,key) end)
        option("CLOSE",function() self:close() end)
    end
    if s.pendingPurchase and not s.busy then opts={{"TRY SAVING AGAIN",function() send("retryPurchase") end}}
    elseif s.busy then opts={};body=body.."\n\nSaving..."
    elseif s.message and s.message~="" then body=body.."\n"..s.message end
    self:content(title,body,opts)
    self.modalTitle.TextColor3=tab=="fleet" and Color3.fromRGB(table.unpack(Campaign.Ships[key].color)) or tab=="pilots" and Color3.fromRGB(180,149,255) or mint
end
function Client:inspectionTick(dt)
    local i=self.inspection
    if not i or not i.focus or not i.focus.Parent or self.transition then return end
    local camera=workspace.CurrentCamera
    if not camera then return end
    local wide=camera.ViewportSize.X>=camera.ViewportSize.Y*1.05
    local center=i.focus:GetPivot().Position
    self.modal.Position=wide and UDim2.fromScale(.755,.50) or UDim2.fromScale(.5,.61)
    self.modal.Size=wide and UDim2.fromScale(.46,.90) or UDim2.fromScale(.94,.75)
    -- Frame the physical hull in the part of the screen not covered by controls.
    -- Paint is on top of the ship, so look down on it from beside the launch sign.
    local from=(i.tab=="stylePreview" or not wide) and Vector3.new(26,17,19) or Vector3.new(22,10,27)
    local target=CFrame.lookAt(center+from,center)
    target=target*(wide and CFrame.new(6,0,0) or CFrame.Angles(-math.rad(23),0,0))
    self.ownView=self.ownView or camera.CFrame
    camera.CameraType=Enum.CameraType.Scriptable
    if self.clock-i.start<.45 then camera.CFrame=camera.CFrame:Lerp(target,1-math.exp(-dt*12)) else camera.CFrame=target end
end
function Client:openCustom(kind)
    if not ready(self.state) or self.transition then return end
    self:leaveInspection()
    self:clearStylePreview()
    self.modalTitle.TextColor3=white
    self.panel=false;self.custom=kind;self.arcadeEnd=nil
    if Panels.Kinds[kind] then
        Panels.open(self,kind);self:visibility()
        if string.find(tostring(UIS:GetLastInputType()),"Gamepad",1,true) then GuiService.SelectedObject=self.grid.spec and self.grid:first() or self.buttons[1] end
        return
    end
    local s=self.state;local stats=s.profile.stats
    if kind=="lounge" then
        self:content("LOUNGE","Gravity Hop and the observation deck lift are at the back of the station.",{{"FLIGHT SIMULATOR",function() self:openCustom("simulator") end},{"SIGNAL ARCADE",function() self:openCustom("arcade") end},{"SETTINGS & EMOTE",function() self:openCustom("social") end}})
    elseif kind=="social" then
        self:content("SETTINGS & EMOTE","You can change your emote in the Hangar.",{{"SETTINGS",function() self:openCustom("preferences") end},{"USE EMOTE",function() self.send("pilotEmote");self:close() end}})
    elseif kind=="mission" then
        local lines={}
        for i,w in ipairs(Campaign.Worlds) do table.insert(lines,i..". "..w.name.." · "..w.bossName) end
        self:content("MISSIONS","Beat four worlds in one run. You keep your build the whole way.\n\n"..table.concat(lines,"\n"),{{s.daily and not s.daily.paid and "DAILY · DAY "..(s.daily.streak+1).." BONUS: "..Career.streakCores(s.daily.streak+1).." CORES" or "DAILY · DONE TODAY",function() self:openCustom("daily") end},{"DIFFICULTY: "..string.upper(s.profile.settings.difficulty),function() self:openCustom("difficulty") end},{"CONVOY (2 TO 4 PLAYERS)",function() self:openCustom("coop") end}})
    elseif kind=="records" then
        local p=s.profile
        self:content("RECORDS",string.format("Cores: %d\nBest world: %d/4\nMost Endless sectors: %d\nSilent Archive wins: %d\nRivals beaten: %d\nMost damage prevented in a run: %d\nHighest Seeker rank: %d\nHighest Arc rank: %d",p.cores,stats.maxWorld or 0,stats.maxEndless or 0,stats.archiveCleared or 0,stats.rivalsDefeated or 0,math.floor(stats.maxPrevented or 0),stats.maxSeeker or 0,stats.maxArc or 0),{{"RECENT RUNS",function() self:openCustom("history") end},{"BADGES",function() self:openCustom("achievements") end},{"LEADERBOARDS & CODEX",function() self:openCustom("recordsMore") end}})
    elseif kind=="simulator" then
        local id=Campaign.ShipOrder[self.simIndex];local ship=Campaign.Ships[id]
        self:content("FLIGHT SIMULATOR","Try any ship, even locked ones. Nothing here is saved.\n\n"..ship.name.." · "..ship.role.."\n"..ship.description,{{"FLY "..string.upper(ship.name),function() self:depart("simulate",id) end},{"NEXT SHIP  ›",function() self.simIndex=self.simIndex%#Campaign.ShipOrder+1;self:openCustom("simulator") end},{s.profile.firstFlightSeen and "REPLAY FIRST FLIGHT" or "START FIRST FLIGHT",function() self:depart("firstFlight") end}})
    elseif kind=="recovery" then
        self:content("RECOVERY BAY","You don't have a saved run. To save one, pause and pick Save & Exit.",{{"START RUN",function() self:launchPrimary() end}})
    elseif kind=="map" then
        self:visibility()
        if string.find(tostring(UIS:GetLastInputType()),"Gamepad",1,true) then GuiService.SelectedObject=self.nav.markers.launch end
        return
    elseif kind=="sound" then
        self:content("SOUND","",{{"MUSIC: "..self.settings("music",false),function() self.settings("music",true);self:openCustom("sound") end},{"SOUND EFFECTS: "..self.settings("effects",false),function() self.settings("effects",true);self:openCustom("sound") end}})
    elseif kind=="observatorySecret" then
        self:content("OLD LOGBOOK","Day 212. Mapped four worlds. Found a fifth. Command says to leave it off the map.\n\nDay 213. It's still transmitting.\n\nDay 214. Command says to stop writing in this logbook.",{{"BACK",function() self:openCustom("observatory") end}})
    elseif kind=="secret" then
        self:content("STRANGE SIGNAL","Someone taped a note to the screen:\n\n\"Two signals out there point to the same place. Catch both in one run before you beat the Void Regent. Also, stop using my mug.\"",{{"CLOSE",function() self:close() end}})
    elseif kind=="arcade" then
        self:content("SIGNAL ARCADE","Tap the signal as many times as you can in 15 seconds. It's just for fun, so no Cores.\n\nYour best: "..self.best,{{"START",function() self:startArcade() end}})
    end
    self:visibility()
    if string.find(tostring(UIS:GetLastInputType()),"Gamepad",1,true) and self.buttons[1].Visible then GuiService.SelectedObject=self.buttons[1] end
end
function Client:startArcade()
    self.arcadeScore=0;self.arcadeEnd=self.clock+15;self.arcadeRandom=Random.new();self.arcadeLastHit=nil;self.arcadeCombo=0
    self.modalTitle.Text="SIGNAL ARCADE · 15s"
    self.bodyScroll.Size=UDim2.new(1,-36,0,45);self.body.Text="Hits: 0"
    for _,b in ipairs(self.buttons) do b.Visible=false end
    self.arcadeArea.Visible=true;self.target.Position=UDim2.fromScale(.39,.32)
    if string.find(tostring(UIS:GetLastInputType()),"Gamepad",1,true) then GuiService.SelectedObject=self.target end
end
function Client:hit()
    if not self.arcadeEnd or self.clock>=self.arcadeEnd then return end
    self.arcadeCombo=self.arcadeLastHit and self.clock-self.arcadeLastHit<.9 and self.arcadeCombo+1 or 1
    self.arcadeLastHit=self.clock
    self.arcadeScore+=1
    self.cue("pulse",.20,math.min(1.75,1.15+self.arcadeCombo*.06))
    self.body.Text="Hits: "..self.arcadeScore.." · Combo x"..self.arcadeCombo
    self.target.Position=UDim2.fromScale(self.arcadeRandom:NextNumber(.03,.75),self.arcadeRandom:NextNumber(.04,.69))
end
-- `look` tries on paint, a decal or an engine effect without equipping it.
function Client:showShip(id,look)
    local port=workspace:FindFirstChild("StarportOne")
    local s=self.state
    if not port or not s or not Campaign.Ships[id] then return nil end
    if not self.showcase or not self.showcase.Parent or self.showcase:GetAttribute("ShipId")~=id then
        if self.showcase then self.showcase:Destroy() end
        local model=Art.ship(port,"player",id,1);model.Name="LocalLaunchShip";model:SetAttribute("ShipId",id);model:ScaleTo(Layout.Bay.scale)
        model:PivotTo(CFrame.new(Layout.Bay.x,Layout.Bay.y,Layout.Bay.z))
        self.showcase=model
        if model.PrimaryPart then new("PointLight",model.PrimaryPart,{Color=Color3.fromRGB(196,228,255),Brightness=.32,Range=20,Shadows=false}) end
    end
    local model=self.showcase
    look=look or {}
    local style=look.style or (s.profile.styles or {})[id] or "standard"
    if not look.style and not Career.styleOwned(s.profile,style,s.premium,id) then style="standard" end
    if model:GetAttribute("Wake")~=look.departure then model:SetAttribute("Wake",look.departure);model:SetAttribute("AppliedLivery",nil) end
    Art.style(model,style);Art.decal(model,look.decal or (s.profile.identity or {}).decal or "none")
    if look.departure then Art.departure(model,look.departure) end
    return model
end
function Client:currentShip()
    local s=self.state
    if not s then return "vanguard" end
    if s.suspended then return s.suspended.shipId or s.selectedShip end
    return not s.profile.firstFlightSeen and "vanguard" or s.selectedShip or "vanguard"
end
function Client:launchPrimary()
    local name=Layout.launchIntent(self.state)
    if name then self:depart(name) end
end
function Client:scan()
    local port=workspace:FindFirstChild("StarportOne");if not port then return end
    for _,o in ipairs(port:GetChildren()) do
        local kind=o:GetAttribute("PortAnimation")
        if kind and not self.animations[o] and (o:IsA("Model") or o:IsA("BasePart")) then self.animations[o]={kind=kind,base=o:GetPivot(),phase=o:GetAttribute("Phase") or 0} end
    end
    local s=self.state
    if not s or s.loading or s.run or self.transition then return end
    local id=self.stylePreview and self.stylePreview.ship or self.inspection and self.inspection.tab=="fleet" and self.inspection.key or self:currentShip()
    self:showShip(id,self.stylePreview and self.stylePreview.look)
    local terminal=port:FindFirstChild("Boarding terminal")
    local q=terminal and terminal:FindFirstChildOfClass("ProximityPrompt")
    if q then
        local _,label=Layout.launchIntent(s)
        q.ActionText=label or "Preparing"
        q.ObjectText=(Campaign.Ships[self:currentShip()] or Campaign.Ships.vanguard).name
        q.Enabled=label~=nil
    end
end
function Client:restoreCamera()
    local camera=workspace.CurrentCamera
    if not camera then return end
    camera.CameraType=Enum.CameraType.Custom
    local char=Players.LocalPlayer.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    if hum then camera.CameraSubject=hum end
end
function Client:cleanup()
    local t=self.transition
    if not t then return end
    if t.model then t.model:Destroy() end
    for _,m in ipairs(t.followers or {}) do m:Destroy() end
    if t.gate and t.gate.Parent then t.gate:PivotTo(t.gateBase) end
    if t.source and t.source.Parent then for _,p in ipairs(t.source:GetDescendants()) do if p:IsA("BasePart") then p.LocalTransparencyModifier=0 end end end
    self.transition=nil
    local camera=workspace.CurrentCamera;if camera and t.savedFov then camera.FieldOfView=t.savedFov end
    self:restoreCamera()
end
function Client:renderShot(t,elapsed)
    local shot=Cinematics.sample(t.shot,elapsed)
    self.cinemaProgress.Size=UDim2.fromScale(shot.progress,1)
    self.cinemaCaption.Text=shot.caption
    self.cinemaTitle.Visible=elapsed<1.8 or (t.dead and elapsed>=6.2)
    if t.dead and elapsed>=6.2 then self.cinemaTitle.Text="PILOT RECOVERED" end
    local camera=workspace.CurrentCamera
    if t.model and camera then
        local pos=Vector3.new(table.unpack(shot.p))
        t.model:PivotTo(CFrame.new(pos)*CFrame.Angles(0,shot.yaw,0))
        if t.gate and t.gate.Parent then t.gate:PivotTo(t.gateBase*CFrame.new(0,16*shot.gate,0)) end
        for _,p in ipairs(t.trails or {}) do p.Transparency=math.clamp(.86-.72*shot.thrust,0,1) end
        for i,m in ipairs(t.followers or {}) do
            local offset=Vector3.new((i%2==0 and 1 or -1)*(4+math.floor(i/2)*2),.7,i*4)
            m:PivotTo(CFrame.new(pos+offset)*CFrame.Angles(0,shot.yaw,0))
        end
        camera.CameraType=Enum.CameraType.Scriptable;camera.FieldOfView=shot.fov
        local target=pos+Vector3.new(0,.3,0)
        if t.dead and elapsed>=6.2 then
            local char=Players.LocalPlayer.Character;local hrp=char and char:FindFirstChild("HumanoidRootPart")
            if hrp and (hrp.Position-pos).Magnitude<24 then
                target=target:Lerp(hrp.Position,.35*math.clamp((elapsed-6.2)/2.2,0,1))
            end
        end
        camera.CFrame=CFrame.lookAt(Vector3.new(table.unpack(shot.camera)),target)
    end
    self.cinema.BackgroundTransparency=t.model and 1-shot.fade or .18
    return shot.done
end
function Client:depart(name,arg)
    local s=self.state
    if self.transition or not ready(s) or s.pendingPurchase or (s.suspended and name~="resumeFlight") then return false end
    if name=="resumeFlight" and not s.suspended then return false end
    local requested=name=="daily" and s.daily and s.daily.ship or name=="resumeFlight" and s.suspended and s.suspended.shipId or (name=="launchShip" or name=="simulate") and arg or s.selectedShip
    local id=(name=="firstFlight" or ((name=="launch" or name=="launchShip") and not s.profile.firstFlightSeen)) and "vanguard" or requested
    if not Campaign.Ships[id] then return false end
    if name=="launchShip" and not Campaign.owned(s.profile,requested) then return false end
    self:leaveInspection()
    self:clearStylePreview()
    self.arcadeEnd=nil;self.panel=false;self.custom=nil;self.course=nil
    self.nav:select(nil)
    self.cue("start",.43,.91)
    local t={kind="depart",shot="depart",name=name,arg=arg,start=self.clock,id=id,savedFov=workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView}
    self.transition=t;self.cinema.BackgroundTransparency=1
    self.cinemaTitle.Text=name=="daily" and "DAILY" or name=="simulate" and "SIMULATOR" or name=="resumeFlight" and "RESUMING YOUR RUN" or "LAUNCHING"
    self.cinemaCaption.Text="Boarding "..Campaign.Ships[id].name
    local port=workspace:FindFirstChild("StarportOne");local source=self:showShip(id)
    if source and source:IsA("Model") and workspace.CurrentCamera and not s.profile.settings.reduced then
        t.source=source;t.base=source:GetPivot();t.model=source:Clone();t.model.Name="Local departure";t.model.Parent=workspace
        Art.decal(t.model,s.profile.identity and s.profile.identity.decal or "none");Art.departure(t.model,s.profile.identity and s.profile.identity.departure or "standard")
        t.trails={};for _,p in ipairs(t.model:GetDescendants()) do if p:IsA("BasePart") and p.Name=="EngineTrail" then table.insert(t.trails,p) end end
        t.gate=port and port:FindFirstChild("LaunchGate");if t.gate then t.gateBase=t.gate:GetPivot() end
        for _,p in ipairs(source:GetDescendants()) do if p:IsA("BasePart") then p.LocalTransparencyModifier=1 end end
        workspace.CurrentCamera.CameraType=Enum.CameraType.Scriptable
    end
    if t.model then self:renderShot(t,0) end
    self:visibility()
    if s.profile.settings.reduced then self:commitDeparture() end
    return true
end
function Client:commitDeparture()
    local t=self.transition
    if not t or t.kind~="depart" or t.sent then return end
    t.sent=self.clock;self.cinemaCaption.Text="Loading the fight..."
    if self.qaPreview then self:cleanup();self:visibility();return end
    self.send(t.name,t.arg)
end
function Client:skipCinema()
    if not self.transition then return end
    if self.transition.kind=="depart" then self:commitDeparture()
    else self:cleanup();self:visibility() end
end
function Client:arrive(previous,s)
    self.panel=false;self.custom=nil
    if s.profile.settings.reduced then return end
    self.cue("card",.32,.86)
    local dead=(previous.phase=="ended" and (previous.firstFlight or previous.hull<=0)) or previous.coopDowned
    local identity=previous.personalIdentity or s.profile.identity or {}
    local ship=previous.shipId
    if previous.coop then for _,m in ipairs(previous.convoy or {}) do if m.id==previous.coopMember then ship=m.shipId;break end end end
    local t={kind="arrive",shot=dead and "recovery" or "returnShip",dead=dead,start=self.clock,savedFov=workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView}
    self.transition=t;self.cinema.BackgroundTransparency=1
    self.cinemaTitle.Text=dead and "BRINGING YOU HOME" or s.suspended and "RUN SAVED" or previous.win and "VICTORY" or "WELCOME BACK"
    self.cinemaCaption.Text=dead and "Your escape capsule is on its way" or s.suspended and "You can pick up right where you left off" or "Docking"
    if workspace.CurrentCamera then
        t.model=dead and Art.escapePod(workspace,identity.pod) or Art.ship(workspace,"player",ship,1)
        if not dead then Art.style(t.model,(s.profile.styles or {})[ship] or "standard");Art.decal(t.model,identity.decal or "none") end
        t.model.Name="Local arrival";t.model:ScaleTo(dead and 2.3 or Layout.Bay.scale);workspace.CurrentCamera.CameraType=Enum.CameraType.Scriptable
        local port=workspace:FindFirstChild("StarportOne")
        local docked=dead and port and port:FindFirstChild("Recovery capsule") or (not dead and self.showcase)
        if docked then
            t.source=docked
            for _,p in ipairs(docked:GetDescendants()) do if p:IsA("BasePart") then p.LocalTransparencyModifier=1 end end
        end
        t.gate=port and port:FindFirstChild("LaunchGate");if t.gate then t.gateBase=t.gate:GetPivot() end
        t.trails={};for _,p in ipairs(t.model:GetDescendants()) do if p:IsA("BasePart") and p.Name=="EngineTrail" then table.insert(t.trails,p) end end
        if previous.coop and previous.win then
            t.followers={}
            for _,m in ipairs(previous.convoy or {}) do
                if m.active and not m.downed and m.id~=previous.coopMember then
                    local follower=Art.ship(workspace,"player",m.shipId,1);follower.Name="Local convoy arrival";follower:ScaleTo(1.7)
                    Art.style(follower,m.paint or "standard");Art.decal(follower,(m.identity or {}).decal or "none")
                    table.insert(t.followers,follower)
                end
            end
        end
    end
    self:renderShot(t,0)
end
function Client:update(s)
    local previous=self.state
    self.state=s
    if s.run and self.transition then self:cleanup() end
    if s.run then self:leaveInspection();self:clearStylePreview();if self.showcase then self.showcase:Destroy();self.showcase=nil end;self.panel=false;self.custom=nil;self.course=nil;if self.nav.dest then self.nav:select(nil) end
    elseif previous and previous.run and not s.blocked then self:cleanup();self:arrive(previous.run,s)
    elseif s.blocked then self:cleanup();self:leaveInspection();self.panel=false;self.custom=nil
    end
    if not s.run then
        self.cores.Text="CORES "..s.profile.cores
        local intent,buttonLabel=Layout.launchIntent(s)
        self.quick.Text=buttonLabel or "Preparing..."
        local squad=s.squad or {count=0}
        self.convoy.Visible=not s.suspended and not s.loading and not s.blocked
        self.convoy.Text=(squad.joined and "Joined " or "Convoy ")..squad.count.."/4"
        self.quick.Position=UDim2.new(.5,self.convoy.Visible and -61 or 0,1,-18)
        self.convoy.Position=UDim2.new(.5,math.clamp(Fit.width(self.hud)*.48,168,328)/2-54,1,-18)
        if s.invited and self.convoy.Visible and not self.inviteHandled and not self.transition then
            self.inviteHandled=true
            self:openCustom("coop")
        end
        -- Waits for the ride home to finish, and never covers another panel.
        if self.convoy.Visible and not self.transition and not self.custom and not self.panel then
            if s.wingmateNews and not self.newsHandled then self.newsHandled=true;self:openCustom("wingmate")
            elseif s.convoyOffer and not self.offerHandled then self.offerHandled=true;self:openCustom("convoyOffer") end
        end
        local starter=Progression.starter(s.profile,Meta)
        self.nextStep.Visible=Layout.available(s) and s.profile.firstFlightSeen==true
        self.nextStep.Text=starter and ((starter.id=="hull" and "Hull" or starter.id=="damage" and "Weapons" or "Shield").." · "..starter.cost.." Cores") or "Upgrades"
        self.shop.Visible=self.nextStep.Visible
        self.nextStep.BackgroundColor3=starter and Color3.fromRGB(66,48,26) or dark
        self.quick.Active=intent~=nil;self.quick.AutoButtonColor=intent~=nil
        self.quick.BackgroundColor3=intent and cyan or Color3.fromRGB(92,115,132)
        self.status.Text=s.loading and "Loading..." or s.blocked and "Please rejoin" or s.busy and "Saving..." or s.practice and "Practice: nothing is saved" or ""
        self.status.Visible=self.status.Text~=""
        if s.message and s.message~="" and (not previous or previous.message~=s.message) then self.tip.Text=s.message;self.tip.Visible=true;self.tipUntil=self.clock+5 end
        if previous and previous.run and previous.run.phase=="ended" and not s.suspended and not s.blocked then
            local goal=Progression.starter(s.profile,Meta)
            if goal then
                self.tip.Text="You can afford an upgrade: "..Meta.ById[goal.id].name.." for "..goal.cost.." Cores.";self.tip.Visible=true;self.tipUntil=self.clock+20
            elseif previous.run.firstFlight then
                self.tip.Text="You're ready for a real run.";self.tip.Visible=true;self.tipUntil=self.clock+20
            end
        end
        self:streakTip()
        if previous and (s.profile.bestHop or 0)>0 and ((previous.profile.bestHop or 0)==0 or s.profile.bestHop<previous.profile.bestHop) then
            self.courseMessage=string.format("New best: %.2fs",s.profile.bestHop/1000);self.courseMessageUntil=self.clock+8
        end
        if not self.transition then self:scan() end

    end
    if self.inspection and self.inspection.tab~="stylePreview" and not s.run and not s.blocked then self:renderInspection()
    elseif self.custom and Panels.Kinds[self.custom] and not s.run and not s.blocked then Panels.render(self,self.custom) end
    self:visibility()
end
-- Once per visit, if there is a streak to keep. Waits for any other message to clear.
function Client:streakTip()
    local s=self.state;local daily=s and s.daily
    if self.streakTold or self.tip.Visible or not s or s.run or not Layout.available(s) or not s.profile.firstFlightSeen then return end
    if not daily or daily.streak<1 or daily.paid then return end
    self.streakTold=true
    self.tip.Text="Play today's Daily to keep your "..daily.streak.."-day streak.";self.tip.Visible=true;self.tipUntil=self.clock+10
end
function Client:tick(dt)
    self.clock+=dt
    if self.tipUntil and self.clock>self.tipUntil then self.tip.Visible=false;self.tipUntil=nil;self:streakTip() end
    if self.hud.Visible then
        local char=Players.LocalPlayer.Character
        local hrp=char and char:FindFirstChild("HumanoidRootPart")
        local camera=workspace.CurrentCamera
        if char then local wardrobe=char:FindFirstChild("StarportWardrobe");local ownSign=wardrobe and wardrobe:FindFirstChild("StarportIdentity");if ownSign and ownSign:IsA("BillboardGui") then ownSign.Enabled=false end end
        if hrp and camera and not self.transition and char~=self.arrivalCharacter and hrp.Position.Z>4 and hrp.Position.Z<29 and math.abs(hrp.Position.X)<20 then
            self.arrivalCharacter=char;self.arrivalUntil=self.clock+1
        end
        -- Roblox's camera can reset its angle just after the character loads, which
        -- hid the START RUN sign behind the header. Hold the view until it settles.
        if self.arrivalUntil then
            local hum=char and char:FindFirstChildOfClass("Humanoid")
            if self.clock>self.arrivalUntil or self.transition or char~=self.arrivalCharacter or not hrp or not hum or hum.MoveDirection.Magnitude>.05 then
                self.arrivalUntil=nil
            else
                camera.CFrame=CFrame.lookAt(hrp.Position+Vector3.new(0,7,14),Vector3.new(0,6,Layout.Bay.z))
            end
        end
    end
    if self.arcadeEnd then
        local left=math.max(0,self.arcadeEnd-self.clock);self.modalTitle.Text="SIGNAL ARCADE · "..math.ceil(left).."s"
        if left<=0 then self.arcadeEnd=nil;self.best=math.max(self.best,self.arcadeScore);self:content("SIGNAL ARCADE","You got "..self.arcadeScore..".\nYour best: "..self.best,{{"PLAY AGAIN",function() self:startArcade() end},{"CLOSE",function() self:close() end}}) end
    end
    local t=self.transition
    if t then
        local done=self:renderShot(t,self.clock-t.start)
        if t.kind=="depart" then
            if done then self:commitDeparture() end
            if t.sent and self.transition==t and self.clock-t.sent>9 and not (self.state and self.state.busy) then
                self:cleanup();self.tip.Text="The run didn't start. Try again.";self.tip.Visible=true;self.tipUntil=self.clock+6;self:visibility()
            end
        elseif done then self:cleanup();self:visibility();local s=self.state;if s and (s.wingmateNews and not self.newsHandled or s.convoyOffer and not self.offerHandled) then self:update(s) end end
    end
    self:inspectionTick(dt)
    self.nav:update(dt,self.hud.Visible)
    self:courseTick()
    self:trafficTick()
    if not self.gui.Enabled or (self.state and self.state.run) then return end
    if not self.lastScan or self.clock-self.lastScan>1.5 then self.lastScan=self.clock;self:scan() end
    if self.state and self.state.profile.settings.reduced then return end
    if not self.lastAnim or self.clock-self.lastAnim>=(self.lowDetail and .12 or .05) then
        self.lastAnim=self.clock
        for o,v in pairs(self.animations) do
            if not o.Parent then self.animations[o]=nil
            elseif v.kind=="droid" then o:PivotTo(v.base*CFrame.new(math.sin(self.clock*.7+v.phase)*1.6,math.sin(self.clock*2+v.phase)*.30,math.cos(self.clock*.7+v.phase)*.9)*CFrame.Angles(0,math.sin(self.clock*.7+v.phase)*.4,0))
            elseif v.kind=="crew" then o:PivotTo(v.base*CFrame.Angles(0,math.sin(self.clock*.6+v.phase)*.18,0))
            elseif v.kind=="crane" then o:PivotTo(v.base*CFrame.Angles(0,math.sin(self.clock*.45+v.phase)*.29,0))
            elseif v.kind=="fleet" then local p=v.base.Position;o:PivotTo(CFrame.new(-76+((self.clock*3+v.phase*26)%152),p.Y,p.Z)*CFrame.Angles(0,math.pi*.5,0))
            elseif v.kind=="gem" or v.kind=="hologram" then o:PivotTo(v.base*CFrame.new(0,math.sin(self.clock*1.5+v.phase)*.24,0)*CFrame.Angles(0,self.clock*.8,0)) end
        end
    end
end
function Client:previewLook(ship,look)
    self.stylePreview={ship=ship,look=look}
    local model=self:showShip(ship,look)
    if model and model:IsA("Model") then
        -- Use the actual ship instead of a decorative product thumbnail.
        if not self.inspection or self.inspection.focus~=model then self.inspection={tab="stylePreview",focus=model,start=self.clock} end
    end
end
function Client:clearStylePreview()
    if not self.stylePreview then return end
    local ship=self.stylePreview.ship;self.stylePreview=nil
    if self.state and not self.state.run and not self.transition then self:showShip(self:currentShip()) end
end
function Client:courseTick()
    if not self.hud.Visible then
        self.course=nil;self.courseHud.Visible=false;if self.courseHighlight then self.courseHighlight.Enabled=false end;return
    end
    if self.lastCourseSample and self.clock-self.lastCourseSample<.08 then return end
    self.lastCourseSample=self.clock
    local char=Players.LocalPlayer.Character
    local rootPart=char and char:FindFirstChild("HumanoidRootPart")
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    if not rootPart or not hum or hum.Health<=0 then self.course=nil;self.courseHud.Visible=false;if self.courseHighlight then self.courseHighlight.Enabled=false end;return end
    local p=rootPart.Position
    if not Layout.courseNearby(p.X,p.Z) then
        self.course=nil;self.courseHud.Visible=false;if self.courseHighlight then self.courseHighlight.Enabled=false end;return
    end
    local pad=Layout.courseContact(p.X,p.Y,p.Z,hum.FloorMaterial~=Enum.Material.Air)
    if pad then
        local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={char}
        local hit=workspace:Raycast(p,Vector3.new(0,-10,0),params)
        if not hit or hit.Instance.Name~="Gravity pad "..pad then pad=nil end
    end
    if self.course and not pad and hum.FloorMaterial~=Enum.Material.Air then self.floorSince=self.floorSince or self.clock else self.floorSince=nil end
    local fell=self.floorSince and self.clock-self.floorSince>.20
    local state,event,elapsed=Layout.courseStep(self.course,pad,self.clock,fell)
    self.course=state
    if event=="start" then
        self.courseMessage=nil
        if self.nav.dest and self.nav.dest.id=="course" then self.nav:select(nil) end
        self.cue("card",.30,1.1)
    elseif event=="checkpoint" then self.cue("card",.23,1.1+state.index*.05)
    elseif event=="finish" then
        self.courseLast=elapsed
        local best=not self.courseBest or elapsed<self.courseBest
        self.courseBest=math.min(self.courseBest or elapsed,elapsed)
        local saved=self.state and self.state.profile.bestHop or 0
        self.courseMessage=string.format("%.2fs%s",elapsed,(saved>0 and elapsed*1000>=saved) and string.format(" · Your best is %.2fs",saved/1000) or (self.state and self.state.practice and " · Practice, not saved" or ""));self.courseMessageUntil=self.clock+8
        self.cue("victory",.4,1.1)
    elseif event=="miss" or event=="timeout" or event=="fall" then
        self.courseMessage=event=="fall" and "You fell. Go back to START." or event=="miss" and "You skipped a pad. Go back to START." or "Out of time. Go back to START.";self.courseMessageUntil=self.clock+5
    end
    self.courseHud.Visible=true;self.tip.Visible=false
    local port=workspace:FindFirstChild("StarportOne")
    local target=port and port:FindFirstChild("Gravity pad "..(self.course and self.course.index+1 or 1))
    if target then
        if not self.courseHighlight then self.courseHighlight=new("Highlight",workspace,{Name="LocalGravityHopTarget",FillColor=Color3.fromRGB(106,229,248),OutlineColor=white,FillTransparency=.72,OutlineTransparency=.15,DepthMode=Enum.HighlightDepthMode.Occluded}) end
        self.courseHighlight.Adornee=target;self.courseHighlight.Enabled=true
    elseif self.courseHighlight then self.courseHighlight.Enabled=false end
    if self.course then
        self.courseTitle.Text="GRAVITY HOP  "..self.course.index.."/"..#Layout.Course
        self.courseStatus.Text=string.format("%.2fs · Next pad: %d",self.clock-self.course.started,self.course.index+1)
    else
        self.courseTitle.Text="GRAVITY HOP"
        self.courseStatus.Text=self.courseMessageUntil and self.clock<self.courseMessageUntil and self.courseMessage or ((self.state and self.state.profile.bestHop or 0)>0 and string.format("Best: %.2fs · Start on pad 1",self.state.profile.bestHop/1000) or (self.courseBest and string.format("Best: %.2fs · Start on pad 1",self.courseBest) or "Start on pad 1 and jump in order"))
    end
end
function Client:flyby(kind,id)
    if not Campaign.Ships[id] or (kind~="depart" and kind~="arrive") or not self.hud.Visible then return end
    if #self.traffic>=4 then local old=table.remove(self.traffic,1);old.model:Destroy() end
    local m=Art.ship(workspace,"player",id,1);m.Name="Local traffic";m:ScaleTo(2.0)
    local from=kind=="depart" and Vector3.new(-68,13,-83) or Vector3.new(70,17,-100)
    local to=kind=="depart" and Vector3.new(70,25,-119) or Vector3.new(-70,9,-76)
    m:PivotTo(CFrame.lookAt(from,to))
    table.insert(self.traffic,{model=m,from=from,to=to,start=self.clock})
end
function Client:trafficTick()
    for i=#self.traffic,1,-1 do
        local t=self.traffic[i];local a=math.clamp((self.clock-t.start)/5,0,1)
        if a>=1 or not self.hud.Visible then t.model:Destroy();table.remove(self.traffic,i)
        else local p=t.from:Lerp(t.to,a);t.model:PivotTo(CFrame.lookAt(p,t.to)) end
    end
end
return Client
