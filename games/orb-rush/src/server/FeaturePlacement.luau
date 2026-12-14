-- Single production placement authority. Build a reusable candidate catalogue
-- from real static/swept geometry, then solve complete layouts without making
-- Instances. Materialization is separate; failed plans never start a match.
local RS=game:GetService("ReplicatedStorage")
local ModeRegistry=require(RS.Shared.ModeRegistry)
local C=require(script.Parent.ArenaClarity)
local Identity=require(RS.Shared.IdentityRules)
local P={}
local function flat(v) return Vector3.new(v.X,0,v.Z) end
local function pointDistance(p,a,b)
    local d=b-a; local n=d:Dot(d)
    return (p-(a+d*(n>0 and math.clamp((p-a):Dot(d)/n,0,1) or 0))).Magnitude
end
local function cross(a,b) return a.X*b.Z-a.Z*b.X end
local function distance(a,b,c,d)
    local u,v=b-a,d-c
    local denom=cross(u,v)
    if math.abs(denom)>1e-7 then
        local t=cross(c-a,v)/denom; local s=cross(c-a,u)/denom
        if t>=0 and t<=1 and s>=0 and s<=1 then return 0 end
    end
    return math.min(pointDistance(a,c,d),pointDistance(b,c,d),pointDistance(c,a,b),pointDistance(d,a,b))
end
function P.foot(key,kind,a,b,r,gap)
    return {key=key,kind=kind,a=flat(a),b=flat(b or a),y=a.Y,r=r,gap=gap or 3}
end
function P.conflict(a,b)
    if a.key==b.key or math.abs(a.y-b.y)>=3 then return false end
    -- A moving bank may traverse inactive start positions and the center bank,
    -- never the other playable devices. All other footprints share one rule.
    if (a.kind=="vault" and (b.kind=="bank" or b.kind=="spawn" or b.kind=="vault")) or (b.kind=="vault" and (a.kind=="bank" or a.kind=="spawn")) then return false end
    return distance(a.a,a.b,b.a,b.b)+.001<a.r+b.r+math.max(a.gap,b.gap)
end
function P.free(ledger,foot,ignore)
    for _,old in ipairs(ledger) do
        if old.key~=ignore and P.conflict(foot,old) then return false end
    end
    return true
end
local function add(ledger,foot)
    if not P.free(ledger,foot) then return false end
    table.insert(ledger,foot); return true
end
function P.check(ledger)
    local keys={}
    for i,a in ipairs(ledger) do
        if keys[a.key] then return false,"duplicate "..a.key end
        keys[a.key]=true
        for j=1,i-1 do if P.conflict(a,ledger[j]) then return false,a.key.." / "..ledger[j].key end end
    end
    return true
end
local function shuffled(rng,items)
    local out=table.clone(items)
    for i=#out,2,-1 do local j=rng:NextInteger(1,i); out[i],out[j]=out[j],out[i] end
    return out
end
local function ground(x,z) return Vector3.new(x,0,z) end
function P.fingerprint(map)
    local rows={}
    for _,e in ipairs(C.solids(map.folder,map.mechanism)) do
        local b=e.bounds
        table.insert(rows,string.format("%s:%.3f,%.3f,%.3f,%.3f,%.3f,%.3f",e.part.Name,b.x,b.y,b.z,b.hx,b.hy,b.hz))
    end
    table.sort(rows); return table.concat(rows,";")
