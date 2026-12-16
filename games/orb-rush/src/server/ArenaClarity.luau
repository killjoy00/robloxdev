-- Geometry-based guard: use actual rotated part bounds, not just centers.
-- Decorative descendants are rejected before becoming visible in play.
local RS=game:GetService("ReplicatedStorage")
local Tags=game:GetService("CollectionService")
local P=require(RS.Shared.ClarityPlan)
local Shape=require(RS.Shared.ArenaShape)
local C={}
function C.bounds(p)
    local s=p.Size*.5; local cf=p.CFrame
    local r,u,l=cf.RightVector,cf.UpVector,cf.LookVector
    return {x=p.Position.X,y=p.Position.Y,z=p.Position.Z,
        hx=math.abs(r.X)*s.X+math.abs(u.X)*s.Y+math.abs(l.X)*s.Z,
        hy=math.abs(r.Y)*s.X+math.abs(u.Y)*s.Y+math.abs(l.Y)*s.Z,
        hz=math.abs(r.Z)*s.X+math.abs(u.Z)*s.Y+math.abs(l.Z)*s.Z}
end
function C.scenicPart(p)
    if not p:IsA("BasePart") then return true end
    local b=C.bounds(p)
    return not p.CanCollide and not p.CanTouch and not p.CanQuery
        and (P.outside(b.x,b.z,b.hx,b.hz) or b.y+b.hy<=-.1)
end
function C.scenicModel(model)
    for _,p in ipairs(model:GetDescendants()) do if not C.scenicPart(p) then return false end end
    return true
end
function C.guard(folder)
    -- Existing and future async geometry must obey the same perimeter rule.
    local function validate(obj)
        if obj:IsA("BasePart") then
            if not C.scenicPart(obj) then
                warn("ORB_CLARITY_REJECT",obj.Name,obj.Position)
                obj:Destroy()
            elseif obj.Anchored and obj.Size.Y>=.5 then
                -- Explicit opt-in, never tag a gameplay surface or target.
                Tags:AddTag(obj,"OrbRushCameraRelief")
            end
        end
    end
    for _,obj in ipairs(folder:GetDescendants()) do validate(obj) end
    return folder.DescendantAdded:Connect(validate)
end
function C.zones(map)
    local zones={}
    local function add(pos,r,h,name)
        table.insert(zones,{x=pos.X,y=pos.Y,z=pos.Z,radius=r,height=h,name=name})
    end
    for i,pad in ipairs(map.pads) do add(pad.pos,P.padRadius,P.padHeadroom,"pad "..i) end
    add(Vector3.zero,P.bankRadius,P.bankHeadroom,"center bank")
    for i,pos in ipairs(map.vaults) do add(pos,P.bankRadius,P.bankHeadroom,"vault "..i) end
    for i,pos in ipairs(map.spawns) do add(Vector3.new(pos.X,0,pos.Z),2.1,6,"spawn "..i) end
    return zones
