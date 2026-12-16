local Look=require(script.Parent:WaitForChild("ArenaLook"))
local ModeRegistry=require(game:GetService("ReplicatedStorage").Shared.ModeRegistry)
local Signature=require(script.Parent:WaitForChild("SignatureArt"))
local Clarity=require(script.Parent:WaitForChild("ArenaClarity"))
local Plan=require(game:GetService("ReplicatedStorage").Shared.ClarityPlan)
local Tags=game:GetService("CollectionService")
local Routes=require(script.Parent:WaitForChild("ArenaRoutes"))
local LayoutPlan=require(game:GetService("ReplicatedStorage").Shared.ArenaLayoutPlan)
local StageMechanics=require(script.Parent:WaitForChild("StageMechanics"))
local Imported=require(script.Parent:WaitForChild("ImportedModels"))
local Jewels=require(script.Parent:WaitForChild("OrbJewels"))
local Outline=require(script.Parent:WaitForChild("ArenaOutline"))
Imported.preload()
local Arena = {}
Arena.Bank = Vector3.new(0,0,0)
Arena.Lobby = Vector3.new(0,0,165)
Arena.PracticeOrb=Vector3.new(table.unpack(Plan.practiceOrb))
Arena.PracticeBank=Vector3.new(table.unpack(Plan.practiceBank))
Arena.PracticeBoost=Vector3.new(table.unpack(Plan.practiceBoost))
Arena.Podium=Vector3.new(table.unpack(Plan.podium))
Arena.Maps = {
    stadium={name="Neon Stadium",sub="Grand Prix straights and speed loops",accent=Color3.fromRGB(53,224,255),ground=Color3.fromRGB(23,36,61)},
    sky={name="Sky Circuit",sub="Split flight islands and aerial perches",accent=Color3.fromRGB(125,169,255),ground=Color3.fromRGB(42,61,100)},
    temple={name="Lost Temple",sub="Four treasure courts and timed gate",accent=Color3.fromRGB(100,237,164),ground=Color3.fromRGB(43,63,54)},
    reactor={name="Reactor Core",sub="Offset power catwalks and surges",accent=Color3.fromRGB(255,117,71),ground=Color3.fromRGB(62,42,45)},
    frost={name="Frost Station",sub="Asymmetric ice shelves and glide routes",accent=Color3.fromRGB(139,225,255),ground=Color3.fromRGB(50,81,104)},
    harbor={name="Sunset Harbor",sub="Loading fingers and open return lanes",accent=Color3.fromRGB(255,187,102),ground=Color3.fromRGB(66,50,77)},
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
    disk(parent,"Gold deposit pad",center+Vector3.new(0,.34,0),8.8,.08,Arena.Colors.gold,Enum.Material.SmoothPlastic,false)
    disk(parent,"Bank inset",center+Vector3.new(0,.41,0),7.9,.08,Color3.fromRGB(40,38,34),Enum.Material.SmoothPlastic,false)
    local imported=not practice and Imported.clone("vault",parent,center+Vector3.new(0,.08,0),22.3,.86,Arena.Colors.gold)
    -- Collision stays identical. Imported rim replaces the older segmented shell.
    for i=1,imported and 0 or 12 do
        local a=(i-1)*math.pi/6
        local pos=center+Vector3.new(math.cos(a)*10.6,.06,math.sin(a)*10.6)
        local segment=part(parent,"Vault ring segment",Vector3.new(.7,.10,4.0),CFrame.new(pos)*CFrame.Angles(0,-a,0),Arena.Colors.gold,Enum.Material.Neon,false)
        segment.Transparency=.24
    end
    -- Four cardinal ticks frame the open deposit area.
    for i=1,4 do
        local a=i*math.pi/2
        local pos=center+Vector3.new(math.cos(a)*6.5,.49,math.sin(a)*6.5)
        part(parent,"Vault channel",Vector3.new(1.9,.06,.24),CFrame.new(pos)*CFrame.Angles(0,-a,0),Arena.Colors.gold,Enum.Material.SmoothPlastic,false)
    end
    -- Mark the bank at floor level. No posts, raised rings or floating crown
    -- to hide runners, pickups or the approach.
    for i=1,4 do
        local a=i*math.pi/2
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
-- Non-directional pad icons drawn from GUI shapes on the pad face (168px):
-- concentric rings for a jump pad, a lightning bolt for a speed pad.
function Arena.padIcon(surface,kind,color)
    local icon=Instance.new("Frame"); icon.Name="Pad icon"; icon.BackgroundTransparency=1; icon.Size=UDim2.fromScale(1,1); icon.Parent=surface
    if kind=="jump" then
        for _,ring in ipairs({{.80,7},{.50,7},{.18,0}}) do
            local r=Instance.new("Frame"); r.AnchorPoint=Vector2.new(.5,.5); r.Position=UDim2.fromScale(.5,.5); r.Size=UDim2.fromScale(ring[1],ring[1])
            r.BackgroundColor3=color; r.BackgroundTransparency=ring[2]>0 and 1 or 0; r.Parent=icon
            local corner=Instance.new("UICorner"); corner.CornerRadius=UDim.new(.5,0); corner.Parent=r
            if ring[2]>0 then local stroke=Instance.new("UIStroke"); stroke.Color=color; stroke.Thickness=ring[2]; stroke.Parent=r end
        end
    else
        local px,thick=168,30
        local points={Vector2.new(.66,.08),Vector2.new(.34,.54),Vector2.new(.66,.46),Vector2.new(.34,.92)}
        for i=1,#points-1 do
            local a,b=points[i]*px,points[i+1]*px
            local seg=Instance.new("Frame"); seg.AnchorPoint=Vector2.new(.5,.5); seg.BorderSizePixel=0; seg.BackgroundColor3=color
            seg.Position=UDim2.fromOffset((a.X+b.X)/2,(a.Y+b.Y)/2); seg.Size=UDim2.fromOffset((b-a).Magnitude+thick*.6,thick)
            seg.Rotation=math.deg(math.atan2(b.Y-a.Y,b.X-a.X)); seg.Parent=icon
        end
    end
    return icon
end
local function pad(parent,pos,kind)
    local group=Instance.new("Folder"); group.Name=kind.." pad assembly"; group.Parent=parent
    parent=group
    local color=kind=="jump" and Arena.Colors.purple or Arena.Colors.cyan
    local frame=kind=="speed" and Vector3.new(6.4,.16,5.8) or Vector3.new(5.9,.16,5.9)
    part(parent,kind.." pad housing",frame,CFrame.new(pos+Vector3.new(0,.08,0)),Color3.fromRGB(27,36,52),Enum.Material.Metal,false)
    part(parent,kind.." inset",Vector3.new(frame.X-.40,.06,frame.Z-.40),CFrame.new(pos+Vector3.new(0,.18,0)),Color3.fromRGB(46,65,83),Enum.Material.SmoothPlastic,false)
    -- Accents run round all four edges: pads boost whichever way the runner
    -- crosses them, so nothing on the pad should suggest a lane or heading.
    for side=-1,1,2 do
        part(parent,"Pad accent",Vector3.new(.18,.08,frame.Z-.65),CFrame.new(pos+Vector3.new(side*(frame.X/2-.27),.23,0)),color,Enum.Material.Neon,false)
        part(parent,"Pad accent",Vector3.new(frame.X-.65,.08,.18),CFrame.new(pos+Vector3.new(0,.23,side*(frame.Z/2-.27))),color,Enum.Material.Neon,false)
    end
    local badge=part(parent,"Pad face",Vector3.new(4.2,.045,4.2),CFrame.new(pos+Vector3.new(0,.24,0)),Color3.fromRGB(27,36,52),Enum.Material.SmoothPlastic,false)
    local surface=Instance.new("SurfaceGui"); surface.Name="Pad symbol"; surface.Face=Enum.NormalId.Top; surface.LightInfluence=0; surface.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud; surface.PixelsPerStud=40; surface.Parent=badge
    Arena.padIcon(surface,kind,color)
    local label=Arena.sign(parent,kind.." marker",pos+Vector3.new(0,2.5,0),kind=="jump" and "JUMP" or "SPEED","",color,96)
    label.Parent.MaxDistance=13; label.Parent.Size=UDim2.fromOffset(96,27); label.Parent:FindFirstChildOfClass("TextLabel").TextSize=15
    return {pos=pos,kind=kind,folder=group}
end
local function ramp(parent,from,to,width,color)
    local mid=(from+to)/2
    local length=(to-from).Magnitude
    return part(parent,"Ramp",Vector3.new(width,1,length),CFrame.lookAt(mid,to),color,Enum.Material.Metal,true)
end
function Arena.build(parent,id,layoutRng,noImportedArt,legacyShortcuts)
    if not noImportedArt then Imported.preload() end
    local theme=Arena.Maps[id]
    local map=Instance.new("Folder"); map.Name=theme.name; map.Parent=parent
    Look.light(id,theme)
    local floorColor,markColor=Signature.palette(id)
    -- Each arena has its own walkable outline (shared ArenaShape). The floor
    -- keeps the original Slate physical material on every map.
    local outline=Outline.build(map,id,theme,floorColor,part)
    -- One uninterrupted matte field. No decorative grids, overlapping
    -- material overlays, lane carpets or mosaic art under the gameplay.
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
                if direction==side then table.insert(pads,pad(map,Vector3.new(x,height,zOffset+direction*5),"jump")) end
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
            flat(map,"Floating underdeck",side*42,-9,zOffset,16,3,36,theme.ground:Lerp(theme.accent,.35),Enum.Material.Metal,false)
        elseif id=="reactor" or id=="frost" or id=="harbor" then
            local ox=id=="reactor" and 23 or (id=="frost" and 31 or 26)
            table.insert(pads,pad(map,Vector3.new(side*ox,0,-36),"speed"))
            table.insert(pads,pad(map,Vector3.new(side*ox,0,36),"jump"))
        else
            table.insert(pads,pad(map,Vector3.new(side*17,0,-35),"speed"))
            table.insert(pads,pad(map,Vector3.new(side*17,0,35),"jump"))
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
    -- Leave gaps between the isolated side hero models and north skyline.
    local deep=theme.ground:Lerp(Color3.new(0,0,0),.22)
    for side=-1,1,2 do
        scenery("Exterior foundation",side*86,-2,0,28,2,48,deep,Enum.Material.Metal)
    end
    Clarity.guard(scenic)
    local landmarks=Routes.build(map,id,theme,part,ramp,pad,pads,orbNodes)
    for _,landmark in ipairs(topology.landmarks) do table.insert(landmarks,landmark) end
    local mechanism=StageMechanics.build(map,id,theme,part,Arena.sign,legacyShortcuts)
    if not mechanism.retired then table.insert(landmarks,{name=mechanism.config.label,pos=mechanism.origin}) end
    local centerBank=Instance.new("Folder"); centerBank.Name="Central vault"; centerBank.Parent=map
    local beam=Arena.bank(centerBank,Arena.Bank,false)
    -- Map identity comes from two exterior hero silhouettes, separated in
    -- depth and height. Validate the complete model before showing it.
    local sceneKey=({stadium="stadium-arch",sky="sky-engine",temple="temple-portal",reactor="reactor-core",frost="frost-crystal",harbor="harbor-crane"})[id]
    local function landmark(key,pos,width,height,yaw)
        Imported.whenReady(key,scenic,function()
            local model=Imported.landmark(key,nil,pos,width,height,theme.accent,yaw)
            if model then
                if Clarity.scenicModel(model) then model.Parent=scenic else model:Destroy() end
            end
        end)
    end
    if not noImportedArt then
        landmark(sceneKey,Vector3.new(-87,id=="sky" and -5 or 0,0),24,19,math.pi/2)
        landmark(sceneKey,Vector3.new(87,id=="sky" and -5 or 0,0),24,19,-math.pi/2)
    end
    -- No floating map names or mode marquees over the field; the HUD names
    -- the map and mode. Low edge stripes remain useful for orientation.
    local result={folder=map,pads=pads,hotspots=hotspots,spawns=spawns,orbNodes=orbNodes,beam=beam,centerBank=centerBank,landmarks=landmarks,mechanism=mechanism,legacyShortcuts=legacyShortcuts==true,topology=topology,arenaId=id,outline=outline,vaults={Vector3.new(table.unpack(Plan.vaults[1])),Vector3.new(table.unpack(Plan.vaults[2])),Vector3.new(table.unpack(Plan.vaults[3]))},scenery=scenic}
    if not legacyShortcuts then
        result.bankCut=Routes.bankCut(result,id,theme,part,Clarity)
        if result.bankCut then table.insert(landmarks,1,{name="Bank cut",pos=result.bankCut.entry}) end
    end
    Clarity.placeVaults(result)
    Clarity.placeSpawns(result)
    result.layoutRng=layoutRng
    Clarity.placePads(result)
    -- Keep elevated collectible sites distinct from their supporting launch
    -- pad. Find a nearby supported point with real space on the deck.
    local ray=RaycastParams.new(); ray.FilterType=Enum.RaycastFilterType.Include
    ray.FilterDescendantsInstances={map}; ray.RespectCanCollide=true
    for _,node in ipairs(orbNodes) do
        local origin=node.pos
        local function clear(pos)
            for _,pad in ipairs(pads) do
                if math.abs(pos.Y-pad.pos.Y-2)<1 and Vector3.new(pos.X-pad.pos.X,0,pos.Z-pad.pos.Z).Magnitude<4.85 then return false end
            end
            local support=workspace:Raycast(pos+Vector3.new(0,5,0),Vector3.new(0,-10,0),ray)
            return support and math.abs(support.Position.Y-pos.Y+2)<.35
        end
        if not clear(origin) then
            local replacement
            for radius=1,8 do
                for i=0,15 do
                    local angle=i*math.pi/8
                    local candidate=origin+Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius)
                    if clear(candidate) then replacement=candidate; break end
                end
                if replacement then break end
            end
            if replacement then node.pos=replacement end
        end
    end
    return result
