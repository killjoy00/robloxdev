-- Builds each arena's own silhouette from the shared outline: the walkable
-- floor, themed boundary walls and the dressing outside the walls (water,
-- grandstands, coolant pit, sunken ruins, ice floes, open sky). Collision is
-- only the floor and the walls; everything outside is non-colliding and is
-- rejected if it ever overhangs the walkable field.
local RS=game:GetService("ReplicatedStorage")
local Tags=game:GetService("CollectionService")
local Shape=require(RS.Shared.ArenaShape)
local O={}
local white=Color3.fromRGB(237,246,255)
local styles={
    stadium={floor=Enum.Material.Asphalt,wall=Enum.Material.Metal,wallTint=0,cap=Enum.Material.Neon,capAlpha=.35,trim=.22},
    sky={floor=Enum.Material.Metal,wall=Enum.Material.Glass,wallTint=.55,wallAlpha=.55,cap=Enum.Material.Neon,capAlpha=.15,trim=.30},
    -- Mossy wall tops and a greener floor trim carry the vote card's jungle green.
    temple={floor=Enum.Material.Sandstone,wall=Enum.Material.Sandstone,wallColor=Color3.fromRGB(122,108,78),cap=Enum.Material.Grass,capColor=Color3.fromRGB(104,150,92),trim=.46},
    reactor={floor=Enum.Material.DiamondPlate,wall=Enum.Material.DiamondPlate,wallColor=Color3.fromRGB(52,52,58),cap=Enum.Material.Neon,capColor=Color3.fromRGB(255,170,60),capAlpha=.30,trim=.42},
    frost={floor=Enum.Material.Ice,wall=Enum.Material.Glacier,wallColor=Color3.fromRGB(150,196,222),cap=Enum.Material.Snow,capColor=Color3.fromRGB(236,244,250),trim=.36},
    harbor={floor=Enum.Material.WoodPlanks,floorColor=Color3.fromRGB(96,72,58),wall=Enum.Material.WoodPlanks,wallColor=Color3.fromRGB(104,74,56),cap=Enum.Material.Wood,capColor=Color3.fromRGB(140,104,76),trim=.40},
}
O.WallHeight=3
O.WallThickness=1.8
local function finish(p)
    p.Anchored=true; p.TopSurface=Enum.SurfaceType.Smooth; p.BottomSurface=Enum.SurfaceType.Smooth
end
local function scenic(p)
    p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
end
-- A horizontal triangle as two wedges; `y` is the top surface.
local function triangle(parent,name,a,b,c,y,thick,color,material,collide,physics)
    a=Vector3.new(a[1],y-thick/2,a[2]); b=Vector3.new(b[1],y-thick/2,b[2]); c=Vector3.new(c[1],y-thick/2,c[2])
    local ab,ac,bc=b-a,c-a,c-b
    local abd,acd,bcd=ab:Dot(ab),ac:Dot(ac),bc:Dot(bc)
    if abd>acd and abd>bcd then c,a=a,c elseif acd>bcd and acd>abd then a,b=b,a end
    ab,ac,bc=b-a,c-a,c-b
    if ac:Cross(ab).Magnitude<1e-4 then return end
    local right=ac:Cross(ab).Unit
    local up=bc:Cross(right).Unit
    local back=bc.Unit
    local height=math.abs(ab:Dot(up))
    for i,spec in ipairs({{(a+b)/2,right,back,math.abs(ab:Dot(back))},{(a+c)/2,-right,-back,math.abs(ac:Dot(back))}}) do
        if spec[4]>.01 and height>.01 then
            local w=Instance.new("WedgePart"); w.Name=name
            w.Size=Vector3.new(thick,height,spec[4])
            w.CFrame=CFrame.fromMatrix(spec[1],spec[2],up,spec[3])
            w.Color=color; w.Material=material; finish(w)
            w.CanCollide=collide; w.CanTouch=false
            if physics then w.CustomPhysicalProperties=physics end
            if not collide then scenic(w) end
            w.Parent=parent
        end
    end
