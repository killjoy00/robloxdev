-- Interactive station directory and local wayfinding. Never moves avatars or authorizes actions.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local shared=RS:WaitForChild("Shared")
local Layout=require(shared:WaitForChild("StarportLayout"))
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
    if c then new("UIStroke",o,{Color=c,Thickness=1,Transparency=.4}) end
end
local function label(parent,pos,size,t,c,max,align)
    local l=new("TextLabel",parent,{Position=pos,Size=size,Text=t,TextColor3=c or cream,Font=Enum.Font.GothamBold,TextScaled=true,TextWrapped=true,BackgroundTransparency=1,TextXAlignment=align or Enum.TextXAlignment.Center})
    new("UITextSizeConstraint",l,{MinTextSize=8,MaxTextSize=max or 18});return l
end
local function button(parent,pos,size,t,c,fn)
    local b=new("TextButton",parent,{Position=pos,Size=size,Text=t,BackgroundColor3=slate,TextColor3=c or cream,Font=Enum.Font.GothamBold,TextScaled=true,TextWrapped=true,BorderSizePixel=0})
    new("UITextSizeConstraint",b,{MinTextSize=8,MaxTextSize=16});corner(b,c);b.Activated:Connect(fn);return b
end
local function rootPart()
    local char=Players.LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart"),char and char:FindFirstChildOfClass("Humanoid")
end
local function mapPos(x,z)
    local a,b=Layout.mapPoint(x,z);return UDim2.fromScale(a,b)
end
local short={engineering="ENGINEERING",mission="MISSION",pilots="PILOTS",artifacts="ARTIFACTS",rivals="INTEL",simulator="SIMULATOR",records="RECORDS",recovery="RECOVERY",arcade="ARCADE",course="HOP",daily="DAILY",coop="CONVOY",styles="LIVERY",boards="GLOBAL",identity="OUTFITTER"}
function Nav.new(parent,hud,track,close)
    local self=setmetatable({track=track,close=close,markers={},time=0},Nav)
    local map=new("Frame",parent,{Name="StationDirectory",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.93,.82),BackgroundColor3=ink,BorderSizePixel=0,Visible=false})
    new("UISizeConstraint",map,{MaxSize=Vector2.new(820,680)});corner(map,cyan);self.map=map
    label(map,UDim2.fromScale(.04,.025),UDim2.fromScale(.79,.07),"STARPORT / STATION DIRECTORY",cyan,23,Enum.TextXAlignment.Left)
    button(map,UDim2.fromScale(.86,.025),UDim2.fromScale(.105,.07),"X",muted,close)
    self.subtitle=label(map,UDim2.fromScale(.04,.105),UDim2.fromScale(.92,.06),"Select a destination to highlight a walking route.",cream,16,Enum.TextXAlignment.Left)
    local floor=new("Frame",map,{Position=UDim2.fromScale(.04,.18),Size=UDim2.fromScale(.92,.70),BackgroundColor3=Color3.fromRGB(43,60,82),BorderSizePixel=0,ClipsDescendants=true})
    corner(floor,muted)
    local function area(x,z,w,h,c)
        local o=new("Frame",floor,{AnchorPoint=Vector2.new(.5,.5),Position=mapPos(x,z),Size=UDim2.fromScale(w/Layout.Floor[1],h/Layout.Floor[2]),BackgroundColor3=c,BorderSizePixel=0})
        corner(o);return o
    end
    area(0,-35,153,25,Color3.fromRGB(19,39,60))
    area(0,5,10,95,Color3.fromRGB(62,89,111))
    area(0,-15,152,8,Color3.fromRGB(62,89,111))
    area(0,29,152,7,Color3.fromRGB(62,89,111))
    area(-48,64,80,12,Color3.fromRGB(75,55,105))
    local function mark(id,x,z,c,txt,w,h)
        local tint=Color3.fromRGB(table.unpack(c))
        local b=button(floor,mapPos(x,z),UDim2.fromScale(w,h),txt,tint,function() track(id) end)
        b.AnchorPoint=Vector2.new(.5,.5)
        self.markers[id]=b
    end
    for i,id in ipairs(Campaign.ShipOrder) do
        local d=Layout.ship(i,id);local s=Campaign.Ships[id]
        mark("ship:"..id,d.x,d.z,s.color,string.format("%02d\n%s",i,s.name),.115,.17)
    end
    for _,s in ipairs(Layout.Stations) do
        if s.id~="secret" then mark(s.id,s.x,s.z,s.color,short[s.id] or s.name,.145,.11) end
    end
    mark("liftUp",Layout.Lift.lower[1],Layout.Lift.lower[3]+3,{100,220,244},"UPPER LIFT",.15,.095)
    local c=Layout.Course[1];mark("course",c.x+25,c.z,{180,149,255},"GRAVITY HOP",.32,.10)
    self.dot=new("Frame",floor,{AnchorPoint=Vector2.new(.5,.5),Position=mapPos(Layout.Spawn[1],Layout.Spawn[3]),Size=UDim2.fromOffset(13,13),BackgroundColor3=cream,BorderSizePixel=0,ZIndex=5})
    corner(self.dot,cyan)
    self.dotText=label(floor,UDim2.fromScale(.0,.0),UDim2.fromOffset(36,18),"YOU",cream,10);self.dotText.ZIndex=5;self.dotText.AnchorPoint=Vector2.new(.5,1)
    label(map,UDim2.fromScale(.04,.89),UDim2.fromScale(.65,.075),"North: ship berths  •  South: arrival and arcade",muted,13,Enum.TextXAlignment.Left)
    button(map,UDim2.fromScale(.72,.895),UDim2.fromScale(.24,.07),"CLEAR ROUTE",muted,function() track(nil) end)
    -- Compact contextual compass that leaves the touch movement corners clear.
    self.hud=new("Frame",hud,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.fromScale(.5,.303),Size=UDim2.fromScale(.42,.095),BackgroundColor3=ink,BackgroundTransparency=.12,BorderSizePixel=0,Visible=false})
    new("UISizeConstraint",self.hud,{MaxSize=Vector2.new(385,70)});corner(self.hud,cyan)
    self.title=label(self.hud,UDim2.fromScale(.035,.04),UDim2.fromScale(.84,.48),"",cyan,16,Enum.TextXAlignment.Left)
    self.distance=label(self.hud,UDim2.fromScale(.035,.53),UDim2.fromScale(.91,.39),"",cream,13,Enum.TextXAlignment.Left)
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
    if s.suspended then return "recovery","Resume saved flight" end
    local goal=Progression.next(s.profile,Campaign,Meta)
    if not s.profile.firstFlightSeen then return "ship:vanguard","Begin First Flight" end
    if goal.tab=="upgrades" then return "engineering",goal.title end
    if goal.tab=="pilots" then return "pilots",goal.title end
    if goal.tab=="fleet" and goal.id then return "ship:"..goal.id,goal.title end
    return "ship:"..s.selectedShip,"Prepare next flight"