end
function Arena.applyLayout(map,plan)
    local i=0
    for _,pad in ipairs(map.pads) do
        if pad.pos.Y<.1 then
            i+=1; local pos=assert(plan.pads[i],"missing planned pad")
            local delta=pos-pad.pos
            for _,part in ipairs(pad.folder:GetDescendants()) do if part:IsA("BasePart") then part.CFrame+=delta end end
            pad.pos=pos
        end
    end
    map.spawns=table.clone(plan.spawns)
    if plan.orbNodes then map.orbNodes=table.clone(plan.orbNodes) end
    map.groundPadCount=i
    assert(i==#plan.pads,"planned pad count mismatch")
end
function Arena.modeArt(map,mode)
    local specs={
        solo={title="SOLO RUSH",sub="YOUR BANK • YOUR SCORE",color=Arena.Colors.cyan},
        teams={title="TEAM RUSH",sub="CYAN + GOLD • BANK FOR YOUR TEAM",color=Color3.fromRGB(116,226,170)},
        vault={title="VAULT HUNT",sub="FOLLOW THE ACTIVE GOLD VAULT",color=Arena.Colors.gold},
        haul={title="FULL HAUL",sub="FILL YOUR CARRY • BANK COMPLETE LOADS",color=Arena.Colors.purple},
        coop={title="CO-OP RUSH",sub="FILL THE SHARED VAULT",color=Color3.fromRGB(74,240,195)},
        power={title="POWER RUSH",sub="COLLECT TEMPORARY POWERS",color=Color3.fromRGB(255,149,91)}
    }
    local spec=specs[mode] or specs.solo
    local folder=Instance.new("Folder"); folder.Name="Mode visual identity"; folder.Parent=map.folder
    -- Fascia strips run along the inner face of the side walls, whatever
    -- the outline's shape.
    local i=0
    for _,e in ipairs(map.outline.edges) do
        if math.abs(e.nx)>.7 and e.len>=9 then
            local a=Vector3.new(e.a[1],0,e.a[2]); local dir=Vector3.new(e.dx,0,e.dz); local out=Vector3.new(e.nx,0,e.nz)
            for k=1,math.floor(e.len/12) do
                i+=1
                local color=(ModeRegistry.get(mode).teamPlay) and (i%2==0 and Arena.Colors.cyan or Arena.Colors.gold) or spec.color
                local p=a+dir*((k-.5)*e.len/math.floor(e.len/12))-out*.02+Vector3.new(0,2.6,0)
                part(folder,"Mode fascia",Vector3.new(.18,.20,8),CFrame.lookAt(p,p+dir),color,Enum.Material.Neon,false).Transparency=.30
            end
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
    end
    p("North boundary",0,1.5,-28,92,3,1,shell,Enum.Material.Metal,true)
    p("Back boundary",0,1.5,72,92,3,1,shell,Enum.Material.Metal,true)
    -- Open central floor, one simple brand fascia and subtle training lanes.
    -- Open circulation spine. Floor graphics never compete with world signs.
    p("Central promenade",0,.018,20,16,.035,96,Color3.fromRGB(57,66,80),Enum.Material.SmoothPlastic,false)
    for _,side in ipairs({-1,1}) do
        p("Promenade edge",side*8,.045,20,.14,.035,96,trim,Enum.Material.SmoothPlastic,false).Transparency=.55
    end
    -- Open plaza, with the retired training stations removed.
    local function floorLabel(bay,title,color)
        local gui=Instance.new("SurfaceGui"); gui.Name="Floor label"; gui.Face=Enum.NormalId.Top
        gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud; gui.PixelsPerStud=36
        gui.LightInfluence=0; gui.Parent=bay
        local text=Instance.new("TextLabel"); text.BackgroundTransparency=1
        text.Size=UDim2.fromScale(.92,.80); text.AnchorPoint=Vector2.new(.5,.5); text.Position=UDim2.fromScale(.5,.5)
        text.Text=title; text.TextColor3=color; text.Font=Enum.Font.GothamBold; text.TextScaled=true; text.Parent=gui
    end
    local podium={}
    for i=1,3 do
        local x=Plan.podium[1]+(i==1 and 0 or (i==2 and -8 or 8))
        local h=4-i
        local zz=Plan.podium[3]-z
        p("Podium "..i,x,h/2,zz,7,h,6,shell,Enum.Material.Metal,true)
        p("Podium edge "..i,x,h-.07,zz-3.05,6.4,.14,.12,i==1 and Arena.Colors.gold or trim,Enum.Material.SmoothPlastic,false)
        podium[i]=Vector3.new(x,h+3,z+zz)
    end
    -- One grounded leaderboard built into the west perimeter wall.
    -- Match timing lives in the HUD; season progress lives in Goals.
    local panel=p("Leaderboard screen",-45.8,5.6,3,17,5.4,.8,shell,Enum.Material.Metal,false)
    panel.CFrame*=CFrame.Angles(0,-math.pi/2,0)
    p("Leaderboard frame",-45.8,8.32,3,.84,.18,17.2,trim,Enum.Material.Metal,false)
    local gui=Instance.new("SurfaceGui"); gui.Name="Display"; gui.Face=Enum.NormalId.Front
    gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud; gui.PixelsPerStud=45; gui.LightInfluence=0; gui.Parent=panel
    local function boardText(name,value,x,y,w,h,size,color,font)
        local label=Instance.new("TextLabel"); label.Name=name; label.BackgroundTransparency=1
        label.Position=UDim2.fromScale(x,y); label.Size=UDim2.fromScale(w,h)
        label.Text=value; label.TextColor3=color; label.Font=font; label.TextSize=size
        label.TextXAlignment=Enum.TextXAlignment.Left; label.TextYAlignment=Enum.TextYAlignment.Center
        label.TextWrapped=true; label.Parent=gui; return label
    end
    boardText("Heading","SERVER SOLO BESTS",.05,.035,.9,.18,32,ink,Enum.Font.GothamBold)
    local board=boardText("Scores","No solo scores yet",.05,.22,.9,.72,29,ink,Enum.Font.GothamMedium)
    local divider=Instance.new("Frame"); divider.Name="Winner divider"; divider.Position=UDim2.fromScale(.05,.71); divider.Size=UDim2.new(.9,0,0,2)
    divider.BackgroundColor3=trim; divider.BorderSizePixel=0; divider.Visible=false; divider.Parent=gui
    local champion=boardText("Last winner","",.05,.74,.9,.22,24,Arena.Colors.gold,Enum.Font.GothamMedium)
    champion.Visible=false
    local championAvatar=Instance.new("ImageLabel"); championAvatar.Name="Winner portrait"
    championAvatar.BackgroundTransparency=1; championAvatar.Position=UDim2.fromScale(.05,.735); championAvatar.Size=UDim2.fromScale(.12,.23)
    championAvatar.ScaleType=Enum.ScaleType.Fit; championAvatar.Visible=false; championAvatar.Parent=gui
    local locker=p("Locker counter",-16.5,1.2,-12,10,2.4,4,shell,Enum.Material.Metal,true)
    p("Locker accent",-16.5,2.48,-9.95,9.5,.18,.15,Arena.Colors.purple,Enum.Material.Neon,false)
    local lockerSign=sign("Locker sign",-16.5,5.1,-12,"COSMETIC LOCKER","Trails / titles / auras",Arena.Colors.purple,220)
    lockerSign.Parent.MaxDistance=70
    local prompt=Instance.new("ProximityPrompt"); prompt.Name="OrbRushLockerPrompt"; prompt.ActionText="Open locker"; prompt.ObjectText="Locker"; prompt.HoldDuration=0; prompt.MaxActivationDistance=10; prompt.RequiresLineOfSight=false; prompt.Parent=locker
    local station=p("Match queue kiosk",16.5,1.25,-12,10,2.5,4,shell,Enum.Material.Metal,true)
    p("Queue kiosk accent",16.5,2.6,-9.9,9.5,.24,.25,Arena.Colors.cyan,Enum.Material.Neon,false)
    local playSign=sign("Queue sign",16.5,5.0,-12,"PLAY ORB RUSH","Join the next round",Arena.Colors.cyan,220)
    playSign.Parent.MaxDistance=70
    -- The landmark is behind the north boundary, outside the playable
    -- parkour and lobby circulation. Open framework rather than blank walls.
    local monument=Instance.new("Folder"); monument.Name="Orb Rush landmark"; monument.Parent=folder
    local metal=Color3.fromRGB(45,64,88)
    local base=p("Landmark plinth",0,1.3,-32,14,2.6,8,metal,Enum.Material.Metal,false,monument)
    p("Landmark base trim",0,2.65,-32,13,.12,7,Arena.Colors.cyan,Enum.Material.Neon,false,monument)
    for side=-1,1,2 do
        local support=p("Landmark support",side*5.7,6.2,-32,1.15,8.1,1.8,metal,Enum.Material.Metal,false,monument)
        support.CFrame*=CFrame.Angles(0,0,-side*.16)
        p("Landmark support inset",side*5.7,6.3,-31.02,.24,6.3,.16,Arena.Colors.cyan,Enum.Material.Neon,false,monument).Transparency=.28
    end
    local center=Vector3.new(0,12,z-32)
    local core=part(monument,"Landmark orb",Vector3.new(5.7,5.7,5.7),CFrame.new(center),Arena.Colors.cyan,Enum.Material.Neon,false)
    core.Shape=Enum.PartType.Ball
    local inner=part(monument,"Landmark inner jewel",Vector3.new(3.4,3.4,3.4),CFrame.new(center),Color3.fromRGB(232,255,255),Enum.Material.Neon,false)
    inner.Shape=Enum.PartType.Ball; core.Transparency=.2
    local glow=Instance.new("PointLight"); glow.Color=Arena.Colors.cyan; glow.Brightness=2.3; glow.Range=29; glow.Shadows=false; glow.Parent=core
    Tags:AddTag(core,"OrbRushAmbientLight")
    for i=0,15 do
        local angle=i*math.pi/8
        local pos=center+Vector3.new(math.cos(angle)*5.35,math.sin(angle)*5.35,0)
        local segment=part(monument,"Orb ring",Vector3.new(2.18,.52,.7),CFrame.new(pos)*CFrame.Angles(0,0,angle+math.pi/2),metal,Enum.Material.Metal,false)
        local accent=part(monument,"Orb ring light",Vector3.new(1.66,.13,.14),segment.CFrame*CFrame.new(0,0,.42),i%4==0 and Arena.Colors.gold or Arena.Colors.cyan,Enum.Material.Neon,false)
        accent.Transparency=.18
    end
    local hub=sign("Lobby main sign",0,18.7,-32,"ORB RUSH","",ink,280); hub.Parent.MaxDistance=76
    -- Destination alcoves: side columns, backlit canopy and shelving, with
    -- no rear wall, floor text, additional signs or blocked approach.
    for _,spec in ipairs({{-16.5,Arena.Colors.purple},{16.5,Arena.Colors.cyan}}) do
        local x,col=spec[1],spec[2]
        for side=-1,1,2 do
            p("Alcove post",x+side*5.6,3.7,-14.7,.65,7.4,1.2,metal,Enum.Material.Metal,false)
            p("Alcove light",x+side*5.6,3.7,-13.98,.18,6.1,.10,col,Enum.Material.Neon,false).Transparency=.25
        end
        p("Alcove canopy",x,7.4,-12.8,12.1,.65,5.3,metal,Enum.Material.Metal,false)
        p("Alcove fascia",x,7.13,-10.05,11.6,.16,.12,col,Enum.Material.Neon,false)
    end
    -- Warm local lighting makes the destinations readable without changing arena lighting.
    for _,spec in ipairs({{-16.5,Arena.Colors.purple},{16.5,Arena.Colors.cyan},{0,ink}}) do
        local lightAnchor=p("Lobby light anchor",spec[1],7,-8,.2,.2,.2,spec[2],Enum.Material.SmoothPlastic,false)
        lightAnchor.Transparency=1
        local light=Instance.new("PointLight"); light.Color=spec[2]; light.Brightness=1.6; light.Range=32; light.Shadows=false; light.Parent=lightAnchor
    end
    local join=Instance.new("ProximityPrompt"); join.Name="OrbRushQueuePrompt"; join.ActionText="Join / leave"; join.ObjectText="Play Orb Rush"; join.MaxActivationDistance=10; join.RequiresLineOfSight=false; join.Parent=station
    local spawn=Instance.new("SpawnLocation"); spawn.Name="Lobby Spawn"; spawn.Size=Vector3.new(8,.5,8)
    spawn.Position=Vector3.new(0,.25,z); spawn.Anchored=true; spawn.Neutral=true; spawn.Duration=0; spawn.Transparency=1; spawn.CanCollide=true; spawn.Parent=folder
    local course=Instance.new("Folder"); course.Name="Time trial"; course.Parent=folder
    local checkpoints={}
    local points={{-40,0,-13},{-32,1.6,-19},{-24,3.1,-24},{-16,4.5,-24},{-8,5.8,-24},{0,7,-24},{8,5.8,-24},{16,4.5,-24},{24,3,-24},{32,1.5,-19},{40,0,-13}}
    for i,v in ipairs(points) do
        local x,y,zz=v[1],v[2],v[3]
        local step=p("Trial step "..i,x,y-.45,zz,6.5,.9,5,shell,Enum.Material.Metal,true,course)
        floorLabel(step,tostring(i),i==#points and Arena.Colors.gold or ink)
        p("Trial edge "..i,x,y+.035,zz-2.1,6.2,.07,.25,i==1 and Arena.Colors.cyan or (i==#points and Arena.Colors.gold or trim),Enum.Material.SmoothPlastic,false,course)
        checkpoints[i]=Vector3.new(x,y+2.8,z+zz)
    end
    sign("Trial start",-40,3.2,-13,"PARKOUR TIME TRIAL","11 checkpoints | beat your time",Arena.Colors.cyan,220,course)
    sign("Trial finish",40,3.2,-13,"Finish","",ink,130,course)
    local annex=Instance.new("Folder"); annex.Name="Practice arcade"; annex.Parent=folder
    -- A quiet gateway and two clearly separated activity bays. No competing
    -- floating sign layers, towers, luminous floor grids or decorative seats.
    -- No portal or overhead crossbar in the central view corridor. Separate
    -- floor zones and individual station labels identify each activity.
    local activities={}
    for _,spec in ipairs({{id="sprint",x=0,name="Orb Sprint",color=Arena.Colors.cyan}}) do
        local x=spec.x; local start=Vector3.new(x,3,z+34)
        local station=p(spec.id.." start",x,.15,34,6,.3,2.8,shell,Enum.Material.Metal,false,annex)
        local prompt=Instance.new("ProximityPrompt"); prompt.Name="OrbRushActivity"; prompt.ActionText="Start"; prompt.ObjectText=spec.name; prompt.MaxActivationDistance=10; prompt.RequiresLineOfSight=false; prompt:SetAttribute("Activity",spec.id); prompt.Parent=station
        sign(spec.id.." label",x,3.1,34,"ORB SPRINT","6 targets | race the clock",Arena.Colors.cyan,220,annex)
        local coords={{-18,43},{18,43},{18,55},{-18,55},{-18,66},{18,66}}
        local activityPoints={}
        for i,v in ipairs(coords) do
            local px,pz=x+v[1],z+v[2]
            disk(annex,"Activity pad "..i,Vector3.new(px,.08,pz),3.3,.12,spec.color,Enum.Material.SmoothPlastic,false).Transparency=.45
            disk(annex,"Activity inset",Vector3.new(px,.16,pz),2.9,.05,shell,Enum.Material.SmoothPlastic,false)
            local badge=flat(annex,"Sprint number "..i,px,.21,pz,3,.035,3,shell,Enum.Material.SmoothPlastic,false)
            floorLabel(badge,tostring(i),ink)
            activityPoints[i]=Vector3.new(px,2.9,pz)
        end
        activities[spec.id]={start=start,points=activityPoints}
    end
    -- Minimal social seating on the far edge, preserving social functionality.
    for i=1,2 do
        local seat=Instance.new("Seat"); seat.Name="Bench"; seat.Size=Vector3.new(5,1,2.5); seat.CFrame=CFrame.new((i==1 and -40 or 40),1.1,z+68); seat.Anchored=true; seat.Material=Enum.Material.SmoothPlastic; seat.Color=shell; seat.Parent=annex
    end
    return {folder=folder,podium=podium,board=board,champion=champion,championAvatar=championAvatar,championDivider=divider,spawn=spawn,checkpoints=checkpoints,activities=activities}
end
function Arena.refreshOrbArt(orb)
    Jewels.build(orb,orb:GetAttribute("Kind"))
end
function Arena.orb(parent,kind,position)
    local size=kind=="purple" and 2.6 or (kind=="gold" and 2.1 or 1.65)
    local p=flat(parent,kind.." orb",position.X,position.Y,position.Z,size,size,size,Arena.Colors[kind],Enum.Material.Neon,false)
    p.Shape=Enum.PartType.Ball; p.CanQuery=false
    p:SetAttribute("Kind",kind); p:SetAttribute("OriginY",position.Y)
    Jewels.build(p,kind)
    local l=Instance.new("PointLight"); l.Color=p.Color; l.Brightness=.35; l.Range=4.0; l.Enabled=false; l.Parent=p
    if kind~="cyan" then
        local label=Instance.new("BillboardGui"); label.Name="Orb value"; label.Size=UDim2.fromOffset(38,20); label.StudsOffset=Vector3.new(0,1.9,0); label.MaxDistance=15; label.AlwaysOnTop=false; label.Enabled=false; label.Parent=p
        local value=Instance.new("TextLabel"); value.Size=UDim2.fromScale(1,1); value.BackgroundTransparency=1; value.Text=kind=="gold" and "+3" or "+5"; value.TextColor3=p.Color; value.TextStrokeTransparency=.45; value.Font=Enum.Font.GothamMedium; value.TextSize=14; value.Parent=label
    end
    local att=Instance.new("Attachment"); att.Parent=p
    local emitter=Instance.new("ParticleEmitter")
    emitter.Texture="rbxasset://textures/particles/sparkles_main.dds"; emitter.Color=ColorSequence.new(p.Color); emitter.LightEmission=.8
    emitter.Enabled=false; emitter.Rate=kind=="purple" and .65 or 0; emitter.Lifetime=NumberRange.new(.35,.6); emitter.Speed=NumberRange.new(.3,1.2)
    emitter.Size=NumberSequence.new(.35,0); emitter.Parent=att
    return p
end
return Arena