end
O.triangle=triangle
-- Arenas are rebuilt every round. The outline geometry is deterministic per
-- arena, so it is built once per server and cloned afterwards. The purely
-- decorative outskirts sit beside the map folder and are reused while the
-- same arena is rebuilt in the same place.
local templates,outskirts={},{}
function O.build(map,id,theme,floorColor,part)
    if not templates[id] then
        local template=Instance.new("Folder"); template.Name="Arena outline"
        O.construct(template,id,theme,floorColor,part)
        templates[id]=template
        outskirts[id]=O.outskirts(Instance.new("Folder"),id,theme,Shape.edges(id))
        outskirts[id].Parent=nil
    end
    templates[id]:Clone().Parent=map
    local shared=map.Parent
    local kept=shared and shared:FindFirstChild("Arena outskirts")
    if kept and kept:GetAttribute("ArenaId")~=id then kept:Destroy(); kept=nil end
    if not kept then
        kept=outskirts[id]:Clone(); kept:SetAttribute("ArenaId",id); kept.Parent=shared or map
    end
    return {edges=Shape.edges(id),outline=Shape.Outline[id],outskirts=kept}
end
function O.construct(map,id,theme,floorColor,part)
    local style=styles[id]
    local edges=Shape.edges(id)
    floorColor=style.floorColor or floorColor
    -- Walkable floor. The surface takes the arena's material; the physics
    -- stay Slate's on every map, so footing never changes between arenas.
    local slate=PhysicalProperties.new(Enum.Material.Slate)
    for _,t in ipairs(Shape.triangles(id)) do
        triangle(map,"Main competition deck",t[1],t[2],t[3],0,2,floorColor,style.floor,true,slate)
        triangle(map,"Lower structure",t[1],t[2],t[3],-2.02,4,theme.ground:Lerp(Color3.new(0,0,0),.35),Enum.Material.Metal,false)
    end
    local wallColor=style.wallColor or theme.ground:Lerp(white,style.wallTint or 0)
    local capColor=style.capColor or theme.ground:Lerp(theme.accent,.36)
    local trimColor=floorColor:Lerp(theme.accent,style.trim)
    local h,t=O.WallHeight,O.WallThickness
    for i,e in ipairs(edges) do
        local a=Vector3.new(e.a[1],0,e.a[2]); local dir=Vector3.new(e.dx,0,e.dz); local out=Vector3.new(e.nx,0,e.nz)
        local extendA=e.convexA and t/2 or 0; local extendB=e.convexB and t/2 or 0
        local length=e.len+extendA+extendB
        local center=a+dir*((e.len+extendB-extendA)/2)+out*(t/2)
        local cf=CFrame.lookAt(center+Vector3.new(0,h/2,0),center+Vector3.new(0,h/2,0)+dir)
        -- Placement and route screens use axis-aligned bounds. A slanted
        -- wall is laid as short runs so those bounds hug the wall line
        -- instead of reserving a triangle of the field.
        local slanted=math.abs(e.dx)<.995 and math.abs(e.dz)<.995
        local pieces=slanted and math.ceil(length/3) or 1
        for k=1,pieces do
            local offset=(k-.5-pieces/2)*length/pieces
            local wall=part(map,"Boundary",Vector3.new(t,h,length/pieces+(pieces>1 and .02 or 0)),cf*CFrame.new(0,0,-offset),wallColor,style.wall,true)
            if style.wallAlpha then wall.Transparency=style.wallAlpha end
        end
        local cap=part(map,"Rail",Vector3.new(id=="frost" and t+.5 or .35,id=="frost" and .45 or .25,length),cf+Vector3.new(0,h/2+.12,0)-out*(id=="frost" and 0 or t/2-.2),capColor,style.cap,false)
        if style.capAlpha then cap.Transparency=style.capAlpha end
        -- A low inset band traces the outline on the floor itself.
        if e.len>1.5 then
            local band=a+dir*(e.len/2)-out*.6
            part(map,"Outline trim",Vector3.new(1.2,.03,e.len),CFrame.lookAt(band+Vector3.new(0,.016,0),band+Vector3.new(0,.016,0)+dir),trimColor,Enum.Material.SmoothPlastic,false)
        end
        if id=="stadium" and e.len>20 then
            -- Advertising boards on the long straights.
            for k=1,math.floor(e.len/14) do
                local p=a+dir*(k*14-5)-out*.03
                local board=part(map,"Trackside board",Vector3.new(.08,1.1,8),CFrame.lookAt(p+Vector3.new(0,1.6,0),p+Vector3.new(0,1.6,0)+dir),k%2==0 and white or theme.accent,Enum.Material.Neon,false)
                board.Transparency=.62
            end
        end
    end
    -- Corner pieces seal each vertex and carry the theme's posts.
    for _,e in ipairs(edges) do
        local v=Vector3.new(e.a[1],0,e.a[2])
        if id=="temple" then
            local pillar=part(map,"Ruin pillar",Vector3.new(2.6,h+1.6,2.6),CFrame.new(v+Vector3.new(e.nx,0,e.nz)*.9+Vector3.new(0,(h+1.6)/2,0)),Color3.fromRGB(140,126,92),Enum.Material.Sandstone,true)
            part(map,"Pillar capital",Vector3.new(3.2,.5,3.2),pillar.CFrame+Vector3.new(0,(h+1.6)/2+.25,0),Color3.fromRGB(172,155,110),Enum.Material.Sandstone,false)
        elseif id=="harbor" then
            local bollard=part(map,"Mooring bollard",Vector3.new(h+.6,1.7,1.7),CFrame.new(v+Vector3.new(e.nx,0,e.nz)*.9+Vector3.new(0,(h+.6)/2,0))*CFrame.Angles(0,0,math.pi/2),Color3.fromRGB(40,44,52),Enum.Material.Metal,true)
            bollard.Shape=Enum.PartType.Cylinder
        elseif id=="reactor" then
            part(map,"Containment post",Vector3.new(2,h+.8,2),CFrame.new(v+Vector3.new(e.nx,0,e.nz)*.9+Vector3.new(0,(h+.8)/2,0)),Color3.fromRGB(38,38,44),Enum.Material.Metal,true)
            part(map,"Post warning light",Vector3.new(2.1,.3,2.1),CFrame.new(v+Vector3.new(e.nx,0,e.nz)*.9+Vector3.new(0,h+.55,0)),Color3.fromRGB(255,170,60),Enum.Material.Neon,false)
        end
    end
