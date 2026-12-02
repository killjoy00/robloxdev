-- Original Star/Run recipe IDs; numeric effects adapted to Roblox.
local Build={}
Build.WeaponOrder={"pulse","seeker","arc","lance"}
Build.Weapons={
    pulse={id="pulse",name="Pulse cannon",description="Rapid automatic pulse fire. Extra barrels at ranks 5 and 10.",weapon=true,max=10},
    seeker={id="seeker",name="Seeker pods",description="Homing missiles prioritize a charging boss. Extra missiles at ranks 5 and 10.",weapon=true,max=10},
    arc={id="arc",name="Arc coil",description="Chain lightning jumps between nearby enemies; extra jumps at milestones.",weapon=true,max=10},
    lance={id="lance",name="Prism lance",description="Piercing beam through enemies lined up with the toughest target.",weapon=true,max=10},
}
Build.SystemOrder={"armor","regen","targeting","munitions","coolant","amplifier","repair_bots","harvester","autoloader"}
Build.Systems={
    armor={id="armor",name="Armor",description="Reduce damage from small shots."},
    regen={id="regen",name="Shield regeneration",description="Recharge shields faster."},
    targeting={id="targeting",name="Targeting",description="Improve automatic weapon damage."},
    munitions={id="munitions",name="Munitions",description="Increase homing missile damage."},
    coolant={id="coolant",name="Coolant",description="Reduce active ability cooldowns."},
    amplifier={id="amplifier",name="Amplifier",description="Increase ability power."},
    repair_bots={id="repair_bots",name="Repair bots",description="Regenerate hull slowly during combat."},
    harvester={id="harvester",name="Harvester system",description="Earn more experience from kills."},
    autoloader={id="autoloader",name="Autoloader",description="Fire automatic weapons faster."},
}
Build.Synergies={
    {id="fortress",name="FORTRESS",first={"aegis"},second={"capacitor","barrier","deflector","mend"},description="Shield recharges 60% faster and you take 15% less hull damage. Guns do 18% less damage."},
    {id="assault",name="GLASS CANNON",first={"overdrive","focus"},second={"strike","barrage","overload"},description="Guns do 28% more damage and abilities 20% more. You take 28% more hull damage."},
    {id="control",name="CONTROL",first={"emp","chrono","jammer"},second={"nova","flak","prism","decoy"},description="Abilities recharge 18% faster and enemy bullets move 12% slower. Guns do 12% less damage."},
    {id="salvager",name="SALVAGER",first={"salvage"},second={"siphon","reboot","mend"},description="Earn 25% more Cores, plus more from kills. Guns do 18% less damage."},
    {id="swarm",name="SWARM",first={"mend","wing_drones","guard_drones"},second={"mend","wing_drones","guard_drones"},description="Any two drone abilities: drones last 40% longer and drone abilities recharge 15% faster. Guns do 10% less damage."},
}
Build.Links={
    {id="reinforced_plating",name="Reinforced plating",requires={"armor","hull"},description="Armor blocks more from small bullets. You take 10% less hull damage."},
    {id="shield_cycle",name="Shield cycle",requires={"shield","regen"},description="Shield recharges 40% faster and comes back sooner after it breaks."},
    {id="smart_pulse",name="Smart cannon",requires={"pulse","targeting"},description="Pulse cannon hits 20% harder and crits more often."},
    {id="guided_payload",name="Guided payload",requires={"seeker","munitions"},description="Seekers hit 25% harder. Your other guns get +5% damage."},
    {id="quick_charge",name="Quick charge",requires={"coolant","amplifier"},description="Abilities recharge 12% faster and are 15% stronger."},
    {id="field_recovery",name="Field recovery",requires={"repair_bots","harvester"},description="Repair bots work 40% faster. Kills give 20% more XP."},
    {id="arc_feed",name="Arc feed",requires={"arc","autoloader"},description="Lightning fires 15% faster and jumps to 1 more enemy."},
    {id="lance_sight",name="Lance sight",requires={"lance","targeting"},description="Prism lance hits 35% harder and crits more often."},
}
function Build.sources(s,catalog)
    local out={}
    for _,id in ipairs(s.slots) do
        out[id]=true
        local fusion=catalog.Fusions[id]
        if fusion then for _,part in ipairs(fusion.parts) do out[part]=true end end
    end
    return out
end
function Build.synergies(s,catalog)
    local sources=Build.sources(s,catalog)
    local out={}
    for _,recipe in ipairs(Build.Synergies) do
        local match=false
        for _,a in ipairs(recipe.first) do
            for _,b in ipairs(recipe.second) do
                if a~=b and sources[a] and sources[b] then match=true end
            end
        end
        if match then out[recipe.id]=true end
    end
    return out
end
function Build.links(s)
    local out={}
    for _,recipe in ipairs(Build.Links) do
        local matched=true
        for _,id in ipairs(recipe.requires) do
            if (s.ranks[id] or s.weaponRanks[id] or 0)<=0 then matched=false end
        end
        if matched then out[recipe.id]=true end
    end
    return out
end
function Build.eligible(s,catalog,id)
    local spec=catalog.Fusions[id]
    if not spec or s.abilityRanks[id] then return false end
    for _,part in ipairs(spec.parts) do
        if not table.find(s.slots,part) or (s.abilityRanks[part] or 0)<5 then return false end
    end
    return true
end
return Build
