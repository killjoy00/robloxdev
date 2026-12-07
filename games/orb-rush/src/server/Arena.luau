local Look=require(script.Parent:WaitForChild("ArenaLook"))
local Signature=require(script.Parent:WaitForChild("SignatureArt"))
local Story=require(script.Parent:WaitForChild("EnvironmentStory"))
local LobbyArt=require(script.Parent:WaitForChild("LobbyArt"))
local Tags=game:GetService("CollectionService")
local Routes=require(script.Parent:WaitForChild("ArenaRoutes"))
local ArtKit=require(script.Parent:WaitForChild("ArtKit"))
local StageMechanics=require(script.Parent:WaitForChild("StageMechanics"))
local Imported=require(script.Parent:WaitForChild("ImportedModels"))
Imported.preload()
local Arena = {}
Arena.Bank = Vector3.new(0,0,0)
Arena.Lobby = Vector3.new(0,0,165)
Arena.PracticeOrb = Arena.Lobby + Vector3.new(-18,2.3,-5)
Arena.PracticeBank = Arena.Lobby + Vector3.new(18,0,-5)
Arena.Maps = {
    stadium={name="Neon Stadium",sub="Speed lanes and center shortcuts",accent=Color3.fromRGB(53,224,255),ground=Color3.fromRGB(23,36,61)},
    sky={name="Sky Circuit",sub="Floating decks and boost lanes",accent=Color3.fromRGB(125,169,255),ground=Color3.fromRGB(42,61,100)},
    temple={name="Lost Temple",sub="Ancient ramps and golden ruins",accent=Color3.fromRGB(100,237,164),ground=Color3.fromRGB(43,63,54)},
    reactor={name="Reactor Core",sub="Industrial catwalks and energy conduits",accent=Color3.fromRGB(255,117,71),ground=Color3.fromRGB(62,42,45)},
    frost={name="Frost Station",sub="Ice arches and raised research decks",accent=Color3.fromRGB(139,225,255),ground=Color3.fromRGB(50,81,104)},
    harbor={name="Sunset Harbor",sub="Cargo routes and illuminated cranes",accent=Color3.fromRGB(255,187,102),ground=Color3.fromRGB(66,50,77)},
}
Arena.Colors = {cyan=Color3.fromRGB(53,232,255),gold=Color3.fromRGB(255,205,70),purple=Color3.fromRGB(192,106,255)}
local white=Color3.fromRGB(237,246,255)
local pulsing={["Bank beacon"]=true,["Vault ring segment"]=true,["Core glow"]=true,["Crane tip"]=true,["Sky antenna light"]=true,["Arrival light"]=true,["Ceremony light"]=true,["Landmark crown"]=true}
local function part(parent,name,size,cf,color,material,collide)
    local p=Instance.new("Part")
    p.Name=name; p.Size=size; p.CFrame=cf; p.Color=color; p.Material=material or Enum.Material.SmoothPlastic
    p.Anchored=true; p.CanCollide=collide~=false; p.CanTouch=false
    if not p.CanCollide then p.CanQuery=false; p.CastShadow=false end
    p.TopSurface=Enum.SurfaceType.Smooth; p.BottomSurface=Enum.SurfaceType.Smooth
    p.Parent=parent
    if pulsing[name] and not p.CanCollide then Tags:AddTag(p,"OrbRushAmbientLight") end
    if not p.CanCollide and ({["Grid line"]=true,["Crowd light"]=true,["Carved band"]=true,["Heat vent"]=true,["Container rib"]=true,["Perimeter inset"]=true,["Wall data stripe"]=true})[name] then
        p:SetAttribute("DetailDistance",95); Tags:AddTag(p,"OrbRushSceneDetail")
    end
    return p
end
Arena.part=part
local function flat(parent,name,x,y,z,sx,sy,sz,color,mat,collide)
    return part(parent,name,Vector3.new(sx,sy,sz),CFrame.new(x,y,z),color,mat,collide)
end
function Arena.sign(parent,name,position,heading,sub,color,worldSize)
    local p=flat(parent,name,position.X,position.Y,position.Z,.2,.2,.2,color,nil,false)
    p.Transparency=1; p.CanQuery=false
    local b=Instance.new("BillboardGui")
    b.Name="Sign"; b.Size=UDim2.fromOffset(worldSize or 260,76); b.MaxDistance=105; b.AlwaysOnTop=false; b.Parent=p
    local title=Instance.new("TextLabel")
    title.Size=UDim2.fromScale(1,.58); title.BackgroundTransparency=1; title.Font=Enum.Font.GothamBlack
    title.TextSize=22; title.TextColor3=color; title.TextStrokeTransparency=.4; title.Text=heading; title.Parent=b
    local line=Instance.new("TextLabel")
    line.Position=UDim2.fromScale(0,.58); line.Size=UDim2.fromScale(1,.4); line.BackgroundTransparency=1
    line.Font=Enum.Font.GothamMedium; line.TextSize=13; line.TextColor3=white; line.TextStrokeTransparency=.4; line.Text=sub; line.Parent=b
    return line
end
local function disk(parent,name,center,radius,height,color,mat,collide)
    local p=part(parent,name,Vector3.new(height,radius*2,radius*2),CFrame.new(center)*CFrame.Angles(0,0,math.pi/2),color,mat,collide)
    p.Shape=Enum.PartType.Cylinder
    return p
