-- Owns physical orb spawn, validated clearance and event formation layout.
-- All score changes remain in the authoritative server.
local RS=game:GetService("ReplicatedStorage")
local ModeRegistry=require(RS.Shared.ModeRegistry)
local Rules=require(RS.Shared.Rules)
local Match=require(RS.Shared.Match)
local Formation=require(RS.Shared.EventFormation)
local Rush=require(RS.Shared.RushRules)
local Shape=require(RS.Shared.ArenaShape)
local Pool=require(script.Parent.OrbPool)
local Placement=require(script.Parent.FeaturePlacement)
local Field={}
local function planar(v) return Vector3.new(v.X,0,v.Z) end
function Field.create(orbFolder,rng,context,clock)
    clock=clock or function() return workspace:GetServerTimeNow() end
    local self={}
    -- Live-orb cap: the round's ordinary supply plus 30 for showers, transport
    -- and route rewards (90 for six seats, as before). The pool is sized for a
    -- full server. Main sets the contestant count at each round start.
    local limit=Match.supply(Rules.TargetPlayers)+30
    local pool=Pool.create(orbFolder,Match.MaxSupply+30)
    function self.setContestants(count) limit=Match.supply(count)+30 end
    local storm={}
    local transport=nil
    function self.destroy() self.clear(); pool.destroy() end
    function self.clear() table.clear(storm); transport=nil; pool.clear() end
    function self.stepTransport()
        local map,_,_,active=context()
        if not transport then return end
        if not active or not map.mechanism or not map.mechanism.deck or transport.Parent~=orbFolder or not transport:GetAttribute("Transport") then transport=nil; return end
        local deck=map.mechanism.deck
        transport.CFrame=CFrame.new(deck.Position+Vector3.new(0,deck.Size.Y*.5+2,0))
    end
    -- Seed real route destinations before random spawning. All seeded
    -- rewards count against the ordinary supply; no inflated initial cap.
    function self.seed(count)
        local map=context(); local placed=0
        if map.plan and map.plan.seedGround then
            for _,p in ipairs(map.plan.seedGround) do
                local kind=p.Magnitude>=44 and "purple" or (p.Magnitude>=30 and "gold" or "cyan")
                if self.spawn(kind,p+Vector3.new(0,2.1,0),false) then placed+=1 end
            end
        end
        for _,node in ipairs(map.orbNodes or {}) do if self.spawn("purple",node.pos,true) then placed+=1 end end
        local required=placed
        for _=placed+1,count do if self.spawn() then placed+=1 end end
        return placed,required
    end
    function self.supply(scores)
        local count=0; for _ in pairs(scores) do count+=1 end
        return Match.supply(count)
    end
    function self.clearSpot(map,pos,elevated,ignore)
        if math.abs(pos.X)>52 or math.abs(pos.Z)>52 or planar(pos).Magnitude<13 then return false end
        -- Keep collectibles off the outline walls on every arena shape.
        if Shape.margin(map.arenaId,pos.X,pos.Z)<3.2 then return false end
        if not Placement.orbFree(map.plan,pos,elevated) then return false end
        if map.plan and map.identity and (ModeRegistry.get(map.identity.mode).movingVault) and map.identity.position and planar(pos-map.identity.position).Magnitude<11 then return false end
        local params=RaycastParams.new(); params.FilterType=Enum.RaycastFilterType.Include
        params.FilterDescendantsInstances={map.folder}; params.RespectCanCollide=true
        local hit=workspace:Raycast(Vector3.new(pos.X,18,pos.Z),Vector3.new(0,-30,0),params)
        if not hit or (elevated and math.abs(hit.Position.Y-(pos.Y-2))>.65) or (not elevated and math.abs(hit.Position.Y)>.6) then return false end
        if not map.plan then
        -- Avoid placing collectibles directly on pad centers, ring entrances
        -- or another pickup. Elevated positions are checked independently.
        for _,pad in ipairs(map.pads or {}) do
            if math.abs(pos.Y-pad.pos.Y-2)<2 and planar(pos-pad.pos).Magnitude<4.8 then return false end
        end
        for _,ring in ipairs(map.identity and map.identity.rings or {}) do
            if math.abs(pos.Y-ring.entry.Y-2)<2 and planar(pos-ring.entry).Magnitude<4 then return false end
        end
        if not elevated and map.mechanism and not map.mechanism.retired and math.abs(pos.X-map.mechanism.origin.X)<18 and math.abs(pos.Z-map.mechanism.origin.Z)<11 then return false end
        if not elevated then
            for _,rail in ipairs(map.rush and map.rush.rails or {}) do
                local delta=pos-rail.center
                if math.abs(delta:Dot(rail.axis))<rail.half+1.5 and math.abs(delta:Dot(rail.cross))<2.6 then return false end
            end
        end
        end
        if not elevated and ((map.chargeSpot and planar(pos-map.chargeSpot).Magnitude<4) or (map.relaySpot and planar(pos-map.relaySpot).Magnitude<7)) then return false end
        local upgrade=map.rush and map.rush.capacityPickup
        if upgrade and upgrade.part.Parent and (upgrade.part.Position-pos).Magnitude<6 then return false end
        for _,pickup in ipairs(map.rush and map.rush.pickups or {}) do
            if pickup.part.Parent and (pickup.part.Position-pos).Magnitude<5 then return false end
        end
        for _,orb in ipairs(orbFolder:GetChildren()) do if orb~=ignore and (orb.Position-pos).Magnitude<4.8 then return false end end
        return true
    end
    function self.spawn(kind,spot,elevated)
        local map,phase,remaining,active=context()
        if not active or not Rules.canSpawn(remaining) or #orbFolder:GetChildren()>=limit then return nil end
        kind=kind or Rules.kind(rng:NextNumber(),remaining)
        -- Reward distance is measured from the central bank, not the player.
        -- The moving vault and temporary relay are deliberately exceptions.
        local minRadius,maxRadius=({cyan={13,34},gold={30,48},purple={44,73}})[kind][1],({cyan={13,34},gold={30,48},purple={44,73}})[kind][2]
        local pos=spot
        if not pos and map.plan and map.mechanism and map.mechanism.deck and kind=="gold" and (not transport or transport.Parent~=orbFolder or not transport:GetAttribute("Transport")) then
            local deck=map.mechanism.deck
            local p=deck.Position+Vector3.new(0,deck.Size.Y*.5+2,0)
            local clear=true
            for _,orb in ipairs(orbFolder:GetChildren()) do if (orb.Position-p).Magnitude<4.8 then clear=false; break end end
            if clear then transport=pool.acquire(kind,p,true); if transport then transport:SetAttribute("Transport",true); return transport end end
        end
        if not pos and map.orbNodes and #map.orbNodes>0 and kind~="cyan" and rng:NextNumber()<.20 then
            -- Maintain a reason to use raised routes throughout the match.
            -- Respect the existing supply limit and rarity distribution.
            local start=rng:NextInteger(1,#map.orbNodes)
            for i=1,#map.orbNodes do
                local node=map.orbNodes[(start+i-2)%#map.orbNodes+1]
                if planar(node.pos).Magnitude>=minRadius and self.clearSpot(map,node.pos,true) then pos=node.pos; elevated=true; break end
            end
        end
        if not pos then
            local best=math.huge
            for _=1,72 do
                local x,z=rng:NextNumber(-51,51),rng:NextNumber(-51,51)
                local candidate=Vector3.new(x,2.1,z)
                local radius=planar(candidate).Magnitude
                local penalty=math.max(0,minRadius-radius,radius-maxRadius)
                if penalty<best and self.clearSpot(map,candidate,false) then
                    best=penalty; pos=candidate
                    if penalty==0 then break end
                end
            end
        end
        if not pos and not spot then
            -- Dense rounds must still have a chance to fill the intended
            -- supply. Exhaust the supported grid only when sampling failed.
            local best=math.huge
            for x=-51,51,3 do for z=-51,51,3 do
                local candidate=Vector3.new(x,2.1,z)
                local radius=planar(candidate).Magnitude
                local penalty=math.max(0,minRadius-radius,radius-maxRadius)
                if penalty<best and self.clearSpot(map,candidate,false) then pos=candidate; best=penalty end
            end end
        end
        if not pos or not self.clearSpot(map,pos,elevated) then return nil end
        return pool.acquire(kind,pos,elevated)
    end
    -- At the pool cap, recycle only unclaimed ordinary orbs. Preserve
    -- event rewards, transport rewards and the final-bank spawn cutoff.
    -- Explicitly report the replaced ordinary supply to the caller.
    local function retireOrdinary()
        local best,priority,serial=nil,math.huge,math.huge
        for _,orb in ipairs(orbFolder:GetChildren()) do
            if not orb:GetAttribute("EventOrb") and not orb:GetAttribute("Transport") and not orb:GetAttribute("Elevated") then
                local rank=Rules.Orbs[orb:GetAttribute("Kind")] or 99
                local gen=orb:GetAttribute("Generation") or 0
                if rank<priority or (rank==priority and gen<serial) then best,priority,serial=orb,rank,gen end
            end
        end
        if best then local pos=best.Position; pool.release(best); return pos end
        return nil
    end
    function self.wave(spec,pos,count,previewTurn)
        local map,_,remaining,active=context()
        local turn=previewTurn or rng:NextInteger(0,3)
        local placed,recycled=0,0; local sum=Vector3.zero
        if not active or not Rules.canSpawn(remaining) then return 0,nil,0 end
        for i=1,count do
            local x,z=Formation.offset(spec.pattern,i,count,turn)
            local kind=i%3==0 and "purple" or "gold"
            local candidate=pos+Vector3.new(x,2.1,z)
            local recycledPos
            if #orbFolder:GetChildren()>=limit then recycledPos=retireOrdinary(); if recycledPos then recycled+=1 end end
            local orb=self.spawn(kind,candidate,false)
            if not orb then
                for j=1,6 do
                    local angle=(j-1)*math.pi/3+i*.7
                    orb=self.spawn(kind,candidate+Vector3.new(math.cos(angle)*3.3,0,math.sin(angle)*3.3),false)
                    if orb then break end
                end
            end
            if not orb and map.plan and #orbFolder:GetChildren()<limit and active and Rules.canSpawn(remaining) then
                -- The preview is an intended formation, but occupied slots
                -- must not silently eat the shower. Find the closest clear
                -- ground cell without relaxing feature or orb separation.
                local nearest,best=nil,math.huge
                for gx=-51,51,3 do for gz=-51,51,3 do
                    local p=Vector3.new(gx,2.1,gz); local d=(p-candidate).Magnitude
                    if d<best and self.clearSpot(map,p,false) then nearest=p; best=d end
                end end
                if nearest then orb=self.spawn(kind,nearest,false) end
                if not orb and recycledPos then orb=self.spawn(kind,recycledPos,false) end
            end
            if orb then
                orb:SetAttribute("EventOrb",true)
                placed+=1; sum+=orb.Position
                if spec.pattern=="storm" then table.insert(storm,{orb=orb,generation=orb:GetAttribute("Generation"),start=orb.Position,at=clock(),axis=Vector3.new(turn%2==0 and 1 or 0,0,turn%2==1 and 1 or 0)}) end
            end
        end
        return placed,placed>0 and Vector3.new(sum.X/placed,0,sum.Z/placed) or nil,recycled
    end
    function self.stepStorm(t)
        local map,_,_,active=context()
        local sum,count=Vector3.zero,0
        for i=#storm,1,-1 do
            local e=storm[i]; local orb=e.orb
            if not active or t-e.at>=8 or orb.Parent~=orbFolder or orb:GetAttribute("Generation")~=e.generation then table.remove(storm,i)
            else
                local offset=e.axis*(7*math.sin((t-e.at)*.48))
                local delta=e.start+offset-orb.Position
                if delta.Magnitude>.01 then
                    local nextPos=orb.Position+delta.Unit*math.min(.55,delta.Magnitude)
                    if self.clearSpot(map,nextPos,false,orb) then orb.CFrame=orb.CFrame+(nextPos-orb.Position) end
                end
                sum+=orb.Position; count+=1
            end
        end
        return count>0 and Vector3.new(sum.X/count,0,sum.Z/count) or nil
    end
    function self.collect(contenders,serial,slots,onCapacity,onCollect)
        local map,_,_,active=context()
        if not active then return serial end
        local ray=RaycastParams.new(); ray.FilterType=Enum.RaycastFilterType.Include
        ray.FilterDescendantsInstances={map.folder}; ray.RespectCanCollide=true
        for _,orb in ipairs(orbFolder:GetChildren()) do
            local kind=orb:GetAttribute("Kind")
            local value=Rules.Orbs[kind]
            for _,c in ipairs(contenders) do
                c.distance=(c.pos-orb.Position).Magnitude
                c.pickupRadius=c.magnet and Rush.MagnetRadius or Rules.PickupRadius
                if orb:GetAttribute("Transport") and map.mechanism and map.mechanism.deck then
                    local d=c.pos-map.mechanism.deck.Position
                    if c.pos.Y<map.mechanism.deckTop+1.8 or math.abs(d.X)>4.8 or math.abs(d.Z)>4.3 then c.distance=math.huge end
                end
                if c.distance<=c.pickupRadius and c.distance>.01 and workspace:Raycast(c.pos,orb.Position-c.pos,ray) then c.distance=math.huge end
                if c.p and value and c.distance<3.4 and c.s.carry+value>Rules.capacity(c.s) then
                    onCapacity(c,value)
                end
            end
            local closest=Match.claim(contenders,kind,serial,slots)
            if closest and Rules.collect(closest.s,kind) then
                serial+=1
                local pos=orb.Position
                local source=orb:GetAttribute("Transport") and "shuttle" or (orb:GetAttribute("Elevated") and "elevated" or (orb:GetAttribute("EventOrb") and "event" or "ordinary"))
                pool.release(orb)
                onCollect(closest,kind,pos,value,source)
            end
        end
        return serial
    end
    return self
end
return Field
