-- Server-owned floor-level traversal and temporary power pickups.
local RS=game:GetService("ReplicatedStorage")
local R=require(RS.Shared.RushRules)
local Rules=require(RS.Shared.Rules)
local Clarity=require(script.Parent.ArenaClarity)
local F={}
local colors={magnet=Color3.fromRGB(74,240,195),jump=Color3.fromRGB(180,126,255),dash=Color3.fromRGB(255,203,72)}
local function planar(v) return Vector3.new(v.X,0,v.Z) end
local function art(parent,name,size,cf,color)
    local p=Instance.new("Part"); p.Name=name; p.Anchored=true; p.Size=size; p.CFrame=cf
    p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
    p.Material=Enum.Material.Neon; p.Color=color; p.Parent=parent
    return p
end
function F.build(map,mode)
    local folder=Instance.new("Folder"); folder.Name="Rush routes and powers"; folder.Parent=map.folder
    local state={folder=folder,rails={},powers={},pickups={},teams={cyan=R.newTeam(),gold=R.newTeam()},mode=mode,nextPower=0,cycle=0}
    local solids=Clarity.solids(map.folder,map.mechanism)
    local zones=Clarity.zones(map)
    local function clear(center,axis,half)
        for i=-half,half,2 do
            local p=center+axis*i
            if math.abs(p.X)>48 or math.abs(p.Z)>48 then return false end
            if map.mechanism and math.abs(p.X-map.mechanism.origin.X)<19 and math.abs(p.Z-map.mechanism.origin.Z)<13 then return false end
            if Clarity.obstruction({x=p.X,y=0,z=p.Z,radius=2.1,height=5.5},solids) then return false end
            for _,z in ipairs(zones) do
                if z.y<3 and (Vector3.new(z.x,0,z.z)-p).Magnitude<z.radius+2 then return false end
            end
            for _,old in ipairs(state.rails) do
                local d=p-old.center
                if math.abs(d:Dot(old.axis))<old.half+4 and math.abs(d:Dot(old.cross))<5 then return false end
            end
        end
        return true
    end
    local function materialize(center,axis,half,timed)
        local cross=Vector3.new(axis.Z,0,-axis.X)
        local name=timed and "Timed shortcut" or "Grind rail"
        local color=timed and colors.dash or colors.magnet
        local cf=CFrame.lookAt(center+Vector3.new(0,.12,0),center+Vector3.new(0,.12,0)+axis)
        local bed=art(folder,name.." bed",Vector3.new(3.8,.12,half*2),cf,color)
        bed.Material=Enum.Material.Metal; bed.Color=Color3.fromRGB(41,55,70)
        local line=art(folder,name.." energy",Vector3.new(.80,.09,half*2),cf+Vector3.new(0,.10,0),color)
        -- Low twin steel guide rails, with no colliding bars above the floor.
        for _,sideOffset in ipairs({-.9,.9}) do
            local guide=art(folder,name.." steel guide",Vector3.new(.16,.14,half*2),cf+cross*sideOffset+Vector3.new(0,.06,0),Color3.fromRGB(130,158,178))
            guide.Material=Enum.Material.Metal
        end
        local ends,endCues={},{}
        for _,sign in ipairs({-1,1}) do
            local plate=art(folder,name.." entry",Vector3.new(4.6,.10,1.3),cf+axis*half*sign,color)
            table.insert(ends,plate)
            local gui=Instance.new("SurfaceGui"); gui.Name="Entry direction"; gui.Face=Enum.NormalId.Top
            gui.AlwaysOnTop=false; gui.LightInfluence=0; gui.PixelsPerStud=40; gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud; gui.Parent=plate
            local cue=Instance.new("TextLabel"); cue.Name="Route state"; cue.Size=UDim2.fromScale(1,1); cue.BackgroundTransparency=1
            cue.TextScaled=true; cue.Font=Enum.Font.GothamBold; cue.TextColor3=Color3.fromRGB(19,29,40)
            local direction=sign==-1 and "▲" or "▼"; cue.Text=direction; cue.Parent=gui
            table.insert(endCues,{label=cue,direction=direction})
        end
        bed.Transparency=.18
        local label=Instance.new("SurfaceGui"); label.Name="Route floor label"; label.Face=Enum.NormalId.Top; label.AlwaysOnTop=false; label.PixelsPerStud=28; label.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud; label.Parent=bed
        local title=Instance.new("TextLabel"); title.Size=UDim2.fromScale(1,1); title.BackgroundTransparency=1; title.TextScaled=true; title.TextTransparency=.30; title.Font=Enum.Font.GothamBold; title.TextColor3=color; title.Text=name:upper(); title.Rotation=90; title.Parent=label
        table.insert(state.rails,{center=center,axis=axis,cross=cross,half=half,timed=timed,active=true,line=line,ends=ends,endCues=endCues,text=title})
    end
    if map.plan then
        for _,timed in ipairs({false,true}) do
            for _,spec in ipairs(map.plan.rails) do if spec.timed==timed then materialize(spec.center,spec.axis,spec.half,timed) end end
        end
        map.rush=state; return state
    end
    if not map.legacyShortcuts then map.rush=state; return state end
    local function order(values)
        if map.layoutRng then for i=#values,2,-1 do local j=map.layoutRng:NextInteger(1,i); values[i],values[j]=values[j],values[i] end end
        return values
    end
    for _,timed in ipairs({false,true}) do
        local found=false
        for _,half in ipairs({10,8,6}) do
            if found then break end
            for _,axis in ipairs(order({Vector3.zAxis,Vector3.xAxis})) do
                if found then break end
                local cross=Vector3.new(axis.Z,0,-axis.X)
                for _,side in ipairs(order(timed and {1,-1} or {-1,1})) do
                    if found then break end
                    for _,lateral in ipairs(order({18,22,30,12,34,46})) do
                        if found then break end
                        for _,offset in ipairs(order({0,-16,16,-29,29})) do
                            local center=cross*lateral*side+axis*offset
                            if clear(center,axis,half) then
                                materialize(center,axis,half,timed)
                                found=true; break
                            end
                        end
                    end
                end
            end
        end
        if not found then warn("ORB_RUSH_NO_RAIL",map.folder.Name,timed) end
    end
    map.rush=state
    return state
