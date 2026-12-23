-- Ability IDs and base cooldowns sourced from StarRun/data/content.json.
-- Damage and range values are adapted to this smaller Roblox combat field.
local Catalog={}
Catalog.Order={"aegis","nova","barrage","overdrive","chrono","mend","flak","emp","deflector","strike","prism","barrier","capacitor","focus","decoy","jammer","siphon","overload","reboot","salvage","wing_drones","guard_drones","ion_mine"}
Catalog.ById={
    aegis={id="aegis",name="Aegis",role="defense",description="Block everything for a moment. Time it right to restore shield.",cooldown=14,max=10},
    nova={id="nova",name="Nova",role="attack",description="Clear enemy shots, stop beams and damage every enemy.",cooldown=24,max=10},
    barrage={id="barrage",name="Barrage",role="attack",description="Launch a volley of homing rockets.",cooldown=14,max=10},
    overdrive={id="overdrive",name="Overdrive",role="attack",description="Your guns fire faster for a while.",cooldown=18,max=10},
    chrono={id="chrono",name="Chrono",role="control",description="Slow down enemies and their shots.",cooldown=20,max=10},
    mend={id="mend",name="Repair drones",role="support",description="Repair your hull over four seconds.",cooldown=24,max=10},
    flak={id="flak",name="Flak screen",role="defense",description="Destroy missiles, mines and slag. Close calls restore shield.",cooldown=14,max=10},
    emp={id="emp",name="EMP blackout",role="control",description="Stop charging beams and jam enemy guns.",cooldown=23,max=10},
    deflector={id="deflector",name="Deflector",role="defense",description="Absorb nearby small shots to restore shield.",cooldown=18,max=10},
    strike={id="strike",name="Rail strike",role="attack",description="Hit the toughest enemy. Extra damage to bosses.",cooldown=19,max=10},
    prism={id="prism",name="Prism reversal",role="attack",description="Turn nearby small shots into homing shots of your own.",cooldown=20,max=10},
    barrier={id="barrier",name="Chaff barrier",role="defense",description="Block small shots for a while. Not beams or missiles.",cooldown=21,max=10},
    capacitor={id="capacitor",name="Capacitor",role="support",description="Restore shield right away.",cooldown=20,max=10},
    focus={id="focus",name="Precision focus",role="attack",description="Your guns hit harder for a while.",cooldown=21,max=10},
    decoy={id="decoy",name="Decoy beacon",role="control",description="New enemy shots go for the decoy instead of you.",cooldown=20,max=10},
    jammer={id="jammer",name="Signal jammer",role="control",description="Jam enemy guns and stop a beam that's almost charged.",cooldown=22,max=10},
    siphon={id="siphon",name="Energy siphon",role="support",description="Drain the nearest enemy to repair your hull.",cooldown=21,max=10},
    overload={id="overload",name="Chain overload",role="attack",description="Blow up small shots to damage enemies.",cooldown=22,max=10},
    reboot={id="reboot",name="Reactor reboot",role="support",description="Your other abilities are ready sooner.",cooldown=30,max=10},
    salvage={id="salvage",name="Salvage surge",role="support",description="Kills give extra Cores for a while.",cooldown=24,max=10},
    wing_drones={id="wing_drones",name="Wing drones",role="attack",description="Send out drones that keep attacking.",cooldown=18,max=10},
    guard_drones={id="guard_drones",name="Guard drones",role="defense",description="Send out drones that shoot down nearby small shots.",cooldown=16,max=10},
    ion_mine={id="ion_mine",name="Ion mine",role="attack",description="Drop a timed mine by the closest enemy.",cooldown=15,max=10},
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
