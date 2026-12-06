-- Starport architecture and visual identity. Cosmetic pieces stay anchored.
local D={}
local TextService=game:GetService("TextService")
local Typography=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Typography"))
local V=Vector3.new
local CF=CFrame.new
local RGB=Color3.fromRGB
local N=Enum.Material.Neon
local MET=Enum.Material.Metal
local palette={ink=RGB(25,38,59),navy=RGB(37,55,79),silver=RGB(109,137,159),cream=RGB(218,231,235),cyan=RGB(83,218,239),blue=RGB(91,157,219),amber=RGB(255,183,84),mint=RGB(98,229,182),pink=RGB(247,144,201),purple=RGB(178,154,244)}
local function p(parent,name,size,pose,tint,material,solid,shape)
    local o=Instance.new("Part");o.Name=name;o.Size=size;o.CFrame=typeof(pose)=="CFrame" and pose or CF(pose)
    o.Color=tint;o.Material=material or Enum.Material.SmoothPlastic;o.Anchored=true;o.CanCollide=solid==true;o.CanTouch=false;o.CanQuery=solid==true
    o.CastShadow=solid==true;o.TopSurface=Enum.SurfaceType.Smooth;o.BottomSurface=Enum.SurfaceType.Smooth;if shape then o.Shape=shape end;o.Parent=parent;return o
end
local function b(parent,name,sx,sy,sz,x,y,z,c,m,solid)
    return p(parent,name,V(sx,sy,sz),V(x,y,z),c,m,solid)
end
-- High-density signs: explicit integer text sizes on bounded, fixed canvases.
-- Measure real glyph bounds against the fixed canvas, including live leaderboard updates.
local function panel(parent,name,sx,sy,x,y,z,title,subtitle,c,face)
    local plate=b(parent,name,sx,sy,.24,x,y,z,palette.ink,Enum.Material.SmoothPlastic)
    local density=math.min(90,math.floor(1536/math.max(sx,sy)),math.floor(96/(sy*(subtitle~="" and .43 or .68))))
    local w,h=math.floor(sx*density),math.floor(sy*density)
    local g=Instance.new("SurfaceGui");g.Name="CrispSign";g.Face=face or Enum.NormalId.Back;g.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize;g.CanvasSize=Vector2.new(w,h);g.LightInfluence=0;g.MaxDistance=180;g.Parent=plate
    local bg=Instance.new("Frame");bg.Size=UDim2.fromScale(1,1);bg.BackgroundColor3=palette.ink;bg.BorderSizePixel=0;bg.Parent=g
    local bar=Instance.new("Frame");bar.Size=UDim2.fromScale(.021,1);bar.BackgroundColor3=c;bar.BorderSizePixel=0;bar.Parent=bg
    local function line(name,t,top,height,size,col,font,wrap)
        local l=Instance.new("TextLabel");l.Name=name;l.BackgroundTransparency=1;l.Position=UDim2.fromScale(.045,top);l.Size=UDim2.fromScale(.91,height)
        l.Text=t;l.TextColor3=col;l.TextScaled=false;l.TextSize=math.floor(math.clamp(size,14,96));l.TextWrapped=wrap==true;l.TextStrokeTransparency=1
        if not wrap then l.TextTruncate=Enum.TextTruncate.AtEnd end
        l.Font=font;l.TextXAlignment=Enum.TextXAlignment.Center;l.TextYAlignment=Enum.TextYAlignment.Center;l.Parent=bg
        return l
    end
    line("Title",title,.04,subtitle~="" and .54 or .92,h*(subtitle~="" and .43 or .68),c,Enum.Font.SourceSansBold,false)
    local sub=line("Subtitle",subtitle,.60,.34,h*.25,palette.cream,Enum.Font.SourceSans,true)
    if string.sub(name,1,8)=="Ranking_" then
        sub.Position=UDim2.fromScale(.045,.37);sub.Size=UDim2.fromScale(.91,.59);sub.TextSize=math.floor(h*.13);sub.TextYAlignment=Enum.TextYAlignment.Top
        local titleLabel=bg:FindFirstChild("Title");titleLabel.Position=UDim2.fromScale(.045,.02);titleLabel.Size=UDim2.fromScale(.91,.32);titleLabel.TextSize=math.floor(h*.23)
    end
    for _,label in ipairs({bg:FindFirstChild("Title"),sub}) do
        local preferred=label.TextSize
        local width=math.floor(w*label.Size.X.Scale)-6
        local height=math.floor(h*label.Size.Y.Scale)-4
        local function fit()
            label.TextSize=Typography.choose(preferred,math.min(preferred,14),width,height,function(size,available)
                local bounds=TextService:GetTextSize(label.Text,size,label.Font,Vector2.new(label.TextWrapped and available or 100000,100000))
                return bounds.X,bounds.Y
            end)
        end
        fit();label:GetPropertyChangedSignal("Text"):Connect(fit)
    end
    return plate