end
function P.catalog(map,id)
    local cfg=Identity.Config[id]
    local solids=C.solids(map.folder,map.mechanism)
    if map.mechanism.gate and not map.mechanism.gate.CanCollide then table.insert(solids,{part=map.mechanism.gate,bounds=C.bounds(map.mechanism.gate)}) end
    local ray=RaycastParams.new(); ray.FilterType=Enum.RaycastFilterType.Include; ray.FilterDescendantsInstances={map.folder}; ray.RespectCanCollide=true
    local function supported(p)
        local hit=workspace:Raycast(p+Vector3.new(0,2,0),Vector3.new(0,-4,0),ray)
        return hit and math.abs(hit.Position.Y-p.Y)<.55
    end
    local function safe(p,r,h)
        return math.abs(p.X)<=49 and math.abs(p.Z)<=49 and not C.obstruction({x=p.X,y=p.Y,z=p.Z,radius=r,height=h},solids)
    end
    local fixed={}
    table.insert(fixed,P.foot("bank","bank",Vector3.zero,nil,9,2))
    local mech=map.mechanism
    local axis=mech.deck and Vector3.xAxis or Vector3.zAxis
    local half=mech.deck and 13 or (mech.lane and 10 or 3)
    table.insert(fixed,P.foot("mechanism","mechanism",mech.origin-axis*half,mech.origin+axis*half,mech.deck and 5 or 5,3))
    local padCount=0; local padKinds={}
    for i,pad in ipairs(map.pads) do
        if pad.pos.Y>.1 then
            -- Raised decks are scarce and intentionally authored. The fixed
            -- elevated launch hardware is separated by deck/support checks.
            table.insert(fixed,P.foot("raisedPad"..i,"raised",pad.pos,nil,3.6,1))
        else padCount+=1; table.insert(padKinds,pad.kind) end
    end
    -- Relocate any authored spawn that conflicts with the full mechanism
    -- footprint. Never weaken spacing to accommodate a fixed spawn.
    local spawns={}
    for i,original in ipairs(map.spawns) do
        local best,bestDistance=nil,math.huge
        for x=-36,36,3 do for z=-36,36,3 do
            local p=ground(x,z); local d=(p-flat(original)).Magnitude
            if d<bestDistance and p.Magnitude>=16 and p.Magnitude<=36 and safe(p,2.1,6) and supported(p) and P.free(fixed,P.foot("spawn"..i,"spawn",p,nil,1.5,2)) then best=p; bestDistance=d end
        end end
        assert(best,"unavailable spawn "..i)
        table.insert(fixed,P.foot("spawn"..i,"spawn",best,nil,1.5,2)); table.insert(spawns,best+Vector3.new(0,3,0))
    end
    local cat={id=id,cfg=cfg,fixed=fixed,spawns=spawns,padCount=padCount,padKinds=padKinds,pads={},rails={},shortcuts={},rings={},raised={},sites={},relaySites={},chargeSites={},vaults={},elevatedSites={},fingerprint=P.fingerprint(map)}
    local function staticFree(foot) return P.free(fixed,foot) end
    for x=-48,48,4 do for z=-48,48,4 do
        local p=ground(x,z)
        if p.Magnitude>=22 and supported(p) then
            if safe(p,7,8) and staticFree(P.foot("candidate","pad",p,nil,6,4)) then table.insert(cat.pads,p) end
            if safe(p,4,6) and staticFree(P.foot("candidate","site",p,nil,3,2)) then table.insert(cat.sites,p) end
            if safe(p,7,7) and staticFree(P.foot("candidate","event",p,nil,6,2)) then table.insert(cat.relaySites,p) end
            if safe(p,5.5,6) and staticFree(P.foot("candidate","event",p,nil,4.5,2)) then table.insert(cat.chargeSites,p) end
        end
    end end
    -- Static top-surface connectivity is computed once from actual geometry.
    -- Reach every elevated node via a supported walkable ramp/connector.
    -- The moving shuttle has its own separate boarding contract.
    local grid={}; local queue={}; local seen={}
    local function key(x,z) return x..":"..z end
    for x=-52,52,2 do for z=-52,52,2 do
        local hit=workspace:Raycast(Vector3.new(x,18,z),Vector3.new(0,-22,0),ray)
        if hit and hit.Instance~=map.mechanism.deck and hit.Position.Y>=-.5 and hit.Normal.Y>.35 then
            local pos=hit.Position; local k=key(x,z)
            grid[k]={pos=pos,x=x,z=z}
            if pos.Y<.6 then seen[k]=true; table.insert(queue,grid[k]) end
        end
    end end
    local index=1
    while index<=#queue do
        local cell=queue[index]; index+=1
        for _,offset in ipairs({{2,0},{-2,0},{0,2},{0,-2}}) do
            local k=key(cell.x+offset[1],cell.z+offset[2]); local nextCell=grid[k]
            if nextCell and not seen[k] and math.abs(nextCell.pos.Y-cell.pos.Y)<1.75 then
                local from=cell.pos+Vector3.new(0,3,0); local to=nextCell.pos+Vector3.new(0,3,0)
                if not workspace:Raycast(from,to-from,ray) then seen[k]=true; table.insert(queue,nextCell) end
            end
        end
    end
    for i,node in ipairs(map.orbNodes or {}) do
        local origin=node.pos-Vector3.new(0,2,0); local options={}
        local initial=workspace:Raycast(origin+Vector3.new(0,2,0),Vector3.new(0,-4,0),ray)
        -- Keep each reward on its original platform. The original point
        -- may share a raised pad or a new launch-ring approach.
        for dx=-8,8,1 do for dz=-8,8,1 do
            local floor=origin+Vector3.new(dx,0,dz)
            local hit=workspace:Raycast(floor+Vector3.new(0,2,0),Vector3.new(0,-4,0),ray)
            if initial and hit and hit.Instance==initial.Instance and math.abs(hit.Position.Y-origin.Y)<.5 and math.abs(floor.X)<=51 and math.abs(floor.Z)<=51 then
                local gx,gz=math.round(floor.X/2)*2,math.round(floor.Z/2)*2
                local cell=grid[key(gx,gz)]
                if cell and seen[key(gx,gz)] and math.abs(cell.pos.Y-floor.Y)<1.4 and safe(floor,1.4,5) and staticFree(P.foot("candidate","orbNode",floor,nil,2.4,0)) then
                    table.insert(options,floor+Vector3.new(0,2,0))
                end
            end
        end end
        table.sort(options,function(a,b) return (a-node.pos).Magnitude<(b-node.pos).Magnitude end)
        assert(#options>0,"unreachable elevated reward "..id.." #"..i.." "..tostring(node.pos))
        table.insert(cat.elevatedSites,options)
    end
    -- Require a real, continuously walkable strip and a useful radial route:
    -- the shortcut covers >=24 studs and saves >=0.49s over normal walking.
    for _,a in ipairs({Vector3.xAxis,Vector3.zAxis}) do
        for x=-42,42,6 do for z=-42,42,6 do
            local center=ground(x,z)
            for _,halfLen in ipairs({14,12,10,8}) do
                local first,last=center-a*halfLen,center+a*halfLen
                local foot=P.foot("candidate","rail",first,last,2.4,3)
                if staticFree(foot) then
                    local valid=true
                    for s=-halfLen,halfLen,2 do local p=center+a*s; if not safe(p,2.5,6) or not supported(p) then valid=false; break end end
                    if valid then
                        local spec={center=center,axis=a,half=halfLen,foot=foot}
                        table.insert(cat.rails,spec)
                        if halfLen>=12 and math.abs(first.Magnitude-last.Magnitude)>=10 then
                            -- Benchmark a whole trip between two nearby
                            -- usable pickup/bank-approach cells, not just
                            -- the time spent on the rail. A 7-stud approach
                            -- and egress avoid the reserved rail footprint.
                            local right=Vector3.new(a.Z,0,-a.X)
                            local function endpoints(endPos,sign)
                                local out={}
                                for _,offset in ipairs({{7,0},{7,2},{7,-2},{6,4},{6,-4},{4,6},{4,-6},{2,7},{2,-7},{0,7},{0,-7},{8,0},{8,3},{8,-3}}) do
                                    local pos=endPos+a*(sign*offset[1])+right*offset[2]
                                    local mark=P.foot("journeyEndpoint","journey",pos,nil,1.4,0)
                                    local clear=pos.Magnitude>=13 and not P.conflict(foot,mark) and staticFree(mark)
                                    local distance=(pos-endPos).Magnitude
                                    if clear then
                                        local steps=math.ceil(distance)
                                        for n=0,steps do local q=endPos:Lerp(pos,n/steps); if not safe(q,1.6,5.6) or not supported(q) then clear=false; break end end
                                    end
                                    if clear then table.insert(out,{pos=pos,distance=distance}) end
                                end
                                return out
                            end
                            local best,saving=nil,.24
                            for _,f in ipairs(endpoints(first,-1)) do
                                for _,t in ipairs(endpoints(last,1)) do
                                    if f.pos.Magnitude>=30 or t.pos.Magnitude>=30 then
                                        local baseline=(t.pos-f.pos).Magnitude/20
                                        local gain=baseline-f.distance/20-t.distance/20-halfLen*2/34
                                        if gain>saving then
                                            best={from=f.pos,to=t.pos,approach=f.distance,exit=t.distance,baseline=baseline,saving=gain}; saving=gain
                                        end
                                    end
                                end
                            end
                            if best then spec.journey=best; table.insert(cat.shortcuts,spec) end
                        end
                    end
                end
            end
        end end
    end
    local function ringAt(entry,dir,raised,bankOnly)
        if not safe(entry,2.2,6) or not supported(entry) then return end
        local start=entry-dir*3.2
        for j=0,4 do local p=entry-dir*(j*.8); if not safe(p,1.6,5.6) or not supported(p) then return end end
        local foot=P.foot("candidate","ring",start,entry,3.8,4)
        if not raised and not staticFree(foot) then return end
        if raised then
            for _,p in ipairs(map.pads) do if math.abs(p.pos.Y-entry.Y)<1 and (p.pos-entry).Magnitude<7.95 then return end end
        end
        local g=workspace.Gravity; local vy=cfg.vertical
        local duration=(vy+math.sqrt(vy*vy+2*g*entry.Y))/g
        local landing=flat(entry)+dir*34*duration
        if not safe(landing,2.2,5.5) or not supported(landing) then return end
        for j=0,24 do local t=duration*j/24; if not safe(entry+dir*(34*t)+Vector3.new(0,vy*t-.5*g*t*t,0),1.7,5.6) then return end end
        local exit=P.foot("exit","landing",landing,nil,2.1,1)
        if not staticFree(exit) then return end
        local spec={entry=entry,direction=dir,landing=landing,vertical=vy,foot=foot,exit=exit,raised=raised}
        if not raised and (id=="stadium" or id=="sky") then
            -- Compare a complete supported return to the bank perimeter,
            -- including approach, launch, flight and walk out. The starting
            -- cell represents a runner already carrying orbs, not an
            -- additional promised pickup or scoring change.
            local up=Vector3.new(0,3,0)
            local function walkable(a,b)
                local diff=b-a
                if diff.Magnitude<.01 then return true end
                if workspace:Raycast(a+up,diff,ray) then return false end
                local n=math.max(1,math.ceil(diff.Magnitude))
                for i=0,n do if not supported(a:Lerp(b,i/n)) then return false end end
                return true
            end
            local best=.15
            if landing.Magnitude>9 then
                local exitEnd=landing.Unit*9
                if walkable(landing,exitEnd) then
                    local side=Vector3.new(dir.Z,0,-dir.X)
                    for _,distance in ipairs({6,8,10,12,14}) do
                        for _,lateral in ipairs({0,-2,2,-4,4}) do
                            local from=entry-dir*distance+side*lateral
                            if from.Magnitude>13 and math.abs(from.X)<=49 and math.abs(from.Z)<=49 then
                                local directEnd=from.Unit*9
                                local baseline=(from-directEnd).Magnitude/20
                                local travel=((from-start).Magnitude+3.2)/20+duration+(landing-exitEnd).Magnitude/20
                                local saving=baseline-travel
                                if saving>best and walkable(from,directEnd) and walkable(from,start) and walkable(start,entry) then
                                    best=saving
                                    spec.bankJourney={from=from,directEnd=directEnd,exitEnd=exitEnd,baseline=baseline,travel=travel,saving=saving}
                                end
                            end
                        end
                    end
                end
            end
        end
        if not bankOnly or spec.bankJourney then table.insert(raised and cat.raised or cat.rings,spec) end
    end
    for x=-42,42,7 do for z=-42,42,7 do
        for _,dir in ipairs({Vector3.xAxis,-Vector3.xAxis,Vector3.zAxis,-Vector3.zAxis}) do ringAt(ground(x,z),dir,false) end
    end end
    -- Sky's narrow ground corridors are underrepresented by the coarse
    -- general-purpose grid. Supplement only useful bankward entries.
    if id=="sky" then
        for x=-44,44,4 do for z=-44,44,4 do
            local entry=ground(x,z)
            for _,dir in ipairs({Vector3.xAxis,-Vector3.xAxis,Vector3.zAxis,-Vector3.zAxis}) do
                if entry:Dot(dir)<-24 and (x%7~=0 or z%7~=0) then ringAt(entry,dir,false,true) end
            end
        end end
    end
    for _,spec in ipairs(cfg.rings) do if spec[5] then
        local origin=Vector3.new(spec[1],spec[5],spec[2])
        local dir=Vector3.new(spec[3],0,spec[4])
        for radius=0,8,2 do for n=0,7 do
            local p=origin+Vector3.new(math.cos(n*math.pi/4)*radius,0,math.sin(n*math.pi/4)*radius)
            for _,d in ipairs({dir,-dir,Vector3.new(dir.Z,0,-dir.X),Vector3.new(-dir.Z,0,dir.X)}) do ringAt(p,d,true) end
        end end
    end end
    -- The complete moving bank envelope is reserved before pads and routes.
    -- Catalogue several viable center-return loops using actual geometry.
    local function vaultSegment(a,b)
        local foot=P.foot("candidate","vault",a,b,9,1)
        if not staticFree(foot) then return false end
        local n=math.max(1,math.ceil((b-a).Magnitude/2))
        for j=0,n do if not safe(a:Lerp(b,j/n),9,7) then return false end end
        return true
    end
    local points={}
    for _,v in ipairs(cfg.nodes) do local p=Vector3.new(table.unpack(v)); if vaultSegment(Vector3.zero,p) then table.insert(points,p) end end
    for x=-30,30,10 do for z=-30,30,10 do local p=ground(x,z); if p.Magnitude>=17 and p.Magnitude<=35 and vaultSegment(Vector3.zero,p) then table.insert(points,p) end end end
    local edges={}
    for i,a in ipairs(points) do
        edges[i]={}
        for j,b in ipairs(points) do if j~=i and (b-a).Magnitude>=15 and vaultSegment(a,b) then edges[i][j]=true end end
    end
    -- Preserve every authored outer stop, not merely the previous minimum
    -- of two. Sample closed routes through the verified connectivity graph.
    local seen={}; local random=Random.new(63129)
    local indices={}; for i=1,#points do table.insert(indices,i) end
    for _=1,900 do
        local order=shuffled(random,indices); local used={}
        for _,i in ipairs(order) do
            if #used==#cfg.nodes then break end
            local clear=#used==0 or edges[used[#used]][i]==true
            for _,j in ipairs(used) do if (points[i]-points[j]).Magnitude<15 then clear=false end end
            if clear then table.insert(used,i) end
        end
        if #used==#cfg.nodes then
            local legs={}; local last=Vector3.zero; local key={}
            for _,i in ipairs(used) do table.insert(legs,{last,points[i]}); last=points[i]; table.insert(key,tostring(last)) end
            table.insert(legs,{last,Vector3.zero})
            local sig=table.concat(key,";")
            if not seen[sig] then seen[sig]=true; table.insert(cat.vaults,legs) end
        end
    end
    if id=="sky" then assert(#cat.raised>0,"raised Sky ring has no valid approach") end
    assert(#cat.pads>=padCount and #cat.rails>0 and #cat.shortcuts>0 and #cat.rings>=cfg.count and #cat.vaults>0,"ORB_PLACEMENT_CATALOG "..id.." pads="..#cat.pads.." rails="..#cat.rails.." shortcuts="..#cat.shortcuts.." rings="..#cat.rings.." vaults="..#cat.vaults)
    return cat
end
local function named(foot,key) local f=table.clone(foot); f.key=key; return f end
function P.plan(cat,mode,rng,maxAttempts)
    local reject={}
    for attempt=1,maxAttempts or 40 do
        local ledger=table.clone(cat.fixed)
        local plan={ledger=ledger,pads={},rails={},rings={},powerSites={},legs={},orbNodes={},spawns=cat.spawns,attempt=attempt,mode=mode}
        local failure=nil
        if (ModeRegistry.get(mode).movingVault) then
            local legs=cat.vaults[rng:NextInteger(1,#cat.vaults)]
            for i,leg in ipairs(legs) do
                if not add(ledger,P.foot("vault"..i,"vault",leg[1],leg[2],9,1)) then failure="vault"; break end
            end
            plan.legs=legs
        end
        -- Sky's raised ring and reward nodes are a constrained group. Try
        -- compatible combinations locally before discarding the whole layout.
        -- All original footprints, support checks and complete manifests stay.
        if not failure and #cat.raised>0 then
            local function reserveNodes()
                local groups={}
                for i,options in ipairs(cat.elevatedSites) do
                    local available={}
                    for _,pos in ipairs(options) do
                        local foot=P.foot("orbNode"..i,"orbNode",pos-Vector3.new(0,2,0),nil,2.4,0)
                        if P.free(ledger,foot) then table.insert(available,{pos=pos,foot=foot}) end
                    end
                    if #available==0 then return false end
                    table.insert(groups,{index=i,options=available})
                end
                table.sort(groups,function(a,b)
                    if #a.options==#b.options then return a.index<b.index end
                    return #a.options<#b.options
                end)
                local budget=256
                local chosen={}
                local function solve(index)
                    if index>#groups then return true end
                    for _,candidate in ipairs(groups[index].options) do
                        if budget<=0 then return false end
                        budget-=1
                        if add(ledger,candidate.foot) then
                            chosen[groups[index].index]={pos=candidate.pos,elevated=true}
                            if solve(index+1) then return true end
                            chosen[groups[index].index]=nil
                            table.remove(ledger)
                        end
                    end
                    return false
                end
                if not solve(1) then return false end
                plan.orbNodes=chosen
                return true
            end
            for _,r in ipairs(shuffled(rng,cat.raised)) do
                local f=named(r.foot,"ring1"); f.gap=1; f.r=2.5
                local e=named(r.exit,"landing1")
                if P.free(ledger,f) and P.free(ledger,e) and not P.conflict(f,e) then
                    table.insert(ledger,f); table.insert(ledger,e)
                    if reserveNodes() then table.insert(plan.rings,r); break end
                    table.remove(ledger); table.remove(ledger)
                end
            end
            if #plan.rings~=1 then failure="raised group" end
        elseif not failure then
            for i,options in ipairs(cat.elevatedSites) do
                local chosen
                for _,pos in ipairs(options) do
                    if add(ledger,P.foot("orbNode"..i,"orbNode",pos-Vector3.new(0,2,0),nil,2.4,0)) then chosen=pos; break end
                end
                if not chosen then failure="elevated node"; break end
                table.insert(plan.orbNodes,{pos=chosen,elevated=true})
            end
        end
        if not failure then
            for _,timed in ipairs({true,false}) do
                local key=timed and "shortcut" or "grind"
                for _,r in ipairs(shuffled(rng,timed and cat.shortcuts or cat.rails)) do
                    local f=named(r.foot,key)
                    local endpoints={}
                    if timed and r.journey then
                        endpoints={P.foot("journeyFrom","journey",r.journey.from,nil,1.4,0),P.foot("journeyTo","journey",r.journey.to,nil,1.4,0)}
                    end
                    local clear=P.free(ledger,f)
                    for _,endpt in ipairs(endpoints) do if not P.free(ledger,endpt) or P.conflict(f,endpt) then clear=false end end
                    if clear then
                        table.insert(ledger,f)
                        for _,endpt in ipairs(endpoints) do table.insert(ledger,endpt) end
                        local item=table.clone(r); item.timed=timed; table.insert(plan.rails,item)
                        if timed then plan.journey=r.journey end
                        break
                    end
                end
                if #plan.rails~=(timed and 1 or 2) then failure=key; break end
            end
        end
        if not failure then
            local ringOrder=shuffled(rng,cat.rings)
            local before=#ledger; local raisedCount=#plan.rings
            local function fillRings(preferBank)
                if preferBank then
                    for _,r in ipairs(ringOrder) do
                        local i=#plan.rings+1
                        local f,e=named(r.foot,"ring"..i),named(r.exit,"landing"..i)
                        if r.bankJourney and P.free(ledger,f) and P.free(ledger,e) and not P.conflict(f,e) then
                            table.insert(ledger,f); table.insert(ledger,e); table.insert(plan.rings,r); break
                        end
                    end
                end
                for _,r in ipairs(ringOrder) do
                    if #plan.rings>=cat.cfg.count then break end
                    local i=#plan.rings+1
                    local f,e=named(r.foot,"ring"..i),named(r.exit,"landing"..i)
                    if P.free(ledger,f) and P.free(ledger,e) and not P.conflict(f,e) then
                        table.insert(ledger,f); table.insert(ledger,e); table.insert(plan.rings,r)
                    end
                end
                return #plan.rings==cat.cfg.count
            end
            if not fillRings(cat.id=="stadium" or cat.id=="sky") then
                -- If the preference obstructs the complete ring manifest,
                -- restore the original candidate order and solve normally.
                while #ledger>before do table.remove(ledger) end
                while #plan.rings>raisedCount do table.remove(plan.rings) end
                if not fillRings(false) then failure="rings" end
            end
        end
        if not failure then
            for _,p in ipairs(shuffled(rng,cat.pads)) do
                if #plan.pads>=cat.padCount then break end
                if add(ledger,P.foot("pad"..(#plan.pads+1),"pad",p,nil,6,4)) then table.insert(plan.pads,p) end
            end
            if #plan.pads~=cat.padCount then failure="pads" end
        end
        if not failure then
            local far=table.clone(cat.sites)
            table.sort(far,function(a,b) return a.Magnitude>b.Magnitude end)
            for _,p in ipairs(far) do
                if p.Magnitude>=45 and add(ledger,P.foot("capacity","pickup",p,nil,3,2)) then plan.capacity=p; break end
            end
            if not plan.capacity then failure="capacity" end
        end
        if not failure then
            local function site(key,kind,radius,candidates)
                for _,p in ipairs(shuffled(rng,candidates or cat.sites)) do
                    if add(ledger,P.foot(key,kind,p,nil,radius,2)) then return p end
                end
            end
            if ModeRegistry.get(mode).relayVault then plan.relay=site("relay","event",6,cat.relaySites); if not plan.relay then failure="relay" end end
            if ModeRegistry.get(mode).chargeStations then plan.charge=site("charge","event",4.5,cat.chargeSites); if not plan.charge then failure="charge" end end
            if ModeRegistry.get(mode).powerPickups then
                for i=1,3 do local p=site("power"..i,"pickup",3); if not p then failure="power"; break end; table.insert(plan.powerSites,p) end
            end
        end
        if not failure then
            local ok,why=P.check(ledger)
            if ok then return plan,reject end
            failure=why
        end
        reject[failure]=(reject[failure] or 0)+1
    end
    return nil,reject
end
function P.orbFree(plan,pos,elevated)
    if not plan then return true end
    local foot=P.foot("orb","orb",pos-Vector3.new(0,2,0),nil,1.4,0)
    for _,f in ipairs(plan.ledger) do
        -- Start positions and the moving bank path are shared walkable
        -- surfaces. Do not reserve a whole swept path against ordinary orbs;
        -- the current active banking zone is checked by OrbField.
        if f.kind~="spawn" and f.kind~="vault" and f.kind~="landing" and f.kind~="orbNode" and f.kind~="journey" and P.conflict(foot,f) then return false end
    end
    return true
end
return P
