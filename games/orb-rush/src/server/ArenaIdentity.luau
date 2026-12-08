-- Arena-specific movement and atmosphere. Every gameplay position is
-- screened against real arena geometry before rendering or activation.
local RS=game:GetService("ReplicatedStorage")
local I=require(RS.Shared.IdentityRules)
local C=require(script.Parent.ArenaClarity)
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
    if mode=="vault" then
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
        assert(#state.legs>=2,id.." moving vault path unavailable")
        local pathFolder=Instance.new("Folder"); pathFolder.Name="Vault route"; pathFolder.Parent=folder
        for _,path in ipairs(state.legs) do
            for j=2,#path do line(pathFolder,"Vault track",path[j-1]+Vector3.new(0,.07,0),path[j]+Vector3.new(0,.07,0),.25,Color3.fromRGB(255,205,88),.58) end
        end
        state.destination=make(pathFolder,"Next vault stop",Vector3.new(.08,4,4),CFrame.Angles(0,0,math.pi/2),Color3.fromRGB(255,205,88),.64)
        state.destination.Shape=Enum.PartType.Cylinder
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
        if not groundClear(entry,2.2,6) then return nil end
        for _,z in ipairs(zones) do
            if z.y<3 and planar(entry-Vector3.new(z.x,0,z.z)).Magnitude<z.radius+2 then return nil end
        end
        for _,old in ipairs(state.rings) do if planar(entry-old.entry).Magnitude<12 then return nil end end
        for _,rail in ipairs(map.rush and map.rush.rails or {}) do
            local d=entry-rail.center
            if math.abs(d:Dot(rail.axis))<rail.half+3 and math.abs(d:Dot(rail.cross))<4 then return nil end
        end
        local gravity=workspace.Gravity
        local duration=2*vy/gravity
        local landing=entry+dir*(34*duration)
        if not groundClear(landing,2.2,5.5) then return nil end
        for _,pad in ipairs(map.pads) do if planar(landing-pad.pos).Magnitude<6 then return nil end end
        for j=0,20 do
            local t=duration*j/20
            local p=entry+dir*(34*t)+Vector3.new(0,vy*t-.5*gravity*t*t,0)
            if C.obstruction({x=p.X,y=p.Y,z=p.Z,radius=1.7,height=5.6},solids) then return nil end
        end
        return landing
    end
    for _,candidate in ipairs(cfg.rings) do
        if #state.rings>=cfg.count then break end
        local origin=Vector3.new(candidate[1],0,candidate[2]); local preferred=Vector3.new(candidate[3],0,candidate[4])
        local options={preferred,Vector3.new(-preferred.Z,0,preferred.X),-preferred,Vector3.new(preferred.Z,0,-preferred.X)}
        local entry,dir,landing
        for radius=0,24,4 do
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
        if entry then
            local ring={entry=entry,direction=dir,landing=landing,vertical=cfg.vertical,parts={}}
            local right=Vector3.new(dir.Z,0,-dir.X); local mid=entry+Vector3.new(0,3.0,0)
            for j=1,12 do
                local a=j*math.pi/6; local b=(j+1)*math.pi/6
                local p=mid+right*(math.cos(a)*2.5)+Vector3.new(0,math.sin(a)*2.5,0)
                local q=mid+right*(math.cos(b)*2.5)+Vector3.new(0,math.sin(b)*2.5,0)
                local segment=make(folder,"Launch ring",Vector3.new(.20,.20,(q-p).Magnitude),CFrame.lookAt((p+q)*.5,q),color,.10)
                table.insert(ring.parts,segment)
            end
            line(folder,"Launch direction",entry+Vector3.new(0,.075,0),entry+dir*5+Vector3.new(0,.075,0),.36,color,.18)
            local arrow=make(folder,"Launch arrow",Vector3.new(2.4,.08,.7),CFrame.lookAt(entry+dir*4+Vector3.new(0,.11,0),entry+dir*5+Vector3.new(0,.11,0)),color,.18)
            local target=make(folder,"Launch landing",Vector3.new(.07,4,4),CFrame.new(landing+Vector3.new(0,.07,0))*CFrame.Angles(0,0,math.pi/2),color,.70)
            target.Shape=Enum.PartType.Cylinder
            table.insert(state.rings,ring)
        end
    end
    -- Identity-specific edge lights are low-profile and never strobe.
    for _,side in ipairs({-1,1}) do
        for j=1,8 do
            local x=side*54; local z=-42+(j-1)*12
            local p=make(folder,cfg.name.." edge signal",Vector3.new(1.0,.08,6.5),CFrame.new(x,.06,z),color,.75)
            table.insert(state.signals,p)
        end
    end
    map.identity=state
    return state
end
function D.step(state,elapsed)
    if not state then return nil end
    local remaining=90-elapsed
    local final=remaining<=I.FinalSeconds
    local open,eta=I.ringsOpen(state.config,elapsed,final)
    if state.open~=open or state.final~=final then
        state.open=open; state.final=final
        for _,ring in ipairs(state.rings) do for _,p in ipairs(ring.parts) do p.Transparency=open and .1 or .83 end end
        for _,p in ipairs(state.signals) do p.Transparency=final and .12 or .75 end
    end
    state.eta=eta
    if #state.legs>0 then
        local leg,alpha,moving,seconds=I.vaultPhase(elapsed,#state.legs)
        local path=state.legs[leg]
        local pos=atPath(path,alpha)
        local hover=(state.config.hover or 0)*math.sin(alpha*math.pi)
        pos+=Vector3.new(0,hover,0)
        state.position=pos; state.leg=leg; state.moving=moving; state.seconds=seconds
        if state.lastDestination~=path[#path] then
            state.lastDestination=path[#path]; state.destination.CFrame=CFrame.new(path[#path]+Vector3.new(0,.10,0))*CFrame.Angles(0,0,math.pi/2)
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
function D.launch(state,root,hum,st,t)
    if not state or not state.open or t<(st.launchAt or 0) or t<st.dashUntil then return nil end
    local velocity=root.AssemblyLinearVelocity
    local flat=planar(velocity)
    if flat.Magnitude<4 then return nil end
    for _,ring in ipairs(state.rings) do
        local delta=root.Position-ring.entry
        if planar(delta).Magnitude<3 and delta.Y>1 and delta.Y<6.5 and flat.Unit:Dot(ring.direction)>.45 then
            st.launchAt=t+(state.config.name=="SPEED CIRCUIT" and .9 or 1.5)
            st.padAt=t+1
            if t>=st.boostUntil then st.boostStart=t end
            st.boostUntil=t+1.25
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
        if id~=fromId and s and s.carry<12 and I.sameSide(mode,teams[fromId],teams[id]) and t>=(state.relayReady[id] or 0) and distance<=state.config.relay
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