end
function F.power(state,id,t)
    if not state then return nil,0 end
    local p=state.powers[id]
    return R.active(p,t),p and p.untilAt or 0
end
function F.grant(state,id,kind,t)
    if state then state.powers[id]=R.grant(kind,t) end
end
function F.dropPower(state,id)
    if state then state.powers[id]=nil end
end
function F.updateRoutes(state,elapsed,finalRush)
    if not state then return end
    local open,seconds=R.shortcut(elapsed)
    if finalRush then open=true; seconds=math.max(0,math.ceil(90-elapsed)) end
    for _,rail in ipairs(state.rails) do
        if rail.timed then
            rail.active=open; rail.elapsed=elapsed; rail.line.Transparency=open and .05 or .88
            for _,p in ipairs(rail.ends) do p.Transparency=open and .08 or .28; p.Color=open and colors.dash or Color3.fromRGB(83,95,110) end
            for _,cue in ipairs(rail.endCues or {}) do cue.label.Text=open and cue.direction or "×" end
            rail.text.Text=open and ("SHORTCUT "..seconds.."s") or ("OPENS "..seconds.."s")
        end
    end
end
function F.railAt(state,pos,direction)
    if not state then return nil end
    for _,rail in ipairs(state.rails) do
        local d=pos-rail.center
        if rail.active and R.onRail(d:Dot(rail.axis),d:Dot(rail.cross),d.Y,rail.half)
            and math.abs(direction:Dot(rail.axis))>.65 then return rail end
    end
    return nil
