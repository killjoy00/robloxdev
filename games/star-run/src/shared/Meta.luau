-- Catalog copied from StarRun/scripts/catalog.gd; two unlocks adapted
-- until rivals and Daily exist. Prices use the source's compounded increases.
local Meta={}
Meta.Groups={"Hull","Weapons","Abilities","Tactics","Salvage"}
Meta.Hangar={
    {id="hull",name="Hull plating",group="Hull",description="+12 starting hull per rank.",max=15,tier_from=7,tier_step=4,tier_scale=10,cost=5,step=0},
    {id="shield",name="Shield capacitor",group="Hull",description="+10 starting shield per rank.",max=15,tier_from=7,tier_step=4,tier_scale=10,cost=5,step=2},
    {id="armor",name="Ceramic mesh",group="Hull",description="Small bullets do 0.12 less damage per rank.",max=6,tier_from=4,tier_step=6,tier_scale=10,cost=6,step=2},
    {id="regen",name="Shield lab",group="Hull",description="Shield recharges faster: +0.25 per second at rank 1, then +0.30 per rank.",max=10,tier_from=6,tier_step=4,tier_scale=10,cost=5,step=0},
    {id="repair",name="Maintenance bots",group="Hull",description="Slowly repair hull: 0.15 per second at rank 1, then +0.20 per rank.",max=8,tier_from=4,tier_step=5,tier_scale=10,cost=8,step=3},
    {id="damage",name="Munitions lab",group="Weapons",description="Guns do 10% more damage per rank.",max=12,tier_from=5,tier_step=6,tier_scale=10,cost=5,step=0},
    {id="fire_rate",name="Feed accelerator",group="Weapons",description="Guns fire 6% faster per rank.",max=10,tier_from=5,tier_step=6,tier_scale=10,cost=7,step=2},
    {id="guidance",name="Guidance array",group="Weapons",description="Pulse aims wider and curves more toward enemies.",max=4,cost=6,step=2},
    {id="pulse_start",name="Pulse precharge",group="Weapons",description="Start every run with Pulse at rank 2.",max=1,cost=15,step=0},
    {id="seeker_start",name="Loaded pods",group="Weapons",description="Start every run with Seeker at rank 2.",max=1,cost=15,step=0},
    {id="ability_cooldown",name="Reactor cooling",group="Abilities",description="Ability cooldowns are 4% shorter per rank.",max=10,tier_from=6,tier_step=5,tier_scale=10,cost=7,step=3},
    {id="ability_power",name="Flux amplifier",group="Abilities",description="Abilities do 8% more damage, healing and duration per rank.",max=10,tier_from=5,tier_step=5,tier_scale=10,cost=7,step=3},
    {id="reserve_shield",name="Cast capacitor",group="Abilities",description="Get 5 shield every time you use an ability.",max=3,cost=10,step=4},
    {id="emergency",name="Emergency field",group="Abilities",description="Once per run, become immune for 1.5 seconds when your hull gets low. +0.5 seconds at rank 2.",max=2,cost=12,step=8},
    {id="extra_card",name="Extra choice",group="Tactics",description="Pick from 4 upgrades instead of 3.",max=1,cost=15,step=0},
    {id="rerolls",name="Rerolls",group="Tactics",description="1 reroll per rank for the whole run. A reroll swaps the upgrade choices for new ones.",max=6,cost=5,step=2},
    {id="banishes",name="Removes",group="Tactics",description="Take an upgrade out of this run so it never shows up. 1 per rank.",max=3,cost=7,step=3},
    {id="skips",name="Skips",group="Tactics",description="Skip an upgrade pick and repair 12 hull. 1 per rank.",max=3,cost=5,step=2},
    {id="xp",name="Data harvester",group="Salvage",description="5% more XP from kills per rank.",max=8,tier_from=5,tier_step=4,tier_scale=10,cost=6,step=2},
    {id="cores",name="Salvage rig",group="Salvage",description="8% more Cores after every run per rank.",max=5,cost=6,step=2},
    {id="stipend",name="Recovery contract",group="Salvage",description="Every run pays at least 2 more Cores per rank.",max=3,cost=8,step=3},
    {id="bounty",name="Harvester bounty",group="Salvage",description="5 more Cores per rank for beating a boss.",max=3,cost=8,step=4},
    {id="beam_plating",name="Ablative panels",group="Hull",description="Beams, missiles and mines do 3% less damage per rank.",max=4,cost=12,step=5},
    {id="shield_restart",name="Restart circuit",group="Hull",description="A broken shield starts recharging 0.2 seconds sooner per rank.",max=4,cost=12,step=5},
    {id="hazard_seals",name="Sealed systems",group="Hull",description="Status effects are 5% shorter per rank.",max=4,cost=14,step=5},
    {id="warp_repairs",name="Docking crew",group="Hull",description="Repair 4% more hull between worlds per rank.",max=3,cost=14,step=7},
    {id="arc_start",name="Charged coil",group="Weapons",description="Start every run with 1 extra Arc rank.",max=1,cost=35,step=0},
    {id="lance_start",name="Lance mount",group="Weapons",description="Start every run with Lance at rank 1.",max=1,cost=40,step=0},
    {id="boss_damage",name="Siege targeting",group="Weapons",description="Guns do 3% more damage to bosses per rank.",max=10,tier_from=6,tier_step=6,tier_scale=10,cost=14,step=6},
    {id="ordnance_damage",name="Warhead tooling",group="Weapons",description="Seekers do 5% more damage per rank.",max=4,cost=12,step=5},
    {id="signature_rank",name="Pilot drills",group="Abilities",description="Your ship's starting ability gets 1 extra rank.",max=2,cost=16,step=10},
    {id="cast_repair",name="Field patch kit",group="Abilities",description="Each ability use repairs 1 hull per rank.",max=3,cost=18,step=8},
    {id="opening_charge",name="Hot start",group="Abilities",description="The first use of each ability in a world recharges 10% faster per rank.",max=3,cost=18,step=8},
    {id="reroll_focus",name="Focused rerolls",group="Tactics",description="Rerolls always include an upgrade you already have, if one is left.",max=1,cost=35,step=0},
    {id="banish_relay",name="Remove refill",group="Tactics",description="Get 1 Remove back per rank at each new world.",max=2,cost=20,step=12},
    {id="skip_patch",name="Repair stores",group="Tactics",description="Skipping an upgrade pick repairs 6 more hull per rank.",max=3,cost=8,step=4},
    {id="module_salvage",name="Component salvage",group="Salvage",description="Each boss part you destroy pays 1 more Core per rank.",max=3,cost=18,step=8},
    {id="clean_clear",name="Clean contract",group="Salvage",description="Beat a world with more than 60% hull for 3 more Cores per rank.",max=3,cost=18,step=8},
    {id="module_breaker",name="Breach sensors",group="Weapons",description="Do 6% more damage to boss parts per rank. Not the boss core.",max=3,cost=18,step=8},
    {id="point_defense",name="Point defense",group="Hull",description="Boss bullets and missiles do 5% less damage per rank. Not beams.",max=3,cost=16,step=7},
    {id="second_wind",scale=5,name="Second wind",group="Hull",description="Once per run, survive a killing blow with 25% hull. +15% hull per extra rank.",max=3,cost=45,step=30},
    {id="pulse_tuning",scale=5,name="Pulse tuning",group="Weapons",description="Pulse does 5% more damage per rank.",max=5,cost=14,step=6},
    {id="arc_tuning",scale=5,name="Coil tuning",group="Weapons",description="Arc does 5% more damage per rank.",max=5,cost=14,step=6},
    {id="lance_tuning",scale=5,name="Lens tuning",group="Weapons",description="Lance does 5% more damage per rank.",max=5,cost=14,step=6},
}
Meta.ById={}
for _,spec in ipairs(Meta.Hangar) do Meta.ById[spec.id]=spec end
Meta.PilotOrder={"rookie","ace","engineer","hunter","scavenger","tactician","daredevil"}
Meta.Pilots={
    rookie={id="rookie",name="Vale · Flight leader",cost=0,description="No special bonus.",trait="BALANCED"},
    ace={id="ace",name="Vega · Ace",cost=25,description="+25% Pulse damage and better aim. 3 quick kills fire a bonus volley.",trait="AIM",stat="totalKills",target=1000,unlock="Destroy 1,000 enemies in total"},
    engineer={id="engineer",name="Patch · Engineer",cost=35,description="+20 shield and faster shield recharge. Drops a turret when your shield breaks or between waves.",trait="SHIELDS",stat="finishedRuns",target=5,unlock="Finish five runs"},
    hunter={id="hunter",name="Orion · Hunter",cost=45,description="+30% Seeker damage and faster lock-on. Marks a target for all your guns.",trait="MISSILES",stat="maxWorld",target=2,unlock="Defeat a rival captain (prior World 2 unlocks retained)"},
    scavenger={id="scavenger",name="Scrap · Salvager",cost=60,description="+25% XP and +15% Cores. Every 12 kills sends out a damaging shockwave.",trait="LOOT",stat="dailyDays",target=3,unlock="Finish Daily challenges on three UTC days"},
    tactician={id="tactician",name="Nyx · Tactician",cost=75,description="Abilities recharge 15% faster. One extra reroll. Once per world, an ability used just before a hit fires back.",trait="ABILITIES",stat="maxBeamsCancelled",target=5,unlock="Interrupt five beams in one run"},
    daredevil={id="daredevil",name="Kade · Daredevil",cost=90,buy_only=true,description="Below half hull: +25% gun damage and abilities recharge 20% faster.",trait="RISK",purchase=true,unlock="Purchase for 90 Cores"},
}
function Meta.defaults()
    local out={}
    for _,spec in ipairs(Meta.Hangar) do out[spec.id]=0 end
    return out
