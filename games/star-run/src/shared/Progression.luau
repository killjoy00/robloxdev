-- Next actionable unlock and confirmed ownership changes. No achievement system.
local P={}
function P.recommendUpgrade(profile,Meta)
    local best,bestScore
    for _,u in ipairs(Meta.Hangar) do
        local rank=profile.hangar[u.id] or 0;local price=Meta.price(u.id,rank)
        if price and price<=profile.cores then
            local core=(u.id=="hull" or u.id=="shield" or u.id=="damage" or u.id=="ability_cooldown" or u.id=="fire_rate") and 1.35 or 1
            local score=core/(math.max(1,price)*(1+.45*rank))
            if not bestScore or score>bestScore then best,bestScore=u,score end
        end
    end
    if best then return {title="Upgrade "..best.name,description=best.description.." / "..Meta.price(best.id,profile.hangar[best.id] or 0).." Cores",progress=1,tab="upgrades",group=best.group,id=best.id} end
    return nil
end
-- A short starter route spends the recovery grant on tangible offense and defense.
-- It is optional, never an automatic purchase, and never changes prices or rewards.
function P.starter(profile,Meta)
    if not profile.firstFlightSeen or (profile.stats.finishedRuns or 0)>=3 then return nil end
    for _,id in ipairs({"hull","damage","shield"}) do
        if (profile.hangar[id] or 0)==0 then
            local cost=Meta.price(id,0);local item=Meta.ById[id]
            if cost and profile.cores>=cost then
                return {title="Upgrade "..item.name,description=item.description,cost=cost,progress=1,tab="upgrades",group=item.group,id=id}
            end
        end
    end
    return nil
end
function P.upgradeLocation(Meta,id)
    local u=Meta.ById[id];if not u then return 1,1 end
    local index=0
    for _,item in ipairs(Meta.Hangar) do
        if item.group==u.group then index+=1;if item.id==id then return table.find(Meta.Groups,u.group) or 1,math.ceil(index/3) end end
    end
    return 1,1
end
function P.next(profile,Campaign,Meta)
    if not profile.firstFlightSeen then return {title="First Flight",description="Learn to defend and draft in a real combat run.",progress=0} end
    local starter=P.starter(profile,Meta);if starter then return starter end
    local best=nil
    local function consider(spec,kind,owned)
        if owned then return end
        local progress
        if spec.stat and spec.target then progress=math.clamp((profile.stats[spec.stat] or 0)/spec.target,0,1)
        elseif spec.cost then progress=math.clamp(profile.cores/spec.cost,0,1) end
        if progress and (not best or progress>best.progress) then best={title="Unlock "..spec.name,description=spec.unlock or ("Purchase for "..spec.cost.." Cores"),progress=progress,tab=kind,id=spec.id} end
    end
    for _,id in ipairs(Campaign.ShipOrder) do consider(Campaign.Ships[id],"fleet",Campaign.owned(profile,id)) end
    for _,id in ipairs(Meta.PilotOrder) do consider(Meta.Pilots[id],"pilots",Meta.pilotOwned(profile,id)) end
    if best and best.progress>=.8 then return best end
    return P.recommendUpgrade(profile,Meta) or best or {title="Refine your fleet",description="Try a new ship, signature ability or artifact.",progress=1,tab="fleet"}
end
function P.unlocks(before,after,Campaign,Meta)
    local out={}
    for _,id in ipairs(Campaign.ShipOrder) do if not Campaign.owned(before,id) and Campaign.owned(after,id) then table.insert(out,{kind="SHIP",name=Campaign.Ships[id].name,id=id}) end end
    for _,id in ipairs(Meta.PilotOrder) do if not Meta.pilotOwned(before,id) and Meta.pilotOwned(after,id) then table.insert(out,{kind="PILOT",name=Meta.Pilots[id].name,id=id}) end end
    if not before.firstFlightRewarded and after.firstFlightRewarded then table.insert(out,{kind="RECOVERY",name="First Flight complete",id="firstFlight"}) end
    for _,u in ipairs(Meta.Hangar) do
        local rank=after.hangar[u.id] or 0
        if rank>(before.hangar[u.id] or 0) then table.insert(out,{kind="HANGAR",name=u.name.." R"..rank,id=u.id}) end
    end
    return out
end
return P