end
local function ring(root,x,y,z,r,c,axis,count)
    for i=1,count do
        local a=i*math.pi*2/count
        local pose=CF(x,y,z)*(axis or CF())*CF(math.cos(a)*r,0,math.sin(a)*r)*CFrame.Angles(0,-a,0)
        p(root,"Orbital band",V(.20,.16,2*r*math.sin(math.pi/count)*.98),pose,c,Enum.Material.SmoothPlastic)
    end
end
local function light(part,c,brightness,range)
    local l=Instance.new("PointLight");l.Color=c;l.Brightness=brightness;l.Range=range;l.Shadows=false;l.Parent=part
end
function D.shell(root,L)
    -- Sparse broad roof beams and softly illuminated ceiling panels.
    for _,z in ipairs({-45,-12,25,59}) do
        b(root,"Structural beam",158,1.45,2.6,0,22,z,palette.navy,MET)
        for _,x in ipairs({-58,58}) do
            b(root,"Frame column",1.8,22,2,x,11,z,palette.silver,MET,true)
        end
        for _,x in ipairs({-40,0,40}) do
            local l=b(root,"Wide luminaire",24,.28,1.9,x,21.2,z,palette.cream,N)
            if z==-12 or z==25 then light(l,RGB(221,239,255),.85,40) end
        end
    end
    for _,side in ipairs({-1,1}) do
        b(root,"Ceiling wing",52,.7,141,side*55,23,0,RGB(131,150,172),Enum.Material.SmoothPlastic)
        b(root,"Wall light",.30,.42,132,side*79.7,18,0,palette.cream,N)
    end
    -- The central sign is the only large sign visible in the arrival sightline.
    panel(root,"Launch marquee",28,5,0,12.5,-10,"START RUN","BOARD YOUR SHIP",palette.cyan)
    for _,side in ipairs({-1,1}) do b(root,"Marquee support",.68,12,.85,side*14.4,6,-10.3,palette.silver,MET,false) end
    -- Small side-wing directions, physically outside the central lane.
    panel(root,"Station marque",25,3.4,0,8.8,69,"STARPORT ONE","ORBITAL TERMINAL",palette.cream,Enum.NormalId.Front)
    -- A few architectural details, not rows of floating exhibits.
    for _,x in ipairs({-65,65}) do
        b(root,"Lounge seat",10,.55,2.3,x,1.4,43,palette.cream,nil,true)
        b(root,"Lounge back",10,1.5,.45,x,2.2,44.1,palette.navy,nil,true)
        for _,dx in ipairs({-3.7,3.7}) do b(root,"Seat foot",.8,1.1,.7,x+dx,.55,43,palette.silver,MET,true) end
    end
    ring(root,45,36,-120,45,RGB(135,178,218),CFrame.Angles(.30,.08,.36),28)
    local board=panel(root,"TrafficBoard",17,2.8,18,19.8,67.5,"STARPORT TRAFFIC","0 docked  /  0 in flight",palette.mint,Enum.NormalId.Front)
    board:SetAttribute("TrafficBoard",true)
end
function D.launchBay(root,L)
    local bay=L.Bay
    b(root,"Launch platform",32,.72,34,bay.x,.36,bay.z,palette.silver,MET,true)
    b(root,"Launch deck inset",29,.10,31,bay.x,.77,bay.z,palette.ink,nil,false)
    b(root,"Ship landing pad",20,.34,24,bay.x,.97,bay.z,palette.navy,MET,false)
    for _,side in ipairs({-1,1}) do
        b(root,"Platform shoulder",1.2,.3,31,side*15.3,.87,bay.z,palette.cream,nil,false)
        b(root,"Boarding rail",.42,.14,30,side*13.8,.89,bay.z,palette.cyan,N)
        b(root,"Gate column",2.3,15,2.5,side*17.5,7.5,bay.gateZ,palette.silver,MET,true)
        b(root,"Gate accent",.28,12,.28,side*16.1,7.0,bay.gateZ+1.35,palette.cyan,N)
        -- Broad landing steps blend into the clean platform.
    end
    b(root,"Landing stair",12,.35,2.2,0,.175,-7.5,palette.navy,MET,true)
    b(root,"Gate lintel",37,1.4,2.5,0,15.4,bay.gateZ,palette.navy,MET)
    -- Two large floor chevrons give a graphic, text-free direction to the ship.
    for _,z in ipairs({8,13}) do for _,side in ipairs({-1,1}) do
        p(root,"Launch chevron",V(3.9,.08,.64),CF(side*1.5,.16,z)*CFrame.Angles(0,side*.48,0),palette.cyan,Enum.Material.SmoothPlastic)
    end end