end
function C.solids(folder,mechanism)
    local out={}
    for _,p in ipairs(folder:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then
            local b=C.bounds(p)
            if mechanism and p==mechanism.deck then
                -- Cover the full shuttle cycle, including its opposite terminal.
                b=P.sweepX(b,mechanism.origin.X,mechanism.sweepHalf)
            end
            table.insert(out,{part=p,bounds=b})
        end
    end
    return out
end
-- Camera visibility is different from collision. Test visible parts in their
-- actual oriented coordinate system, including non-queryable scenery.
function C.visibleParts(folder)
    local parts={}
    for _,p in ipairs(folder:GetDescendants()) do
        if p:IsA("BasePart") and p.Transparency<.90 then table.insert(parts,p) end
    end
    return parts
end
function C.sightlineParts(parts,from,to,target,filter)
    for _,p in ipairs(parts) do
        if p~=target and (not filter or filter(p)) then
            local a,b=p.CFrame:PointToObjectSpace(from),p.CFrame:PointToObjectSpace(to)
            local s=p.Size*.5
            if P.segmentBox(a.X,a.Y,a.Z,b.X,b.Y,b.Z,s.X,s.Y,s.Z) then return p end
        end
    end
    return nil
end
function C.sightline(folder,from,to,target)
    return C.sightlineParts(C.visibleParts(folder),from,to,target)
end
function C.obstruction(zone,solids)
    for _,entry in ipairs(solids) do
        if P.intersectsZone(zone,entry.bounds) then return entry.part end
    end
    return nil
end
-- Distance from a floor point to the arena's walkable outline edge.
function C.margin(map,pos)
    return Shape.margin(map.arenaId,pos.X,pos.Z)
end
function C.padZone(pos)
    return {x=pos.X,y=pos.Y,z=pos.Z,radius=P.padRadius,height=P.padHeadroom}
end
function C.placeVaults(map)
    local solids=C.solids(map.folder,map.mechanism)
    local moves=0
    for i,origin in ipairs(map.vaults) do
        local function clear(pos)
            if math.abs(pos.X)>47 or math.abs(pos.Z)>47 or pos.Magnitude<21 or C.margin(map,pos)<P.bankRadius+1 then return false end
            for j,other in ipairs(map.vaults) do if i~=j and (pos-other).Magnitude<21 then return false end end
            return not C.obstruction({x=pos.X,y=pos.Y,z=pos.Z,radius=P.bankRadius,height=P.bankHeadroom},solids)
        end
        if not clear(origin) then
            local chosen=nil
            for radius=1,18 do
                for j=0,15 do
                    local angle=j*math.pi/8
                    local pos=origin+Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius)
                    if clear(pos) then chosen=pos; break end
                end
                if chosen then break end
            end
            if chosen then map.vaults[i]=chosen; moves+=1
            else warn("ORB_CLARITY_NO_VAULT_SITE",map.folder.Name,origin) end
        end
    end
    map.vaultMoves=moves
end
function C.placeSpawns(map)
    local solids=C.solids(map.folder,map.mechanism)
    local moves=0
    for i,origin in ipairs(map.spawns) do
        local function clear(pos)
            if math.abs(pos.X)>49 or math.abs(pos.Z)>49 or Vector3.new(pos.X,0,pos.Z).Magnitude<15 or C.margin(map,pos)<3 then return false end
            for j,other in ipairs(map.spawns) do if i~=j and (pos-other).Magnitude<5 then return false end end
            return not C.obstruction({x=pos.X,y=0,z=pos.Z,radius=2.1,height=6},solids)
        end
        if not clear(origin) then
            local chosen=nil
            for radius=1,16 do
                for j=0,15 do
                    local angle=j*math.pi/8
                    local pos=origin+Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius)
                    if clear(pos) then chosen=pos; break end
                end
                if chosen then break end
            end
            if chosen then map.spawns[i]=chosen; moves+=1
            else warn("ORB_CLARITY_NO_SPAWN_SITE",map.folder.Name,origin) end
        end
    end
    map.spawnMoves=moves
