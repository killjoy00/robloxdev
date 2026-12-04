-- Player-local UI, animation and transition layer over the replicated walkable station.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Prompts=game:GetService("ProximityPromptService")
local UIS=game:GetService("UserInputService")
local shared=RS:WaitForChild("Shared")
local Layout=require(shared:WaitForChild("StarportLayout"))
local Campaign=require(shared:WaitForChild("Campaign"))
local Meta=require(shared:WaitForChild("Meta"))
local Choices=require(shared:WaitForChild("Choices"))
local Art=require(shared:WaitForChild("ShipArt"))
local Client={}
Client.__index=Client
local cyan=Color3.fromRGB(100,232,250)
local amber=Color3.fromRGB(255,198,104)
local mint=Color3.fromRGB(111,238,184)
local white=Color3.fromRGB(235,245,255)
local muted=Color3.fromRGB(176,201,221)
local dark=Color3.fromRGB(20,34,53)
local function new(class,parent,props)
    local o=Instance.new(class);for k,v in pairs(props) do o[k]=v end;o.Parent=parent;return o
end
local function rounded(o,c)
    new("UICorner",o,{CornerRadius=UDim.new(0,10)})
    new("UIStroke",o,{Color=c or cyan,Transparency=.48,Thickness=1})
end
local function text(parent,pos,size,t,color,max,font)
    local l=new("TextLabel",parent,{Position=pos,Size=size,Text=t,TextColor3=color or white,Font=font or Enum.Font.GothamBold,TextScaled=true,TextWrapped=true,BackgroundTransparency=1})
    new("UITextSizeConstraint",l,{MinTextSize=9,MaxTextSize=max or 20});return l
end
local function button(parent,pos,size,t,fn,color)
    local b=new("TextButton",parent,{Position=pos,Size=size,Text=t,TextColor3=color or white,Font=Enum.Font.GothamBold,TextScaled=true,TextWrapped=true,BackgroundColor3=dark,BackgroundTransparency=.08,BorderSizePixel=0})
    new("UITextSizeConstraint",b,{MinTextSize=10,MaxTextSize=17});rounded(b,color);b.Activated:Connect(fn);return b
end
local function frame(parent,pos,size)
    return new("Frame",parent,{Position=pos,Size=size,BackgroundTransparency=1,BorderSizePixel=0})
end
local function ready(s)
    return s and not s.loading and not s.busy and not s.blocked and not s.run