end
function D.station(root,s)
    local c=RGB(table.unpack(s.color));local x,z=s.x,s.z
    b(root,"Wing platform "..s.id,17,.18,11,x,.09,z,palette.navy,nil,false)
    for _,side in ipairs({-1,1}) do
        b(root,"Wing column",1.2,7.1,1.3,x+side*7.5,3.55,z-4,palette.silver,MET,true)
    end
    b(root,"Wing canopy",17,1.1,4,x,7.0,z-3.6,palette.cream,nil,false)
    panel(root,s.id.." marquee",15.5,3,x,7.8,z-1.45,s.name,"",c)
    local desk=b(root,"Terminal "..s.id,7.8,2.5,2.2,x,1.25,z,palette.ink,nil,true)
    b(root,"Terminal face",7.9,.27,2.35,x,2.59,z,c,Enum.Material.SmoothPlastic)
    local screen=b(root,"Terminal glass",6.4,1.2,.23,x,3.2,z-.3,palette.navy,Enum.Material.Glass,false)
    screen.Reflectance=.05
    b(root,"Wing threshold",10.8,.13,.45,x,.22,z+4.7,c,Enum.Material.SmoothPlastic)
    return desk
end
function D.course(root,L)
    -- Visually separate the course from the concourse; a missed jump lands
    -- harmlessly on the deck. The next number is the only required route.
    b(root,"Gravity Hop arena",43,.08,21,-57,.08,59,palette.ink,Enum.Material.SmoothPlastic,false)
    for _,z in ipairs({49,69}) do b(root,"Gravity Hop boundary",43,.10,.18,-57,.15,z,palette.purple,N,false) end
    for _,x in ipairs({-78.5,-35.5}) do b(root,"Gravity Hop boundary",.18,.10,20,x,.15,59,palette.purple,N,false) end
    for i,pt in ipairs(L.Course) do
        local c=i==1 and palette.mint or i==#L.Course and palette.amber or palette.purple
        local pad=b(root,"Gravity pad "..i,L.CourseWidth,.5,L.CourseDepth,pt.x,pt.top-.25,pt.z,palette.navy,MET,true)
        local sign=Instance.new("SurfaceGui");sign.Face=Enum.NormalId.Top;sign.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize;sign.CanvasSize=Vector2.new(256,256);sign.LightInfluence=0;sign.MaxDistance=40;sign.Parent=pad
        local n=Instance.new("TextLabel");n.Size=UDim2.fromScale(1,1);n.BackgroundTransparency=1;n.Text=tostring(i);n.Font=Enum.Font.SourceSansBold;n.TextSize=104;n.TextColor3=c;n.TextStrokeTransparency=1;n.Parent=sign
        -- Four actual rim strips leave the numbered pad surface visible.
        for _,side in ipairs({-1,1}) do
            b(root,"Gravity pad rim",L.CourseWidth+.12,.10,.13,pt.x,pt.top+.04,pt.z+side*(L.CourseDepth/2),c,N)
            b(root,"Gravity pad rim",.13,.10,L.CourseDepth,pt.x+side*(L.CourseWidth/2),pt.top+.04,pt.z,c,N)
        end
        b(root,"Gravity suspension",.85,math.max(.25,pt.top-.5),.85,pt.x,math.max(.125,(pt.top-.5)/2),pt.z,palette.silver,MET)
        if i==1 or i==#L.Course then
            panel(root,"Course checkpoint "..i,6.7,2.1,pt.x,pt.top+3.5,pt.z+(i==1 and -3.2 or 3.2),i==1 and "START" or "FINISH",i==1 and "JUMP 1–9" or "TIME RECORDED",c,i==1 and Enum.NormalId.Back or Enum.NormalId.Front)
        end
    end