end
function F.ride(state,root,hum,st,t)
    if not state then return nil end
    local v=root.AssemblyLinearVelocity
    local ride=st.railRide
    if ride then
        local rail=ride.rail
        local d=root.Position-rail.center
        local reason=R.railExit(d:Dot(rail.axis),ride.sign,rail.half,d:Dot(rail.cross),d.Y,v.Y,t,ride.untilAt,t<st.dashUntil)
        if not table.find(state.rails,rail) then reason="round" end
        if reason then
            st.railRide=nil; st.railAt=t+.8
            -- No lingering rail boost when jumping, dashing or leaving.
            if reason~="finish" then st.boostUntil=math.min(st.boostUntil,t) end
            return nil,nil,reason
        end
    else
        if t<st.dashUntil or t<(st.railAt or 0) or v.Y>12 then return nil end
        local d=planar(v)
        if d.Magnitude<1.5 then d=planar(hum.MoveDirection or Vector3.zero) end
        if d.Magnitude<.1 then d=planar(st.railIntent or Vector3.zero) end
        if d.Magnitude<.1 then return nil end
        for _,rail in ipairs(state.rails) do
            local delta=root.Position-rail.center
            if rail.active and R.onRail(delta:Dot(rail.axis),delta:Dot(rail.cross),delta.Y,rail.half) then
                local dot=d.Unit:Dot(rail.axis)
                local along=delta:Dot(rail.axis)
                local sign=math.abs(dot)>.20 and (dot>0 and 1 or -1) or (along<0 and 1 or -1)
                if along*sign<rail.half-1.4 then
                    ride={rail=rail,sign=sign,untilAt=t+((rail.half-along*sign)/R.RailSpeed)+.85}
                    st.railRide=ride
                    break
                end
            end
        end
        if not ride then return nil end
    end
    local rail=ride.rail
    local d=root.Position-rail.center
    local along,across=R.railVelocity(ride.sign,d:Dot(rail.cross))
    local velocity=rail.axis*along+rail.cross*across
    if t>=st.boostUntil then st.boostStart=t end
    st.boostUntil=t+.30
    hum.WalkSpeed=R.RailSpeed
    root.AssemblyLinearVelocity=velocity+Vector3.new(0,v.Y,0)
    return rail,rail.axis*ride.sign,nil
end
function F.rideBot(state,bot,t)
    if not state or t<(bot.railAt or 0) then return end
    local d=planar(bot.model:GetPivot().LookVector)
    if d.Magnitude<.1 then return end
    if F.railAt(state,bot.pos,d.Unit) then bot.railAt=t+.5; bot.laneUntil=t+1.25 end
end
function F.clearPickups(state)
    if not state then return end
    for _,pickup in ipairs(state.pickups) do pickup.part:Destroy() end
    table.clear(state.pickups)