end
function C.eventSite(map,rng,exclude,orbs,radius)
    local solids=C.solids(map.folder,map.mechanism)
    local candidates={}
    for _,p in ipairs(map.vaults) do table.insert(candidates,p) end
    for x=-40,40,8 do for z=-40,40,8 do table.insert(candidates,Vector3.new(x,0,z)) end end
    -- Shuffle the candidate list and select only a clear site. Radius covers
    -- the entire marker/interaction zone, not just its center.
    for i=#candidates,2,-1 do local j=rng:NextInteger(1,i); candidates[i],candidates[j]=candidates[j],candidates[i] end
    local function flat(p) return Vector3.new(p.X,0,p.Z) end
    for _,pos in ipairs(candidates) do
        local safe=pos.Magnitude>=22 and C.margin(map,pos)>=radius+2 and not C.obstruction({x=pos.X,y=0,z=pos.Z,radius=radius+1,height=6},solids)
        if map.mechanism and not map.mechanism.retired and math.abs(pos.X-map.mechanism.origin.X)<19+radius and math.abs(pos.Z-map.mechanism.origin.Z)<13+radius then safe=false end
        for _,p in ipairs(exclude or {}) do if (flat(p)-pos).Magnitude<radius+12 then safe=false end end
        for _,p in ipairs(map.pads) do if p.pos.Y<3 and (flat(p.pos)-pos).Magnitude<radius+8 then safe=false end end
        for _,r in ipairs(map.rush and map.rush.rails or {}) do
            local d=pos-r.center
            if math.abs(d:Dot(r.axis))<r.half+radius+2 and math.abs(d:Dot(r.cross))<radius+4 then safe=false end
        end
        for _,r in ipairs(map.identity and map.identity.rings or {}) do if r.entry.Y<3 and (flat(r.entry)-pos).Magnitude<radius+6 then safe=false end end
        for _,p in ipairs(map.rush and map.rush.pickups or {}) do if (flat(p.part.Position)-pos).Magnitude<radius+3 then safe=false end end
        if map.rush and map.rush.capacityPickup and (flat(map.rush.capacityPickup.part.Position)-pos).Magnitude<radius+4 then safe=false end
        if orbs then for _,p in ipairs(orbs:GetChildren()) do if (flat(p.Position)-pos).Magnitude<radius+1 then safe=false end end end
        if safe then return pos end
    end
    return nil
end
function C.placePads(map)
    local solids=C.solids(map.folder,map.mechanism)
    local moves=0
    local rng=map.layoutRng
    local placed={}
    for _,pad in ipairs(map.pads) do
        if pad.pos.Y>.1 then table.insert(placed,pad); continue end -- raised pads use their authored supporting decks
        local origin=pad.pos
        local function clear(pos)
            if math.abs(pos.X)>49 or math.abs(pos.Z)>49 or C.margin(map,pos)<P.padRadius or C.obstruction(C.padZone(pos),solids) then return false end
            if pos.Magnitude<22 then return false end
            if map.mechanism and not map.mechanism.retired and math.abs(pos.X-map.mechanism.origin.X)<19 and math.abs(pos.Z-map.mechanism.origin.Z)<13 then return false end
            for _,other in ipairs(rng and placed or map.pads) do
                if other~=pad and math.abs(other.pos.Y-pos.Y)<1 and (other.pos-pos).Magnitude<(rng and 16 or 9) then return false end
            end
            for _,spawn in ipairs(map.spawns) do if rng and Vector3.new(pos.X-spawn.X,0,pos.Z-spawn.Z).Magnitude<6 then return false end end
            -- Leave space around the potential moving vault sites.
            for _,bank in ipairs(map.vaults) do
                if Vector3.new(pos.X-bank.X,0,pos.Z-bank.Z).Magnitude<P.bankRadius+4 then return false end
            end
            return true
        end
        if rng or not clear(origin) then
            local chosen=nil
            if rng then
                local candidates={}
                for radius=26,48,5 do
                    for i=0,31 do
                        local angle=i*math.pi/16+rng:NextNumber(-.07,.07)
                        local p=Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius)
                        if clear(p) then table.insert(candidates,p) end
                    end
                end
                if #candidates>0 then chosen=candidates[rng:NextInteger(1,#candidates)] end
            end
            for radius=2,24,2 do
                if chosen then break end
                for i=0,15 do
                    local angle=i*math.pi/8
                    local candidate=origin+Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius)
                    if clear(candidate) then chosen=candidate; break end
                end
                if chosen then break end
            end
            if chosen then
                local delta=chosen-origin
                for _,p in ipairs(pad.folder:GetDescendants()) do if p:IsA("BasePart") then p.CFrame+=delta end end
                pad.pos=chosen; moves+=1
            else map.layoutFailed=true; warn("ORB_CLARITY_NO_PAD_SITE",map.folder.Name,origin) end
        end
        table.insert(placed,pad)
    end
    map.padMoves=moves
end
return C
