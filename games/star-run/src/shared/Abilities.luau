-- Ability IDs and base cooldowns sourced from StarRun/data/content.json.
-- Damage and range values are adapted to this smaller Roblox combat field.
local Catalog={}
Catalog.Order={"aegis","nova","barrage","overdrive","chrono","mend","flak","emp","deflector","strike","prism","barrier","capacitor","focus","decoy","jammer","siphon","overload","reboot","salvage","wing_drones","guard_drones","ion_mine"}
Catalog.ById={
    aegis={id="aegis",name="Aegis",role="defense",description="Brief immunity; timed blocks restore shield.",cooldown=14,max=10},
    nova={id="nova",name="Nova",role="attack",description="Clear hostile projectiles, cancel beams and damage all enemies.",cooldown=24,max=10},
    barrage={id="barrage",name="Barrage",role="attack",description="Launch a homing rocket volley.",cooldown=14,max=10},
    overdrive={id="overdrive",name="Overdrive",role="attack",description="Temporarily increase automatic fire rate.",cooldown=18,max=10},
    chrono={id="chrono",name="Chrono",role="control",description="Slow enemies and incoming projectiles.",cooldown=20,max=10},
    mend={id="mend",name="Repair drones",role="support",description="Repair hull over four seconds.",cooldown=24,max=10},
    flak={id="flak",name="Flak screen",role="defense",description="Destroy heavy ordnance; close calls restore shield.",cooldown=14,max=10},
    emp={id="emp",name="EMP blackout",role="control",description="Cancel charging beams and jam enemy weapons.",cooldown=23,max=10},
    deflector={id="deflector",name="Deflector",role="defense",description="Absorb nearby small shots and restore shield.",cooldown=18,max=10},
    strike={id="strike",name="Rail strike",role="attack",description="Strike the toughest enemy; bonus boss damage.",cooldown=19,max=10},
    prism={id="prism",name="Prism reversal",role="attack",description="Reflect nearby small shots as homing bolts.",cooldown=20,max=10},
    barrier={id="barrier",name="Chaff barrier",role="defense",description="Temporarily block small shots, not beams or missiles.",cooldown=21,max=10},
    capacitor={id="capacitor",name="Capacitor",role="support",description="Immediately restore shield.",cooldown=20,max=10},
    focus={id="focus",name="Precision focus",role="attack",description="Temporarily increase automatic weapon damage.",cooldown=21,max=10},
    decoy={id="decoy",name="Decoy beacon",role="control",description="Draw newly fired enemy shots away from the ship.",cooldown=20,max=10},
    jammer={id="jammer",name="Signal jammer",role="control",description="Jam weapons and interrupt late-stage beam charges.",cooldown=22,max=10},
    siphon={id="siphon",name="Energy siphon",role="support",description="Drain the nearest enemy and repair hull.",cooldown=21,max=10},
    overload={id="overload",name="Chain overload",role="attack",description="Detonate small shots to damage the enemy fleet.",cooldown=22,max=10},
    reboot={id="reboot",name="Reactor reboot",role="support",description="Reduce remaining cooldowns of other equipped abilities.",cooldown=30,max=10},
    salvage={id="salvage",name="Salvage surge",role="support",description="Earn bonus Cores for kills during a limited window.",cooldown=24,max=10},
    wing_drones={id="wing_drones",name="Wing drones",role="attack",description="Deploy escorts that attack repeatedly.",cooldown=18,max=10},
    guard_drones={id="guard_drones",name="Guard drones",role="defense",description="Deploy escorts that intercept nearby small shots.",cooldown=16,max=10},
    ion_mine={id="ion_mine",name="Ion mine",role="attack",description="Deploy a timed explosive near the nearest enemy.",cooldown=15,max=10},
}
Catalog.FusionOrder={"nova_aegis","shieldstorm","railstorm","stasis_lock","repair_matrix","missile_grid","scrap_converter","prism_focus","reflective_wall","ghost_signal","reactor_surge","storm_carrier"}
Catalog.Fusions={
    nova_aegis={id="nova_aegis",name="Nova Guard",role="defense",description="Clear bullets and become immune briefly. Time it right for a bigger blast and repairs.",cooldown=22,max=10,parts={"aegis","nova"},fusion=true},
    shieldstorm={id="shieldstorm",name="Shieldstorm",role="defense",description="Clear bullets and beams, refill shield and gain brief immunity.",cooldown=26,max=10,parts={"aegis","flak"},fusion=true},
    railstorm={id="railstorm",name="Railstorm",role="attack",description="Speed up all your guns and hit the toughest enemy three times.",cooldown=28,max=10,parts={"overdrive","strike"},fusion=true},
    stasis_lock={id="stasis_lock",name="Time Lock",role="control",description="Freeze enemy bullets, stop new beams and shut down enemy guns.",cooldown=29,max=10,parts={"chrono","emp"},fusion=true},
    repair_matrix={id="repair_matrix",name="Repair Matrix",role="support",description="Repair your hull, refill your shield and block small bullets.",cooldown=28,max=10,parts={"mend","capacitor"},fusion=true},
    missile_grid={id="missile_grid",name="Missile Grid",role="attack",description="Clear missiles and slag, then fire a big rocket volley.",cooldown=23,max=10,parts={"barrage","flak"},fusion=true},
    scrap_converter={id="scrap_converter",name="Scrap Converter",role="support",description="Drain an enemy to repair yourself. Kills give extra Cores for a while.",cooldown=27,max=10,parts={"salvage","siphon"},fusion=true},
    prism_focus={id="prism_focus",name="Prism Focus",role="attack",description="Your guns hit harder and enemy bullets turn into your shots.",cooldown=28,max=10,parts={"focus","prism"},fusion=true},
    reflective_wall={id="reflective_wall",name="Reflector Wall",role="defense",description="Block small bullets, refill your shield and shoot back.",cooldown=25,max=10,parts={"barrier","deflector"},fusion=true},
    ghost_signal={id="ghost_signal",name="Ghost Signal",role="control",description="Hide behind a decoy while enemy guns are jammed.",cooldown=29,max=10,parts={"jammer","decoy"},fusion=true},
    reactor_surge={id="reactor_surge",name="Reactor Surge",role="attack",description="Blow up enemy bullets and cut the recharge of your other abilities.",cooldown=33,max=10,parts={"overload","reboot"},fusion=true},
    storm_carrier={id="storm_carrier",name="Storm Carrier",role="attack",description="Launch four drones and drop three ion mines.",cooldown=22,max=10,parts={"wing_drones","ion_mine"},fusion=true},
}
for id,spec in pairs(Catalog.Fusions) do Catalog.ById[id]=spec end
function Catalog.power(rank)
    return 1+.10*(rank-1)+(rank>=5 and .20 or 0)+(rank>=10 and .25 or 0)
end
function Catalog.cooldown(id,rank)
    local spec=Catalog.ById[id]
    return spec.cooldown*(rank>=10 and .80 or (rank>=5 and .90 or 1))
end
return Catalog
