-- Canonical evolution and mutation inventories from the original StarRun.
-- Effects are implemented by the authoritative Run simulation.
local Arsenal={}
Arsenal.WeaponOrder={"pulse","seeker","arc","lance"}
Arsenal.Evolutions={
    pulse={{id="duelist",name="Duelist",role="Focus fire",description="Hitting the same enemy again and again does more and more damage (up to 5 times)."},{id="spotter",name="Spotter",role="Team up",description="Pulse marks enemies so your Seeker, Arc and Lance hit them harder."}},
    seeker={{id="breacher",name="Breacher",role="Boss damage",description="Seekers do extra damage to bosses, boss parts and squad leaders."},{id="interceptor",name="Interceptor",role="Stop beams",description="Seeker hits sometimes stop an enemy's charging beam."}},
    arc={{id="conductor",name="Conductor",role="Team up",description="Arc charges enemies so your other guns hit them harder."},{id="tempest",name="Tempest",role="Crowds",description="Lightning jumps to 1 more enemy and does extra damage to groups."}},
    lance={{id="executioner",name="Executioner",role="Focus fire",description="Lance hits on dangerous enemies build up extra damage."},{id="lifeline",name="Lifeline",role="Shield, less damage",description="Lance does a bit less damage but each hit restores some shield."}},
}
Arsenal.Mutations={
    piercing_pulse={id="piercing_pulse",requires="pulse",name="Ghost Rounds",description="Pulse shots go through the first enemy and hit a second one for 60% damage.",market_cost="Lose 25% max shield.",hull_factor=1,shield_factor=0.75},
    ricochet_pulse={id="ricochet_pulse",requires="pulse",name="Bank Shot",description="Pulse hits bounce a 35% damage shot to a nearby enemy.",market_cost="Lose 20% max shield.",hull_factor=1,shield_factor=0.8},
    split_seeker={id="split_seeker",requires="seeker",name="Hydra Warheads",description="Seeker hits launch up to 3 small missiles at other enemies.",market_cost="Lose 20% max hull.",hull_factor=0.8,shield_factor=1},
    breach_seeker={id="breach_seeker",requires="seeker",name="Siege Torpedoes",description="Seekers do 25% more to bosses and splash 25% damage onto 2 nearby enemies.",market_cost="Lose 18% max hull.",hull_factor=0.82,shield_factor=1},
    arc_reactor={id="arc_reactor",requires="arc",name="Chain Reactor",description="Arc kills set off a lightning burst that hits 2 nearby enemies.",market_cost="Lose 15% max hull and shield.",hull_factor=0.85,shield_factor=0.85},
    grounding_arc={id="grounding_arc",requires="arc",name="Static Lock",description="Arc hits stop enemies from shooting for 1.8 seconds and cancel charging beams.",market_cost="Lose 20% max hull.",hull_factor=0.8,shield_factor=1},
    refracting_lance={id="refracting_lance",requires="lance",name="Prism Echo",description="Lance hits split off a second beam for 35% damage.",market_cost="Lose 15% max hull and shield.",hull_factor=0.85,shield_factor=0.85},
    capacitor_lance={id="capacitor_lance",requires="lance",name="Capacitor Lance",description="Your first Lance kill each shot cuts 0.65 seconds off its recharge.",market_cost="Lose 25% max shield.",hull_factor=1,shield_factor=0.75},
}
Arsenal.MutationOrder={"piercing_pulse","ricochet_pulse","split_seeker","breach_seeker","arc_reactor","grounding_arc","refracting_lance","capacitor_lance"}
function Arsenal.evolution(weapon,id)
    for _,spec in ipairs(Arsenal.Evolutions[weapon] or {}) do if spec.id==id then return spec end end
    return nil
end
function Arsenal.eligibleMutations(s)
    local pool={}
    if s.mutation then return pool end
    for _,id in ipairs(Arsenal.MutationOrder) do
        if (s.weaponRanks[Arsenal.Mutations[id].requires] or 0)>0 then table.insert(pool,id) end
    end
    return pool
end
return Arsenal