end
function Arena.bank(parent,center,practice)
    if not practice then parent:SetAttribute("OrbRushVaultActive",true) end
    disk(parent,"Bank foundation",center+Vector3.new(0,.15,0),10,.3,Color3.fromRGB(30,33,52),Enum.Material.Metal,true)
    disk(parent,"Gold deposit pad",center+Vector3.new(0,.34,0),8.8,.08,Arena.Colors.gold,Enum.Material.Neon,false)
    disk(parent,"Bank inset",center+Vector3.new(0,.41,0),7.9,.08,Color3.fromRGB(93,66,29),Enum.Material.Metal,false)
    local imported=not practice and Imported.clone("vault",parent,center+Vector3.new(0,.08,0),22.3,.86,Arena.Colors.gold)
    -- Collision stays identical. Imported rim replaces the older segmented shell.
    for i=1,imported and 0 or 24 do
        local a=(i-1)*math.pi/12
        local pos=center+Vector3.new(math.cos(a)*10.6,.06,math.sin(a)*10.6)
        local segment=part(parent,"Vault ring segment",Vector3.new(.7,.10,2.2),CFrame.new(pos)*CFrame.Angles(0,-a,0),Arena.Colors.gold,Enum.Material.Neon,false)
        segment.Transparency=i%2==0 and .18 or .48
    end
    for i=1,6 do
        local a=i*math.pi/3
        local pos=center+Vector3.new(math.cos(a)*5.6,.49,math.sin(a)*5.6)
        part(parent,"Vault channel",Vector3.new(3.0,.06,.17),CFrame.new(pos)*CFrame.Angles(0,-a,0),Arena.Colors.gold,Enum.Material.Neon,false)
    end
    for i=1,8 do
        local a=i*math.pi/4
        local pos=center+Vector3.new(math.cos(a)*9.3,2.25,math.sin(a)*9.3)
        flat(parent,"Bank marker",pos.X,pos.Y,pos.Z,.48,4.5,.48,Arena.Colors.gold,Enum.Material.Neon,false)
        flat(parent,"Vault marker foot",pos.X,.25,pos.Z,1.25,.5,1.25,Color3.fromRGB(56,50,60),Enum.Material.Metal,false)
        flat(parent,"Vault marker crown",pos.X,4.7,pos.Z,.95,.45,.95,Arena.Colors.gold,Enum.Material.Neon,false)
    end
    if not practice then
        ArtKit.vault(parent,part,center,Arena.Colors.gold)
        Imported.whenReady("vault-receiver",parent,function()
            if parent:FindFirstChild("Imported vault-receiver") then return end
            local receiver=Imported.clone("vault-receiver",parent,center+Vector3.new(0,.43,0),4.8,.52,Arena.Colors.gold)
            -- Async visual completion cannot make an inactive center bank appear open.
            if receiver then
                for _,p in ipairs(receiver:GetDescendants()) do
                    if p:IsA("BasePart") then
                        p:SetAttribute("VaultAlpha",p.Transparency)
                        if parent:GetAttribute("OrbRushVaultActive")==false then p.Transparency=1 end
                    end
                end
            end
        end)
    end
    Arena.sign(parent,"Bank label",center+Vector3.new(0,8,0),practice and "PRACTICE BANK" or "BANK ORBS",practice and "Walk into the gold circle" or "Secure your points here",Arena.Colors.gold,260)
    local beam=flat(parent,"Bank beacon",center.X,8,center.Z,.5,15,.5,Arena.Colors.gold,Enum.Material.Neon,false)
    beam.Transparency=.55
    return beam
end
local function pad(parent,pos,kind)
    local color=kind=="jump" and Arena.Colors.purple or Arena.Colors.cyan
    disk(parent,kind.." pad",pos+Vector3.new(0,.08,0),3.6,.14,color,Enum.Material.Neon,false)
    disk(parent,kind.." pad inset",pos+Vector3.new(0,.17,0),3.05,.05,Color3.fromRGB(25,38,64),Enum.Material.Metal,false)
    for i=1,4 do
        local a=i*math.pi/2
        local arrow=pos+Vector3.new(math.cos(a)*1.55,.22,math.sin(a)*1.55)
        for side=-1,1,2 do
            part(parent,kind.." chevron",Vector3.new(1.25,.04,.24),CFrame.new(arrow)*CFrame.Angles(0,-a+side*.5,0)*CFrame.new(0,0,side*.30),color,Enum.Material.Neon,false)
        end
    end
    ArtKit.pad(parent,part,pos,color)
    -- A layered non-colliding pad crown makes jump and boost shapes distinct.
    for i=1,8 do
        local a=i*math.pi/4
        local cf=CFrame.new(pos+Vector3.new(math.cos(a)*3.18,.22,math.sin(a)*3.18))*CFrame.Angles(0,-a,0)
        local socket=part(parent,kind.." directional socket",Vector3.new(.28,.15,1.55),cf,color,Enum.Material.Neon,false)
        socket.Transparency=.18; socket:SetAttribute("DetailDistance",85); Tags:AddTag(socket,"OrbRushSceneDetail")
    end
    if kind=="jump" then
        for i=1,3 do
            local halo=disk(parent,"Launch halo",pos+Vector3.new(0,.25+i*.34,0),1.6-i*.20,.055,color,Enum.Material.Neon,false)
            halo.Transparency=.74; halo:SetAttribute("SceneMotion","float"); halo:SetAttribute("DetailDistance",65); Tags:AddTag(halo,"OrbRushSceneDetail")
        end
    end
    Arena.sign(parent,kind.." marker",pos+Vector3.new(0,3.4,0),kind=="jump" and "JUMP" or "BOOST","",color,110)
    return {pos=pos,kind=kind}
end
local function ramp(parent,from,to,width,color)
    local mid=(from+to)/2
    local length=(to-from).Magnitude
    return part(parent,"Ramp",Vector3.new(width,1,length),CFrame.lookAt(mid,to),color,Enum.Material.Metal,true)
