local Look=require(script.Parent:WaitForChild("ArenaLook"))
local Signature=require(script.Parent:WaitForChild("SignatureArt"))
local Clarity=require(script.Parent:WaitForChild("ArenaClarity"))
local Plan=require(game:GetService("ReplicatedStorage").Shared.ClarityPlan)
local Tags=game:GetService("CollectionService")
local Routes=require(script.Parent:WaitForChild("ArenaRoutes"))
local LayoutPlan=require(game:GetService("ReplicatedStorage").Shared.ArenaLayoutPlan)
local StageMechanics=require(script.Parent:WaitForChild("StageMechanics"))
local Imported=require(script.Parent:WaitForChild("ImportedModels"))
Imported.preload()
local Arena = {}
Arena.Bank = Vector3.new(0,0,0)
Arena.Lobby = Vector3.new(0,0,165)
Arena.PracticeOrb=Vector3.new(table.unpack(Plan.practiceOrb))
Arena.PracticeBank=Vector3.new(table.unpack(Plan.practiceBank))
Arena.Podium=Vector3.new(table.unpack(Plan.podium))
Arena.Maps = {
    stadium={name="Neon Stadium",sub="Grand Prix straights and speed loops",accent=Color3.fromRGB(53,224,255),ground=Color3.fromRGB(23,36,61)},
    sky={name="Sky Circuit",sub="Split flight islands and aerial perches",accent=Color3.fromRGB(125,169,255),ground=Color3.fromRGB(42,61,100)},
    temple={name="Lost Temple",sub="Four treasure courts and timed gate",accent=Color3.fromRGB(100,237,164),ground=Color3.fromRGB(43,63,54)},
    reactor={name="Reactor Core",sub="Offset power catwalks and surges",accent=Color3.fromRGB(255,117,71),ground=Color3.fromRGB(62,42,45)},
    frost={name="Frost Station",sub="Asymmetric ice shelves and glide routes",accent=Color3.fromRGB(139,225,255),ground=Color3.fromRGB(50,81,104)},
    harbor={name="Sunset Harbor",sub="Loading fingers and moving cargo shuttle",accent=Color3.fromRGB(255,187,102),ground=Color3.fromRGB(66,50,77)},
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
    -- Mark the bank at floor level. No posts, raised rings or floating crown
    -- to hide runners, pickups or the approach.
    for i=1,8 do
        local a=i*math.pi/4
        local pos=center+Vector3.new(math.cos(a)*9.3,.47,math.sin(a)*9.3)
        part(parent,"Bank edge marker",Vector3.new(1.25,.06,.45),CFrame.new(pos)*CFrame.Angles(0,-a,0),Arena.Colors.gold,Enum.Material.Neon,false)
    end
    if not practice then
        Imported.whenReady("vault-receiver",parent,function()
            if parent:FindFirstChild("Imported vault-receiver") then return end
            local receiver=Imported.clone("vault-receiver",parent,center+Vector3.new(0,.41,0),4.8,.12,Arena.Colors.gold)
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
    local label=Arena.sign(parent,"Bank label",center+Vector3.new(0,5.5,0),practice and "Practice bank" or "Bank", "",Arena.Colors.gold,120)
    label.Parent.MaxDistance=32; label.Parent.Size=UDim2.fromOffset(120,30); label.Parent:FindFirstChildOfClass("TextLabel").TextSize=17
    local beam=flat(parent,"Bank beacon",center.X,.50,center.Z,2.5,.08,2.5,Arena.Colors.gold,Enum.Material.Neon,false)
    beam.Transparency=.2
    return beam
end
local function pad(parent,pos,kind)
    local group=Instance.new("Folder"); group.Name=kind.." pad assembly"; group.Parent=parent
    parent=group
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
    -- A single wide outer ring and high-contrast floor chevrons. The launch
    -- cylinder has no decorative objects above it.
    local label=Arena.sign(parent,kind.." marker",pos+Vector3.new(0,2.5,0),kind=="jump" and "Launch" or "Boost","",color,96)
    label.Parent.MaxDistance=21; label.Parent.Size=UDim2.fromOffset(96,27); label.Parent:FindFirstChildOfClass("TextLabel").TextSize=15
    return {pos=pos,kind=kind,folder=group}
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
    -- Distinct large-scale field surfaces under all route markings. They
    -- are visual overlays only: the same safe, solid recovery floor remains.
    local function panel(name,x,z,w,d,mat,tint,alpha)
        local p=flat(map,name,x,.010,z,w,.016,d,tint,mat,false); p.Transparency=alpha or .22
        return p
    end
    local dark=floorColor:Lerp(Color3.new(0,0,0),.14)
    local mid=floorColor:Lerp(theme.accent,.13)
    if id=="stadium" then
        for side=-1,1,2 do panel("Grand Prix asphalt straight",side*31,0,13,82,Enum.Material.Asphalt,dark,.13) end
        for side=-1,1,2 do panel("Grand Prix turn",0,side*35,49,12,Enum.Material.Asphalt,dark,.13) end
    elseif id=="sky" then
        for side=-1,1,2 do
            panel("Flight recovery runway",side*23,0,12,91,Enum.Material.Metal,mid,.30)
            panel("Cloud terminal apron",side*36,-31,10,14,Enum.Material.Metal,mid,.24)
        end
    elseif id=="temple" then
        for sx=-1,1,2 do for sz=-1,1,2 do
            panel("Sandstone courtyard",sx*29,sz*28,24,23,Enum.Material.Sandstone,floorColor:Lerp(markColor,.23),.17)
        end end
    elseif id=="reactor" then
        for side=-1,1,2 do
            panel("Reactor steel corridor",side*29,side*8,13,76,Enum.Material.DiamondPlate,dark,.22)
            panel("Coolant transfer bay",side*15,-side*29,12,12,Enum.Material.Metal,mid,.22)
        end
        for i=-3,3 do flat(map,"Grid line",i*14,.025,0,.10,.05,98,markColor,Enum.Material.SmoothPlastic,false).Transparency=.80 end
    elseif id=="frost" then
        panel("West ice field",-30,-6,24,73,Enum.Material.Ice,mid,.26)
        panel("East ice field",30,13,20,61,Enum.Material.Ice,mid,.23)
        panel("Research landing",0,-36,24,14,Enum.Material.Metal,dark,.23)
    else
        for _,x in ipairs({-32,32}) do
            panel("Cargo staging boards",x,-20,18,42,Enum.Material.WoodPlanks,floorColor:Lerp(markColor,.19),.16)
            panel("Cargo pier apron",x,27,18,26,Enum.Material.WoodPlanks,dark,.18)
        end
    end
    Signature.field(map,id,theme,part)
    local pads,hotspots,spawns={}, {}, {}
    local orbNodes={}
    local topology=Routes.topology(map,id,theme,part,ramp,orbNodes)
    -- Sky alone keeps the split high islands and their original connectors.
    -- Other arenas use individually authored physical deck networks.
    for side=-1,1,2 do
        local x=side*42
        local zOffset=({sky=side*11,reactor=side*6,frost=-side*9,harbor=side*8})[id] or 0
        local height=({sky=6,temple=3,reactor=5,frost=4,harbor=3})[id] or 4
        if id=="sky" then
            for direction=-1,1,2 do
                flat(map,"Floating deck",x,height-.5,zOffset+direction*7.5,11,1,9,theme.ground:Lerp(theme.accent,.28),Enum.Material.Metal,true)
                table.insert(orbNodes,{pos=Vector3.new(x,height+2,zOffset+direction*7.5),elevated=true})
                table.insert(pads,pad(map,Vector3.new(x,height,zOffset+direction*5),"jump"))
                local z=zOffset+direction*12
                ramp(map,Vector3.new(x,.35,z+direction*12),Vector3.new(x,height-.35,z),11,theme.ground:Lerp(theme.accent,.20))
                flat(map,"Deck trim",x+side*5.4,height+.15,zOffset+direction*7.5,.18,.3,9,theme.accent,Enum.Material.Neon,false)
            end
        end
        if id=="temple" then
            table.insert(pads,pad(map,Vector3.new(side*29,0,-37),"jump"))
            table.insert(pads,pad(map,Vector3.new(side*15,0,35),"speed"))
        elseif id=="sky" then
            table.insert(pads,pad(map,Vector3.new(side*20,0,-38),"speed"))
            table.insert(pads,pad(map,Vector3.new(side*28,0,34),"jump"))
            flat(map,"Floating underdeck",side*42,-9,zOffset,16,3,36,theme.ground:Lerp(theme.accent,.35),Enum.Material.Metal,false)
        elseif id=="reactor" or id=="frost" or id=="harbor" then
            local ox=id=="reactor" and 23 or (id=="frost" and 31 or 26)
            table.insert(pads,pad(map,Vector3.new(side*ox,0,-36),"speed"))
            table.insert(pads,pad(map,Vector3.new(side*ox,0,36),"jump"))
        else
            table.insert(pads,pad(map,Vector3.new(side*17,0,-35),"speed"))
            table.insert(pads,pad(map,Vector3.new(side*17,0,35),"jump"))
            for _,z in ipairs({-1,1}) do
                flat(map,"Sprint lane",side*17,.032,z*25,8,.05,20,theme.accent,Enum.Material.Neon,false).Transparency=.7
            end
        end
    end
    for _,site in ipairs(LayoutPlan.Maps[id].hotspots) do table.insert(hotspots,Vector3.new(site[1],0,site[2])) end
    for i=1,12 do
        local a=(i-1)*math.pi/6
        table.insert(spawns,Vector3.new(math.cos(a)*27,3,math.sin(a)*27))
    end
    -- One coherent backdrop layer instead of three overlapping scenery kits.
    -- Nothing in this folder may occupy the playable floor or have collision.
    local scenic=Instance.new("Folder"); scenic.Name="Perimeter scenery"; scenic.Parent=map
    local function scenery(name,x,y,z,sx,sy,sz,color,mat)
        return flat(scenic,name,x,y,z,sx,sy,sz,color,mat,false)
    end
    local deep=theme.ground:Lerp(Color3.new(0,0,0),.22)
    for side=-1,1,2 do
        scenery("Exterior platform",side*82,-.8,0,36,1.6,106,deep,Enum.Material.Metal)
        -- Two corner clusters; vary height, leave broad gaps in between.
        local z=side*31
        if id=="stadium" then
            for tier=1,3 do scenery("Grandstand",side*(78+tier*4),tier*1.5,z,5,tier*3,36,theme.ground,Enum.Material.Concrete) end
        elseif id=="sky" then
            scenery("Floating foundation",side*83,-7,z,26,5,31,theme.ground,Enum.Material.Metal)
            local cloud=scenery("Cloud",side*96,-9,-z,25,5,26,white,Enum.Material.SmoothPlastic); cloud.Shape=Enum.PartType.Ball; cloud.Transparency=.4
        elseif id=="temple" then
            for tier=1,3 do scenery("Ruined terrace",side*86,tier*1.6,z,24-tier*5,3.2,29-tier*5,Color3.fromRGB(135,125,93),Enum.Material.Sandstone) end
        elseif id=="reactor" then
            scenery("Power station",side*85,6,z,12,12,25,deep,Enum.Material.Metal)
            scenery("Exhaust stack",side*93,15,z+side*12,4,30,4,theme.ground,Enum.Material.Metal)
        elseif id=="frost" then
            local peak=scenery("Glacial ridge",side*88,6,z,17,18,25,Color3.fromRGB(141,186,215),Enum.Material.Ice); peak.Transparency=.2
        else
            scenery("Quay",side*82,-1,z,28,1,38,theme.ground,Enum.Material.WoodPlanks)
            scenery("Water",side*90,-2,0,56,.3,116,Color3.fromRGB(49,99,133),Enum.Material.Glass).Transparency=.4
        end
    end
    Clarity.guard(scenic)
    local landmarks=Routes.build(map,id,theme,part,ramp,pad,pads,orbNodes)
    for _,landmark in ipairs(topology.landmarks) do table.insert(landmarks,landmark) end
    local mechanism=StageMechanics.build(map,id,theme,part,Arena.sign)
    table.insert(landmarks,{name=mechanism.config.label,pos=mechanism.origin})
    local centerBank=Instance.new("Folder"); centerBank.Name="Central vault"; centerBank.Parent=map
    local beam=Arena.bank(centerBank,Arena.Bank,false)
    -- Map identity comes from two exterior hero silhouettes, separated in
    -- depth and height. Validate the complete model before showing it.
    local sceneKey=({stadium="stadium-arch",sky="sky-engine",temple="temple-portal",reactor="reactor-core",frost="frost-crystal",harbor="harbor-crane"})[id]
    local storyKey=({stadium="transit-kiosk",sky="transit-kiosk",temple="temple-relic",reactor="utility-station",frost="utility-station",harbor="utility-station"})[id]
    local function landmark(key,pos,width,height,yaw)
        Imported.whenReady(key,scenic,function()
            local model=Imported.landmark(key,nil,pos,width,height,theme.accent,yaw)
            if model then
                if Clarity.scenicModel(model) then model.Parent=scenic else model:Destroy() end
            end
        end)
    end
    landmark(sceneKey,Vector3.new(-83,id=="sky" and -5 or 0,-31),22,18,math.pi/2)
    landmark(sceneKey,Vector3.new(86,id=="sky" and -9 or 0,35),16,13,-math.pi/2)
    landmark(storyKey,Vector3.new(79,0,-34),8,7,-math.pi/2)
    -- No floating map names or mode marquees over the field; the HUD names
    -- the map and mode. Low edge stripes remain useful for orientation.
    local result={folder=map,pads=pads,hotspots=hotspots,spawns=spawns,orbNodes=orbNodes,beam=beam,centerBank=centerBank,landmarks=landmarks,mechanism=mechanism,topology=topology,vaults={Vector3.new(table.unpack(Plan.vaults[1])),Vector3.new(table.unpack(Plan.vaults[2])),Vector3.new(table.unpack(Plan.vaults[3]))},scenery=scenic}
    Clarity.placeVaults(result)
    Clarity.placeSpawns(result)
    Clarity.placePads(result)
    return result
end
function Arena.modeArt(map,mode)
    local specs={
        solo={title="SOLO RUSH",sub="YOUR BANK • YOUR SCORE",color=Arena.Colors.cyan},
        teams={title="TEAM RUSH",sub="CYAN + GOLD • BANK FOR YOUR TEAM",color=Color3.fromRGB(116,226,170)},
        vault={title="VAULT HUNT",sub="FOLLOW THE ACTIVE GOLD VAULT",color=Arena.Colors.gold},
        haul={title="FULL HAUL",sub="FILL 12 • BANK COMPLETE LOADS",color=Arena.Colors.purple},
        coop={title="CO-OP RUSH",sub="FILL THE SHARED VAULT",color=Color3.fromRGB(74,240,195)},
        power={title="POWER RUSH",sub="COLLECT TEMPORARY POWERS",color=Color3.fromRGB(255,149,91)}
    }
    local spec=specs[mode] or specs.solo
    local folder=Instance.new("Folder"); folder.Name="Mode visual identity"; folder.Parent=map.folder
    for side=-1,1,2 do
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
        local a=i*math.pi/4
        local p=pos+Vector3.new(math.cos(a)*9.2,.22,math.sin(a)*9.2)
        part(folder,"Vault floor marker",Vector3.new(1.4,.05,.5),CFrame.new(p)*CFrame.Angles(0,-a,0),Arena.Colors.gold,Enum.Material.Neon,false)
    end
    local label=Arena.sign(folder,"Vault label",pos+Vector3.new(0,5.3,0),"Active vault","",Arena.Colors.gold,135)
    label.Parent.MaxDistance=38; label.Parent.Size=UDim2.fromOffset(135,32); label.Parent:FindFirstChildOfClass("TextLabel").TextSize=17
end
-- Lobby is a quiet arrival plaza, not a showroom full of floating signs.
-- Preserve training targets, podium positions, arcade prompts and timed course.
function Arena.lobby(parent)
    local folder=Instance.new("Folder"); folder.Name="Orb Rush Lobby"; folder.Parent=parent
    local z=Arena.Lobby.Z
    local floor=Color3.fromRGB(49,56,67)
    local shell=Color3.fromRGB(30,36,46)
    local trim=Color3.fromRGB(109,124,143)
    local ink=Color3.fromRGB(226,235,244)
    local function p(name,x,y,zz,sx,sy,sz,color,material,collide,where)
        return flat(where or folder,name,x,y,z+zz,sx,sy,sz,color,material or Enum.Material.SmoothPlastic,collide)
    end
    local function sign(name,x,y,zz,heading,sub,color,width,where)
        local label=Arena.sign(where or folder,name,Vector3.new(x,y,z+zz),heading,sub,color or ink,width or 250)
        local gui=label.Parent
        gui.MaxDistance=42; gui.Size=UDim2.fromOffset(width or 250,50)
        local title=gui:FindFirstChildOfClass("TextLabel")
        if title then title.Font=Enum.Font.GothamMedium; title.TextSize=19; title.TextStrokeTransparency=.85 end
        label.Font=Enum.Font.Gotham; label.TextSize=13; label.TextStrokeTransparency=.85
        return label
    end
    -- The whole walkable footprint and authoritative contact points stay put.
    p("Lobby deck",0,-1,0,92,2,56,floor,Enum.Material.Slate,true)
    p("Arcade deck",0,-1,50,92,2,44,floor,Enum.Material.Slate,true)
    for side=-1,1,2 do
        p("Low lobby wall",side*46,1.5,0,1,3,56,shell,Enum.Material.Metal,true)
        p("Low arcade wall",side*46,1.5,50,1,3,44,shell,Enum.Material.Metal,true)
        p("Recessed edge",side*45.45,3.05,0,.16,.10,56,trim,Enum.Material.SmoothPlastic,false)
        p("Recessed edge",side*45.45,3.05,50,.16,.10,44,trim,Enum.Material.SmoothPlastic,false)
        -- Two understated wall wings frame the arena arrival; no repeated panels.
        local wing=p("Arrival wing",side*39,4.2,-27.3,12,8.4,.8,shell,Enum.Material.Metal,false)
        Tags:AddTag(wing,"OrbRushCameraRelief")
        p("Arrival accent",side*39,7.9,-26.8,10,.16,.14,Arena.Colors.cyan,Enum.Material.Neon,false)
    end
    p("North boundary",0,1.5,-28,92,3,1,shell,Enum.Material.Metal,true)
    p("Back boundary",0,1.5,72,92,3,1,shell,Enum.Material.Metal,true)
    -- Open central floor, one simple brand fascia and subtle training lanes.
    -- Open circulation spine. Floor graphics never compete with world signs.
    p("Central promenade",0,.018,20,16,.035,96,Color3.fromRGB(57,66,80),Enum.Material.SmoothPlastic,false)
    for _,side in ipairs({-1,1}) do
        p("Promenade edge",side*8,.045,20,.14,.035,96,trim,Enum.Material.SmoothPlastic,false).Transparency=.55
    end
    local collectBay=p("Collect bay",-24,.035,-5,12,.06,10,Color3.fromRGB(43,91,105),Enum.Material.SmoothPlastic,false)
    local bankBay=p("Bank bay",24,.035,-5,14,.06,12,Color3.fromRGB(107,85,45),Enum.Material.SmoothPlastic,false)
    collectBay.Transparency=.32; bankBay.Transparency=.32
    -- Floor lettering identifies training for returning players without adding
    -- new geometry, floating signs, sightline blockers or collision.
    local function floorLabel(bay,title,color)
        local gui=Instance.new("SurfaceGui")
        gui.Name="Training floor label"; gui.Face=Enum.NormalId.Top
        gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud; gui.PixelsPerStud=36
        gui.LightInfluence=0; gui.AlwaysOnTop=false; gui.Parent=bay
        local text=Instance.new("TextLabel")
        text.Name="Station name"; text.BackgroundTransparency=1; text.Size=UDim2.fromScale(.92,.20)
        text.AnchorPoint=Vector2.new(.5,1); text.Position=UDim2.fromScale(.5,.96)
        text.Text=title; text.TextColor3=color; text.Font=Enum.Font.GothamMedium
        text.TextScaled=true; text.TextStrokeTransparency=.8; text.Parent=gui
    end
    floorLabel(collectBay,"COLLECT",Color3.fromRGB(204,245,250))
    floorLabel(bankBay,"BANK",Color3.fromRGB(255,232,173))
    local practice=Instance.new("Folder"); practice.Name="Training"; practice.Parent=folder
    -- Minimal practice collector and bank. Same foundation and scoring radius.
    local orb=flat(practice,"Practice collectible",Arena.PracticeOrb.X,Arena.PracticeOrb.Y,Arena.PracticeOrb.Z,1.9,1.9,1.9,Arena.Colors.cyan,Enum.Material.Neon,false)
    orb.Shape=Enum.PartType.Ball; orb:SetAttribute("Kind","cyan")
    Arena.refreshOrbArt(orb)
    Imported.whenReady("spark-orb",practice,function() Arena.refreshOrbArt(orb) end)
    disk(practice,"Practice bank foundation",Arena.PracticeBank+Vector3.new(0,.15,0),10,.3,shell,Enum.Material.Metal,true)
    disk(practice,"Practice bank rim",Arena.PracticeBank+Vector3.new(0,.34,0),8.8,.08,Arena.Colors.gold,Enum.Material.SmoothPlastic,false)
    disk(practice,"Practice bank inset",Arena.PracticeBank+Vector3.new(0,.41,0),8.3,.08,floor,Enum.Material.SmoothPlastic,false)
    -- The local tutorial highlights only the current objective; no permanent
    -- overlapping floating labels over the training destinations.
    local podium={}
    for i=1,3 do
        local x=Plan.podium[1]+(i==1 and 0 or (i==2 and -8 or 8))
        local h=4-i
        local zz=Plan.podium[3]-z
        p("Podium "..i,x,h/2,zz,7,h,6,shell,Enum.Material.Metal,true)
        p("Podium edge "..i,x,h-.07,zz-3.05,6.4,.14,.12,i==1 and Arena.Colors.gold or trim,Enum.Material.SmoothPlastic,false)
        podium[i]=Vector3.new(x,h+3,z+zz)
    end
    -- Fixed, single wall display rather than floating dynamic billboards.
    local function wallDisplay(name,x,y,zz,heading,sub,width,yaw)
        local panel=p(name,x,y,zz,width,3.6,.30,shell,Enum.Material.SmoothPlastic,false)
        panel.CFrame*=CFrame.Angles(0,yaw or 0,0)
        local gui=Instance.new("SurfaceGui"); gui.Name="Display"; gui.Face=Enum.NormalId.Front; gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud; gui.PixelsPerStud=45; gui.LightInfluence=0; gui.Parent=panel
        local title=Instance.new("TextLabel"); title.BackgroundTransparency=1; title.Position=UDim2.fromScale(.05,.08); title.Size=UDim2.fromScale(.9,.3); title.Text=heading; title.TextColor3=ink; title.Font=Enum.Font.GothamMedium; title.TextScaled=true; title.TextXAlignment=Enum.TextXAlignment.Left; title.Parent=gui
        local line=Instance.new("TextLabel"); line.BackgroundTransparency=1; line.Position=UDim2.fromScale(.05,.42); line.Size=UDim2.fromScale(.9,.50); line.Text=sub; line.TextColor3=Color3.fromRGB(166,183,200); line.Font=Enum.Font.Gotham; line.TextScaled=true; line.TextWrapped=true; line.TextXAlignment=Enum.TextXAlignment.Left; line.Parent=gui
        return line
    end
    -- Split the three information screens onto separate perimeter bays and
    -- mount them facing the open plaza. The lower level is never stacked
    -- directly behind a taller board or podium.
    local board=wallDisplay("Leaderboard screen",-45,7.7,5,"Server bests","Waiting for players",17,-math.pi/2)
    local seasonal=wallDisplay("Season screen",45,4.6,4,"Season","Season rewards",12,math.pi/2)
    local live=wallDisplay("Match screen",45,8.8,-16,"Next round","Waiting for players",14,math.pi/2)
    local locker=p("Locker counter",37,1.0,20,7,2,4,shell,Enum.Material.Metal,true)
    p("Locker accent",37,2.05,17.95,6,.13,.15,Arena.Colors.cyan,Enum.Material.SmoothPlastic,false)
    sign("Locker sign",37,4.3,20,"Locker","",ink,125)
    local prompt=Instance.new("ProximityPrompt"); prompt.Name="OrbRushLockerPrompt"; prompt.ActionText="Open locker"; prompt.ObjectText="Locker"; prompt.HoldDuration=0; prompt.MaxActivationDistance=10; prompt.RequiresLineOfSight=false; prompt.Parent=locker
    local spawn=Instance.new("SpawnLocation"); spawn.Name="Lobby Spawn"; spawn.Size=Vector3.new(8,.5,8)
    spawn.Position=Vector3.new(0,.25,z); spawn.Anchored=true; spawn.Neutral=true; spawn.Duration=0; spawn.Transparency=1; spawn.CanCollide=true; spawn.Parent=folder
    local course=Instance.new("Folder"); course.Name="Time trial"; course.Parent=folder
    local checkpoints={}
    local points={{-40,0,-13},{-32,1.6,-19},{-24,3.1,-24},{-16,4.5,-24},{-8,5.8,-24},{0,7,-24},{8,5.8,-24},{16,4.5,-24},{24,3,-24},{32,1.5,-19},{40,0,-13}}
    for i,v in ipairs(points) do
        local x,y,zz=v[1],v[2],v[3]
        p("Trial step "..i,x,y-.45,zz,6.5,.9,5,shell,Enum.Material.Metal,true,course)
        p("Trial edge "..i,x,y+.035,zz-2.1,6.2,.07,.25,i==1 and Arena.Colors.cyan or (i==#points and Arena.Colors.gold or trim),Enum.Material.SmoothPlastic,false,course)
        checkpoints[i]=Vector3.new(x,y+2.8,z+zz)
    end
    sign("Trial start",-40,3.2,-13,"Time trial","Start here",ink,150,course)
    sign("Trial finish",40,3.2,-13,"Finish","",ink,130,course)
    local annex=Instance.new("Folder"); annex.Name="Practice arcade"; annex.Parent=folder
    -- A quiet gateway and two clearly separated activity bays. No competing
    -- floating sign layers, towers, luminous floor grids or decorative seats.
    -- No portal or overhead crossbar in the central view corridor. Separate
    -- floor zones and individual station labels identify each activity.
    local activities={}
    for _,spec in ipairs({{id="sprint",x=-24,name="Orb sprint",color=Arena.Colors.cyan},{id="reflex",x=24,name="Reflex grid",color=Arena.Colors.purple}}) do
        local x=spec.x; local start=Vector3.new(x,3,z+34)
        local station=p(spec.id.." start",x,.35,34,6,.7,2.8,shell,Enum.Material.Metal,false,annex)
        local prompt=Instance.new("ProximityPrompt"); prompt.Name="OrbRushActivity"; prompt.ActionText="Start"; prompt.ObjectText=spec.name; prompt.MaxActivationDistance=10; prompt.RequiresLineOfSight=false; prompt:SetAttribute("Activity",spec.id); prompt.Parent=station
        sign(spec.id.." label",x,3.1,34,spec.name,"",ink,130,annex)
        local coords=spec.id=="sprint" and {{-11,44},{10,44},{10,56},{-10,56},{-10,66},{10,66}} or {{-10,45},{0,45},{10,45},{-10,58},{0,58},{10,58}}
        local activityPoints={}
        for i,v in ipairs(coords) do
            local px,pz=x+v[1],z+v[2]
            disk(annex,"Activity pad "..i,Vector3.new(px,.08,pz),3.3,.12,spec.color,Enum.Material.SmoothPlastic,false).Transparency=.45
            disk(annex,"Activity inset",Vector3.new(px,.16,pz),2.9,.05,shell,Enum.Material.SmoothPlastic,false)
            activityPoints[i]=Vector3.new(px,2.9,pz)
        end
        activities[spec.id]={start=start,points=activityPoints}
    end
    -- Minimal social seating on the far edge, preserving social functionality.
    for i=1,2 do
        local seat=Instance.new("Seat"); seat.Name="Bench"; seat.Size=Vector3.new(5,1,2.5); seat.CFrame=CFrame.new((i==1 and -40 or 40),1.1,z+68); seat.Anchored=true; seat.Material=Enum.Material.SmoothPlastic; seat.Color=shell; seat.Parent=annex
    end
    return {folder=folder,podium=podium,board=board,live=live,seasonal=seasonal,spawn=spawn,checkpoints=checkpoints,activities=activities}
end
function Arena.refreshOrbArt(orb)
    local kind=orb:GetAttribute("Kind")
    if Imported.attachOrb(orb,kind) then
        local fallback=orb:FindFirstChild("Rare orb halo")
        if fallback then fallback:Destroy() end
    elseif kind=="purple" and Imported.attachRare(orb) then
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
    local imported=Imported.attachOrb(p,kind) or (kind=="purple" and Imported.attachRare(p))
    local artKey=({cyan="spark-orb",gold="sun-orb",purple="nova-orb"})[kind]
    if artKey and not p:FindFirstChild("Imported "..artKey) then
        Imported.whenReady(artKey,p,function() Arena.refreshOrbArt(p) end)
    end
    if kind~="cyan" and not imported then
        local shell=Instance.new("SelectionSphere"); shell.Name="Rare orb halo"; shell.Adornee=p; shell.Color3=p.Color; shell.SurfaceTransparency=1; shell.Transparency=.3; shell.Parent=p
    end
    local l=Instance.new("PointLight"); l.Color=p.Color; l.Brightness=.5; l.Range=5.5; l.Enabled=false; l.Parent=p
    if kind~="cyan" then
        local label=Instance.new("BillboardGui"); label.Name="Orb value"; label.Size=UDim2.fromOffset(38,20); label.StudsOffset=Vector3.new(0,1.75,0); label.MaxDistance=22; label.AlwaysOnTop=false; label.Enabled=false; label.Parent=p
        local value=Instance.new("TextLabel"); value.Size=UDim2.fromScale(1,1); value.BackgroundTransparency=1; value.Text=kind=="gold" and "+3" or "+5"; value.TextColor3=p.Color; value.TextStrokeTransparency=.45; value.Font=Enum.Font.GothamMedium; value.TextSize=14; value.Parent=label
    end
    local att=Instance.new("Attachment"); att.Parent=p
    local emitter=Instance.new("ParticleEmitter")
    emitter.Texture="rbxasset://textures/particles/sparkles_main.dds"; emitter.Color=ColorSequence.new(p.Color); emitter.LightEmission=.8
    emitter.Enabled=false; emitter.Rate=kind=="purple" and 1 or 0; emitter.Lifetime=NumberRange.new(.35,.6); emitter.Speed=NumberRange.new(.3,1.2)
    emitter.Size=NumberSequence.new(.35,0); emitter.Parent=att
    return p
end
return Arena