end
function Meta.cleanRanks(input)
    local out=Meta.defaults()
    if type(input)~="table" then return out end
    for _,spec in ipairs(Meta.Hangar) do
        local n=input[spec.id]
        if type(n)=="number" and n==n then out[spec.id]=math.clamp(math.floor(n),0,spec.max) end
    end
    return out
end
function Meta.price(id,rank)
    local spec=Meta.ById[id]
    if not spec or type(rank)~="number" or rank%1~=0 or rank<0 or rank>=spec.max then return nil end
    local base=spec.cost+spec.step*rank
    if spec.tier_from and rank>=spec.tier_from then base=(base+spec.tier_step*(rank-spec.tier_from+1))*(spec.tier_scale or 1) end
    base*=spec.scale or 1
    return math.ceil(math.ceil(base*115/100)*110/100)
end
function Meta.pilotOwned(profile,id)
    local spec=Meta.Pilots[id]
    if not spec then return false end
    if id=="rookie" then return true end
    if spec.purchase then return profile.purchasedPilots and profile.purchasedPilots[id]==true end
    if id=="scavenger" then return profile.legacyScavenger==true or (profile.dailyDays or 0)>=3 or (profile.legacyScavenger==nil and (profile.stats and profile.stats.clearedRuns or 0)>=3) end
    if id=="hunter" and profile.stats and (profile.stats.rivalsDefeated or 0)>0 then return true end
    return (profile.stats and profile.stats[spec.stat] or 0)>=spec.target
end
return Meta
