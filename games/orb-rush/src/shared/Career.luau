-- Cosmetic-only progression, derived from authoritative career totals.
-- No level, title, trail or milestone changes competitive rules.
local Career={}
Career.Trails={
    {id="classic",name="Classic",level=1,rgb={53,232,255},style="orbit"},
    {id="ember",name="Ember",level=2,rgb={255,126,64},style="comet"},
    {id="aurora",name="Aurora",level=3,rgb={130,255,180},style="orbit"},
    {id="nova",name="Nova",level=5,rgb={192,106,255},style="comet"},
    {id="royal",name="Royal",level=8,rgb={255,205,70},style="orbit"},
    {id="prism",name="Prism",level=12,rgb={167,209,255},style="prism"},
    {id="electric",name="Electric Blue",level=7,rgb={84,152,255},style="comet"},
    {id="sunburst",name="Sunburst",level=10,rgb={255,211,110},style="orbit"},
    {id="winter",name="Winterlight",season="winter",rgb={180,236,255},style="comet"},
    {id="bloom",name="Bloom",season="bloom",rgb={255,148,213},style="orbit"},
    {id="solar",name="Solar Flare",season="solar",rgb={255,177,71},style="comet"},
    {id="neon",name="Neon Nights",season="neon",rgb={255,82,213},style="prism"},
}
Career.Titles={
    {id="rookie",name="Rookie",level=1},
    {id="runner",name="Orb Runner",level=2},
    {id="collector",name="Collector",level=3},
    {id="ace",name="Arena Ace",level=5},
    {id="champion",name="Rush Champion",level=8},
    {id="legend",name="Orb Legend",level=12},
    {id="navigator",name="Vault Navigator",level=7},
    {id="master",name="Rush Master",level=10},
    {id="arcade",name="Arcade Complete",collection="essentials"},
    {id="solar_master",name="Solar Master",collection="solar"},
    {id="legend_master",name="Collection Legend",collection="legend"},
    {id="season_master",name="Four Seasons",collection="seasonal"},
}
Career.Celebrations={
    {id="burst",name="Starburst",level=1},
    {id="rings",name="Victory Rings",level=3},
    {id="comet",name="Comet Shower",level=5},
    {id="prism",name="Prism Finale",level=8},
    {id="supernova",name="Supernova",level=10},
    {id="fireworks",name="Firework Salute",level=6},
    {id="crown",name="Champion Crown",level=9},
}
Career.Deposits={
    {id="pulse",name="Classic Pulse",level=1,rgb={255,205,72}},
    {id="shockwave",name="Shockwave",level=3,rgb={64,227,255}},
    {id="prism",name="Prism Cascade",level=5,rgb={200,133,255}},
    {id="firework",name="Solar Firework",level=8,rgb={255,150,76}},
    {id="crown",name="Royal Seal",level=10,rgb={255,211,94}},
}
Career.Auras={
    {id="none",name="No aura",level=1},
    {id="pulse",name="Cyan Pulse",level=4,rgb={83,231,255},style="pulse"},
    {id="halo",name="Solar Halo",level=6,rgb={255,211,95},style="halo"},
    {id="stars",name="Nebula Stars",level=10,rgb={199,128,255},style="stars"},
    {id="spectrum",name="Spectrum",level=14,rgb={165,228,255},style="spectrum"},
}
-- New wearable armor kits augment the player's avatar; no hitbox, speed or score changes.
Career.Outfits={
    {id="original",name="Original avatar",level=1,rgb={53,232,255},style="original"},
    {id="circuit",name="Circuit Runner",level=2,rgb={53,232,255},style="armor"},
    {id="glacier",name="Glacier Runner",level=4,rgb={173,227,255},style="armor"},
    {id="ember_kit",name="Ember Runner",level=6,rgb={255,126,64},style="armor"},
    {id="neon_racer",name="Neon Racer",premium=true,rgb={96,244,255},style="armor",rarity="Epic"},
    {id="solar_guard",name="Solar Guard",premium=true,rgb={255,196,65},style="armor",rarity="Epic"},
    {id="void_knight",name="Void Knight",premium=true,rgb={190,103,255},style="armor",rarity="Legendary"},
}
table.insert(Career.Trails,{id="neon_comet",name="Neon Comet",premium=true,rgb={96,244,255},style="comet",rarity="Epic"})
table.insert(Career.Trails,{id="void_ribbon",name="Void Ribbon",premium=true,rgb={188,93,255},style="prism",rarity="Legendary"})
-- Only from inviting a friend, or being invited (docs/invite-reward.md). Never sold.
table.insert(Career.Trails,{id="duo",name="Duo Comet",referral=true,rgb={64,232,255},rgb2={255,205,70},style="comet",rarity="Epic"})
table.insert(Career.Deposits,{id="plasma",name="Plasma Surge",premium=true,rgb={72,220,255},rarity="Epic"})
table.insert(Career.Auras,{id="solar_crown",name="Solar Crown",premium=true,rgb={255,196,65},style="halo",rarity="Epic"})
table.insert(Career.Celebrations,{id="galaxy",name="Galaxy Finale",premium=true,rgb={188,93,255},rarity="Legendary"})
-- Permanent one-time passes provisioned in Orb Rush universe 10780662936.
-- Configured prices below are reference metadata, not player-facing prices.
-- Sales remain off until the updated experience is released and accepted.
-- The client reads current sale status and personalized price from Roblox.
Career.Offers={
    {id="neon_racer",name="Neon Racer",price=79,passId=2123912684,items={{"outfit","neon_racer"}}},
    {id="solar_guard",name="Solar Guard",price=99,passId=2123808844,items={{"outfit","solar_guard"}}},
    {id="void_knight",name="Void Knight",price=129,passId=2126344355,items={{"outfit","void_knight"}}},
    {id="neon_comet",name="Neon Comet",price=49,passId=2125139229,items={{"trail","neon_comet"}}},
    {id="void_ribbon",name="Void Ribbon",price=79,passId=2125133230,items={{"trail","void_ribbon"}}},
    {id="plasma",name="Plasma Surge",price=69,passId=2124086295,items={{"deposit","plasma"}}},
    {id="solar_crown",name="Solar Crown",price=69,passId=2124995260,items={{"aura","solar_crown"}}},
    {id="galaxy",name="Galaxy Finale",price=99,passId=2124074471,items={{"celebration","galaxy"}}},
    {id="starter_bundle",name="Neon Starter",price=129,passId=2126322363,bundle=true,items={{"outfit","neon_racer"},{"trail","neon_comet"},{"deposit","plasma"}}},
    {id="solar_bundle",name="Solar Collection",price=139,passId=2124028579,bundle=true,items={{"outfit","solar_guard"},{"aura","solar_crown"}}},
    {id="void_bundle",name="Void Legend",price=219,passId=2126314359,bundle=true,items={{"outfit","void_knight"},{"trail","void_ribbon"},{"celebration","galaxy"}}},
}
Career.Slots={"outfit","trail","aura","deposit","celebration","title"}
function Career.offer(id)
    for _,offer in ipairs(Career.Offers) do if offer.id==id then return offer end end