end
-- Everything outside the walls. Never collides; above-floor pieces must stay
-- clear of the walkable outline and give way to the camera. Distant fill is
-- kept away from the existing exterior landmarks and north skyline.
function O.outskirts(map,id,theme,edges)
    local folder=Instance.new("Folder"); folder.Name="Arena outskirts"; folder.Parent=map
    local rng=Random.new(({stadium=11,sky=23,temple=37,reactor=41,frost=53,harbor=67})[id])
    local function piece(name,size,cf,color,material,alpha,shape)
        local p=Instance.new("Part"); p.Name=name; p.Size=size; p.CFrame=cf; p.Color=color
        p.Material=material or Enum.Material.SmoothPlastic; finish(p); scenic(p)
        if alpha then p.Transparency=alpha end
        if shape then p.Shape=shape end
        local top=p.Position.Y+p.Size.Y/2
        local hx=math.abs(cf.RightVector.X)*size.X/2+math.abs(cf.UpVector.X)*size.Y/2+math.abs(cf.LookVector.X)*size.Z/2
        local hz=math.abs(cf.RightVector.Z)*size.X/2+math.abs(cf.UpVector.Z)*size.Y/2+math.abs(cf.LookVector.Z)*size.Z/2
        if top>-.1 and not Shape.boxClear(id,p.Position.X,p.Position.Z,hx,hz,.2) then p:Destroy(); return nil end
        if top>1 then Tags:AddTag(p,"OrbRushCameraRelief") end
        p.Parent=folder
        return p
    end
    local function detail(p,distance)
        if p then p:SetAttribute("DetailDistance",distance or 170); Tags:AddTag(p,"OrbRushSceneDetail") end
        return p
    end
    local function drift(p,kind)
        if p then p:SetAttribute("SceneMotion",kind); p:SetAttribute("ScenePivot",p.Position); p:SetAttribute("ScenePhase",rng:NextNumber(0,6)) end
        return p
    end
    -- Open cells outside the walls: `near` inside the old square, `far`
    -- around it, clear of the side landmarks and the north skyline.
    local near,far={},{}
    for x=-76,76,4 do for z=-76,76,4 do
        local m=Shape.margin(id,x,z)
        local landmark=(math.abs(x)>64 and math.abs(z)<18) or (z<-66 and math.abs(x)<44)
        if m<-4 and not landmark then
            if math.abs(x)<=57 and math.abs(z)<=57 then table.insert(near,{x=x,z=z,m=-m}) else table.insert(far,{x=x,z=z,m=-m}) end
        end
    end end
    local function along(e,offset,step,fn)
        local a=Vector3.new(e.a[1],0,e.a[2]); local dir=Vector3.new(e.dx,0,e.dz); local out=Vector3.new(e.nx,0,e.nz)
        local n=math.max(1,math.floor(e.len/step))
        for k=1,n do fn(a+dir*((k-.5)*e.len/n)+out*offset,dir,out,k) end
    end
    if id=="harbor" then
        piece("Harbor water",Vector3.new(520,.4,520),CFrame.new(0,-3.4,0),Color3.fromRGB(38,88,122),Enum.Material.Glass,.12)
        for _,e in ipairs(edges) do
            along(e,3.4,9,function(p)
                detail(piece("Dock piling",Vector3.new(6.4,1.3,1.3),CFrame.new(p+Vector3.new(0,-.4,0))*CFrame.Angles(0,0,math.pi/2),Color3.fromRGB(78,58,44),Enum.Material.Wood,nil,Enum.PartType.Cylinder))
            end)
        end
        -- Moored boats in the two slips, buoys and floating cargo beyond.
        for _,spec in ipairs({{0,-50,0},{-54.5,0,math.pi/2}}) do
            local cf=CFrame.new(spec[1],-2.7,spec[2])*CFrame.Angles(0,spec[3],0)
            piece("Moored boat hull",Vector3.new(5,1.6,10),cf,Color3.fromRGB(190,96,62),Enum.Material.WoodPlanks)
            piece("Moored boat deck",Vector3.new(4.2,.3,8.6),cf*CFrame.new(0,.9,0),Color3.fromRGB(152,118,86),Enum.Material.WoodPlanks)
            piece("Moored boat cabin",Vector3.new(3.4,1.6,3.6),cf*CFrame.new(0,1.8,-2),white,Enum.Material.SmoothPlastic)
        end
        for _,c in ipairs(far) do
            local roll=rng:NextNumber()
            if roll<.035 then
                detail(drift(piece("Harbor buoy",Vector3.new(1.6,1.6,1.6),CFrame.new(c.x,-2.6,c.z),Color3.fromRGB(235,120,60),Enum.Material.SmoothPlastic,nil,Enum.PartType.Ball),"crystal"))
            elseif roll<.075 then
                local cf=CFrame.new(c.x,-1.6,c.z)*CFrame.Angles(0,rng:NextNumber(0,6),0)
                detail(piece("Floating cargo crate",Vector3.new(4,2.6,6),cf,({Color3.fromRGB(190,72,60),Color3.fromRGB(60,120,170),Color3.fromRGB(220,170,70)})[rng:NextInteger(1,3)],Enum.Material.Metal),200)
            end
        end
    elseif id=="sky" then
        -- A sea of cloud far below and broken rock drifting under the bays.
        for i=1,22 do
            local a=rng:NextNumber(0,math.pi*2); local r=rng:NextNumber(10,150)
            local center=Vector3.new(math.cos(a)*r,-58+rng:NextNumber(-6,6),math.sin(a)*r)
            for puff=1,4 do
                local s=rng:NextNumber(14,26)
                drift(piece("Cloud sea",Vector3.new(s,s,s),CFrame.new(center+Vector3.new(rng:NextNumber(-16,16),rng:NextNumber(-3,2),rng:NextNumber(-16,16))),white,Enum.Material.SmoothPlastic,.1,Enum.PartType.Ball),"float")
            end
        end
        for _,c in ipairs(near) do
            if rng:NextNumber()<.16 then
                local s=rng:NextNumber(4,9)
                detail(drift(piece("Drifting island rock",Vector3.new(s,s*.7,s*1.2),CFrame.new(c.x,-10-rng:NextNumber(0,12),c.z)*CFrame.Angles(rng:NextNumber(-.7,.7),rng:NextNumber(0,6),rng:NextNumber(-.7,.7)),Color3.fromRGB(58,66,84),Enum.Material.Slate),"relic"),190)
            end
        end
        for _,c in ipairs(far) do
            if rng:NextNumber()<.05 then
                local s=rng:NextNumber(6,12)
                local rock=detail(drift(piece("Distant floating islet",Vector3.new(s*1.4,s*.6,s),CFrame.new(c.x,-4-rng:NextNumber(0,16),c.z)*CFrame.Angles(0,rng:NextNumber(0,6),0),Color3.fromRGB(64,74,96),Enum.Material.Slate),"relic"),230)
                if rock and rock.Position.Y+rock.Size.Y/2<-1 then
                    piece("Islet grass",Vector3.new(s*1.3,.4,s*.9),rock.CFrame*CFrame.new(0,s*.3+.2,0),Color3.fromRGB(96,150,110),Enum.Material.Grass)
                end
            end
        end
        -- Anti-gravity emitters under the main island.
        for _,p in ipairs({{-24,-14},{24,10},{-14,30},{12,-34}}) do
            piece("Island lift emitter",Vector3.new(.4,9,9),CFrame.new(p[1],-6.3,p[2])*CFrame.Angles(0,0,math.pi/2),theme.accent,Enum.Material.Neon,.2,Enum.PartType.Cylinder)
        end
    elseif id=="reactor" then
        piece("Coolant pit glow",Vector3.new(420,.4,420),CFrame.new(0,-16,0),Color3.fromRGB(255,104,40),Enum.Material.Neon,.78)
        piece("Coolant pit floor",Vector3.new(420,1,420),CFrame.new(0,-17,0),Color3.fromRGB(34,20,20),Enum.Material.Metal)
        for _,e in ipairs(edges) do
            if e.len>30 then
                along(e,5,12,function(p,dir)
                    detail(piece("Coolant main",Vector3.new(14,2.2,2.2),CFrame.lookAt(p+Vector3.new(0,-5,0),p+Vector3.new(0,-5,0)+dir)*CFrame.Angles(0,math.pi/2,0),Color3.fromRGB(74,78,88),Enum.Material.Metal,nil,Enum.PartType.Cylinder))
                end)
            end
        end
        -- Containment pylons rise out of the four chamfered corners; support
        -- girders and vents fill the pit around the core.
        for _,sx in ipairs({-1,1}) do for _,sz in ipairs({-1,1}) do
            local p=Vector3.new(sx*49,0,sz*49)
            piece("Containment pylon",Vector3.new(4,22,4),CFrame.new(p+Vector3.new(0,-5,0)),Color3.fromRGB(44,44,52),Enum.Material.Metal)
            piece("Pylon energy band",Vector3.new(4.3,.6,4.3),CFrame.new(p+Vector3.new(0,3.5,0)),Color3.fromRGB(255,140,60),Enum.Material.Neon,.2)
        end end
        for _,c in ipairs(far) do
            if rng:NextNumber()<.08 then
                local hgt=rng:NextNumber(8,18)
                detail(piece("Pit support column",Vector3.new(3,hgt,3),CFrame.new(c.x,-16+hgt/2,c.z),Color3.fromRGB(50,48,56),Enum.Material.Metal),220)
                detail(piece("Column heat band",Vector3.new(3.2,.4,3.2),CFrame.new(c.x,-16+hgt-1.2,c.z),Color3.fromRGB(255,120,50),Enum.Material.Neon,.3),220)
            end
        end
    elseif id=="frost" then
        piece("Polar water",Vector3.new(520,.4,520),CFrame.new(0,-3.8,0),Color3.fromRGB(30,64,84),Enum.Material.Glass,.08)
        for _,c in ipairs(near) do
            if rng:NextNumber()<.3 then
                local s=rng:NextNumber(2.5,6)
                detail(piece("Drift ice floe",Vector3.new(s*1.3,.5,s),CFrame.new(c.x+rng:NextNumber(-1,1),-3.5,c.z+rng:NextNumber(-1,1))*CFrame.Angles(0,rng:NextNumber(0,6),0),Color3.fromRGB(184,216,234),Enum.Material.Ice))
            end
        end
        for _,c in ipairs(far) do
            local roll=rng:NextNumber()
            if roll<.12 then
                local s=rng:NextNumber(3,8)
                detail(piece("Drift ice floe",Vector3.new(s*1.4,.6,s),CFrame.new(c.x,-3.5,c.z)*CFrame.Angles(0,rng:NextNumber(0,6),0),Color3.fromRGB(184,216,234),Enum.Material.Ice),200)
            elseif roll<.17 then
                local s=rng:NextNumber(5,10)
                detail(piece("Iceberg",Vector3.new(s,s*1.1,s*.9),CFrame.new(c.x,-3+s*.25,c.z)*CFrame.Angles(rng:NextNumber(-.3,.3),rng:NextNumber(0,6),rng:NextNumber(-.3,.3)),Color3.fromRGB(186,222,240),Enum.Material.Glacier),230)
            end
        end
    elseif id=="temple" then
        piece("Sunken jungle floor",Vector3.new(420,1,420),CFrame.new(0,-10,0),Color3.fromRGB(38,62,40),Enum.Material.LeafyGrass)
        local function canopy(c,y,s)
            detail(piece("Jungle canopy",Vector3.new(s,s*.7,s),CFrame.new(c.x+rng:NextNumber(-1.5,1.5),y,c.z+rng:NextNumber(-1.5,1.5)),Color3.fromRGB(48,96,52):Lerp(Color3.fromRGB(88,128,60),rng:NextNumber()),Enum.Material.LeafyGrass,nil,Enum.PartType.Ball),210)
        end
        for _,c in ipairs(near) do
            local roll=rng:NextNumber()
            if roll<.3 then
                local hgt=rng:NextNumber(5,11)
                detail(piece("Sunken ruin column",Vector3.new(2.6,hgt,2.6),CFrame.new(c.x,-9.5+hgt/2,c.z),Color3.fromRGB(126,114,84),Enum.Material.Sandstone))
            elseif roll<.55 then canopy(c,-6.5+rng:NextNumber(0,2),rng:NextNumber(5,8))
            elseif roll<.65 then
                detail(piece("Fallen ruin block",Vector3.new(4,2,3),CFrame.new(c.x,-8.6,c.z)*CFrame.Angles(0,rng:NextNumber(0,6),.25),Color3.fromRGB(140,126,92),Enum.Material.Sandstone))
            end
        end
        for _,c in ipairs(far) do
            local roll=rng:NextNumber()
            if roll<.42 then canopy(c,-5+rng:NextNumber(0,4),rng:NextNumber(7,12))
            elseif roll<.48 then
                local hgt=rng:NextNumber(10,16)
                detail(piece("Jungle tree trunk",Vector3.new(1.6,hgt,1.6),CFrame.new(c.x,-10+hgt/2,c.z),Color3.fromRGB(84,64,44),Enum.Material.Wood),210)
                canopy({x=c.x,z=c.z},-10+hgt,rng:NextNumber(8,12))
            end
        end
    else -- stadium
        piece("Stadium concourse",Vector3.new(420,1,420),CFrame.new(0,-7,0),Color3.fromRGB(22,27,40),Enum.Material.Concrete)
        -- A seating bowl: tiers step up and away from every wall.
        for _,e in ipairs(edges) do
            local curve=e.len<10
            for tier=1,5 do
                along(e,1.8+tier*2.2,curve and 20 or 1000,function(p,dir)
                    local hgt=7+tier*1.3
                    local seats=Color3.fromRGB(40,50,70):Lerp(theme.accent,tier%2==0 and .14 or 0)
                    piece("Grandstand tier",Vector3.new(2.3,hgt,e.len+(curve and tier*1.1 or 0)),CFrame.lookAt(p+Vector3.new(0,-6.5+hgt/2,0),p+Vector3.new(0,-6.5+hgt/2,0)+dir),seats,Enum.Material.Concrete)
                end)
            end
            if curve then
                along(e,13.5,20,function(p,dir)
                    detail(piece("Stand floodlight",Vector3.new(.4,1.6,e.len*.6),CFrame.lookAt(p+Vector3.new(0,8.2,0),p+Vector3.new(0,8.2,0)+dir),white,Enum.Material.Neon,.2))
                end)
            end
        end
        -- Floodlight masts above the four rounded ends.
        for _,sx in ipairs({-1,1}) do for _,sz in ipairs({-1,1}) do
            local p=Vector3.new(sx*52,0,sz*52)
            piece("Floodlight mast",Vector3.new(1.2,26,1.2),CFrame.new(p+Vector3.new(0,6,0)),Color3.fromRGB(60,70,90),Enum.Material.Metal)
            piece("Floodlight bank",Vector3.new(5,2.4,.6),CFrame.lookAt(p+Vector3.new(0,19.5,0),Vector3.new(0,0,0)),white,Enum.Material.Neon,.1)
        end end
    end
    return folder
end
return O
