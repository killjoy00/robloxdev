-- Arena-specific movement and atmosphere. Every gameplay position is
-- screened against real arena geometry before rendering or activation.
local RS=game:GetService("ReplicatedStorage")
local Shape=require(RS.Shared.ArenaShape)
local ModeRegistry=require(RS.Shared.ModeRegistry)
local I=require(RS.Shared.IdentityRules)
local C=require(script.Parent.ArenaClarity)
local Kinetics=require(script.Parent.ArenaKinetics)
local D={}
local function planar(v) return Vector3.new(v.X,0,v.Z) end
local function make(parent,name,size,cf,color,alpha,material)
    local p=Instance.new("Part"); p.Name=name; p.Size=size; p.CFrame=cf; p.Color=color
    p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
    p.Material=material or Enum.Material.Neon; p.Transparency=alpha or 0; p.Parent=parent
    return p
end
local function line(parent,name,a,b,width,color,alpha)
    if (b-a).Magnitude<.01 then return nil end
    return make(parent,name,Vector3.new(width,.06,(b-a).Magnitude),CFrame.lookAt((a+b)*.5,b),color,alpha)
end
local function pathLength(path)
    local total=0
    for j=2,#path do total+=(path[j]-path[j-1]).Magnitude end
    return total
end
local function atPath(path,alpha)
    local left=pathLength(path)*math.clamp(alpha,0,1)
    for j=2,#path do
        local a,b=path[j-1],path[j]; local length=(b-a).Magnitude
        if left<=length and length>.001 then return a:Lerp(b,left/length) end
        left-=length
    end
    return path[#path]
end
D.atPath=atPath
function D.build(map,id,mode)
    local cfg=I.Config[id]; assert(cfg,"arena identity missing")
    local color=Color3.fromRGB(table.unpack(cfg.color))
    local folder=Instance.new("Folder"); folder.Name="Arena identity"; folder.Parent=map.folder
    local state={config=cfg,folder=folder,rings={},legs={},signals={},final=false,mode=mode,position=Vector3.zero,relayReady={}}
    local solids=C.solids(map.folder,map.mechanism)
    if map.mechanism and map.mechanism.gate and not map.mechanism.gate.CanCollide then
        table.insert(solids,{part=map.mechanism.gate,bounds=C.bounds(map.mechanism.gate)})
    end
    local zones=C.zones(map)
    local function groundClear(p,r,h)
        if math.abs(p.X)>47 or math.abs(p.Z)>47 then return false end
        return not C.obstruction({x=p.X,y=0,z=p.Z,radius=r,height=h},solids)
    end
    local function vaultClear(p)
        if not groundClear(p,9,7) then return false end
        for _,pad in ipairs(map.pads) do
            if pad.pos.Y<4 and planar(p-pad.pos).Magnitude<11 then return false end
        end
        return true
    end
    local function segmentClear(a,b)
        local n=math.max(1,math.ceil((b-a).Magnitude/1.5))
        for j=0,n do if not vaultClear(a:Lerp(b,j/n)) then return false end end
        return true
    end
    -- Route from/to any authored stops using a validated interior waypoint.
    local function connect(a,b)
        if segmentClear(a,b) then return {a,b} end
        local best,bestLength=nil,math.huge
        for x=-28,28,7 do for z=-28,28,7 do
            local mid=Vector3.new(x,0,z)
            local length=(a-mid).Magnitude+(b-mid).Magnitude
            if length<bestLength and segmentClear(a,mid) and segmentClear(mid,b) then best={a,mid,b}; bestLength=length end
        end end
        return best
    end
    if (ModeRegistry.get(mode).movingVault) then
        if map.plan then state.legs=map.plan.legs else
        local center=Vector3.zero
        local stops={center}
        for _,node in ipairs(cfg.nodes) do
            local desired=Vector3.new(table.unpack(node)); local best,bestDistance=nil,math.huge
            local candidates={desired,table.unpack(map.vaults)}
            for x=-35,35,5 do for z=-35,35,5 do table.insert(candidates,Vector3.new(x,0,z)) end end
            for _,p in ipairs(candidates) do
                local distance=(p-desired).Magnitude
                local distinct=p.Magnitude>=17
                for _,used in ipairs(stops) do if (p-used).Magnitude<15 then distinct=false; break end end
                if distinct and distance<bestDistance and vaultClear(p) and connect(stops[#stops],p) and connect(p,center) then best=p; bestDistance=distance end
            end
            if best then table.insert(stops,best) end
        end
        table.insert(stops,center)
        for j=2,#stops do
            local path=connect(stops[j-1],stops[j]); if path then table.insert(state.legs,path) end
        end
        end
        if #state.legs<3 or (map.plan and #state.legs~=#cfg.nodes+1) then map.layoutFailed=true; map.identity=state; return state end
        local pathFolder=Instance.new("Folder"); pathFolder.Name="Vault route"; pathFolder.Parent=folder
        -- Only the destination marker and current vault are visible.
        state.destination=make(pathFolder,"Next vault stop",Vector3.new(.08,4,4),CFrame.Angles(0,0,math.pi/2),Color3.fromRGB(255,205,88),.64)
        state.destination.Shape=Enum.PartType.Block; state.destination.Size=Vector3.new(4,.08,4)
        state.destination.CFrame=CFrame.identity
        local destinationLabel=Instance.new("BillboardGui"); destinationLabel.Name="Destination label"; destinationLabel.Size=UDim2.fromOffset(110,24); destinationLabel.StudsOffset=Vector3.new(0,2.4,0); destinationLabel.MaxDistance=24; destinationLabel.AlwaysOnTop=false; destinationLabel.Parent=state.destination
        local caption=Instance.new("TextLabel"); caption.Text="NEXT VAULT"; caption.TextColor3=Color3.fromRGB(255,220,115); caption.Font=Enum.Font.GothamBold; caption.TextSize=12; caption.Size=UDim2.fromScale(1,1); caption.BackgroundTransparency=1; caption.TextStrokeTransparency=.35; caption.Parent=destinationLabel
        state.destinationLabel=destinationLabel
        local mobile=Instance.new("Folder"); mobile.Name="Moving vault"; mobile.Parent=folder
        state.vaultParts={}
        local gold=Color3.fromRGB(255,205,72)
        local function vaultPart(name,size,cf,c,alpha)
            local p=make(mobile,name,size,cf,c,alpha)
            table.insert(state.vaultParts,{part=p,offset=cf})
            return p
        end
        local disc=vaultPart("Vault floor",Vector3.new(.08,17.6,17.6),CFrame.new(0,.10,0)*CFrame.Angles(0,0,math.pi/2),gold,.78)
        disc.Shape=Enum.PartType.Cylinder
        for j=1,20 do
            local a=j*math.pi*2/20
            vaultPart("Moving vault rim",Vector3.new(.26,.14,2.55),CFrame.new(math.cos(a)*8.9,.22,math.sin(a)*8.9)*CFrame.Angles(0,-a,0),gold,.14)
        end
        local beacon=vaultPart("Moving vault core",Vector3.new(.7,.7,.7),CFrame.new(0,.65,0),gold,.08)
        beacon.Shape=Enum.PartType.Ball
        local tag=Instance.new("BillboardGui"); tag.Name="Vault status"; tag.Size=UDim2.fromOffset(126,28); tag.StudsOffset=Vector3.new(0,2.8,0); tag.MaxDistance=42; tag.AlwaysOnTop=false; tag.Parent=beacon
        local text=Instance.new("TextLabel"); text.Size=UDim2.fromScale(1,1); text.BackgroundTransparency=1; text.TextColor3=gold; text.TextStrokeTransparency=.3; text.TextSize=14; text.Font=Enum.Font.GothamBold; text.Text="VAULT"; text.Parent=tag; state.vaultText=text
        -- Center is an inactive physical floor, never a second scoring zone.
        map.centerBank:SetAttribute("OrbRushVaultActive",false)
        for _,obj in ipairs(map.centerBank:GetDescendants()) do
            if obj:IsA("BasePart") and not obj.CanCollide then obj.Transparency=1
            elseif obj:IsA("BillboardGui") then obj.Enabled=false end
        end
    end
    local function launchClear(entry,dir,vy)
        if math.abs(entry.X)>47 or math.abs(entry.Z)>47 or C.obstruction({x=entry.X,y=entry.Y,z=entry.Z,radius=2.2,height=6},solids) then return nil end
        local ray=RaycastParams.new(); ray.FilterType=Enum.RaycastFilterType.Include; ray.FilterDescendantsInstances={map.folder}; ray.RespectCanCollide=true
        local support=workspace:Raycast(entry+Vector3.new(0,2,0),Vector3.new(0,-4,0),ray)
        if not support or math.abs(support.Position.Y-entry.Y)>.5 then return nil end
        -- Reserve a real directional run-up so bots and players can enter
        -- from the correct side, even on a raised platform.
        for j=1,4 do
            local p=entry-dir*(.8*j)
            local floor=workspace:Raycast(p+Vector3.new(0,2,0),Vector3.new(0,-4,0),ray)
            if not floor or math.abs(floor.Position.Y-entry.Y)>.65 or C.obstruction({x=p.X,y=p.Y,z=p.Z,radius=1.6,height=5.6},solids) then return nil end
        end
        if map.mechanism and entry.Y<3 and math.abs(entry.X-map.mechanism.origin.X)<19 and math.abs(entry.Z-map.mechanism.origin.Z)<13 then return nil end
        for _,z in ipairs(zones) do
            if math.abs(z.y-entry.Y)<3 and planar(entry-Vector3.new(z.x,0,z.z)).Magnitude<z.radius+1 then return nil end
        end
        for _,old in ipairs(state.rings) do if planar(entry-old.entry).Magnitude<13 then return nil end end
        for _,rail in ipairs(map.rush and map.rush.rails or {}) do
            local d=entry-rail.center
            if math.abs(entry.Y)<3 and math.abs(d:Dot(rail.axis))<rail.half+5 and math.abs(d:Dot(rail.cross))<6 then return nil end
        end
        local gravity=workspace.Gravity
        local duration=(vy+math.sqrt(vy*vy+2*gravity*entry.Y))/gravity
        local landing=planar(entry)+dir*(34*duration)
        if not groundClear(landing,2.2,5.5) then return nil end
        for _,pad in ipairs(map.pads) do if planar(landing-pad.pos).Magnitude<6 then return nil end end
        for j=0,20 do
            local t=duration*j/20
            local p=entry+dir*(34*t)+Vector3.new(0,vy*t-.5*gravity*t*t,0)
            if C.obstruction({x=p.X,y=p.Y,z=p.Z,radius=1.7,height=5.6},solids) then return nil end
        end
        return landing
    end
    local candidates=map.plan and map.plan.rings or (map.legacyShortcuts and cfg.rings or {})
    for _,candidate in ipairs(candidates) do
        if #state.rings>=cfg.count then break end
        local entry,dir,landing
        if map.plan then entry,dir,landing=candidate.entry,candidate.direction,candidate.landing else
        local origin=Vector3.new(candidate[1],candidate[5] or 0,candidate[2]); local preferred=Vector3.new(candidate[3],0,candidate[4])
        local options={preferred,Vector3.new(-preferred.Z,0,preferred.X),-preferred,Vector3.new(preferred.Z,0,-preferred.X)}
        if map.layoutRng and not candidate[5] then
            for _=1,100 do
                local p=Vector3.new(map.layoutRng:NextInteger(-44,44),0,map.layoutRng:NextInteger(-44,44))
                local d=options[map.layoutRng:NextInteger(1,#options)]
                local dest=launchClear(p,d,cfg.vertical)
                if dest then entry,dir,landing=p,d,dest; break end
            end
        end
        for radius=0,(candidate[5] and 8 or 24),4 do
            if entry then break end
            for n=0,7 do
                local p=origin+Vector3.new(math.cos(n*math.pi/4)*radius,0,math.sin(n*math.pi/4)*radius)
                for _,d in ipairs(options) do
                    local dest=launchClear(p,d,cfg.vertical)
                    if dest then entry,dir,landing=p,d,dest; break end
                end
                if entry then break end
            end
        end
        end
        if entry then
            local ring={entry=entry,direction=dir,landing=landing,vertical=cfg.vertical,parts={},bankward=map.plan~=nil and candidate.bankJourney~=nil,bankCut=map.plan and candidate.audit and candidate or nil}
            local bodyColor=color:Lerp(Color3.fromRGB(12,20,30),.56)
            local material=id=="temple" and Enum.Material.Sandstone or (id=="frost" and Enum.Material.Ice or Enum.Material.Metal)
            local right=Vector3.new(dir.Z,0,-dir.X); local mid=entry+Vector3.new(0,3.0,0)
            local segmentCount=ring.bankCut and 8 or 12
            for j=1,segmentCount do
                local a=j*2*math.pi/segmentCount; local b=(j+1)*2*math.pi/segmentCount
                local p=mid+right*(math.cos(a)*2.5)+Vector3.new(0,math.sin(a)*2.5,0)
                local q=mid+right*(math.cos(b)*2.5)+Vector3.new(0,math.sin(b)*2.5,0)
                local segment=make(folder,"Launch ring",Vector3.new(ring.bankCut and .28 or .20,ring.bankCut and .28 or .20,(q-p).Magnitude),CFrame.lookAt((p+q)*.5,q),color,.10)
                table.insert(ring.parts,segment)
                -- Different silhouettes: ancient stone gates, crystalline ice
                -- braces, industrial housings, and lean sky/stadium flight hoops.
                if not ring.bankCut and (id=="temple" or id=="reactor" or id=="harbor" or id=="frost") and j%3==0 then
                    local brace=make(folder,cfg.name.." hoop brace",Vector3.new(.32,.32,.42),CFrame.new(p),bodyColor,.20,material)
                    table.insert(ring.parts,brace)
                end
            end
            -- Reuse the run-up mark for a readable one-way entrance. The two
            -- first-pass arenas also mark the validated landing, not an extra trigger.
            local arrow=make(folder,"Launch entrance",Vector3.new(1.8,.07,2.2),CFrame.lookAt(entry-dir*2.5+Vector3.new(0,.10,0),entry+Vector3.new(0,.10,0)),color,.18)
            ring.marker=arrow
            local gui=Instance.new("SurfaceGui"); gui.Name="Flight direction"; gui.Face=Enum.NormalId.Top; gui.LightInfluence=0; gui.AlwaysOnTop=false; gui.Parent=arrow
            local cue=Instance.new("TextLabel"); cue.BackgroundTransparency=1; cue.Size=UDim2.fromScale(1,1); cue.TextScaled=true; cue.Font=Enum.Font.GothamBold; cue.TextColor3=Color3.fromRGB(19,29,40); cue.Text="▲"; cue.Parent=gui
            ring.entryCue=cue
            if ring.bankCut or id=="stadium" or id=="sky" then
                ring.landingMark=make(folder,"Flight landing",Vector3.new(2.6,.07,.45),CFrame.lookAt(landing+Vector3.new(0,.10,0),landing+dir+Vector3.new(0,.10,0)),color,.42)
            end
            local tag=Instance.new("BillboardGui"); tag.Name="Ring purpose"; tag.Size=UDim2.fromOffset(112,24); tag.StudsOffset=Vector3.new(0,1.2,0); tag.MaxDistance=20; tag.AlwaysOnTop=false; tag.Parent=ring.parts[1]
            local text=Instance.new("TextLabel"); text.Text=ring.bankCut and "BANK CUT" or "FLIGHT RING"; text.TextColor3=ring.bankCut and Color3.fromRGB(255,205,70) or color; text.Font=Enum.Font.GothamBold; text.TextSize=13; text.BackgroundTransparency=1; text.TextStrokeTransparency=.3; text.Size=UDim2.fromScale(1,1); text.Parent=tag; ring.purpose=text
            table.insert(state.rings,ring)
        end
    end
    -- Identity-specific edge lights are low-profile and never strobe.
    for _,side in ipairs({-1,1}) do
        for j=1,3 do
            local z=-32+(j-1)*32
            -- Sit just inside the outline wall on this row.
            local reach=math.min(math.abs(Shape.edgeX(id,side,z-4.5)),math.abs(Shape.edgeX(id,side,z)),math.abs(Shape.edgeX(id,side,z+4.5)))
            local x=side*(reach-1.0)
            local p=make(folder,cfg.name.." edge signal",Vector3.new(.34,.08,9),CFrame.new(x,.06,z),color,1)
            table.insert(state.signals,p)
        end
    end
    -- A large readable north skyline for each arena. All structure stays
    -- beyond the competition boundary; the existing guard rejects intrusions.
    local skyline=Instance.new("Folder"); skyline.Name=cfg.name.." skyline"; skyline.Parent=map.scenery
    local dark=color:Lerp(Color3.fromRGB(20,28,40),.80)
    local pale=color:Lerp(Color3.fromRGB(231,238,245),.55)
    local function scenic(name,x,y,z,sx,sy,sz,c,mat,alpha,rotation)
        return make(skyline,name,Vector3.new(sx,sy,sz),CFrame.new(x,y,z)*CFrame.Angles(0,0,rotation or 0),c,alpha or 0,mat)
    end
    if id=="stadium" then
        for _,x in ipairs({-29,29}) do
            scenic("Race gantry tower",x,12,-81,5,24,7,dark,Enum.Material.Metal)
            scenic("Race floodlights",x,24,-81,12,2,4,pale,Enum.Material.Neon,.12)
        end
        scenic("Grand prix gantry",0,22,-81,60,3,5,dark,Enum.Material.Metal)
        for x=-25,25,10 do scenic("Race signal",x,21,-77.9,6,.75,.35,color,Enum.Material.Neon,.15) end
    elseif id=="sky" then
        for _,x in ipairs({-19,19}) do
            scenic("Floating island",x,-5,-80,26,6,23,dark,Enum.Material.Metal)
            local engine=scenic("Suspension engine",x,-9,-80,10,2,10,color,Enum.Material.Neon,.2); engine.Shape=Enum.PartType.Ball
            scenic("Flight tower",x,5,-80,4,16,4,pale,Enum.Material.Metal)
            scenic("Flight beacon",x,14,-80,6,2,6,color,Enum.Material.Neon,.12)
        end
        scenic("Cloud bridge silhouette",0,-3,-80,15,2,8,pale,Enum.Material.Metal,.12)
    elseif id=="temple" then
        for tier=1,4 do scenic("Ancient stepped sanctuary",0,tier*2.5-1,-87,52-tier*9,5,36-tier*5,Color3.fromRGB(151-tier*7,135-tier*6,102-tier*4),Enum.Material.Sandstone) end
        for _,x in ipairs({-26,26}) do
            scenic("Guardian obelisk",x,8,-80,5,16,5,dark,Enum.Material.Sandstone)
            scenic("Ancient glyph",x,10,-77,2,6,.3,color,Enum.Material.Neon,.25)
        end
        scenic("Sanctuary crown",0,10.5,-87,11,3,9,color,Enum.Material.Neon,.25)
    elseif id=="reactor" then
        local reactor=scenic("Containment vessel",0,12,-84,18,24,18,dark,Enum.Material.Metal); reactor.Shape=Enum.PartType.Cylinder; reactor.CFrame*=CFrame.Angles(0,0,math.pi/2)
        for h=5,23,6 do local coil=scenic("Reactor energy coil",0,h,-84,1,22,22,color,Enum.Material.Neon,.18); coil.Shape=Enum.PartType.Cylinder; coil.CFrame*=CFrame.Angles(0,0,math.pi/2) end
        for _,x in ipairs({-24,24}) do scenic("Cooling stack",x,12,-84,7,24,9,dark,Enum.Material.Metal); scenic("Warning band",x,22,-84,7.5,1.5,9.5,color,Enum.Material.Neon,.16) end
    elseif id=="frost" then
        for j=1,5 do
            local h=12+j%3*5
            scenic("Glacial crystal spire",(j-3)*11,h/2-1,-85,8,h,11,pale,Enum.Material.Ice,.13,(j%2==0 and 1 or -1)*.23)
        end
        scenic("Polar research canopy",0,5,-77,27,1.5,9,dark,Enum.Material.Metal)
        scenic("Research canopy light",0,5.7,-72.3,27,.3,.4,color,Enum.Material.Neon,.18)
    else
        for _,x in ipairs({-22,22}) do
            scenic("Dock crane tower",x,14,-84,4,28,5,dark,Enum.Material.Metal)
            scenic("Crane boom",x*.5,26,-84,25,2,2.5,pale,Enum.Material.Metal)
            scenic("Crane cable",x*.35,19,-84,.25,12,.25,dark,Enum.Material.Metal)
            scenic("Crane hook",x*.35,12,-84,2.5,1.2,2.5,color,Enum.Material.Neon,.15)
        end
        for j=1,3 do scenic("Cargo skyline",0,1.5+(j-1)*3,-82,13,2.8,9,j%2==0 and dark or pale,Enum.Material.Metal) end
    end
    state.skyline=skyline
    state.kinetics=Kinetics.build(map,id,{ground=Color3.fromRGB(35,46,58),accent=color})
    map.identity=state
    return state
end
function D.step(state,elapsed)
    if not state then return nil end
    local remaining=90-elapsed
    local final=remaining<=I.FinalSeconds
    local open,eta=I.ringsOpen(state.config,elapsed,final)
    -- The qualified cut must not accrue an unmodeled wait at the entry.
    if state.rings[1] and state.rings[1].bankCut then open=true; eta=0 end
    local bankRoute=(not ModeRegistry.get(state.mode).movingVault) or remaining<=I.DepositSeconds
    if state.open~=open or state.final~=final or state.bankRoute~=bankRoute then
        state.open=open; state.final=final; state.bankRoute=bankRoute
        for _,ring in ipairs(state.rings) do
            for _,p in ipairs(ring.parts) do p.Transparency=open and .1 or .83 end
            ring.marker.Transparency=open and .18 or .70
            ring.entryCue.Text=open and "▲" or "×"
            local label=ring.bankCut and (bankRoute and "BANK CUT" or "RETURN CUT") or (ring.bankward and bankRoute and "BANK ROUTE" or "FLIGHT RING")
            ring.purpose.Text=open and label or "RING CLOSED"
            if ring.landingMark then ring.landingMark.Transparency=open and .42 or 1 end
        end
        for _,p in ipairs(state.signals) do p.Transparency=final and .15 or 1 end
    end
    state.eta=eta
    if #state.legs>0 then
        local leg,alpha,moving,seconds=I.vaultPhase(elapsed,#state.legs)
        local path=state.legs[leg]
        local pos=atPath(path,alpha)
        local hover=(state.config.hover or 0)*math.sin(alpha*math.pi)
        pos+=Vector3.new(0,hover,0)
        state.position=pos; state.leg=leg; state.moving=moving; state.seconds=seconds
        local showDestination=(pos-path[#path]).Magnitude>12
        state.destination.Transparency=showDestination and .64 or 1; state.destinationLabel.Enabled=showDestination
        if state.lastDestination~=path[#path] then
            state.lastDestination=path[#path]; state.destination.CFrame=CFrame.new(path[#path]+Vector3.new(0,.10,0))
        end
        if state.lastPosition~=pos then
            state.lastPosition=pos
            for _,part in ipairs(state.vaultParts) do part.part.CFrame=CFrame.new(pos)*part.offset end
        end
        local label=moving and "VAULT MOVING" or (remaining<=10 and "FINAL BANK" or "BANK HERE")
        if state.vaultText.Text~=label then state.vaultText.Text=label end
    end
    return state.position
end
-- Side-effect-free vault position at a future elapsed time, using the same
-- published leg schedule the HUD countdown and minimap show to players.
function D.predict(state,elapsed)
    if not state or #state.legs==0 then return nil end
    local leg,alpha=I.vaultPhase(elapsed,#state.legs)
    return atPath(state.legs[leg],alpha)
end
function D.launch(state,root,hum,st,t)
    if not state or not state.open or t<(st.launchAt or 0) or t<st.dashUntil then return nil end
    local velocity=root.AssemblyLinearVelocity
    local flat=planar(velocity)
    if flat.Magnitude<4 then return nil end
    for _,ring in ipairs(state.rings) do
        local delta=root.Position-ring.entry
        local across=Vector3.new(ring.direction.Z,0,-ring.direction.X)
        if math.abs(delta:Dot(across))<1.25 and math.abs(delta:Dot(ring.direction))<2.4 and delta.Y>1.8 and delta.Y<5.2 and flat.Unit:Dot(ring.direction)>.60 then
            st.launchAt=t+(state.config.name=="SPEED CIRCUIT" and .9 or 1.5)
            st.padAt=t+1
            if t>=st.boostUntil then st.boostStart=t end
            st.boostUntil=t+(state.config.glide or 1.25)
            hum.WalkSpeed=34
            local impulse=ring.direction*34+Vector3.new(0,ring.vertical,0)
            root.AssemblyLinearVelocity=impulse
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
            return ring,impulse
        end
    end
    return nil
end
function D.relayCandidate(state,mode,teams,scores,fromId,fromPos,positions,t,ray)
    if not state or not I.relayMode(mode) or not scores[fromId] or scores[fromId].carry<=0 or t<(state.relayReady[fromId] or 0) then return nil end
    local best,bestDistance=nil,math.huge
    for id,pos in pairs(positions) do
        local s=scores[id]
        local distance=(fromPos-pos).Magnitude
        if id~=fromId and s and s.carry<(s.capacity==13 and 13 or 12) and I.sameSide(mode,teams[fromId],teams[id]) and t>=(state.relayReady[id] or 0) and distance<=state.config.relay
            and (distance<.01 or not ray(fromPos,pos)) and (distance<bestDistance-.001 or (math.abs(distance-bestDistance)<=.001 and (not best or id<best))) then
            best,bestDistance=id,distance
        end
    end
    return best
end
function D.relay(state,mode,teams,scores,fromId,toId,fromPos,toPos,t,ray)
    if not state or not scores[fromId] or not scores[toId] or fromId==toId then return 0 end
    local distance=(fromPos-toPos).Magnitude
    local clear=distance<.01 or not ray(fromPos,toPos)
    local amount=I.transfer(mode,teams[fromId],teams[toId],scores[fromId],scores[toId],t,state.relayReady[fromId] or 0,state.relayReady[toId] or 0,distance,state.config.relay,clear)
    if amount>0 then state.relayReady[fromId]=t+I.RelayCooldown; state.relayReady[toId]=t+I.RelayCooldown end
    return amount
end
return D
