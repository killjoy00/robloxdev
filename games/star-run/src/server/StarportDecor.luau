-- Starport architecture and visual identity. Cosmetic pieces stay anchored.
local D={}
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
local function panel(parent,name,sx,sy,x,y,z,title,subtitle,c,face)
    local plate=b(parent,name,sx,sy,.22,x,y,z,palette.ink,MET)
    local g=Instance.new("SurfaceGui");g.Face=face or Enum.NormalId.Back;g.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;g.PixelsPerStud=38;g.LightInfluence=0;g.Parent=plate
    local bg=Instance.new("Frame");bg.Size=UDim2.fromScale(1,1);bg.BackgroundColor3=palette.ink;bg.BorderSizePixel=0;bg.Parent=g
    local bar=Instance.new("Frame");bar.Size=UDim2.fromScale(.035,1);bar.BackgroundColor3=c;bar.BorderSizePixel=0;bar.Parent=bg
    for i,t in ipairs({title,subtitle}) do
        local l=Instance.new("TextLabel");l.Name=i==1 and "Title" or "Subtitle";l.BackgroundTransparency=1;l.Position=UDim2.fromScale(.065,i==1 and .02 or .58);l.Size=UDim2.fromScale(.90,i==1 and .55 or .35);l.Text=t;l.TextColor3=i==1 and c or palette.cream;l.TextScaled=true;l.TextWrapped=true;l.Font=i==1 and Enum.Font.GothamBold or Enum.Font.Gotham; l.Parent=bg
    end
    return plate
end
local function floorText(root,x,z,w,h,t,c)
    local o=b(root,"Deck lettering",w,.06,h,x,.18,z,palette.navy,nil)
    local g=Instance.new("SurfaceGui");g.Face=Enum.NormalId.Top;g.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;g.PixelsPerStud=32;g.LightInfluence=0;g.Parent=o
    local l=Instance.new("TextLabel");l.Size=UDim2.fromScale(1,1);l.BackgroundTransparency=1;l.Text=t;l.TextColor3=c;l.Font=Enum.Font.GothamBold;l.TextScaled=true;l.Parent=g
end
local function ring(root,x,y,z,r,c,axis,count)
    for i=1,count do
        local a=i*math.pi*2/count
        local pose=CF(x,y,z)*(axis or CF())*CF(math.cos(a)*r,0,math.sin(a)*r)*CFrame.Angles(0,-a,0)
        p(root,"Orbital band",V(.20,.16,2*r*math.sin(math.pi/count)*.98),pose,c,N)
    end
end
local function light(part,c,brightness,range)
    local l=Instance.new("PointLight");l.Color=c;l.Brightness=brightness;l.Range=range;l.Shadows=false;l.Parent=part
end
local function rib(root,x,z)
    b(root,"Structural column",2.2,22,2.2,x,11,z,palette.silver,MET,true)
    b(root,"Column footing",3.2,.75,3.2,x,.375,z,palette.navy,MET,true)
    b(root,"Column channel",.30,13,.35,x,11,z+1.14,palette.cyan,N)
    b(root,"Column crown",3.1,1.2,3.1,x,20.5,z,palette.cream,MET)