end
function Arena.build(parent,id)
    Imported.preload()
    local theme=Arena.Maps[id]
    local map=Instance.new("Folder"); map.Name=theme.name; map.Parent=parent
    Look.light(id,theme)
    local floorColor,markColor=Signature.palette(id)
    -- Retain the original Slate collision/physical material on every map.
    flat(map,"Main competition deck",0,-1,0,116,2,116,floorColor,Enum.Material.Slate,true)
    flat(map,"Lower structure",0,-4,0,119,4,119,theme.ground:Lerp(Color3.new(0,0,0),.35),Enum.Material.Metal,true)
    for _,side in ipairs({-1,1}) do
        flat(map,"Boundary",side*58,1.5,0,1.8,3,116,theme.ground,Enum.Material.Metal,true)
        flat(map,"Boundary",0,1.5,side*58,116,3,1.8,theme.ground,Enum.Material.Metal,true)
        flat(map,"Rail",side*57,3.2,0,.35,.25,116,theme.accent,Enum.Material.Neon,false)
        flat(map,"Rail",0,3.2,side*57,116,.25,.35,theme.accent,Enum.Material.Neon,false)
    end
    for i=-4,4 do
        flat(map,"Grid line",i*12,.025,0,.08,.05,112,markColor,Enum.Material.SmoothPlastic,false).Transparency=.86
        flat(map,"Grid line",0,.025,i*12,112,.05,.08,markColor,Enum.Material.SmoothPlastic,false).Transparency=.86
    end
    Signature.field(map,id,theme,part)
    local pads,hotspots,spawns={}, {}, {}
    local orbNodes={}
    -- Core routes remain open. Side routes are raised, with ramps on both ends.
    for side=-1,1,2 do
        local x=side*42
        local zOffset=({sky=side*11,reactor=side*6,frost=-side*9,harbor=side*8})[id] or 0
        local height=({sky=6,temple=3,reactor=5,frost=4,harbor=3})[id] or 4
        local center=Vector3.new(x,height-.5,zOffset)
        if id=="sky" then
            -- Two floating decks with a gap. The arena below remains a safe recovery route.
            for direction=-1,1,2 do
                flat(map,"Floating deck",x,height-.5,zOffset+direction*7.5,11,1,9,theme.ground:Lerp(theme.accent,.28),Enum.Material.Metal,true)
                table.insert(orbNodes,{pos=Vector3.new(x,height+2,zOffset+direction*7.5),elevated=true})
                table.insert(pads,pad(map,Vector3.new(x,height,zOffset+direction*5),"jump"))
            end
        else
            flat(map,"Elevated shortcut",center.X,center.Y,center.Z,11,1,24,theme.ground:Lerp(theme.accent,.28),id=="temple" and Enum.Material.Sandstone or Enum.Material.Metal,true)
            table.insert(orbNodes,{pos=Vector3.new(x,height+2,zOffset),elevated=true})
        end
        for direction=-1,1,2 do
            local z=zOffset+direction*12
            ramp(map,Vector3.new(x,.35,z+direction*12),Vector3.new(x,height-.35,z),11,theme.ground:Lerp(theme.accent,.20))
            if id=="sky" then
                flat(map,"Deck trim",x+side*5.4,height+.15,zOffset+direction*7.5,.18,.3,9,theme.accent,Enum.Material.Neon,false)
            else
                flat(map,"Shortcut trim",x+side*5.4,height+.15,zOffset+direction*6,.18,.3,12,theme.accent,Enum.Material.Neon,false)
            end
        end
        table.insert(hotspots,Vector3.new(side*26,0,-23))
        table.insert(hotspots,Vector3.new(side*26,0,23))
        if id=="temple" then
            table.insert(pads,pad(map,Vector3.new(side*29,0,-37),"jump"))
            table.insert(pads,pad(map,Vector3.new(side*15,0,35),"speed"))
            for _,z in ipairs({-40,40}) do
                flat(map,"Ruined stone gate",side*33,1.9,z,3.5,3.8,5,Color3.fromRGB(118,109,79),Enum.Material.Sandstone,true)
                flat(map,"Ancient gold cap",side*33,4.1,z,4.2,.5,5.6,Arena.Colors.gold,Enum.Material.Metal,false)
            end
        elseif id=="sky" then
            table.insert(pads,pad(map,Vector3.new(side*20,0,-38),"speed"))
            table.insert(pads,pad(map,Vector3.new(side*28,0,34),"jump"))
            flat(map,"Floating underdeck",side*42,-9,zOffset,16,3,36,theme.ground:Lerp(theme.accent,.35),Enum.Material.Metal,false)
        elseif id=="reactor" or id=="frost" or id=="harbor" then
            local ox=id=="reactor" and 23 or (id=="frost" and 31 or 26)
            table.insert(pads,pad(map,Vector3.new(side*ox,0,-36),"speed"))
            table.insert(pads,pad(map,Vector3.new(side*ox,0,36),"jump"))
            -- Open central ring; short route dividers in the outer corners.
            for _,z in ipairs({-43,43}) do
                local c=theme.ground:Lerp(theme.accent,.32)
                flat(map,id=="harbor" and "Cargo stack" or (id=="frost" and "Research block" or "Reactor housing"),side*32,1.5,z,5,3,4,c,id=="frost" and Enum.Material.Slate or Enum.Material.Metal,true)
                flat(map,"Route edge light",side*32,3.1,z,5.1,.18,4.1,theme.accent,Enum.Material.Neon,false)
            end
        else
            table.insert(pads,pad(map,Vector3.new(side*17,0,-35),"speed"))
            table.insert(pads,pad(map,Vector3.new(side*17,0,35),"jump"))
            for _,z in ipairs({-1,1}) do
                flat(map,"Sprint lane",side*17,.032,z*25,8,.05,20,theme.accent,Enum.Material.Neon,false).Transparency=.7
            end
        end
        for z=-49,49,98 do
            local h=id=="temple" and 14 or (id=="sky" and 22 or 12)
            flat(map,"Landmark base",side*51,1,z,5,2,5,theme.ground:Lerp(white,.2),Enum.Material.Metal,true)
            flat(map,"Landmark",side*51,h/2+2,z,2.5,h,2.5,theme.ground:Lerp(white,.18),Enum.Material.Metal,true)
            flat(map,"Landmark crown",side*51,h+2,z,5,.65,5,theme.accent,Enum.Material.Neon,false)
        end
    end
    for i=1,12 do
        local a=(i-1)*math.pi/6
        table.insert(spawns,Vector3.new(math.cos(a)*27,3,math.sin(a)*27))
    end
    -- Stadium seating / temple terraces / sky underdeck are non-gameplay scenery.
    for side=-1,1,2 do
        for tier=1,3 do
            local material=id=="temple" and Enum.Material.Sandstone or Enum.Material.Metal
            local z=side*(63+tier*4)
            flat(map,"Outer terrace",0,tier*2,z,110,2,4,theme.ground:Lerp(theme.accent,tier*.08),material,true)
            flat(map,"Terrace lighting",0,tier*2+1.05,z,110,.15,.3,theme.accent,Enum.Material.Neon,false)
        end
    end
    if id=="temple" then
        -- Monumental ruins and foliage are outside the competition deck.
        for side=-1,1,2 do
            for _,z in ipairs({-42,-18,18,42}) do
                flat(map,"Temple column",side*64,5,z,3,10,3,Color3.fromRGB(138,128,92),Enum.Material.Sandstone,false)
                local crown=flat(map,"Canopy",side*68,11,z,8,5,8,Color3.fromRGB(51,111,69),Enum.Material.Grass,false); crown.Shape=Enum.PartType.Ball
            end
        end
    elseif id=="sky" then
        for side=-1,1,2 do
            for i=1,4 do
                local cloud=flat(map,"Cloud island",side*(70+i*7),-10-i*2,(i-2.5)*25,17,5,12,Color3.fromRGB(198,220,249),Enum.Material.SmoothPlastic,false)
                cloud.Shape=Enum.PartType.Ball; cloud.Transparency=.24
            end
        end
    elseif id=="stadium" then
        for side=-1,1,2 do
            for i=1,5 do
                flat(map,"Stadium banner",side*65,8,(i-3)*22,.3,6,10,theme.accent,Enum.Material.SmoothPlastic,false)
            end
        end
    end
    -- Identity landmarks outside the movement footprint; never affect route raycasts.
    for side=-1,1,2 do
        if id=="stadium" then
            for i=1,6 do
                local x=(i-3.5)*16
                flat(map,"Spectator platform",x,5,side*76,13,2,5,Color3.fromRGB(45,60,92),Enum.Material.Metal,false)
                for j=1,5 do
                    flat(map,"Crowd light",x+(j-3)*2,6.5,side*76,1,1,1,({theme.accent,Arena.Colors.gold,Arena.Colors.purple})[(i+j)%3+1],Enum.Material.Neon,false).Transparency=.28
                end
            end
            flat(map,"Stadium truss",0,17,side*63,116,.8,1.6,theme.accent,Enum.Material.Neon,false)
        elseif id=="temple" then
            for i=1,3 do
                flat(map,"Temple terrace",side*(65+i*3),i*1.4,0,5,i*2.8,78,Color3.fromRGB(105,100,75),Enum.Material.Sandstone,false)
            end
            for _,z in ipairs({-47,47}) do
                flat(map,"Ruin lintel",side*64,10,z,11,1.4,4,Color3.fromRGB(138,128,92),Enum.Material.Sandstone,false)
            end
        elseif id=="sky" then
            for i=1,4 do
                local x=(i-2.5)*24
                flat(map,"Sky antenna",x,12,side*64,.55,19,.55,theme.accent,Enum.Material.Metal,false)
                local sphere=flat(map,"Sky antenna light",x,21.5,side*64,2,2,2,theme.accent,Enum.Material.Neon,false); sphere.Shape=Enum.PartType.Ball
            end
        end
    end
    -- New map silhouettes: props stay outside the competitive floor and are non-colliding.
    if id=="reactor" then
        for side=-1,1,2 do
            for i=1,4 do
                local z=(i-2.5)*26
                disk(map,"Reactor tower",Vector3.new(side*66,7,z),5,14,Color3.fromRGB(70,65,73),Enum.Material.Metal,false)
                disk(map,"Core glow",Vector3.new(side*66,14.2,z),4.7,.4,theme.accent,Enum.Material.Neon,false)
                if i==1 then flat(map,"Energy conduit",side*66,12,0,2,1,108,theme.accent,Enum.Material.Neon,false).Transparency=.35 end
            end
        end
    elseif id=="frost" then
        for side=-1,1,2 do
            for i=1,7 do
                local z=(i-4)*17
                local crystal=part(map,"Ice crystal",Vector3.new(4,10+i%3*3,4),CFrame.new(side*66,5,z)*CFrame.Angles(.15,math.pi/4,side*.2),Color3.fromRGB(145,216,255),Enum.Material.Ice,false)
                crystal.Transparency=.25
                flat(map,"Station lamp",side*61,6,z,.3,12,.3,theme.accent,Enum.Material.Neon,false)
            end
        end
    elseif id=="harbor" then
        for side=-1,1,2 do
            for i=1,3 do
                local z=(i-2)*36
                flat(map,"Cargo crane leg",side*66,10,z,2,20,2,Color3.fromRGB(95,79,112),Enum.Material.Metal,false)
                flat(map,"Cargo crane arm",side*71,20,z,14,1.5,2,Color3.fromRGB(95,79,112),Enum.Material.Metal,false)
                flat(map,"Crane tip",side*64.5,20,z,.8,.7,2,theme.accent,Enum.Material.Neon,false)
                for j=1,3 do flat(map,"Dock container",side*76,1.5+(j-1)*3,z,8,2.8,10,({theme.ground,Color3.fromRGB(116,67,92),Color3.fromRGB(61,90,119)})[j],Enum.Material.Metal,false) end
            end
        end
    end
    for side=-1,1,2 do
        local position=Vector3.new(side*73,0,0)
        if not Imported.clone("pylon",map,position,5,9,theme.accent) then ArtKit.pylon(map,part,position,9,theme.accent,theme.ground) end
    end
    local landmarks=Routes.build(map,id,theme,part,ramp,pad,pads,orbNodes)
    local mechanism=StageMechanics.build(map,id,theme,part,Arena.sign)
    table.insert(landmarks,{name=mechanism.config.label,pos=mechanism.origin})
    local centerBank=Instance.new("Folder"); centerBank.Name="Central vault"; centerBank.Parent=map
    local beam=Arena.bank(centerBank,Arena.Bank,false)
    -- Scene silhouettes, material detail and illuminated floor markings are decorative only.
    local themeDetails={stadium={"Sprint track",Enum.Material.Metal},sky={"Flight deck",Enum.Material.Metal},temple={"Mosaic",Enum.Material.Sandstone},reactor={"Conduit",Enum.Material.Metal},frost={"Ice inlay",Enum.Material.Ice},harbor={"Dock stripe",Enum.Material.WoodPlanks}}
    local detail=themeDetails[id]
    for side=-1,1,2 do
        for i=1,7 do
            local z=(i-4)*14
            local strip=flat(map,detail[1],side*54,.06,z,3.6,.09,11,theme.accent,detail[2],false); strip.Transparency=.55
            local x=(i-4)*14
            flat(map,detail[1],x,.06,side*54,11,.09,3.6,theme.accent,detail[2],false).Transparency=.55
            flat(map,"Perimeter inset",side*57,1.3,z,.12,1.2,8,theme.accent,Enum.Material.Neon,false).Transparency=.55
        end
        if id=="stadium" or id=="sky" then
            for i=1,5 do
                local z=(i-3)*23
                flat(map,id=="sky" and "Antenna deck" or "Scoreboard housing",side*79,7,z,4,4,12,theme.ground:Lerp(white,.12),Enum.Material.Metal,false)
                flat(map,"Crown display",side*76.9,7,z,.15,2.6,10,theme.accent,Enum.Material.Neon,false).Transparency=.35
            end
        elseif id=="temple" then
            for i=1,5 do
                local z=(i-3)*24
                local pillar=flat(map,"Carved obelisk",side*77,5,z,5,10,5,Color3.fromRGB(141,135,102),Enum.Material.Sandstone,false)
                for level=1,3 do flat(map,"Carved band",pillar.Position.X,level*2.6,z,5.2,.35,5.2,theme.accent,Enum.Material.Sandstone,false).Transparency=.2 end
            end
        elseif id=="reactor" then
            for i=1,4 do
                local z=(i-2.5)*27
                flat(map,"Cooling fins",side*78,6,z,3,12,14,Color3.fromRGB(77,73,89),Enum.Material.Metal,false)
                for j=1,4 do flat(map,"Heat vent",side*76.4,2+j*2,z,.15,.42,12,theme.accent,Enum.Material.Neon,false).Transparency=.32 end
            end
        elseif id=="frost" then
            for i=1,4 do
                local z=(i-2.5)*31
                local dome=flat(map,"Research dome",side*78,3,z,14,10,14,Color3.fromRGB(113,174,210),Enum.Material.Glass,false); dome.Shape=Enum.PartType.Ball; dome.Transparency=.42
                flat(map,"Research base",side*78,-.1,z,16,1,16,theme.ground,Enum.Material.Metal,false)
            end
        else
            for i=1,4 do
                local z=(i-2.5)*30
                flat(map,"Waterline dock",side*78,-1,z,19,1,25,Color3.fromRGB(74,59,72),Enum.Material.WoodPlanks,false)
                for j=1,3 do flat(map,"Dock lamp",side*86,3,z+(j-2)*8,.5,6,.5,theme.accent,Enum.Material.Neon,false).Transparency=.28 end
            end
        end
    end
    Look.decorate(map,id,theme,part,Arena.sign)
    Story.decorate(map,id,theme,part,Arena.sign)
    local sceneKey=({stadium="stadium-arch",sky="sky-engine",temple="temple-portal",reactor="reactor-core",frost="frost-crystal",harbor="harbor-crane"})[id]
    Imported.whenReady(sceneKey,map,function()
        for side=-1,1,2 do
            local pos=Vector3.new(side*72,id=="sky" and -6 or 0,-36)
            Imported.landmark(sceneKey,map,pos,id=="stadium" and 24 or 15,id=="stadium" and 16 or 18,theme.accent,side*math.pi/2)
        end
    end)
    Arena.sign(map,"Arena name",Vector3.new(0,10,-53),theme.name:upper(),theme.sub,theme.accent,300)
    return {folder=map,pads=pads,hotspots=hotspots,spawns=spawns,orbNodes=orbNodes,beam=beam,centerBank=centerBank,landmarks=landmarks,mechanism=mechanism,vaults={Vector3.new(-24,0,-23),Vector3.new(24,0,-23),Vector3.new(0,0,34)}}
