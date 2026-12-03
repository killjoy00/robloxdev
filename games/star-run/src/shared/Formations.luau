-- All sixty original formations, in original order, with time gates
-- normalized to the Roblox campaign's shorter world lengths.
local F={}
F.Shapes={
    {name="Chevron",lanes={{0,-22},{-8,-24},{8,-24}}},
    {name="Escort",lanes={{0,-23},{-5,-21},{5,-21}}},
    {name="Line",lanes={{-9,-22},{0,-22},{9,-22}}},
    {name="Echelon",lanes={{-8,-21},{0,-23},{8,-25}}},
    {name="Crossfire",lanes={{-11,-23},{0,-21},{11,-23}}},
}
F.Worlds={
    {
        {name="Scout chevron",at=0,shape=1,ships={"drone","rusher","drone"}},
        {name="Fighter screen",at=25,shape=2,ships={"gunship","interceptor","drone"}},
        {name="Rusher sweep",at=0,shape=3,ships={"rusher","drone","rusher"}},
        {name="Pursuit wing",at=25,shape=4,ships={"interceptor","rusher","interceptor"}},
        {name="Gunship line",at=25,shape=3,ships={"gunship","drone","gunship"}},
        {name="Sniper escort",at=65,shape=2,ships={"sniper","gunship","interceptor"}},
        {name="Missile screen",at=65,shape=1,ships={"missile_bomber","drone","interceptor"}},
        {name="Crossing interceptors",at=25,shape=5,ships={"interceptor","gunship","interceptor"}},
        {name="Sniper crossfire",at=65,shape=5,ships={"sniper","interceptor","sniper"}},
        {name="Bomber echelon",at=65,shape=4,ships={"missile_bomber","rusher","missile_bomber"}},
        {name="Shield wall",at=110,shape=3,ships={"shieldguard","gunship","shieldguard"}},
        {name="Mine corridor",at=110,shape=5,ships={"minelayer","gunship","minelayer"}},
        {name="Carrier escort",at=110,shape=2,ships={"carrier","shieldguard","interceptor"}},
        {name="Heavy attack wing",at=110,shape=1,ships={"shieldguard","missile_bomber","gunship"}},
        {name="Wreckage blockade",at=170,shape=4,ships={"carrier","minelayer","shieldguard"}},
    },
    {
        {name="Ion spearhead",at=0,shape=1,ships={"ion_frigate","interceptor","ion_frigate"}},
        {name="Storm sweep",at=0,shape=5,ships={"storm_weaver","ion_frigate","storm_weaver"}},
        {name="Disruptor escort",at=0,shape=2,ships={"disruptor","ion_frigate","interceptor"}},
        {name="Ion crossfire",at=0,shape=3,ships={"ion_frigate","disruptor","ion_frigate"}},
        {name="Fast interception",at=0,shape=4,ships={"interceptor","storm_weaver","interceptor"}},
        {name="Arc battery",at=50,shape=3,ships={"arc_spire","ion_frigate","arc_spire"}},
        {name="Corrosion corridor",at=50,shape=5,ships={"corroder","ion_frigate","corroder"}},
        {name="Shielded spire",at=50,shape=2,ships={"arc_spire","shieldguard","storm_weaver"}},
        {name="Storm front",at=50,shape=1,ships={"storm_weaver","arc_spire","storm_weaver"}},
        {name="Jamming wedge",at=50,shape=4,ships={"disruptor","shieldguard","corroder"}},
        {name="Missile battery",at=115,shape=3,ships={"missile_bomber","arc_spire","missile_bomber"}},
        {name="Corrosion escort",at=115,shape=2,ships={"corroder","shieldguard","disruptor"}},
        {name="Surge formation",at=115,shape=1,ships={"arc_spire","disruptor","ion_frigate"}},
        {name="Disruption crossfire",at=115,shape=5,ships={"disruptor","storm_weaver","disruptor"}},
        {name="Electrical blockade",at=115,shape=4,ships={"shieldguard","arc_spire","corroder"}},
    },
    {
        {name="Ember wedge",at=0,shape=1,ships={"ember_hunter","splitter","ember_hunter"}},
        {name="Forge battery",at=0,shape=3,ships={"forge_turret","gunship","forge_turret"}},
        {name="Splitter escort",at=0,shape=2,ships={"splitter","gunship","ember_hunter"}},
        {name="Hunter crossfire",at=0,shape=5,ships={"ember_hunter","forge_turret","ember_hunter"}},
        {name="Foundry patrol",at=0,shape=4,ships={"gunship","splitter","forge_turret"}},
        {name="Slag corridor",at=45,shape=5,ships={"slag_bomber","splitter","slag_bomber"}},
        {name="Mine screen",at=45,shape=3,ships={"minelayer","forge_turret","minelayer"}},
        {name="Protected furnace",at=45,shape=2,ships={"forge_turret","splitter","ember_hunter"}},
        {name="Molten spearhead",at=45,shape=1,ships={"slag_bomber","ember_hunter","forge_turret"}},
        {name="Splitter echelon",at=45,shape=4,ships={"splitter","minelayer","splitter"}},
        {name="Carrier furnace",at=105,shape=2,ships={"carrier","slag_bomber","ember_hunter"}},
        {name="Double slag",at=105,shape=3,ships={"slag_bomber","forge_turret","slag_bomber"}},
        {name="Ember flood",at=105,shape=5,ships={"ember_hunter","splitter","ember_hunter"}},
        {name="Foundry blockade",at=105,shape=4,ships={"forge_turret","carrier","minelayer"}},
        {name="Molten assault",at=105,shape=1,ships={"slag_bomber","splitter","forge_turret"}},
    },
    {
        {name="Phase wedge",at=0,shape=1,ships={"phase_stalker","void_lancer","phase_stalker"}},
        {name="Lancer crossfire",at=0,shape=5,ships={"void_lancer","disruptor","void_lancer"}},
        {name="Gravity escort",at=0,shape=2,ships={"gravity_sentinel","phase_stalker","disruptor"}},
        {name="Void battery",at=0,shape=3,ships={"void_lancer","gravity_sentinel","void_lancer"}},
        {name="Interference echelon",at=0,shape=4,ships={"disruptor","phase_stalker","disruptor"}},
        {name="Echo escort",at=45,shape=2,ships={"echo_carrier","phase_stalker","gravity_sentinel"}},
        {name="Gravity well",at=45,shape=3,ships={"gravity_sentinel","void_lancer","gravity_sentinel"}},
        {name="Phantom sweep",at=45,shape=5,ships={"phase_stalker","echo_carrier","phase_stalker"}},
        {name="Void spearhead",at=45,shape=1,ships={"echo_carrier","void_lancer","phase_stalker"}},
        {name="Echo echelon",at=45,shape=4,ships={"gravity_sentinel","echo_carrier","disruptor"}},
        {name="Arc blockade",at=110,shape=3,ships={"arc_spire","void_lancer","gravity_sentinel"}},
        {name="Slag crossfire",at=110,shape=5,ships={"slag_bomber","void_lancer","slag_bomber"}},
        {name="Citadel escort",at=110,shape=2,ships={"echo_carrier","gravity_sentinel","arc_spire"}},
        {name="Blackout wedge",at=110,shape=1,ships={"disruptor","void_lancer","arc_spire"}},
        {name="Final defense",at=110,shape=4,ships={"echo_carrier","slag_bomber","gravity_sentinel"}},
    },
}
function F.pick(world,seed,index,elapsed,bossAt)
    local available={}
    for _,spec in ipairs(F.Worlds[world]) do
        if elapsed>=spec.at*bossAt/240 then table.insert(available,spec) end
    end
    return available[(seed+index*7)%#available+1]
end
return F
