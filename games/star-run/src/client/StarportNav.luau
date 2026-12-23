-- Interactive station directory and local wayfinding. Never moves avatars or authorizes actions.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local shared=RS:WaitForChild("Shared")
local Layout=require(shared:WaitForChild("StarportLayout"))
local Typography=require(shared:WaitForChild("Typography"))
local Fit=require(shared:WaitForChild("ScreenFit"))
local Campaign=require(shared:WaitForChild("Campaign"))
local Progression=require(shared:WaitForChild("Progression"))
local Meta=require(shared:WaitForChild("Meta"))
local Nav={}
Nav.__index=Nav
local cyan=Color3.fromRGB(101,231,248)
local amber=Color3.fromRGB(255,203,113)
local cream=Color3.fromRGB(225,240,250)
local muted=Color3.fromRGB(150,178,205)
local ink=Color3.fromRGB(14,26,45)
local slate=Color3.fromRGB(35,53,76)
local function new(class,parent,props)
    local o=Instance.new(class);for k,v in pairs(props) do o[k]=v end;o.Parent=parent;return o
end
local function corner(o,c)
    new("UICorner",o,{CornerRadius=UDim.new(0,8)})
    if c then new("UIStroke",o,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=c,Thickness=1,Transparency=.4}) end
end
local function label(parent,pos,size,t,c,max,align)
    local l=new("TextLabel",parent,{Position=pos,Size=size,Text=t,TextColor3=c or cream,Font=Enum.Font.SourceSansBold,TextScaled=false,TextSize=max or 18,TextWrapped=true,BackgroundTransparency=1,TextXAlignment=align or Enum.TextXAlignment.Center})
    return Typography.set(l,max or 18)
end
local function button(parent,pos,size,t,c,fn)
    local b=new("TextButton",parent,{Position=pos,Size=size,Text=t,BackgroundColor3=slate,TextColor3=c or cream,Font=Enum.Font.SourceSansBold,TextScaled=false,TextSize=16,TextWrapped=true,BorderSizePixel=0})
    corner(b,c);b.Activated:Connect(fn);return Typography.set(b,16)
end
local function rootPart()
    local char=Players.LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart"),char and char:FindFirstChildOfClass("Humanoid")
end
local function mapPos(x,z)
    local a,b=Layout.mapPoint(x,z);return UDim2.fromScale(a,b)
end
function Nav.new(parent,hud,track,close)
    local self=setmetatable({track=track,close=close,markers={},time=0},Nav)
    local map=new("Frame",parent,{Name="StationDirectory",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.94,.91),BackgroundColor3=ink,BorderSizePixel=0,Visible=false})
    new("UISizeConstraint",map,{MaxSize=Vector2.new(720,650)});corner(map,cyan);self.map=map
    label(map,UDim2.fromOffset(16,7),UDim2.new(1,-78,0,33),"STARPORT DIRECTORY",cream,21,Enum.TextXAlignment.Left)
    button(map,UDim2.new(1,-54,0,8),UDim2.fromOffset(42,38),"X",muted,close)
    self.subtitle=label(map,UDim2.fromOffset(16,42),UDim2.new(1,-32,0,32),"Tap a place to get directions.",cream,15,Enum.TextXAlignment.Left)
    local floor=new("Frame",map,{Position=UDim2.fromOffset(14,78),Size=UDim2.new(1,-28,1,-140),BackgroundColor3=Color3.fromRGB(39,56,77),BorderSizePixel=0,ClipsDescendants=true})
    corner(floor,muted)
    local function area(x,z,w,h,c)
        local o=new("Frame",floor,{AnchorPoint=Vector2.new(.5,.5),Position=mapPos(x,z),Size=UDim2.fromScale(w/Layout.Floor[1],h/Layout.Floor[2]),BackgroundColor3=c,BorderSizePixel=0})
        corner(o);return o
    end
    area(0,-25,35,36,Color3.fromRGB(24,75,86))
    area(0,14,18,60,Color3.fromRGB(69,97,111))
    for _,z in ipairs({5,40}) do area(0,z,140,9,Color3.fromRGB(54,76,95)) end
    area(-30,64,82,10,Color3.fromRGB(70,63,97))
    local function mark(id,x,z,c,txt,w,h)
        local tint=Color3.fromRGB(table.unpack(c))
        local b=button(floor,mapPos(x,z),UDim2.fromScale(w,h),txt,tint,function() track(id) end)
        b.AnchorPoint=Vector2.new(.5,.5);b.TextColor3=cream
        if id=="launch" then b.BackgroundColor3=cyan;b.TextColor3=ink;Typography.set(b,18,13) end
        self.markers[id]=b
    end
    for _,s in ipairs(Layout.Zones) do
        if s.id~="secret" then
            mark(s.id,s.x,s.id=="launch" and Layout.Bay.z or s.z,s.color,s.name,s.id=="launch" and .47 or .36,.17)
        end
    end
    -- Two secondary attractions remain accessible without crowding the map.
    button(map,UDim2.new(0,14,1,-52),UDim2.new(.49,-14,0,42),"GRAVITY HOP",cream,function() track("course") end)
    button(map,UDim2.new(.51,0,1,-52),UDim2.new(.49,-14,0,42),"OBSERVATION",cream,function() track("liftUp") end)
    self.dot=new("Frame",floor,{AnchorPoint=Vector2.new(.5,.5),Position=mapPos(Layout.Spawn[1],Layout.Spawn[3]),Size=UDim2.fromOffset(13,13),BackgroundColor3=cream,BorderSizePixel=0,ZIndex=5})
    corner(self.dot,cyan)
    self.dotText=label(floor,UDim2.fromScale(.0,.0),UDim2.fromOffset(36,18),"YOU",cream,10);self.dotText.ZIndex=5;self.dotText.AnchorPoint=Vector2.new(.5,1)

    -- Compact contextual compass that leaves the touch movement corners clear.
    self.hud=new("Frame",hud,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,94),Size=UDim2.new(.66,0,0,64),BackgroundColor3=ink,BackgroundTransparency=.12,BorderSizePixel=0,Visible=false})
    new("UISizeConstraint",self.hud,{MaxSize=Vector2.new(385,70)});corner(self.hud,cyan)
    self.title=label(self.hud,UDim2.fromScale(.035,.04),UDim2.fromScale(.84,.48),"",cyan,17,Enum.TextXAlignment.Left)
    self.distance=label(self.hud,UDim2.fromScale(.035,.53),UDim2.fromScale(.91,.39),"",cream,15,Enum.TextXAlignment.Left)
    button(self.hud,UDim2.fromScale(.87,.06),UDim2.fromScale(.10,.42),"X",muted,function() track(nil) end)
    return self
