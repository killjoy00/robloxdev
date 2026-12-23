-- Build-aware draft policy, shared by simulation and UI.
local D={}
local function ranks(s) return s.ranks or s.systemRanks or {} end
local function rank(s,id)
    return math.max(ranks(s)[id] or 0,s.abilityRanks[id] or 0,s.weaponRanks[id] or 0,s.consumedRanks[id] or 0)
end
function D.nextRank(s,id,Build,Catalog,Passives)
    if Catalog.ById[id] or Build.Weapons[id] then
        local r=rank(s,id)
        return r==0 and 1 or math.min(10,r+3)
    elseif Passives.Specs[id] then return Passives.nextRank(s,Passives.Specs[id]) end
    return rank(s,id)+1
end
local function declined(s,id) return s.fusionDeclined and s.fusionDeclined[id] end
function D.swapTargets(s,id,Catalog)
    local result={}
    if not s.parityProgression or (s.world<2 and s.mode~="endless") or s.artifactId=="drone_armada" or #s.slots~=4 or not Catalog.ById[id] or Catalog.Fusions[id] or s.abilityRanks[id] or (s.consumed and s.consumed[id]) or (s.consumedRanks[id] or 0)>0 then return result end
    local partners={}
    for _,fid in ipairs(Catalog.FusionOrder) do
        local f=Catalog.Fusions[fid]
        if not declined(s,fid) and not (s.banished and s.banished[fid]) and table.find(f.parts,id) then
            for _,part in ipairs(f.parts) do
                if part~=id and table.find(s.slots,part) and (s.abilityRanks[part] or 0)>=3 then partners[part]=true end
            end
        end
    end
    if not next(partners) then return result end
    for _,slot in ipairs(s.slots) do
        if not partners[slot] and not Catalog.Fusions[slot] then table.insert(result,slot) end
    end
    return result
end
function D.fusionOptions(s,id,Catalog)
    local names={}
    for _,fid in ipairs(Catalog.FusionOrder) do
        local f=Catalog.Fusions[fid]
        if not declined(s,fid) and not (s.banished and s.banished[fid]) and table.find(f.parts,id) then
            local part=f.parts[1]==id and f.parts[2] or f.parts[1]
            if table.find(s.slots,part) and (s.abilityRanks[part] or 0)>=3 then
                table.insert(names,f.name)
            end
        end
    end
    return names
end
local function progress(s,spec,tier,rankAfter)
    local thresholds=tier==3 and {8,5,5} or {5,2,2}
    local a=rankAfter(spec.primary); local b=rankAfter(spec.secondary); local c=0
    if spec.thirdAny then
        for _,id in ipairs(spec.thirdAny) do c=math.max(c,rankAfter(id)) end
    else c=rankAfter(spec.third) end
    return (a>=thresholds[1] and 1 or 0)+(b>=thresholds[2] and 1 or 0)+(c>=thresholds[3] and 1 or 0)
end
function D.relevance(s,id,Build,Catalog,Passives,Engines)
    if not s.parityProgression or (s.world<2 and s.mode~="endless") then return 0,nil end
    local score,hint=0,nil
    local nextRank=D.nextRank(s,id,Build,Catalog,Passives)
    local function consider(n,label)
        if n>score then score=n; hint=label or hint end
    end
    if Catalog.Fusions[id] and not s.abilityRanks[id] and not declined(s,id) then consider(25,"Combines two abilities and frees a slot") end
    if Catalog.ById[id] and not Catalog.Fusions[id] and s.artifactId~="drone_armada" then
        local options=D.fusionOptions(s,id,Catalog)
        if #options>0 and (s.abilityRanks[id] or 0)<5 then
            local prefix=nextRank>=5 and "Can fuse into " or "Leads to "
            consider(nextRank>=5 and 23 or 17,prefix..table.concat(options," or "))
        end
        if #D.swapTargets(s,id,Catalog)>0 then consider(20,"Swap one out to work toward "..table.concat(options," or ")) end
    end
    if s.artifactId~="drone_armada" then
        for _,engine in ipairs(Engines.Order) do
            local spec=Engines.Specs[engine]
            local t=Engines.tier(s,engine)
            if t<3 and rank(s,spec.primary)+rank(s,spec.secondary)>=2 and (id==spec.primary or id==spec.secondary or id==spec.third or (spec.thirdAny and table.find(spec.thirdAny,id))) then
                local target=t==2 and 3 or 2
                local before=progress(s,spec,target,function(key) return rank(s,key) end)
                local after=progress(s,spec,target,function(key) return key==id and nextRank or rank(s,key) end)
                if after>before then consider(after==3 and 22 or 8+before*3,(after==3 and "Completes " or "Part of ")..spec.name..(after==3 and (" tier "..target) or (" ("..after.."/3)")))
                elseif rank(s,id)>0 then consider(3,"Part of "..spec.name) end
            end
        end
    end
    for _,spec in ipairs(Build.Links) do
        if table.find(spec.requires,id) and rank(s,id)==0 then
            local ready=true
            for _,other in ipairs(spec.requires) do if other~=id and rank(s,other)<=0 then ready=false end end
            if ready then consider(7,"Completes "..spec.name) end
        end
    end
    if Catalog.ById[id] and not Catalog.Fusions[id] and not s.abilityRanks[id] then
        local sources=Build.sources(s,Catalog)
        local before=Build.synergies(s,Catalog)
        for _,spec in ipairs(Build.Synergies) do
            if not before[spec.id] then
                for _,a in ipairs(spec.first) do
                    for _,b in ipairs(spec.second) do
                        if a~=b and ((a==id and sources[b]) or (b==id and sources[a])) then consider(5,"Completes "..spec.name) end
                    end
                end
            end
        end
    end
    if Build.Weapons[id] and rank(s,id)>0 and rank(s,id)<5 and nextRank>=5 then consider(12,hint or "Unlocks an evolution") end
    return score,hint
end
function D.curate(s,hand,pool,Build,Catalog,Passives,Engines,random)
    if not s.parityProgression or (s.world<2 and s.mode~="endless") or s.level%3==0 or #hand<2 then return nil end
    local best,ties=0,{}
    for _,id in ipairs(pool) do
        if not table.find(hand,id) then
            local score=D.relevance(s,id,Build,Catalog,Passives,Engines)
            if score>best then best=score; ties={id}
            elseif score>0 and score==best then table.insert(ties,id) end
        end
    end
    if best==0 then return nil end
    for _,id in ipairs(hand) do
        if D.relevance(s,id,Build,Catalog,Passives,Engines)>=best then return nil end
    end
    -- Preserve the first independent option, recovery and the bonus 4th slot.
    for i=2,math.min(3,#hand) do
        if hand[i]~="repair" and not (Catalog.Fusions[hand[i]] and not s.abilityRanks[hand[i]]) then
            local id=ties[math.floor(random()*#ties)+1]; hand[i]=id; return id
        end
    end
    return nil
end
return D
