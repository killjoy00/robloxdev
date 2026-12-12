-- Cosmetic-only cinematics and adaptive rendering policy. Server time never
-- depends on this presentation, and every flourish can be reduced or skipped.
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local GuiService=game:GetService("GuiService")
local shared=RS:WaitForChild("Shared")
local Art=require(shared:WaitForChild("ShipArt"))
local Typography=require(shared:WaitForChild("Typography"))
local Quality=require(shared:WaitForChild("Quality"))
local I=require(shared:WaitForChild("PilotIdentity"))
local Campaign=require(shared:WaitForChild("Campaign"))
local Continuation=require(shared:WaitForChild("Continuation"))
local P={}
P.__index=P
local function new(class,parent,props)
    local o=Instance.new(class);for k,v in pairs(props or {}) do o[k]=v end;o.Parent=parent;return o
end
function P.new(root,viewport,world,camera,C)
    local self=setmetatable({root=root,viewport=viewport,world=world,camera=camera,C=C,q=Quality.new(),low=false,time=0,sequence=nil,quality="auto",reduced=false,highContrast=false,marks={},lastFrame=0},P)
    self.banner=new("Frame",root,{Position=UDim2.fromScale(.09,.34),Size=UDim2.fromScale(.82,.12),BackgroundColor3=C.bg,BackgroundTransparency=.10,BorderSizePixel=0,Visible=false,ZIndex=16})
    new("UICorner",self.banner,{CornerRadius=UDim.new(0,10)})
    new("UIStroke",self.banner,{Color=C.cyan,Thickness=1,Transparency=.3})
    self.title=new("TextLabel",self.banner,{Position=UDim2.fromScale(.03,.04),Size=UDim2.fromScale(.94,.50),Font=Enum.Font.SourceSansBold,TextColor3=C.cyan,TextScaled=false,TextSize=23,TextTruncate=Enum.TextTruncate.AtEnd,BackgroundTransparency=1,ZIndex=17})
    Typography.set(self.title,23,15)
    self.sub=new("TextLabel",self.banner,{Position=UDim2.fromScale(.03,.54),Size=UDim2.fromScale(.94,.39),Font=Enum.Font.SourceSans,TextColor3=C.white,TextScaled=false,TextSize=15,TextWrapped=true,BackgroundTransparency=1,ZIndex=17})
    Typography.set(self.sub,15,12)
    self.skip=new("TextButton",root,{Position=UDim2.fromScale(.80,.75),Size=UDim2.fromScale(.145,.038),BackgroundColor3=C.panel,Text="SKIP VISUAL",TextColor3=C.white,TextScaled=false,TextSize=13,Font=Enum.Font.SourceSansBold,Visible=false,ZIndex=17,BorderSizePixel=0})
    new("UICorner",self.skip,{CornerRadius=UDim.new(0,6)})
    self.skip.Activated:Connect(function() self:clear() end)
    self.banner.Size=UDim2.new(.82,0,0,100)
    Typography.fixed(self.skip,13);self.skip.Size=UDim2.fromOffset(112,34);self.skip.AnchorPoint=Vector2.new(1,0);self.skip.Position=UDim2.fromScale(.94,.70)
    -- Reusable marks, not per-frame instances.
    for i=1,18 do
        local mark=new("Frame",root,{AnchorPoint=Vector2.new(.5,.5),BackgroundColor3=C.cyan,BackgroundTransparency=.5,BorderSizePixel=0,ZIndex=15,Visible=false})
        self.marks[i]=mark
    end
    root.Destroying:Connect(function() self:playerList(false) end)
    return self
end
-- The native list can cover the HUD or the first ability on short screens.
-- Keep Roblox's menu and chat intact, and restore the player's prior list
-- preference whenever the flight ends and the station returns.
function P:playerList(flight)
    local starter=game:GetService("StarterGui")
    local kind=Enum.CoreGuiType.PlayerList
    if flight then
        if self.listBefore~=nil then return end
        local ok,enabled=pcall(starter.GetCoreGuiEnabled,starter,kind)
        if ok and pcall(starter.SetCoreGuiEnabled,starter,kind,false) then self.listBefore=enabled end
    elseif self.listBefore~=nil then
        if pcall(starter.SetCoreGuiEnabled,starter,kind,self.listBefore) then self.listBefore=nil end
    end
end
function P:clear()
    self.sequence=nil;self.banner.Visible=false;self.skip.Visible=false
    for _,m in ipairs(self.marks) do m.Visible=false end
    if self.savedCamera then self.camera.CFrame=self.savedCamera;self.savedCamera=nil end
    if self.formation then self.formation:Destroy();self.formation=nil end
end
function P:begin(kind,duration,title,sub,color,roster)
    self:clear()
    if self.reduced then return end
    self.sequence={kind=kind,start=self.time,duration=duration}
    self.title.Text=title;self.title.TextColor3=color or self.C.cyan;self.sub.Text=sub
    -- The combat HUD already announces arrivals, bosses and warp warnings.
    -- Do not cover live combat with a second banner or floating skip control.
    self.banner.Visible=kind=="departure";self.skip.Visible=kind=="departure"
    if kind=="departure" then
        self.banner.Position=UDim2.fromScale(.09,.065);self.banner.Size=UDim2.new(.82,0,0,56)
        self.title.TextSize=19;Typography.fixed(self.title,19);Typography.fixed(self.sub,14)
    else
        self.banner.Position=UDim2.fromScale(.09,.34);self.banner.Size=UDim2.new(.82,0,0,100)
        Typography.set(self.title,23,15);Typography.set(self.sub,15,12)
    end
    if kind=="departure" and roster then
        local folder=new("Folder",self.world,{Name="DepartureFormation"})
        self.formation=folder
        for _,m in ipairs(roster) do
            if m.active then
                local ship=Art.ship(folder,"player",m.shipId,1);ship.Name=tostring(m.id)
                Art.style(ship,m.paint or "standard");Art.decal(ship,m.identity and m.identity.decal or "none");Art.departure(ship,m.identity and m.identity.departure or "standard")
                ship:SetAttribute("FormationX",m.x);ship:SetAttribute("FormationZ",m.z);ship:PivotTo(CFrame.new(m.x,0,m.z+18))
            end
        end
    end