end
function Career.ownsPremium(access,slot,id)
    if type(access)~="table" then return false end
    for _,offer in ipairs(Career.Offers) do
        if access[offer.id]==true then
            for _,entry in ipairs(offer.items) do if entry[1]==slot and entry[2]==id then return true end end
        end
    end
    return false
end
function Career.offerFor(slot,id)
    for _,offer in ipairs(Career.Offers) do
        if not offer.bundle and offer.items[1][1]==slot and offer.items[1][2]==id then return offer end
    end
end
function Career.offerOwned(p,offer)
    for _,entry in ipairs(offer.items) do if not Career.ownsPremium(p.premium,entry[1],entry[2]) then return false end end
    return true
end
function Career.featured(epoch)
    -- Rotating discovery, not scarcity: all configured offers remain available.
    local start=math.floor(epoch/604800)%8
    local result={Career.Offers[9]}
    for i=1,4 do table.insert(result,Career.Offers[(start+i-1)%8+1]) end
    return result
end
function Career.rarity(item)
    if item.rarity then return item.rarity end
    if item.season or item.collection then return "Seasonal" end
    if (item.level or 1)>=10 then return "Legendary" end
    if (item.level or 1)>=6 then return "Epic" end
    if (item.level or 1)>=3 then return "Rare" end
    return "Common"
end
-- Entitlements are server runtime data, not persisted in the career profile.
-- Remember a desired premium cosmetic, but only apply it while verified.
function Career.withAccess(raw,access)
    local p=table.clone(raw); p.premium=table.clone(access or {})
    for slot,id in pairs(raw.premiumSelection or {}) do
        if Career.ownsPremium(p.premium,slot,id) and Career.item(slot,id) then p[slot]=id end
    end
    return p