end
function Nav:select(id)
    self.dest=id and Layout.destination(id,Campaign) or nil
    if self.beacon then self.beacon:Destroy();self.beacon=nil end
    if not self.dest then self.hud.Visible=false;self.subtitle.Text="Select a destination to highlight a walking route.";return end
    local d=self.dest;local c=Color3.fromRGB(table.unpack(d.color))
    self.subtitle.Text="Route selected: "..d.name
    self.title.Text=d.name;self.title.TextColor3=c
    local marker=new("Part",workspace,{Name="LocalStarportWaypoint",Size=Vector3.new(.4,.4,.4),Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,Transparency=1,Position=Vector3.new(d.x,2.5,d.z)})
    self.beacon=marker
    local gui=new("BillboardGui",marker,{Name="Guide",Size=UDim2.fromOffset(148,54),StudsOffset=Vector3.new(0,4.0,0),AlwaysOnTop=true,MaxDistance=150,LightInfluence=0})
    local bg=new("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=ink,BackgroundTransparency=.08,BorderSizePixel=0});corner(bg,c)
    self.worldText=label(bg,UDim2.fromScale(.02,.05),UDim2.fromScale(.96,.90),"▼\n"..d.name,c,16)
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
        self.distance.Text=d.id=="course" and "ARRIVED / STAND ON START PAD" or "ARRIVED / INTERACT WITH TERMINAL"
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
        self.distance.Text=string.format("%s   %d studs  •  follow waypoint",arrow,math.floor(distance+.5))
        if self.worldText then self.worldText.Text="▼\n"..(step.x==d.x and step.z==d.z and d.name or "CROSS AISLE") end
        if self.beacon then self.beacon.Position=Vector3.new(step.x,2.5,step.z) end
    end
end
return Nav
