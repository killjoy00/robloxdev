-- Canonical original prototypes and artifacts; merchant offers are server-owned.
local C={}
C.Prototypes={
    bastion_lattice={id="bastion_lattice",name="Bastion Lattice",role="FORTRESS",description="Shield recharges 85% faster. Your guns do 12% less damage.",benefit="+85% shield recharge",cost="-12% gun damage"},
    volatile_core={id="volatile_core",name="Volatile Core",role="ASSAULT",description="Your guns do 55% more damage. You take 30% more hull damage.",benefit="+55% gun damage",cost="+30% hull damage taken"},
    null_harmonics={id="null_harmonics",name="Null Harmonics",role="CONTROL",description="Abilities recharge 38% faster. Your guns do 12% less damage.",benefit="-38% ability recharge time",cost="-12% gun damage"},
    salvage_charter={id="salvage_charter",name="Salvage Charter",role="SALVAGE",description="Earn 75% more Cores this run. Your guns do 15% less damage.",benefit="+75% Cores",cost="-15% gun damage"},
    breach_optics={id="breach_optics",name="Breach Optics",role="BOSS HUNTER",description="Do 140% more damage to boss parts. 10% less to everything else.",benefit="+140% damage to boss parts",cost="-10% other damage"},
    mirror_cell={id="mirror_cell",name="Mirror Cell",role="FORTRESS",description="Max shield +60%, filled right away. Abilities recharge 15% slower.",benefit="+60% max shield",cost="+15% ability recharge time"},
    echo_coil={id="echo_coil",name="Echo Coil",role="ASSAULT",description="Abilities are 70% stronger. They recharge 18% slower.",benefit="+70% ability power",cost="+18% ability recharge time"},
    emergency_safeguard={id="emergency_safeguard",name="Emergency Safeguard",role="DEFENSE",description="The first time your shield breaks each world, get 80% shield and 15 hull back. Guns do 10% less damage.",benefit="80% shield and 15 hull on first break",cost="-10% gun damage"},
}
C.PrototypeOrder={"bastion_lattice","volatile_core","null_harmonics","salvage_charter","breach_optics","mirror_cell","echo_coil","emergency_safeguard"}
C.Artifacts={
    standard={id="standard",name="Standard",description="The normal four-world run."},
    glass_fleet={id="glass_fleet",name="Glass Fleet",description="Half hull, +25% shield and +50% gun damage."},
    arsenal_roulette={id="arsenal_roulette",name="Arsenal Shift",description="Each time you warp, your gun ranks move to the next gun (Pulse, Seeker, Arc, Lance)."},
    drone_armada={id="drone_armada",name="Drone Armada",description="No guns and no gun upgrades. Three drones fight for you and get stronger as you level up."},
    custodian_core={id="custodian_core",name="Custodian Core",description="Using an active ability restores 8% of your maximum shield. Guns and Haven’s Hive drones fire 10% slower.",requires_archive=true},
}
C.ArtifactOrder={"standard","glass_fleet","arsenal_roulette","drone_armada","custodian_core"}
function C.owned(profile,id)
    if not C.Artifacts[id] then return false end
    -- Archive does not exist in Roblox yet. Full campaign clear is the interim gate.
    return id~="custodian_core" or profile.legacyCustodian==true or (profile.stats and (profile.stats.archiveCleared or 0)>=1)
end
function C.prototypeOffers(s)
    local pool={}
    for _,id in ipairs(C.PrototypeOrder) do if not s.prototypes[id] then table.insert(pool,id) end end
    local out={}
    -- Independent seed arithmetic: presentation decisions never perturb combat RNG.
    local seed=(s.seed+s.world*913)%2147483647
    while #pool>0 and #out<3 do
        seed=(seed*48271)%2147483647
        table.insert(out,table.remove(pool,seed%#pool+1))
    end
    return out
end
function C.rotate(s,Arsenal)
    local pinned=s.mutation and Arsenal.Mutations[s.mutation].requires
    local cycle={}
    for _,id in ipairs(Arsenal.WeaponOrder) do if id~=pinned then table.insert(cycle,id) end end
    local old=table.clone(s.weaponRanks)
    for i,id in ipairs(cycle) do
        s.weaponRanks[id]=old[cycle[(i-2)%#cycle+1]]
        if (s.weaponRanks[id] or 0)<5 then s.evolutions[id]=nil end
    end
    -- A new weapon crossing rank five receives an evolution choice after warp.
    s.pendingEvolutions={}
    for _,id in ipairs(Arsenal.WeaponOrder) do
        if (s.weaponRanks[id] or 0)>=5 and not s.evolutions[id] then table.insert(s.pendingEvolutions,id) end
    end
end
function C.merchantAt(s)
    if s.dailyDay then return math.huge end
    if s.world~=2 and s.world~=3 then return math.huge end
    if (s.seed*13+s.world*47)%100>=62 then return math.huge end
    return 22+(s.seed+s.world*29)%10
end
function C.merchantOffers(s,Arsenal,Catalog,Campaign)
    local list={}
    local available=Arsenal.eligibleMutations(s)
    if s.artifactId~="drone_armada" and #available>0 then
        local id=available[(s.seed+s.world*17)%#available+1]
        local m=Arsenal.Mutations[id]
        table.insert(list,{id="mutation:"..id,name=m.name,description=m.description,cost=m.market_cost,tag="EXOTIC"})
    end
    if not s.merchantPact then table.insert(list,{id="pact",name="Hot Reactor",description="+35% automatic weapon damage",cost="Lose 22% max shield this run",tag="PACT"}) end
    local old,new=nil,nil
    for _,id in ipairs(s.slots) do
        if id~=Campaign.Ships[s.shipId].signature and not Catalog.Fusions[id] then old=id; break end
    end
    for _,id in ipairs({"emp","deflector","flak","jammer","overdrive","decoy","barrier"}) do
        if not s.abilityRanks[id] and not s.consumed[id] then new=id; break end
    end
    if old and new then
        table.insert(list,{id="exchange:"..old..":"..new,name="Ability Exchange",description="Replace "..Catalog.ById[old].name.." with "..Catalog.ById[new].name.." R1",cost="Lose every rank invested in the old ability",tag="SWAP",old=old,new=new})
    end
    if s.hull<s.maxHull*.90 or s.shield<s.maxShield*.75 then
        table.insert(list,{id="repair",name="Field Salvage",description="Repair 40% hull and 30% shield",cost="8 already earned Cores",tag="REPAIR"})
    end
    table.insert(list,{id="sell_hull",name="Wreckage Contract",description="+16 Cores to final payout",cost="Lose 18% max hull this run",tag="SALVAGE"})
    return list
end
function C.canAfford(s,offer,Arsenal,Catalog,Campaign)
    if not offer then return false end
    if offer.id=="pact" then return not s.merchantPact end
    if offer.id=="repair" then return s.worldBonus+s.salvageCores>=8 end
    if offer.id=="sell_hull" then return s.maxHull>35 end
    if offer.old and offer.new then
        return table.find(s.slots,offer.old)~=nil and offer.old~=Campaign.Ships[s.shipId].signature and not Catalog.Fusions[offer.old] and Catalog.ById[offer.new]~=nil and not s.abilityRanks[offer.new] and not s.consumed[offer.new]
    end
    local id=offer.id:match("^mutation:(.+)$")
    local spec=id and Arsenal.Mutations[id]
    return spec~=nil and not s.mutation and s.artifactId~="drone_armada" and (s.weaponRanks[spec.requires] or 0)>0
end
return C