end
function Arena.modeArt(map,mode)
    local specs={
        solo={title="SOLO RUSH",sub="YOUR BANK • YOUR SCORE",color=Arena.Colors.cyan},
        teams={title="TEAM RUSH",sub="CYAN + GOLD • BANK FOR YOUR TEAM",color=Color3.fromRGB(116,226,170)},
        vault={title="VAULT HUNT",sub="FOLLOW THE ACTIVE GOLD VAULT",color=Arena.Colors.gold},
        haul={title="FULL HAUL",sub="FILL 12 • BANK COMPLETE LOADS",color=Arena.Colors.purple}
    }
    local spec=specs[mode] or specs.solo
    local folder=Instance.new("Folder"); folder.Name="Mode visual identity"; folder.Parent=map.folder
    for side=-1,1,2 do
        Arena.sign(folder,"Mode marquee",Vector3.new(side*56,8,0),spec.title,spec.sub,spec.color,300)
        for i=1,6 do
            local color=mode=="teams" and (i%2==0 and Arena.Colors.cyan or Arena.Colors.gold) or spec.color
            local z=-30+(i-1)*12
            flat(folder,"Mode fascia",side*57.1,2.6,z,.18,.20,8,color,Enum.Material.Neon,false).Transparency=.30
        end
    end