end
function P:observe(s,old)
    self:playerList(s.run~=nil)
    local settings=s.profile.settings or {}
    self.quality=Quality.valid(settings.quality) and settings.quality or "auto";self.reduced=settings.reduced==true;self.highContrast=settings.highContrast==true
    if self.reduced then self:clear();return end
    local r=s.run
    if not r then self:clear();return end
    local identity=r.personalIdentity or s.profile.identity or {}
    if r.phase=="coopDeparture" and (not old or old.phase~="coopDeparture") then
        self:begin("departure",math.max(.2,r.coopDepartureRemaining or 3.8),"CONVOY / DEPARTURE","All wings cleared. Forming up for hyperspace.",self.C.green,r.convoy)
    elseif old and r.phase~="coopDeparture" and old.phase=="coopDeparture" then self:clear()
    elseif old and (r.world~=old.world or r.mode~=old.mode) and r.phase=="combat" then
        local stage=r.mode=="archive" and Continuation.Archive or Campaign.Worlds[math.clamp(r.world,1,4)]
        self:begin("warp",2.4,stage.name,stage.subtitle or "Fleet has arrived",Color3.fromRGB(table.unpack(stage.color)))
    elseif not old and r.phase=="combat" then
        local stage=Campaign.Worlds[math.clamp(r.world,1,4)]
        self:begin("arrival",1.9,stage.name,stage.subtitle,self.C.cyan)
    elseif r.boss and (not old or not old.boss or old.world~=r.world) and r.phase=="combat" then
        local stage=r.mode=="archive" and Continuation.Archive or Campaign.Worlds[math.clamp(r.world,1,4)]
        self:begin("boss",2.2,string.upper(stage.bossName or "Archive guardian"),r.coop and "Raid contact / coordinate abilities" or "Heavy contact / prepare defenses",Color3.fromRGB(table.unpack(stage.color)))
    elseif old and r.stageClears>old.stageClears and r.phase~="ended" then
        local stage=Campaign.Worlds[math.clamp(old.world,1,4)]
        self:begin("victory",2.0,"SECTOR CLEARED",stage.name.." / fleet regrouping",self.C.green)
    elseif r.phase=="ended" and r.win and (not old or old.phase~="ended") then
        local spec=I.BySlot.celebration[identity.celebration or "standard"] or I.BySlot.celebration.standard
        self:begin("victory",2.8,"MISSION COMPLETE",spec.name.." / return to Starport",Color3.fromRGB(table.unpack(spec.color)))
    end
end
function P:tick(dt)
    self.time+=math.min(.25,dt)
    self.low=Quality.update(self.q,dt,self.quality) or self.reduced
    local t=self.sequence
    if not t then return end
    local a=math.clamp((self.time-t.start)/t.duration,0,1)
    if a>=1 then self:clear();return end
    if t.kind=="departure" and self.formation then
        for _,model in ipairs(self.formation:GetChildren()) do
            local x=model:GetAttribute("FormationX");local z=model:GetAttribute("FormationZ")
            local p=Vector3.new(x*(1-.2*a),.4+1.1*a,z+16*(1-a)-35*a*a*a)
            model:PivotTo(CFrame.new(p)*CFrame.Angles(0,-x*.016*(1-a),0))
        end
        self.sub.Text=a<.33 and "Flight crews ready / departure lanes open" or a<.70 and "Formation locked / engines online" or "Jumping into sector one"
    end
    local count=self.low and 6 or 18
    for i,m in ipairs(self.marks) do
        m.Visible=t.kind=="victory" and i<=count
        if m.Visible then
            local angle=i*2.39996
            local radius=t.kind=="victory" and (.04+.40*a) or t.kind=="boss" and (.43-.30*a) or t.kind=="arrival" and (.12+.22*a) or (.07+.44*((a+i*.057)%1))
            local x=.5+math.cos(angle)*radius
            local y=.49+math.sin(angle)*radius*.65
            m.Position=UDim2.fromScale(x,y);m.Size=t.kind=="victory" and UDim2.fromOffset(3+i%3*2,3+i%3*2) or t.kind=="boss" and UDim2.fromOffset(3,10+i%3*4) or UDim2.fromScale(.005,.02+.065*a)
            m.Rotation=t.kind=="victory" and i*37 or math.deg(angle)+90
            m.BackgroundColor3=self.title.TextColor3;m.BackgroundTransparency=.25+.65*a
        end
    end
    self.banner.BackgroundTransparency=.10+.65*math.max(0,(a-.74)/.26)
end
function P:focus(r,choices,primary,activeButtons)
    if not string.find(tostring(UIS:GetLastInputType()),"Gamepad",1,true) then return end
    local phase=r and r.phase or "lobby"
    if self.focusPhase==phase then return end
    self.focusPhase=phase
    if not r then return end
    if phase=="combat" then
        GuiService.SelectedObject=nil
    else
        for _,b in ipairs(choices) do if b.Visible and b.Active then GuiService.SelectedObject=b;return end end
        if primary and primary.Visible and primary.Active then GuiService.SelectedObject=primary end
    end
end
return P