end
Career.Collections={
    {id="essentials",name="Arcade Essentials",reward="Arcade Complete",items={{"trail","ember"},{"trail","aurora"},{"title","collector"},{"celebration","rings"}}},
    {id="solar",name="Solar Collection",reward="Solar Master",items={{"trail","sunburst"},{"aura","halo"},{"celebration","supernova"},{"title","master"}}},
    {id="legend",name="Legend Collection",reward="Collection Legend",items={{"trail","prism"},{"aura","spectrum"},{"title","legend"},{"celebration","prism"}}},
    {id="seasonal",name="Four Seasons",reward="Four Seasons",items={{"trail","winter"},{"trail","bloom"},{"trail","solar"},{"trail","neon"}}},
}
Career.Seasons={
    {id="winter",name="Winterlight",event="WINTERLIGHT RELAY",goal=500},
    {id="bloom",name="Bloom Festival",event="BLOOM RELAY",goal=500},
    {id="solar",name="Solar Festival",event="SOLAR RELAY",goal=500},
    {id="neon",name="Neon Nights",event="NEON NIGHTS RELAY",goal=500},
}
Career.Milestones={
    {id="debut",name="First Rush",field="rounds",goal=1,desc="Complete a match"},
    {id="firstwin",name="First Victory",field="wins",goal=1,desc="Win a match"},
    {id="fullhaul",name="Full Haul",field="largest",goal=12,desc="Bank a full load"},
    {id="orbs100",name="Orb Hunter",field="orbs",goal=100,desc="Collect 100 orbs"},
    {id="points1000",name="Bank Master",field="points",goal=1000,desc="Bank 1,000 points"},
    {id="rounds25",name="Arena Regular",field="rounds",goal=25,desc="Complete 25 matches"},
    {id="wins10",name="Tenfold Champion",field="wins",goal=10,desc="Win 10 matches"},
    {id="deposits100",name="Vault Runner",field="deposits",goal=100,desc="Make 100 deposits"},
}
Career.Daily={
    {id="daily_matches",name="Daily Rush",field="rounds",goal=2,xp=75},
    {id="daily_bank",name="Daily Vault",field="points",goal=150,xp=100},
    {id="daily_orbs",name="Daily Collector",field="orbs",goal=35,xp=75},
}
Career.Weekly={
    {id="weekly_matches",name="Weekly Rush",field="rounds",goal=12,xp=300},
    {id="weekly_bank",name="Weekly Vault",field="points",goal=1500,xp=350},
    {id="weekly_deposits",name="Weekly Banker",field="deposits",goal=65,xp=250},
}
local function count(v)
    return type(v)=="number" and v==v and v>=0 and v<math.huge and math.min(1e9,math.floor(v)) or 0
end
function Career.xp(p)
    return count(p.rounds)*50+count(p.points)+count(p.wins)*100+count(p.challengeXP)
end
function Career.progress(p)
    local xp=Career.xp(p)
    -- Cumulative threshold for level L: 150*(L-1)*L.
    local level=math.max(1,math.floor((1+math.sqrt(1+4*xp/150))/2))
    local start=150*(level-1)*level
    local nextXP=150*level*(level+1)
    return {xp=xp,level=level,start=start,nextXP=nextXP,into=xp-start,needed=nextXP-start}
end
function Career.catalog(slot)
    if slot=="outfit" then return Career.Outfits end
    if slot=="trail" then return Career.Trails end
    if slot=="title" then return Career.Titles end
    if slot=="celebration" then return Career.Celebrations end
    if slot=="aura" then return Career.Auras end
    if slot=="deposit" then return Career.Deposits end
    return nil
end
function Career.item(slot,id)
    local catalog=Career.catalog(slot)
    if catalog then for _,item in ipairs(catalog) do if item.id==id then return item end end end
    return nil
end
function Career.canEquip(p,slot,id)
    local item=Career.item(slot,id)
    if not item then return false end
    if item.premium then return Career.ownsPremium(p.premium,slot,id) end
    if item.referral then return p.duo==true end
    if item.season then return type(p.earned)=="table" and p.earned[item.season]==true end
    if item.collection then
        for _,set in ipairs(Career.Collections) do
            if set.id==item.collection then
                for _,required in ipairs(set.items) do if not Career.canEquip(p,required[1],required[2]) then return false end end
                return true
            end
        end
        return false
    end
    return Career.progress(p).level>=item.level