end
function Arena.setVault(map,pos)
    if map.activeVault then map.activeVault:Destroy(); map.activeVault=nil end
    local atCenter=pos==Arena.Bank
    map.centerBank:SetAttribute("OrbRushVaultActive",atCenter)
    for _,part in ipairs(map.centerBank:GetDescendants()) do
        if part:IsA("BasePart") and not part.CanCollide then
            if part:GetAttribute("VaultAlpha")==nil then part:SetAttribute("VaultAlpha",part.Transparency) end
            part.Transparency=atCenter and part:GetAttribute("VaultAlpha") or 1
        elseif part:IsA("BillboardGui") then part.Enabled=atCenter end
    end
    if atCenter then return end
    local folder=Instance.new("Folder"); folder.Name="Active roaming vault"; folder.Parent=map.folder; map.activeVault=folder
    if not Imported.clone("vault",folder,pos+Vector3.new(0,.04,0),18,.64,Arena.Colors.gold) then
        disk(folder,"Vault ring",pos+Vector3.new(0,.09,0),9,.14,Arena.Colors.gold,Enum.Material.Neon,false).Transparency=.28
    end
    disk(folder,"Vault inset",pos+Vector3.new(0,.18,0),7.8,.08,Color3.fromRGB(84,66,38),Enum.Material.Metal,false).Transparency=.24
    for i=1,8 do
        local a=i*math.pi/4; local p=pos+Vector3.new(math.cos(a)*9.2,2,math.sin(a)*9.2)
        flat(folder,"Vault marker",p.X,p.Y,p.Z,.4,4,.4,Arena.Colors.gold,Enum.Material.Neon,false)
    end
    flat(folder,"Vault beam",pos.X,8,pos.Z,.8,16,.8,Arena.Colors.gold,Enum.Material.Neon,false).Transparency=.45
    Arena.sign(folder,"Vault label",pos+Vector3.new(0,6.8,0),"ACTIVE VAULT","Bank here before it moves",Arena.Colors.gold,230)