end
function D.shell(root,layout)
    -- High, open trusses define an indoor space without obstructing avatar cameras.
    for _,z in ipairs({-50,-21,10,39,69}) do
        for _,side in ipairs({-1,1}) do rib(root,side*78,z) end
        b(root,"Ceiling truss",156,1.25,2.4,0,21.5,z,palette.navy,MET)
        for _,x in ipairs({-51,-17,17,51}) do
            local l=b(root,"Ceiling luminaire",21,.30,1.4,x,20.75,z,palette.cream,N)
            if z==10 or z==-21 then light(l,RGB(204,232,255),1.1,34) end
        end
    end
    for _,x in ipairs({-74,-35,35,74}) do b(root,"Roof stringer",1.5,1.2,139,x,22,-1,palette.silver,MET) end
    -- Interior ribs and warm stripes along the wall keep the arcade-scifi palette legible.
    for _,side in ipairs({-1,1}) do
        b(root,"Lower kickplate",.28,3.2,141,side*79.8,1.6,0,palette.navy,MET)
        for _,z in ipairs({-43,-30,-10,15,30,48,61}) do
            b(root,"Inset wall panel",.32,7,10,side*79.9,9,z,palette.ink,MET)
            b(root,"Inset wall lamp",.46,.25,8.7,side*79.6,12,z,palette.cyan,N)
            for i=1,3 do b(root,"Vent",.46,.22,6.5,side*79.5,7+i*.6,z,palette.silver,MET) end
        end
    end
    -- Spawn landmark: broad gate plus a luminous logo, directional signage and clear lane.
    for _,x in ipairs({-8,8}) do
        b(root,"Arrival arch leg",1.65,10,2.5,x,5,48,palette.silver,MET,true)
        b(root,"Arrival arch accent",.36,8,2.65,x,5,48,palette.cyan,N)
    end
    b(root,"Arrival arch cap",17.6,1.6,2.5,0,10.1,48,palette.navy,MET)
    panel(root,"Station marque",21,4,0,12.1,49.5,"STAR / RUN","STARPORT ONE   •   ORBITAL TERMINAL",palette.cyan)
    panel(root,"Station welcome",23,4,0,8,70.2,"WELCOME, PILOT","FLIGHT DECK  •  FOLLOW THE CYAN LINE",palette.cream,Enum.NormalId.Front)
    floorText(root,0,31,11,4,"FLIGHT DECK  ↑",palette.cyan)
    floorText(root,-40,29,16,3.5,"ENGINEERING  ←",palette.amber)
    floorText(root,40,29,16,3.5,"→  CREW / ARTIFACTS",palette.mint)
    floorText(root,0,57,12,3,"GRAVITY HOP",palette.purple)
    for _,x in ipairs({-23,23}) do
        local tray=b(root,"Planter",6.6,1.4,2.7,x, .7,16,palette.navy,MET,true)
        for i=1,4 do
            local green=i%2==0 and RGB(77,166,126) or RGB(122,206,158)
            p(root,"Hydroponic leaf",V(1.05,2.1,.72),CF(x-2.4+i,2.0,16)*CFrame.Angles(0,i*.6,.3),green,nil,false,Enum.PartType.Ball)
        end
        b(root,"Planter rim",6.8,.17,2.9,tray.Position.X,1.42,16,palette.mint,N)
    end
    -- Stylized orbital planet rings and distant moon: all outside collision bounds.
    ring(root,35,35,-116,43,RGB(127,169,209),CFrame.Angles(.32,.10,.38),40)
    ring(root,35,35,-116,47,RGB(85,127,185),CFrame.Angles(.32,.10,.38),40)
    p(root,"Planet glint",V(5,4,2),V(18,58,-84),RGB(155,205,232),nil,false,Enum.PartType.Ball).Transparency=.25
    -- World-space live status board. Counts are maintained by the server.
    local board=panel(root,"TrafficBoard",21,5,0,9.6,0,"STARPORT TRAFFIC","0 docked  •  0 in flight",palette.mint)
    board:SetAttribute("TrafficBoard",true)
end
function D.berth(root,index,id,spec,bay)
    local x,z=bay.x,bay.z
    local c=RGB(table.unpack(spec.color))
    -- Distinct service arch and broad runway markings, not extra walking barriers.
    for _,side in ipairs({-1,1}) do
        b(root,"Berth column",.9,11,.9,x+side*9.2,5.5,z-10,palette.silver,MET)
        b(root,"Berth accent",.25,9,.3,x+side*9.2,5.8,z-9.4,c,N)
        b(root,"Maintenance bollard",.75,1.35,.75,x+side*8.2,.68,z+10,palette.navy,MET,true)
        b(root,"Bollard glow",.8,.22,.8,x+side*8.2,1.36,z+10,c,N)
    end
    b(root,"Berth gantry",18.9,1.1,1.5,x,10.8,z-10,palette.navy,MET)
    panel(root,"Berth marquee "..id,16.5,2.5,x,12.2,z-9.1,string.format("%02d  %s",index,string.upper(spec.name)),string.upper(spec.role),c)
    floorText(root,x,z+15,16,3,string.format("%02d  /  %s",index,string.upper(spec.name)),c)
    -- Service arms on the rear side of the berth, locally animated.
    local arm=Instance.new("Model");arm.Name="Service crane";arm.Parent=root
    local base=p(arm,"Crane pivot",V(1.25,1.25,1.25),V(x-7.3,3.3,z-5),palette.silver,MET,false,Enum.PartType.Ball);arm.PrimaryPart=base
    b(arm,"Crane arm",3.8,.62,.62,x-5.5,3.3,z-5,palette.cream,MET)
    b(arm,"Crane head",.75,1.2,1.2,x-3.65,3.1,z-5,c,MET)
    b(arm,"Crane scanner",.7,.17,.9,x-3.65,2.43,z-5,c,N)
    arm:SetAttribute("PortAnimation","crane");arm:SetAttribute("Phase",index)
