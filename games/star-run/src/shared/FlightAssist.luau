-- Pure decision helper. Never change offers, spend rerolls or consume RNG.
local Assist={}
local Run=if script then require(script.Parent.Run) else require("./Run")
local P=Run.Passives
local basics={damage=true,rate=true,hull=true,shield=true,regen=true,armor=true,
    autoloader=true,munitions=true,coolant=true,targeting=true,amplifier=true,repair_bots=true}

function Assist.pick(r,enabled)
    if enabled~=true or r.phase~="draft" or r.firstFlight or r.dailyDay or r.convoy or
        r.mode~="campaign" or not r.parityProgression or r.level<5 or r.curatedOffer or
        (r.routePicks or 0)>0 or #r.offers==0 or r.hull<r.maxHull*.5 then return nil end
    local best,score=nil,-1
    for _,id in ipairs(r.offers) do
        if r.banished[id] then return nil end
        if id=="repair" then
            if #r.offers>1 and (r.hull<r.maxHull or r.shield<r.maxShield) then return nil end
            if not best then best=id end
        else
            local before=r.ranks[id] or 0
            if not basics[id] or (not P.Specs[id] and before==0) then return nil end
            local after=P.Specs[id] and P.nextRank(r,P.Specs[id]) or before+1
            if P.crossed(before,after,5) or P.crossed(before,after,10) then return nil end
            -- Check actual link and engine transitions, including world one
            -- where the normal recommendation system is deliberately quiet.
            for _,link in ipairs(Run.Build.Links) do
                if before==0 and table.find(link.requires,id) then
                    for _,other in ipairs(link.requires) do
                        if other~=id and Run.Engines.rank(r,other)>0 then return nil end
                    end
                end
            end
            local preview=table.clone(r)
            preview.ranks=table.clone(r.ranks)
            preview.ranks[id]=after
            for _,engine in ipairs(Run.Engines.Order) do
                if Run.Engines.tier(preview,engine)>Run.Engines.tier(r,engine) then return nil end
            end
            if Run.Drafts.relevance(r,id,Run.Build,Run.Abilities,P,Run.Engines)>0 then return nil end
            -- Prefer reinforcing a stat the player already picked, then offer order.
            if before>score then best=id;score=before end
        end
    end
    return best
end

-- Only call when the server just generated a hand. Manual hands, restored
-- checkpoints and player rerolls are never revisited by a background timer.
function Assist.apply(r,enabled)
    local count=0
    for _=1,8 do
        local id=Assist.pick(r,enabled)
        if not id or not Run.choose(r,id) then break end
        count+=1
        r.autoLast=id
        r.autoCount=(r.autoCount or 0)+1
    end
    return count
end

function Assist.lesson(r)
    if not r.firstFlight or r.phase~="combat" or r.beam>0 then return nil end
    local t=r.worldT
    if t<5 then return "Auto-pilot flies and fires for you" end
    if t<10 then return "Your job: time abilities and pick upgrades" end
    if t<15.5 then return "Sniper ahead · save Aegis for the beam" end
    if t>=27 and t<30 then return "Your turn · wait for the beam warning" end
end
return Assist
