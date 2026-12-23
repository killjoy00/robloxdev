-- Native 1.5 destination catalog; pressure is adapted to shorter Roblox worlds.
local E={}
E.Specs={
    shipyard={name="Abandoned Shipyard",tag="RECOVERY",repair=.70,defense=.65,cooldown=.85,shieldPower=1.15,color={92,212,224},benefit="Repair 70% hull and all shield. Take 35% less damage. Abilities recharge 15% faster. +15% gun damage above half shield.",cost=""},
    research={name="Research Station",tag="DISCOVERY",repair=.50,defense=.85,cooldown=.90,picks=1,mutation=true,color={138,177,255},benefit="Repair 50% hull and all shield. Take 15% less damage. Abilities recharge 10% faster. One extra upgrade and a Mutation Lab visit.",cost=""},
    blockade={name="Military Blockade",tag="ASSAULT",repair=.30,shield=.75,risk=1.12,power=1.38,fire=1.15,hullRisk=1.08,elite=true,color={255,117,104},benefit="+38% gun damage. Guns fire 15% faster. Repair 30% hull. Start with 75% shield.",cost="12% more enemies and more squads. You take 8% more hull damage."},
    rift={name="Energy Rift",tag="VOLATILE",repair=.25,shield=.50,power=1.22,fire=1.20,cooldown=.72,hullRisk=1.15,color={179,119,255},benefit="+22% gun damage. Guns fire 20% faster. Abilities recharge 28% faster.",cost="Only 25% hull repair and half shield. You take 15% more hull damage."},
    pirates={name="Pirate Territory",tag="BOUNTY",repair=.40,risk=1.30,xp=1.35,bounty=35,picks=1,elite=true,color={255,159,82},benefit="Repair 40% hull and all shield. +35% XP from kills. One extra upgrade. Biggest Core bonus for beating the boss.",cost="30% more enemies and more squads."},
    graveyard={name="Asteroid Graveyard",tag="SALVAGE",repair=.45,risk=1.20,xp=1.50,bounty=20,picks=1,color={194,177,135},benefit="Repair 45% hull and all shield. +50% XP from kills. One extra upgrade. Extra Cores for beating the boss.",cost="20% more enemies."},
    smugglers={name="Smuggler's Corridor",tag="OPPORTUNITY",repair=.35,risk=1.15,xp=1.15,bounty=20,rerolls=2,mutation=true,color={101,235,162},benefit="Repair 35% hull and all shield. +15% XP from kills. Two rerolls and a Mutation Lab visit. Extra Cores for beating the boss.",cost="15% more enemies."},
    uncharted={name="Uncharted Sector",tag="EXPLORATION",repair=.40,risk=1.25,xp=1.25,bounty=15,picks=2,elite=true,color={103,196,255},benefit="Repair 40% hull and all shield. +25% XP from kills. Two extra upgrades. Extra Cores for beating the boss.",cost="25% more enemies and more squads."},
}
E.Groups={{"shipyard","research"},{"blockade","rift"},{"pirates","graveyard","smugglers","uncharted"}}
function E.offers(seed,world)
    local rng=(seed+world*7919)%2147483646+1
    local out={}
    for _,group in ipairs(E.Groups) do
        rng=(rng*48271)%2147483647
        table.insert(out,group[rng%#group+1])
    end
    return out
end
function E.factor(s,key,fallback)
    local route=E.Specs[s.destination]
    return (route and route[key]) or fallback or 1
end
return E