end
function F.spawnPowers(state,map,field,t,remaining)
    if not state or not R.powerMode(state.mode) or remaining<=10 or t<state.nextPower then return end
    F.clearPickups(state); state.nextPower=t+13; state.cycle+=1
    local count=0
    -- Rotate protected, tested ground sites rather than dropping on a bank,
    -- spawn, launch pad or another pickup.
    local points={}
    if map.plan then for _,p in ipairs(map.plan.powerSites) do table.insert(points,p) end else
    for _,hotspot in ipairs(map.hotspots) do
        for _,offset in ipairs({Vector3.zero,Vector3.new(5,0,0),Vector3.new(-5,0,0),Vector3.new(0,0,5),Vector3.new(0,0,-5)}) do table.insert(points,hotspot+offset) end
    end
    for _,x in ipairs({-34,-24,24,34}) do for _,z in ipairs({-12,0,12}) do table.insert(points,Vector3.new(x,0,z)) end end
    end
    local zones=Clarity.zones(map)
    local function safe(pos)
        if map.plan then return true end -- sites reserved in unified plan, ordinary orbs excluded
        for _,zone in ipairs(zones) do if zone.y<3 and planar(pos-Vector3.new(zone.x,0,zone.z)).Magnitude<zone.radius+1.5 then return false end end
        for _,pickup in ipairs(state.pickups) do if (pickup.part.Position-pos).Magnitude<8 then return false end end
        for _,rail in ipairs(state.rails) do local d=pos-rail.center; if math.abs(d:Dot(rail.axis))<rail.half+2 and math.abs(d:Dot(rail.cross))<3 then return false end end
        for _,ring in ipairs(map.identity and map.identity.rings or {}) do if ring.entry.Y<3 and planar(pos-ring.entry).Magnitude<6 then return false end end
        return field.clearSpot(map,pos,false)
    end
    for n=1,#points do
        if count>=3 then break end
        local index=(n+state.cycle-2)%#points+1
        local pos=points[index]+Vector3.new(0,2.1,0)
        if safe(pos) then
            count+=1
            local kind=R.Powers[(count+state.cycle-2)%#R.Powers+1]
            local p=art(state.folder,R.PowerNames[kind].." pickup",Vector3.new(1.8,1.8,1.8),CFrame.new(pos)*CFrame.Angles(0,.8,.8),colors[kind])
            p.Shape=kind=="magnet" and Enum.PartType.Ball or (kind=="dash" and Enum.PartType.Cylinder or Enum.PartType.Block)
            p:SetAttribute("OrbRushPower",kind)
            local label=Instance.new("BillboardGui"); label.Name="Power name"; label.Size=UDim2.fromOffset(106,22); label.StudsOffset=Vector3.new(0,1.65,0); label.MaxDistance=19; label.AlwaysOnTop=false; label.Parent=p
            local title=Instance.new("TextLabel"); title.Text=R.PowerNames[kind]; title.TextScaled=true; title.TextColor3=colors[kind]; title.TextStrokeTransparency=.25; title.Font=Enum.Font.GothamBold; title.BackgroundTransparency=1; title.Size=UDim2.fromScale(1,1); title.Parent=label
            table.insert(state.pickups,{part=p,kind=kind})
        end
    end
end
function F.clearCapacity(state)
    if state and state.capacityPickup then state.capacityPickup.part:Destroy(); state.capacityPickup=nil end
end
function F.spawnCapacity(state,map,field,t,remaining)
    if not state or state.capacityPickup or remaining<=10 or t<(state.capacityNext or 0) then return nil end
    local best,bestDistance=nil,-1
    -- Choose the farthest reachable clear ground location across a dense
    -- deterministic grid. Reserve this location before normal orb spawning.
    if map.plan then best=map.plan.capacity+Vector3.new(0,2.1,0) else
    for x=-50,50,5 do for z=-50,50,5 do
        local pos=Vector3.new(x,2.1,z); local d=planar(pos).Magnitude
        if d>bestDistance and d>=45 and field.clearSpot(map,pos,false) then best=pos; bestDistance=d end
    end end
    end
    if not best then state.capacityNext=t+2; return nil end
    local color=Color3.fromRGB(107,255,164)
    local p=art(state.folder,"Carry capacity upgrade",Vector3.new(2.3,2.3,2.3),CFrame.new(best)*CFrame.Angles(0,math.pi/4,0),Color3.fromRGB(34,84,65))
    p.Material=Enum.Material.Metal; p:SetAttribute("OrbRushPower","capacity")
    local tag=Instance.new("BillboardGui"); tag.Name="Capacity label"; tag.Size=UDim2.fromOffset(125,45); tag.StudsOffset=Vector3.new(0,1.8,0); tag.MaxDistance=34; tag.AlwaysOnTop=false; tag.Parent=p
    local title=Instance.new("TextLabel"); title.Text="+1 CARRY"; title.TextColor3=color; title.TextStrokeTransparency=.25; title.Font=Enum.Font.GothamBold; title.TextSize=17; title.BackgroundTransparency=1; title.Size=UDim2.new(1,0,0,24); title.Parent=tag
    local sub=Instance.new("TextLabel"); sub.Text="THIS ROUND"; sub.TextColor3=Color3.fromRGB(219,246,230); sub.Font=Enum.Font.GothamMedium; sub.TextSize=11; sub.BackgroundTransparency=1; sub.Position=UDim2.fromOffset(0,24); sub.Size=UDim2.new(1,0,0,16); sub.Parent=tag
    for _,face in ipairs({Enum.NormalId.Front,Enum.NormalId.Back,Enum.NormalId.Left,Enum.NormalId.Right,Enum.NormalId.Top}) do
        local gui=Instance.new("SurfaceGui"); gui.Face=face; gui.LightInfluence=0; gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud; gui.PixelsPerStud=35; gui.Parent=p
        local plus=Instance.new("TextLabel"); plus.Text="+1"; plus.TextScaled=true; plus.Font=Enum.Font.GothamBold; plus.TextColor3=color; plus.BackgroundTransparency=1; plus.Size=UDim2.fromScale(.86,.86); plus.Position=UDim2.fromScale(.07,.07); plus.Parent=gui
    end
    state.capacityPickup={kind="capacity",part=p}; return state.capacityPickup
end
function F.collectCapacity(state,contenders,t,onGrant)
    local pickup=state and state.capacityPickup
    if not pickup or not pickup.part.Parent then return false end
    local ray=RaycastParams.new(); ray.FilterType=Enum.RaycastFilterType.Include; ray.FilterDescendantsInstances={state.folder.Parent}; ray.RespectCanCollide=true
    local winner,dist=nil,math.huge
    for _,c in ipairs(contenders) do
        local d=(c.pos-pickup.part.Position).Magnitude
        if Rules.capacity(c.s)<Rules.MaxCapacity and d<=Rules.PickupRadius and (d<.01 or not workspace:Raycast(c.pos,pickup.part.Position-c.pos,ray)) and (d<dist-.001 or (math.abs(d-dist)<=.001 and (not winner or c.slot<winner.slot))) then winner,dist=c,d end
    end
    if winner and Rules.upgradeCarry(winner.s) then
        local pos=pickup.part.Position; F.clearCapacity(state); state.capacityNext=t+12; onGrant(winner,pos); return true
    end
    return false
end
function F.botTargets(state)
    if not state then return nil end
    local result=table.clone(state.pickups)
    if state.capacityPickup then table.insert(result,state.capacityPickup) end
    return result
end
function F.targets(state)
    local targets={}
    if state then for _,p in ipairs(F.botTargets(state)) do if p.part.Parent then table.insert(targets,{kind=p.kind,pos=p.part.Position}) end end end
    return targets
end
function F.collectPowers(state,contenders,t,onGrant)
    if not state then return end
    local ray=RaycastParams.new(); ray.FilterType=Enum.RaycastFilterType.Include; ray.FilterDescendantsInstances={state.folder.Parent}; ray.RespectCanCollide=true
    for i=#state.pickups,1,-1 do
        local pickup=state.pickups[i]
        local winner,dist=nil,math.huge
        for _,c in ipairs(contenders) do
            local d=(c.pos-pickup.part.Position).Magnitude
            if not F.power(state,c.id,t) and d<=Rules.PickupRadius
                and (d<.01 or not workspace:Raycast(c.pos,pickup.part.Position-c.pos,ray))
                and (d<dist-.001 or (math.abs(d-dist)<=.001 and (not winner or c.slot<winner.slot))) then winner,dist=c,d end
        end
        if winner then
            F.grant(state,winner.id,pickup.kind,t)
            onGrant(winner,pickup.kind,pickup.part.Position)
            pickup.part:Destroy(); table.remove(state.pickups,i)
        end
    end
end
return F