end
function Arena.lobby(parent)
    local folder=Instance.new("Folder"); folder.Name="Orb Rush Lobby"; folder.Parent=parent
    local z=Arena.Lobby.Z
    flat(folder,"Lobby deck",0,-1,z,92,2,56,Color3.fromRGB(24,38,61),Enum.Material.Slate,true)
    for side=-1,1,2 do
        flat(folder,"Lobby wall",side*46,1.5,z,1,3,56,Color3.fromRGB(48,76,109),Enum.Material.Metal,true)
        if side<0 then flat(folder,"Lobby wall",0,1.5,z-28,92,3,1,Color3.fromRGB(48,76,109),Enum.Material.Metal,true) end
        flat(folder,"Lobby light",side*45.5,3.1,z,.3,.3,56,Arena.Colors.cyan,Enum.Material.Neon,false)
    end
    -- Lobby architecture and a clear, unobstructed practice lane.
    for side=-1,1,2 do
        flat(folder,"Arrival tower",side*12,5,z-20,2.4,10,2.4,Color3.fromRGB(43,67,96),Enum.Material.Metal,false)
        flat(folder,"Arrival light",side*12,10.4,z-20,2.7,.45,2.7,Arena.Colors.cyan,Enum.Material.Neon,false)
        flat(folder,"Arrival trim",side*12,5,z-18.7,.22,8,.22,Arena.Colors.cyan,Enum.Material.Neon,false)
        flat(folder,"Practice floor lane",side*10,.035,z-5,12,.07,6,side<0 and Arena.Colors.cyan or Arena.Colors.gold,Enum.Material.SmoothPlastic,false).Transparency=.78
    end
    flat(folder,"Arrival marquee",0,10.5,z-20,27,1.2,1.8,Color3.fromRGB(39,70,100),Enum.Material.Metal,false)
    for i=1,5 do
        local x=-12+(i-1)*6
        flat(folder,"Practice arrow shaft",x,.075,z-5,2.8,.07,.26,Arena.Colors.gold,Enum.Material.Neon,false)
        for side=-1,1,2 do
            part(folder,"Practice arrow head",Vector3.new(1.4,.07,.26),CFrame.new(x+.9,.075,z-5+side*.38)*CFrame.Angles(0,side*.6,0),Arena.Colors.gold,Enum.Material.Neon,false)
        end
    end
    Arena.sign(folder,"Welcome",Vector3.new(0,8,z-18),"ORB RUSH","Collect • Bank • Compete",Arena.Colors.cyan,320)
    Arena.sign(folder,"Practice",Arena.PracticeOrb+Vector3.new(0,4,0),"PRACTICE ORB","Touch to collect",Arena.Colors.cyan,180)
    Arena.bank(folder,Arena.PracticeBank,true)
    Arena.sign(folder,"Dash lesson",Vector3.new(0,6,z-9),"DASH TRAINING","Press Q / X / DASH after banking",Arena.Colors.purple,250)
    local orb=flat(folder,"Practice collectible",Arena.PracticeOrb.X,Arena.PracticeOrb.Y,Arena.PracticeOrb.Z,2,2,2,Arena.Colors.cyan,Enum.Material.Neon,false)
    orb.Shape=Enum.PartType.Ball
    local podium={}
    for i=1,3 do
        local x=i==1 and 0 or (i==2 and -8 or 8)
        local h=4-i
        flat(folder,"Podium "..i,x,h/2,z+18,7,h,6,i==1 and Arena.Colors.gold or (i==2 and Arena.Colors.cyan or Arena.Colors.purple),Enum.Material.Metal,true)
        podium[i]=Vector3.new(x,h+3,z+18)
        Arena.sign(folder,"Podium rank",Vector3.new(x,h+3,z+14),tostring(i),"",white,100)
    end
    local board=Arena.sign(folder,"Career leaderboard",Vector3.new(0,10,z+24),"SERVER BESTS","Waiting for players",Arena.Colors.gold,350)
    local seasonal=Arena.sign(folder,"Season marquee",Vector3.new(0,9,z+2),"SEASON EVENT","Earn a limited seasonal trail",Arena.Colors.purple,280)
    local live=Arena.sign(folder,"Live match",Vector3.new(-34,7,z+12),"LIVE ARENA","Waiting for next match",Arena.Colors.cyan,280)
    live.TextWrapped=true; live.Size=UDim2.fromScale(1,.42)
    flat(folder,"Live kiosk base",-34,.45,z+12,9,.9,4,Color3.fromRGB(38,58,88),Enum.Material.Metal,true)
    flat(folder,"Live kiosk screen",-34,3.2,z+12,9,4.6,.7,Color3.fromRGB(23,47,67),Enum.Material.Metal,false)
    flat(folder,"Live kiosk light",-34,5.7,z+12,9,.22,.9,Arena.Colors.cyan,Enum.Material.Neon,false)
    local locker=flat(folder,"Locker station",34,2,z+12,8,4,4,Color3.fromRGB(38,58,88),Enum.Material.Metal,true)
    flat(folder,"Locker station trim",34,4.2,z+12,8.4,.35,4.3,Arena.Colors.purple,Enum.Material.Neon,false)
    Arena.sign(folder,"Locker sign",Vector3.new(34,6.5,z+12),"LOCKER","Equip earned titles & trails",Arena.Colors.purple,260)
    local prompt=Instance.new("ProximityPrompt"); prompt.Name="OrbRushLockerPrompt"; prompt.ActionText="Open locker"; prompt.ObjectText="Orb Rush"; prompt.HoldDuration=0; prompt.MaxActivationDistance=12; prompt.RequiresLineOfSight=false; prompt.Parent=locker
    for side=-1,1,2 do
        flat(folder,"Ceremony tower",side*15,4,z+24,1.7,8,1.7,Color3.fromRGB(47,65,93),Enum.Material.Metal,false)
        flat(folder,"Ceremony light",side*15,8.2,z+24,2.3,.4,2.3,Arena.Colors.gold,Enum.Material.Neon,false)
    end
    board.Size=UDim2.fromScale(1,.5)
    local spawn=Instance.new("SpawnLocation"); spawn.Name="Lobby Spawn"; spawn.Size=Vector3.new(8,.5,8)
    spawn.Position=Vector3.new(0,.25,z); spawn.Anchored=true; spawn.Neutral=true; spawn.Duration=0; spawn.Transparency=.65; spawn.CanCollide=true; spawn.Parent=folder
    -- Optional timed parkour, in the unused far side of the lobby. Short hops,
    -- a safe floor below, ordered checkpoint detection and a finish landing.
    local course=Instance.new("Folder"); course.Name="Time trial"; course.Parent=folder
    local checkpoints={}
    local points={{-40,0,-13},{-32,1.6,-19},{-24,3.1,-24},{-16,4.5,-24},{-8,5.8,-24},{0,7,-24},{8,5.8,-24},{16,4.5,-24},{24,3,-24},{32,1.5,-19},{40,0,-13}}
    for i,v in ipairs(points) do
        local x,y,zz=v[1],v[2],z+v[3]
        flat(course,"Trial step "..i,x,y-.45,zz,6.5,.9,5,Color3.fromRGB(53,71,100),Enum.Material.Metal,true)
        flat(course,"Trial stripe "..i,x,y+.035,zz,6.2,.07,4.7,i==1 and Arena.Colors.cyan or (i==#points and Arena.Colors.gold or Arena.Colors.purple),Enum.Material.Neon,false).Transparency=.38
        checkpoints[i]=Vector3.new(x,y+2.8,zz)
        local marker=flat(course,"Checkpoint marker "..i,x,y+.11,zz,.15,.15,.15,Arena.Colors.purple,nil,false); marker.Transparency=1
        local board=Instance.new("BillboardGui"); board.Size=UDim2.fromOffset(46,26); board.StudsOffset=Vector3.new(0,1.4,0); board.MaxDistance=30; board.Parent=marker
        local number=Instance.new("TextLabel"); number.Size=UDim2.fromScale(1,1); number.BackgroundTransparency=1; number.Text=tostring(i); number.TextColor3=i==1 and Arena.Colors.cyan or (i==#points and Arena.Colors.gold or white); number.Font=Enum.Font.GothamBlack; number.TextSize=16; number.TextStrokeTransparency=.3; number.Parent=board
    end
    Arena.sign(course,"Start",checkpoints[1]+Vector3.new(0,3,0),"TIME TRIAL","Jump across the numbered course",Arena.Colors.cyan,240)
    Arena.sign(course,"Finish",checkpoints[#points]+Vector3.new(0,3,0),"FINISH","Personal session best",Arena.Colors.gold,180)
    -- Social annex: wide, contiguous floor, two independent games and seating.
    local annex=Instance.new("Folder"); annex.Name="Social arcade"; annex.Parent=folder
    flat(annex,"Annex floor",0,-1,z+50,92,2,44,Color3.fromRGB(25,42,65),Enum.Material.Slate,true)
    for side=-1,1,2 do
        flat(annex,"Annex wall",side*46,1.5,z+50,1,3,44,Color3.fromRGB(48,76,109),Enum.Material.Metal,true)
        flat(annex,"Arcade light strip",side*45.5,3.1,z+50,.3,.25,44,Arena.Colors.cyan,Enum.Material.Neon,false)
    end
    flat(annex,"Back wall",0,1.5,z+72,92,3,1,Color3.fromRGB(48,76,109),Enum.Material.Metal,true)
    for _,x in ipairs({-18,18}) do
        flat(annex,"Arcade arch leg",x,4,z+29,1.6,8,2.4,Color3.fromRGB(42,64,95),Enum.Material.Metal,false)
        flat(annex,"Arcade arch light",x,8.1,z+29,2,.25,3,Arena.Colors.cyan,Enum.Material.Neon,false)
    end
    flat(annex,"Arcade arch beam",0,8.6,z+29,38,1.2,2.4,Color3.fromRGB(42,64,95),Enum.Material.Metal,false)
    for i=1,8 do
        local zz=z+31+i*4.5
        flat(annex,"Social avenue stripe",0,.03,zz,5,.06,2,Color3.fromRGB(77,135,164),Enum.Material.Neon,false).Transparency=.6
    end
    Arena.sign(annex,"Arcade marquee",Vector3.new(0,8,z+31),"SOCIAL ARCADE","Practice • race • relax",Arena.Colors.cyan,320)
    local activities={}
    for _,spec in ipairs({{id="sprint",x=-24,name="ORB SPRINT",color=Arena.Colors.cyan},{id="reflex",x=24,name="REFLEX GRID",color=Arena.Colors.purple}}) do
        local x=spec.x; local start=Vector3.new(x,3,z+34)
        local station=flat(annex,spec.id.." start",x,1.2,z+34,6,2.4,2.8,spec.color,Enum.Material.Metal,false)
        local prompt=Instance.new("ProximityPrompt"); prompt.Name="OrbRushActivity"; prompt.ActionText="Start "..(spec.id=="sprint" and "Sprint" or "Reflex"); prompt.ObjectText="Practice mode"; prompt.MaxActivationDistance=10; prompt.RequiresLineOfSight=false; prompt:SetAttribute("Activity",spec.id); prompt.Parent=station
        Arena.sign(annex,spec.name,start+Vector3.new(0,3,0),spec.name,spec.id=="sprint" and "Collect six targets in order" or "Follow eight random targets",spec.color,220)
        local points={}
        local coords=spec.id=="sprint" and {{-11,44},{10,44},{10,56},{-10,56},{-10,66},{10,66}} or {{-10,45},{0,45},{10,45},{-10,58},{0,58},{10,58}}
        for i,v in ipairs(coords) do
            local px,pz=x+v[1],z+v[2]
            disk(annex,"Activity pad "..i,Vector3.new(px,.08,pz),3.3,.12,spec.color,Enum.Material.Neon,false).Transparency=.65
            disk(annex,"Activity inset",Vector3.new(px,.16,pz),2.8,.05,Color3.fromRGB(35,55,78),Enum.Material.Metal,false)
            Arena.sign(annex,"Activity number",Vector3.new(px,3.1,pz),tostring(i),"",white,52)
            points[i]=Vector3.new(px,2.9,pz)
        end
        activities[spec.id]={start=start,points=points}
    end
    for i=1,4 do
        local seat=Instance.new("Seat"); seat.Name="Lounge seat"; seat.Size=Vector3.new(3,1,3); seat.CFrame=CFrame.new(0,1.4,z+36+i*7)*CFrame.Angles(0,(i%2)*math.pi,0); seat.Anchored=true; seat.Material=Enum.Material.SmoothPlastic; seat.Color=Color3.fromRGB(51,82,110); seat.Parent=annex
        flat(annex,"Seat pedestal",0,.45,z+36+i*7,2.3,.9,2.3,Color3.fromRGB(39,55,79),Enum.Material.Metal,false)
    end
    LobbyArt.decorate(folder,z,part,Arena.sign,Arena.Colors)
    return {folder=folder,podium=podium,board=board,live=live,seasonal=seasonal,spawn=spawn,checkpoints=checkpoints,activities=activities}
end
function Arena.refreshOrbArt(orb)
    if orb:GetAttribute("Kind")~="purple" then return end
    if Imported.attachRare(orb) then
        local fallback=orb:FindFirstChild("Rare orb halo")
        if fallback then fallback:Destroy() end
    end
end
function Arena.orb(parent,kind,position)
    local size=kind=="purple" and 2.6 or (kind=="gold" and 2.1 or 1.65)
    local p=flat(parent,kind.." orb",position.X,position.Y,position.Z,size,size,size,Arena.Colors[kind],Enum.Material.Neon,false)
    p.Shape=kind=="gold" and Enum.PartType.Block or Enum.PartType.Ball; p.CanQuery=false
    if kind=="gold" then p.CFrame=CFrame.new(position)*CFrame.Angles(0,0,math.pi/4); p.Material=Enum.Material.Glass; p.Transparency=.08 end
    p:SetAttribute("Kind",kind); p:SetAttribute("OriginY",position.Y)
    -- Shell geometry is a non-colliding visual child, never a second pickup.
    local attShell=Instance.new("Attachment"); attShell.Name="Orb shell"; attShell.Parent=p
    local imported=kind=="purple" and Imported.attachRare(p)
    if kind~="cyan" and not imported then
        local shell=Instance.new("SelectionSphere"); shell.Name="Rare orb halo"; shell.Adornee=p; shell.Color3=p.Color; shell.SurfaceTransparency=1; shell.Transparency=.3; shell.Parent=p
    end
    local l=Instance.new("PointLight"); l.Color=p.Color; l.Brightness=.5; l.Range=6; l.Enabled=kind~="cyan"; l.Parent=p
    if kind~="cyan" then
        local label=Instance.new("BillboardGui"); label.Name="Orb value"; label.Size=UDim2.fromOffset(45,26); label.StudsOffset=Vector3.new(0,1.65,0); label.MaxDistance=36; label.AlwaysOnTop=false; label.Parent=p
        local value=Instance.new("TextLabel"); value.Size=UDim2.fromScale(1,1); value.BackgroundTransparency=1; value.Text=kind=="gold" and "+3" or "+5"; value.TextColor3=p.Color; value.TextStrokeTransparency=.2; value.Font=Enum.Font.GothamBlack; value.TextSize=16; value.Parent=label
    end
    local att=Instance.new("Attachment"); att.Parent=p
    local emitter=Instance.new("ParticleEmitter")
    emitter.Texture="rbxasset://textures/particles/sparkles_main.dds"; emitter.Color=ColorSequence.new(p.Color); emitter.LightEmission=.8
    emitter.Rate=kind=="cyan" and 0 or 3; emitter.Lifetime=NumberRange.new(.35,.6); emitter.Speed=NumberRange.new(.3,1.2)
    emitter.Size=NumberSequence.new(.35,0); emitter.Parent=att
    return p
end
return Arena