end
function D.station(root,s)
    if s.id=="mission" or s.id=="secret" then return end
    local c=RGB(table.unpack(s.color));local x,z=s.x,s.z
    -- Every destination has its own marquee and fascia, replacing anonymous terminals.
    for _,dx in ipairs({-6.4,6.4}) do
        b(root,"Station pillar",.75,7.4,.75,x+dx,3.7,z-3.4,palette.silver,MET)
        b(root,"Station accent",.22,5.8,.30,x+dx,4,z-2.92,c,N)
    end
    b(root,"Station canopy",13.5,.8,3.2,x,7.4,z-2.5,palette.navy,MET)
    panel(root,s.id.." marquee",12.7,2.1,x,7.7,z-.8,s.name,s.hint,c)
    b(root,"Station front stripe",10.5,.13,.35,x,.2,z+4.1,c,N)
    local l=b(root,"Station task light",10,.15,.65,x,6.94,z-1.7,c,N);light(l,c,.55,15)
    if s.id=="arcade" then
        for _,dx in ipairs({-4.1,4.1}) do
            b(root,"Arcade cabinet",1.9,3.3,1.45,x+dx,1.65,z+1,palette.ink,MET,true)
            b(root,"Arcade bezel",1.7,1.35,.18,x+dx,2.65,z+1.79,c,N)
            b(root,"Arcade button deck",1.8,.25,.65,x+dx,1.65,z+2,c,MET)
        end
    elseif s.id=="recovery" then
        for _,dx in ipairs({-5,5}) do
            b(root,"Recovery med beacon",1,2.8,1,x+dx,1.4,z-2,palette.cream,MET)
            b(root,"Recovery light",1.1,.3,1.1,x+dx,2.85,z-2,c,N)
        end
    elseif s.id=="rivals" then
        for i=1,3 do
            local h=b(root,"Intelligence display",2.2,2.4,.25,x-5+i*2.5,4.1,z-3.2,palette.ink,MET)
            panel(root,"Intel screen",2.1,2.2,h.Position.X,h.Position.Y,h.Position.Z+.16,"0"..i,"THREAT FILE",c)
        end
    elseif s.id=="records" then
        b(root,"Records column",3.5,3.7,.8,x+4,1.85,z+1.2,palette.ink,MET,true)
        panel(root,"Records screen",3.1,2.7,x+4,2.2,z+1.68,"FLIGHT","LOGS",c)
    elseif s.id=="simulator" then
        local core=p(root,"Training holo",V(1.8,1.8,1.8),V(x+4,3.4,z+1.4),c,N,false,Enum.PartType.Ball)
        core.Transparency=.25;core:SetAttribute("PortAnimation","hologram")
        b(root,"Holo emitter",2.8,.65,2.8,x+4,.32,z+1.4,palette.navy,MET,true)
        ring(root,x+4,1,z+1.4,1.4,c,CF(),8)
    end
end
function D.course(root,L)
    for i,pt in ipairs(L.Course) do
        local c=i==1 and palette.mint or i==#L.Course and palette.amber or palette.purple
        b(root,"Gravity pad "..i,L.CourseWidth,.5,L.CourseDepth,pt.x,pt.top-.25,pt.z,palette.navy,MET,true)
        b(root,"Gravity pad rim",L.CourseWidth+.12,.10,L.CourseDepth+.12,pt.x,pt.top+.04,pt.z,c,N)
        b(root,"Gravity suspension",.85,math.max(.25,pt.top-.5),.85,pt.x,math.max(.125,(pt.top-.5)/2),pt.z,palette.silver,MET)
        local sign=panel(root,"Course checkpoint "..i,3.4,1.4,pt.x,pt.top+2.8,pt.z-2.6,i==1 and "START" or i==#L.Course and "FINISH" or string.format("%02d",i),"GRAVITY HOP",c)
        sign.CanCollide=false
    end
end
function D.upper(root,L)
    local y=11.5
    b(root,"Observation mezzanine",76,1.1,20,8,y,60,palette.navy,MET,true)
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
    panel(root,"Observation sign",21,2.8,4,y+5,69,"OBSERVATION DECK","STARPORT TRAFFIC / PILOT LOUNGE",palette.cyan,Enum.NormalId.Front)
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