end
function Career.collectionRows(p)
    local rows={}
    for _,set in ipairs(Career.Collections) do
        local n=0; for _,required in ipairs(set.items) do if Career.canEquip(p,required[1],required[2]) then n+=1 end end
        table.insert(rows,{id=set.id,name=set.name,reward=set.reward,value=n,goal=#set.items,done=n==#set.items})
    end
    return rows
end
function Career.equipped(p,slot)
    local catalog=Career.catalog(slot)
    if not catalog then return nil end
    local id=p[slot]
    return Career.canEquip(p,slot,id) and id or catalog[1].id
end
function Career.milestones(p)
    local rows={}
    for _,m in ipairs(Career.Milestones) do
        local value=math.min(m.goal,count(p[m.field]))
        table.insert(rows,{id=m.id,name=m.name,desc=m.desc,value=value,goal=m.goal,done=value>=m.goal})
    end
    return rows
end
-- Day keys are UTC; week keys reset Monday UTC. No client-controlled timestamps.
function Career.periods(unix)
    local day=math.floor(unix/86400)
    return day,math.floor((day+3)/7)
end
function Career.challengeRows(p,kind,key)
    local catalog=kind=="daily" and Career.Daily or Career.Weekly
    local bucket=type(p[kind])=="table" and p[kind][tostring(key)] or nil
    bucket=type(bucket)=="table" and bucket or {}
    local rows={}
    for _,m in ipairs(catalog) do
        local value=math.min(m.goal,count(bucket[m.field]))
        table.insert(rows,{id=m.id,name=m.name,value=value,goal=m.goal,xp=m.xp,done=value>=m.goal})
    end
    return rows
end
function Career.recordChallenges(p,kind,key,score,late)
    if type(key)~="number" or key~=math.floor(key) or key<0 then return 0 end
    local catalog=kind=="daily" and Career.Daily or Career.Weekly
    local buckets=p[kind]
    local k=tostring(key)
    local newest=key
    for id in pairs(buckets) do newest=math.max(newest,tonumber(id) or key) end
    -- Retain the newest 3 periods for delayed, previously unsettled receipts.
    if key<newest-2 then return 0 end
    local b=buckets[k] or {rounds=0,points=0,orbs=0,deposits=0}
    local previous=table.clone(b)
    if not late then b.rounds=count(b.rounds)+1 end
    b.points=count(b.points)+count(score.bank)
    b.orbs=count(b.orbs)+count(score.collected); b.deposits=count(b.deposits)+count(score.deposits)
    buckets[k]=b
    for id in pairs(buckets) do if (tonumber(id) or -1)<newest-2 then buckets[id]=nil end end
    local xp=0
    for _,m in ipairs(catalog) do
        if count(previous[m.field])<m.goal and count(b[m.field])>=m.goal then xp+=m.xp end
    end
    return xp
end
function Career.seasonFor(year,month)
    local q=math.clamp(math.floor((month-1)/3),0,3)
    return year*4+q,Career.Seasons[q+1]
end
function Career.season(unix)
    local t=os.date("!*t",unix)
    return Career.seasonFor(t.year,t.month)
end
function Career.seasonStatus(p,index)
    local theme=Career.Seasons[index%4+1]
    local n=type(p.seasonPoints)=="table" and count(p.seasonPoints[tostring(index)]) or 0
    return {name=theme.name,id=theme.id,event=theme.event,value=math.min(n,theme.goal),goal=theme.goal,done=type(p.earned)=="table" and p.earned[theme.id]==true}
end
function Career.recordSeason(p,index,score)
    if type(index)~="number" or index~=math.floor(index) or index<0 then return end
    local newest=index
    for k in pairs(p.seasonPoints) do newest=math.max(newest,tonumber(k) or index) end
    if index<newest-1 then return end
    local k=tostring(index)
    p.seasonPoints[k]=count(p.seasonPoints[k])+count(score.bank)
    local theme=Career.Seasons[index%4+1]
    if p.seasonPoints[k]>=theme.goal then p.earned[theme.id]=true end
    for key in pairs(p.seasonPoints) do if (tonumber(key) or -1)<newest-1 then p.seasonPoints[key]=nil end end
end
function Career.unlockedBetween(before,after)
    local a,b=Career.progress(before).level,Career.progress(after).level
    local result={}
    for _,slot in ipairs(Career.Slots) do
        for _,item in ipairs(Career.catalog(slot)) do
            if ((item.season or item.collection) and Career.canEquip(after,slot,item.id) and not Career.canEquip(before,slot,item.id)) or (item.level and item.level>a and item.level<=b) then table.insert(result,item.name.." "..slot) end
        end
    end
    return result
end
return Career