end
function D.upper(root,L)
    local y=11.5
    local m=L.Mezzanine
    b(root,"Observation mezzanine",m.width,1.1,m.depth,m.x,y,m.z,palette.navy,MET,true)
    b(root,"Observation inset",74,.12,18,8,y+.61,60,palette.silver,MET,false)
    for _,z in ipairs({50.4,69.6}) do
        b(root,"Mezzanine guard rail",74,.24,.3,8,y+3.35,z,palette.cream,MET,true)
        local glass=b(root,"Mezzanine safety glass",74,2.9,.28,8,y+1.95,z,palette.blue,Enum.Material.Glass,true);glass.Transparency=.72
        for x=-28,44,8 do b(root,"Glass stanchion",.30,3.1,.30,x,y+2,z,palette.silver,MET,true) end
    end
    for _,x in ipairs({-29.8,45.8}) do b(root,"Mezzanine side guard",.4,3.3,19,x,y+2,60,palette.silver,MET,true) end
    for _,x in ipairs({-24,20}) do
        b(root,"Mezzanine support",1.8,11.2,1.8,x,5.6,68,palette.silver,MET,true)
        b(root,"Support light",.4,10,.4,x,5.7,67,palette.cyan,N)
    end
    local lift=L.Lift
    -- Two accessible stop platforms. The server checks avatar proximity and
    -- moves only between these fixed, physically safe destinations.
    for _,level in ipairs({lift.lower,lift.upper}) do
        local floor=level[2]-3.5
        b(root,"Lift landing",7.4,.30,7.4,level[1],floor+.15,level[3],palette.ink,MET,true)
        for _,dx in ipairs({-3.45,3.45}) do b(root,"Lift rim",.22,.15,7.3,level[1]+dx,floor+.34,level[3],palette.cyan,N) end
        b(root,"Lift threshold",7.2,.15,.22,level[1],floor+.34,level[3]+3.5,palette.cyan,N)
    end
    for _,dx in ipairs({-3.7,3.7}) do
        b(root,"Lift shaft column",.65,16,.65,39+dx,8,50.5,palette.silver,MET)
        b(root,"Lift guide",.20,15,.22,39+dx,8,50.9,palette.cyan,N)
    end
    panel(root,"Observation sign",21,2.0,-12,y+8.0,69,"OBSERVATION DECK","",palette.cyan,Enum.NormalId.Front)
    for _,x in ipairs({-20,12}) do
        b(root,"Upper lounge seat",11,.55,2.4,x,y+1.7,56,palette.cream,nil,true)
        b(root,"Upper seat back",11,1.65,.5,x,y+2.4,57.1,palette.navy,MET,true)
        for _,dx in ipairs({-4,4}) do b(root,"Seat foot",.65,1.1,.7,x+dx,y+1.1,56,palette.silver,MET,true) end
    end
    local scope=Instance.new("Model");scope.Name="Observation telescope";scope.Parent=root
    local core=p(scope,"Telescope pivot",V(1.3,1.3,1.3),V(5,y+2.6,53.8),palette.silver,MET,false,Enum.PartType.Ball);scope.PrimaryPart=core
    p(scope,"Telescope barrel",V(1.6,1.6,4.3),CF(5,y+3.15,52.8)*CFrame.Angles(-.3,0,0),palette.cream,MET)
    p(scope,"Objective lens",V(1.35,1.35,.19),CF(5,y+3.8,50.7)*CFrame.Angles(-.3,0,0),palette.cyan,N)
    scope:SetAttribute("PortAnimation","crane");scope:SetAttribute("Phase",5)
    b(root,"Telescope stand",.7,1.9,.7,5,y+1.55,53.8,palette.navy,MET,true)
    local secret=p(root,"Uncharted beacon",V(1.2,1.2,1.2),V(-24,y+2.6,65),palette.pink,N,false,Enum.PartType.Ball);secret:SetAttribute("PortAnimation","gem")
    b(root,"Beacon housing",2.8,1.2,2.8,-24,y+1.2,65,palette.ink,MET,true)
    local keys={"daily","campaign","endless","hop"}
    local names={"DAILY CHALLENGE","CAMPAIGN SCORE","ENDLESS DEPTH","GRAVITY HOP"}
    local colors={palette.amber,palette.cyan,palette.purple,palette.mint}
    for i,key in ipairs(keys) do
        local x=-21+(i-1)*14.8
        panel(root,"Ranking_"..key,14.1,4.3,x,y+4.9,67.5,names[i],"Awaiting global records",colors[i],Enum.NormalId.Front)
    end
end
return D