end
function Nav:visible(map,hud)
    self.map.Visible=map
    self.hud.Visible=hud and self.dest~=nil
    if self.beacon then self.beacon.Parent=hud and self.dest and workspace or nil end
end
function Nav:defaultGoal(s)
    if not s or s.loading or s.blocked then return nil end
    return "launch",s.suspended and "Resume run" or not s.profile.firstFlightSeen and "Start first flight" or "Start run"
end
function Nav:select(id)
    self.dest=id and Layout.destination(id,Campaign) or nil
    if self.beacon then self.beacon:Destroy();self.beacon=nil end
    if not self.dest then self.hud.Visible=false;self.subtitle.Text="Tap a place to get directions.";return end
    local d=self.dest;local c=Color3.fromRGB(table.unpack(d.color))
    self.subtitle.Text="Showing the way to "..d.name
    self.title.Text=d.name;self.title.TextColor3=c
    local marker=new("Part",workspace,{Name="LocalStarportWaypoint",Size=Vector3.new(.4,.4,.4),Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,Transparency=1,Position=Vector3.new(d.x,2.5,d.z)})
    self.beacon=marker
    local gui=new("BillboardGui",marker,{Name="Guide",Size=UDim2.fromOffset(184,58),StudsOffset=Vector3.new(0,4.0,0),AlwaysOnTop=true,MaxDistance=150,LightInfluence=0})
    local bg=new("Frame",Fit.sign(gui,self.hud),{Size=UDim2.fromScale(1,1),BackgroundColor3=ink,BackgroundTransparency=.08,BorderSizePixel=0});corner(bg,c)
    self.worldText=label(bg,UDim2.fromScale(.02,.05),UDim2.fromScale(.96,.90),"▼\n"..d.name,c,18)
    self.hud.Visible=true
end
function Nav:update(dt,showHud)
    self.time+=dt
    if self.time<.10 then return end
    self.time=0
    local hrp=rootPart()
    if not hrp then return end
    local x,z=hrp.Position.X,hrp.Position.Z
    if self.map.Visible then
        self.dot.Position=mapPos(x,z);self.dotText.Position=mapPos(x,z)
    end
    if not self.dest or not showHud then return end
    local d=self.dest
    local distance=Layout.distance(x,z,d)
    local step=Layout.route(x,z,d)
    if distance<7 then
        self.distance.Text=d.id=="course" and "Stand on pad 1" or "You're here"
        if self.worldText then self.worldText.Text="▼\n"..d.name end
        if self.beacon then self.beacon.Position=Vector3.new(d.x,2.5,d.z) end
    else
        local camera=workspace.CurrentCamera
        local heading=camera and camera.CFrame.LookVector
        local dx,dz=step.x-x,step.z-z
        local arrow="↑"
        if heading then
            local front=dx*heading.X+dz*heading.Z
            local side=dx*(-heading.Z)+dz*heading.X
            if math.abs(side)>math.abs(front) then arrow=side>0 and "→" or "←" else arrow=front>=0 and "↑" or "↓" end
        end
        self.distance.Text=string.format("%s   %d studs",arrow,math.floor(distance+.5))
        if self.worldText then self.worldText.Text="▼\n"..(step.x==d.x and step.z==d.z and d.name or "THIS WAY") end
        if self.beacon then self.beacon.Position=Vector3.new(step.x,2.5,step.z) end
    end
end
return Nav