end
function Client.new(root,openExisting,send,settings,cue)
    local self=setmetatable({root=root,openExisting=openExisting,send=send,settings=settings,cue=cue,panel=false,clock=0,animations={},simIndex=1,best=0},Client)
    local gui=new("ScreenGui",Players.LocalPlayer:WaitForChild("PlayerGui"),{Name="StarportOneHUD",ResetOnSpawn=false,DisplayOrder=15,Enabled=false})
    self.gui=gui
    self.hud=frame(gui,UDim2.fromScale(0,0),UDim2.fromScale(1,1))
    local banner=new("Frame",self.hud,{Position=UDim2.fromScale(.018,.025),Size=UDim2.fromScale(.42,.12),BackgroundColor3=dark,BackgroundTransparency=.18,BorderSizePixel=0})
    rounded(banner,cyan)
    self.header=text(banner,UDim2.fromScale(.04,.04),UDim2.fromScale(.92,.45),"STARPORT ONE",cyan,24)
    self.status=text(banner,UDim2.fromScale(.04,.52),UDim2.fromScale(.92,.43),"Walk up to a ship to launch.",white,14,Enum.Font.Gotham)
    self.cores=text(self.hud,UDim2.fromScale(.68,.025),UDim2.fromScale(.30,.055),"CORES 0",amber,21)
    self.quick=button(self.hud,UDim2.fromScale(.70,.10),UDim2.fromScale(.28,.065),"QUICK LAUNCH",function() self:open(self.state and self.state.suspended and "recovery" or "ship:"..(self.state and self.state.selectedShip or "vanguard")) end,cyan)
    button(self.hud,UDim2.fromScale(.70,.175),UDim2.fromScale(.28,.055),"STATION MAP",function() self:openCustom("map") end,white)
    button(self.hud,UDim2.fromScale(.70,.238),UDim2.fromScale(.28,.055),"SOUND",function() self:openCustom("sound") end,muted)
    self.tip=text(self.hud,UDim2.fromScale(.25,.87),UDim2.fromScale(.50,.065),"Explore the station • approach a terminal to interact",white,15)
    self.back=button(gui,UDim2.fromScale(.018,.951),UDim2.fromScale(.27,.046),"← STARPORT",function() self:close() end,cyan)
    self.back.Visible=false
    self.modal=new("Frame",gui,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.50),Size=UDim2.fromScale(.84,.72),BackgroundColor3=dark,BorderSizePixel=0,Visible=false})
    new("UISizeConstraint",self.modal,{MaxSize=Vector2.new(620,540)});rounded(self.modal,cyan)
    self.modalTitle=text(self.modal,UDim2.fromScale(.055,.03),UDim2.fromScale(.78,.105),"",cyan,25)
    button(self.modal,UDim2.fromScale(.85,.035),UDim2.fromScale(.115,.09),"X",function() self:close() end,muted)
    self.body=text(self.modal,UDim2.fromScale(.055,.15),UDim2.fromScale(.89,.43),"",white,17,Enum.Font.Gotham)
    self.body.TextYAlignment=Enum.TextYAlignment.Top
    self.buttons={}
    for i=1,3 do
        local b=button(self.modal,UDim2.fromScale(.055,.59+(i-1)*.125),UDim2.fromScale(.89,.105),"",function() local f=self.handlers and self.handlers[i];if f then f() end end,cyan)
        self.buttons[i]=b
    end
    self.arcadeArea=new("Frame",self.modal,{Position=UDim2.fromScale(.055,.32),Size=UDim2.fromScale(.89,.48),BackgroundColor3=Color3.fromRGB(9,20,37),Visible=false,ClipsDescendants=true,BorderSizePixel=0});rounded(self.arcadeArea,cyan)
    self.target=button(self.arcadeArea,UDim2.fromScale(.2,.2),UDim2.fromScale(.22,.27),"TAP",function() self:hit() end,mint)
    self.cinema=new("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(5,10,21),BackgroundTransparency=1,Visible=false,BorderSizePixel=0})
    self.cinemaTitle=text(self.cinema,UDim2.fromScale(.10,.065),UDim2.fromScale(.80,.10),"",cyan,28)
    self.cinemaCaption=text(self.cinema,UDim2.fromScale(.08,.78),UDim2.fromScale(.84,.08),"",white,18)
    self.skip=button(self.cinema,UDim2.fromScale(.72,.89),UDim2.fromScale(.25,.075),"SKIP",function() self:skipCinema() end,white)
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
    local inPort=not loading and not flight
    local cinema=self.transition~=nil
    self.root.Visible=(not cinema) and (loading or flight or (inPort and self.panel))
    self.gui.Enabled=cinema or inPort
    self.hud.Visible=inPort and not self.panel and not self.custom and not cinema
    self.back.Visible=inPort and self.panel and not cinema
    self.modal.Visible=inPort and self.custom~=nil and not cinema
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
    self.panel=false;self.custom=nil;self.arcadeEnd=nil;self.arcadeArea.Visible=false
    self:visibility()
end
function Client:open(id)
    if not self.state or self.state.run or self.state.loading or self.state.blocked or self.transition then return end
    local tab,key=Layout.resolve(id,Campaign.Ships,Meta.Pilots,Choices.Artifacts)
    if not tab then return end
    self.cue("card",.3,1.18)
    if self.state.suspended and tab~="records" and tab~="arcade" and tab~="secret" then tab="recovery";key=nil end
    if tab=="fleet" or tab=="pilots" or tab=="upgrades" or tab=="rivals" or tab=="artifacts" or (tab=="recovery" and self.state.suspended) then
        self.custom=nil;self.panel=true
        self.openExisting(tab,key)
        self:visibility()
    else self:openCustom(tab) end
end
function Client:content(title,body,options)
    self.modalTitle.Text=title;self.body.Text=body;self.handlers={};self.arcadeArea.Visible=false
    self.body.Size=UDim2.fromScale(.89,.43)
    for i,b in ipairs(self.buttons) do local o=options and options[i];b.Visible=o~=nil;b.Text=o and o[1] or "";self.handlers[i]=o and o[2] end
end
function Client:openCustom(kind)
    if not ready(self.state) or self.transition then return end
    self.panel=false;self.custom=kind;self.arcadeEnd=nil
    local s=self.state;local stats=s.profile.stats
    if kind=="mission" then
        local lines={}
        for i,w in ipairs(Campaign.Worlds) do table.insert(lines,i.." · "..w.name.." — "..w.bossName) end
        self:content("MISSION CONTROL","Four sectors. Your build carries between worlds. Choose expedition routes, survive the Citadel, then bank rewards or continue into Endless.\n\n"..table.concat(lines,"\n"),{{"INSPECT SELECTED SHIP",function() self:open("ship:"..s.selectedShip) end},{"FLIGHT SIMULATOR",function() self:openCustom("simulator") end}})
    elseif kind=="records" then
        local p=s.profile
        self:content("FLIGHT RECORDS",string.format("Cores  %d\nFurthest world  %d/4\nBest Endless depth  %d\nArchive clears  %d\nRivals defeated  %d\nMost damage prevented  %d\nBest Seeker / Arc  %d / %d",p.cores,stats.maxWorld or 0,stats.maxEndless or 0,stats.archiveCleared or 0,stats.rivalsDefeated or 0,math.floor(stats.maxPrevented or 0),stats.maxSeeker or 0,stats.maxArc or 0),{{"RIVAL INTELLIGENCE",function() self:open("rivals") end}})
    elseif kind=="simulator" then
        local id=Campaign.ShipOrder[self.simIndex];local ship=Campaign.Ships[id]
        self:content("FLIGHT SIMULATOR","Test any of the seven chassis, including locked ships. Your current Hangar upgrades apply. Simulator flights never grant Cores, unlocks, rival changes, or saved checkpoints.\n\n"..ship.name.." / "..ship.role.."\n"..ship.description,{{"TEST "..string.upper(ship.name),function() self:depart("simulate",id) end},{"NEXT SHIP  ›",function() self.simIndex=self.simIndex%#Campaign.ShipOrder+1;self:openCustom("simulator") end},{s.profile.firstFlightSeen and "REPLAY FIRST FLIGHT" or "BEGIN FIRST FLIGHT",function() self:depart("firstFlight") end}})
    elseif kind=="recovery" then
        self:content("RECOVERY BAY","Recovery crews stand ready. You have no suspended flight. Pause during a campaign to save your exact build and return here.",{{"GO TO FLIGHT DECK",function() self:open("ship:"..s.selectedShip) end}})
    elseif kind=="map" then
        self:content("STATION DIRECTORY","NORTH / Seven ships on the flight deck\nWEST / Engineering · Intelligence · Simulator\nEAST / Pilot lounge · Artifact vault · Arcade\nCENTER / Mission Control\nSOUTH / Arrival · Recovery · Flight Records\n\nWalk to a terminal and use its interaction prompt.",{{"SHIP SHORTCUT",function() self:open("ship:"..s.selectedShip) end},{"ENGINEERING SHORTCUT",function() self:open("engineering") end},{"CREW SHORTCUT",function() self:open("pilots") end}})
    elseif kind=="sound" then
        self:content("STATION AUDIO","Choose a comfortable mix for flight and the station.",{{"MUSIC / "..self.settings("music",false),function() self.settings("music",true);self:openCustom("sound") end},{"SFX / "..self.settings("effects",false),function() self.settings("effects",true);self:openCustom("sound") end}})
    elseif kind=="secret" then
        self:content("UNIDENTIFIED TRANSMISSION","...carrier frequency 17...\n...two coordinates...\n...the Custodian remembers...\n\nA curious transmission from beyond the Citadel. Keep an eye out for signals on your expeditions.",{{"RETURN TO STATION",function() self:close() end}})
    elseif kind=="arcade" then
        self:content("SIGNAL ARCADE","Tap the moving signal as many times as possible in 15 seconds. No Cores or persistent rewards.\n\nSession best: "..self.best,{{"START REFLEX TEST",function() self:startArcade() end}})
    end
    self:visibility()
end
function Client:startArcade()
    self.arcadeScore=0;self.arcadeEnd=self.clock+15;self.arcadeRandom=Random.new()
    self.modalTitle.Text="SIGNAL ARCADE / 15s"
    self.body.Size=UDim2.fromScale(.89,.13);self.body.Text="Signals intercepted: 0"
    for _,b in ipairs(self.buttons) do b.Visible=false end
    self.arcadeArea.Visible=true;self.target.Position=UDim2.fromScale(.39,.32)
end
function Client:hit()
    if not self.arcadeEnd or self.clock>=self.arcadeEnd then return end
    self.arcadeScore+=1
    self.cue("pulse",.20,1.5)
    self.body.Text="Signals intercepted: "..self.arcadeScore
    self.target.Position=UDim2.fromScale(self.arcadeRandom:NextNumber(.03,.75),self.arcadeRandom:NextNumber(.04,.69))
end
function Client:scan()
    local port=workspace:FindFirstChild("StarportOne");if not port then return end
    for _,o in ipairs(port:GetChildren()) do
        local kind=o:GetAttribute("PortAnimation")
        if kind and not self.animations[o] and (o:IsA("Model") or o:IsA("BasePart")) then self.animations[o]={kind=kind,base=o:GetPivot(),phase=o:GetAttribute("Phase") or 0} end
    end
    local s=self.state
    if not s or s.loading then return end
    for _,o in ipairs(port:GetChildren()) do
        if o:IsA("BasePart") then
            local q=o:FindFirstChildOfClass("ProximityPrompt")
            local id=q and q:GetAttribute("StarportId")
            if id and string.sub(id,1,5)=="ship:" then
                local ship=string.sub(id,6);local spec=Campaign.Ships[ship]
                if spec then
                    local owned=Campaign.owned(s.profile,ship)
                    q.ActionText=owned and "Board / inspect" or "Inspect locked ship"
                    local g=o:FindFirstChild("StationSign");local label=g and g:FindFirstChild("Subtitle",true)
                    if label then label.Text=owned and (s.selectedShip==ship and "SELECTED / READY" or spec.role.." / READY") or "LOCKED / "..spec.role end
                end
            end
        end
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
    if t.gate and t.gate.Parent then t.gate:PivotTo(t.gateBase) end
    if t.source and t.source.Parent then for _,p in ipairs(t.source:GetDescendants()) do if p:IsA("BasePart") then p.LocalTransparencyModifier=0 end end end
    self.transition=nil;self:restoreCamera()
end
function Client:depart(name,arg)
    local s=self.state
    if self.transition or not ready(s) or s.pendingPurchase or (s.suspended and name~="resumeFlight") then return false end
    if name=="resumeFlight" and not s.suspended then return false end
    local requested=(name=="launchShip" or name=="simulate") and arg or s.selectedShip
    local id=(name=="firstFlight" or ((name=="launch" or name=="launchShip") and not s.profile.firstFlightSeen)) and "vanguard" or requested
    if not Campaign.Ships[id] then return false end
    if name=="launchShip" and not Campaign.owned(s.profile,requested) then return false end
    self.arcadeEnd=nil;self.panel=false;self.custom=nil
    self.cue("start",.43,.91)
    local t={kind="depart",name=name,arg=arg,start=self.clock,id=id}
    self.transition=t;self.cinema.BackgroundTransparency=1
    self.cinemaTitle.Text=name=="simulate" and "SIMULATION LAUNCH" or name=="resumeFlight" and "RECOVERING SAVED FLIGHT" or "DEPARTURE AUTHORIZED"
    self.cinemaCaption.Text="Boarding "..Campaign.Ships[id].name.." · engines online"
    local port=workspace:FindFirstChild("StarportOne");local source=port and port:FindFirstChild("Berth_"..id)
    if source and source:IsA("Model") and workspace.CurrentCamera then
        t.source=source;t.base=source:GetPivot();t.model=source:Clone();t.model.Name="Local departure";t.model.Parent=workspace
        t.gate=port:FindFirstChild("Gate_"..id);if t.gate then t.gateBase=t.gate:GetPivot() end
        for _,p in ipairs(source:GetDescendants()) do if p:IsA("BasePart") then p.LocalTransparencyModifier=1 end end
        workspace.CurrentCamera.CameraType=Enum.CameraType.Scriptable
    end
    self:visibility();return true
end
function Client:commitDeparture()
    local t=self.transition
    if not t or t.kind~="depart" or t.sent then return end
    t.sent=self.clock;self.cinemaCaption.Text="Establishing flight link..."
    self.send(t.name,t.arg)
end
function Client:skipCinema()
    if not self.transition then return end
    if self.transition.kind=="depart" then self:commitDeparture()
    else self:cleanup();self:visibility() end
end
function Client:arrive(previous,s)
    self.panel=false;self.custom=nil
    self.cue("card",.32,.86)
    local dead=previous.phase=="ended" and (previous.firstFlight or previous.hull<=0)
    local t={kind="arrive",start=self.clock,base=CFrame.new(-25,2.5,48)}
    self.transition=t;self.cinema.BackgroundTransparency=.12
    self.cinemaTitle.Text=dead and "PILOT RECOVERED" or s.suspended and "FLIGHT SUSPENDED" or "WELCOME BACK"
    self.cinemaCaption.Text=dead and "Recovery capsule safely docked." or s.suspended and "Your exact flight state is saved." or "Docking at Starport One."
    if workspace.CurrentCamera then
        t.model=dead and Art.escapePod(workspace) or Art.ship(workspace,"player",previous.shipId,1)
        t.model.Name="Local arrival";t.model:ScaleTo(2.1);workspace.CurrentCamera.CameraType=Enum.CameraType.Scriptable
    end
end
function Client:update(s)
    local previous=self.state
    self.state=s
    if s.run and self.transition then self:cleanup() end
    if s.run then self.panel=false;self.custom=nil
    elseif previous and previous.run and not s.blocked then self:cleanup();self:arrive(previous.run,s)
    elseif s.blocked then self:cleanup();self.panel=false;self.custom=nil
    end
    if not s.run then
        self.cores.Text="CORES  "..s.profile.cores
        self.quick.Text=s.suspended and "RESUME FLIGHT" or "QUICK LAUNCH"
        self.status.Text=s.loading and "Connecting..." or s.practice and "Practice session / saves off" or s.suspended and "Saved flight awaits in Recovery Bay" or s.busy and "Saving profile..." or not s.profile.firstFlightSeen and "Visit Vanguard for your First Flight" or ("Pilot: "..Meta.Pilots[s.selectedPilot].name)
        if s.message and s.message~="" then self.tip.Text=s.message else self.tip.Text="Explore the station • approach a terminal to interact" end
    end
    self:visibility()
end
function Client:tick(dt)
    self.clock+=dt
    if self.arcadeEnd then
        local left=math.max(0,self.arcadeEnd-self.clock);self.modalTitle.Text="SIGNAL ARCADE / "..math.ceil(left).."s"
        if left<=0 then self.arcadeEnd=nil;self.best=math.max(self.best,self.arcadeScore);self:content("SIGNAL ARCADE","Intercepted "..self.arcadeScore.." signals!\nSession best: "..self.best,{{"PLAY AGAIN",function() self:startArcade() end},{"RETURN TO STATION",function() self:close() end}}) end
    end
    local t=self.transition
    if t then
        local elapsed=self.clock-t.start
        local camera=workspace.CurrentCamera
        if t.kind=="depart" then
            local a=math.clamp(elapsed/2.8,0,1)
            if t.model and camera then
                local base=t.base.Position;local lift=math.clamp((a-.12)/.88,0,1)
                local pos=base+Vector3.new(0,6*lift,-63*lift*lift)
                t.model:PivotTo(CFrame.new(pos))
                if t.gate and t.gate.Parent then t.gate:PivotTo(t.gateBase*CFrame.new(0,10*math.clamp(a*3,0,1),0)) end
                for _,p in ipairs(t.model:GetDescendants()) do if p:IsA("BasePart") and p.Name=="EngineTrail" then p.Transparency=.7-.5*lift end end
                camera.CameraType=Enum.CameraType.Scriptable
                camera.CFrame=CFrame.lookAt(base+Vector3.new(17-5*a,10+3*a,22-10*a),pos)
            end
            self.cinema.BackgroundTransparency=t.model and (1-math.clamp((a-.72)*3.6,0,1)) or .18
            if a>=1 then self:commitDeparture() end
            if t.sent and self.clock-t.sent>9 and not (self.state and self.state.busy) then
                self:cleanup();self.tip.Text="Flight not confirmed. Try the ship terminal again.";self:visibility()
            end
        else
            local a=math.clamp(elapsed/1.9,0,1)
            if t.model and camera then
                local pos=t.base.Position+Vector3.new(0,11*(1-a)^2,-15*(1-a))
                t.model:PivotTo(CFrame.new(pos))
                camera.CameraType=Enum.CameraType.Scriptable;camera.CFrame=CFrame.lookAt(t.base.Position+Vector3.new(14,10,-15),pos)
            end
            self.cinema.BackgroundTransparency=t.model and math.clamp(a*3,0,1) or .14
            if a>=1 then self:cleanup();self:visibility() end
        end
    end
    if not self.gui.Enabled or (self.state and self.state.run) then return end
    if not self.lastScan or self.clock-self.lastScan>1.5 then self.lastScan=self.clock;self:scan() end
    if not self.lastAnim or self.clock-self.lastAnim>=.05 then
        self.lastAnim=self.clock
        for o,v in pairs(self.animations) do
            if not o.Parent then self.animations[o]=nil
            elseif v.kind=="droid" then o:PivotTo(v.base*CFrame.new(math.sin(self.clock*.7+v.phase)*1.6,math.sin(self.clock*2+v.phase)*.30,math.cos(self.clock*.7+v.phase)*.9)*CFrame.Angles(0,math.sin(self.clock*.7+v.phase)*.4,0))
            elseif v.kind=="crew" then o:PivotTo(v.base*CFrame.Angles(0,math.sin(self.clock*.6+v.phase)*.18,0))
            elseif v.kind=="fleet" then local p=v.base.Position;o:PivotTo(CFrame.new(-76+((self.clock*3+v.phase*26)%152),p.Y,p.Z)*CFrame.Angles(0,math.pi*.5,0))
            elseif v.kind=="gem" or v.kind=="hologram" then o:PivotTo(v.base*CFrame.new(0,math.sin(self.clock*1.5+v.phase)*.24,0)*CFrame.Angles(0,self.clock*.8,0)) end
        end
    end
end
return Client
