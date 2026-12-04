-- Native 1.5 destination catalog; pressure is adapted to shorter Roblox worlds.
local E={}
E.Specs={
    shipyard={name="Abandoned Shipyard",tag="RECOVERY",repair=.70,defense=.65,cooldown=.85,shieldPower=1.15,color={92,212,224},benefit="70% hull repair; full shield; -35% damage taken; -15% cooldown; +15% gun damage above half shield.",cost="No bonus XP or Cores."},
    research={name="Research Station",tag="DISCOVERY",repair=.50,defense=.85,cooldown=.90,picks=1,mutation=true,color={138,177,255},benefit="50% hull repair; full shield; -15% damage taken; -10% cooldown; extra draft and early workshop.",cost="Less protection than shipyard."},
    blockade={name="Military Blockade",tag="ASSAULT",repair=.30,shield=.75,risk=1.12,power=1.38,fire=1.15,hullRisk=1.08,elite=true,color={255,117,104},benefit="+38% gun damage; +15% fire rate; repair 30% hull; 75% shield.",cost="+12% pressure; elite formations; +8% hull damage."},
    rift={name="Energy Rift",tag="VOLATILE",repair=.25,shield=.50,power=1.22,fire=1.20,cooldown=.72,hullRisk=1.15,color={179,119,255},benefit="+22% gun damage; +20% fire rate; -28% cooldown.",cost="25% hull repair; half shield; +15% hull damage."},
    pirates={name="Pirate Territory",tag="BOUNTY",repair=.40,risk=1.30,xp=1.35,bounty=35,picks=1,elite=true,color={255,159,82},benefit="40% hull repair; full shield; +35% kill XP; extra draft; 35 Cores x world on boss clear.",cost="+30% pressure; elite formations."},
    graveyard={name="Asteroid Graveyard",tag="SALVAGE",repair=.45,risk=1.20,xp=1.50,bounty=20,picks=1,color={194,177,135},benefit="45% hull repair; full shield; +50% kill XP; extra draft; 20 Cores x world on boss clear.",cost="+20% pressure."},
    smugglers={name="Smuggler's Corridor",tag="OPPORTUNITY",repair=.35,risk=1.15,xp=1.15,bounty=20,rerolls=2,mutation=true,color={101,235,162},benefit="35% hull repair; full shield; +15% kill XP; 2 rerolls; early workshop; 20 Cores x world on boss clear.",cost="+15% pressure."},
    uncharted={name="Uncharted Sector",tag="EXPLORATION",repair=.40,risk=1.25,xp=1.25,bounty=15,picks=2,elite=true,color={103,196,255},benefit="40% hull repair; full shield; +25% kill XP; 2 drafts; 15 Cores x world on boss clear.",cost="+25% pressure; elite formations."},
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
