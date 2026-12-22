-- Original ship identities, unlock conditions and four world names from StarRun
-- scripts/catalog.gd, scripts/meta_progress.gd and data/content.json.
-- Times and encounter numbers deliberately adapted to the Roblox prototype.
local Campaign={}
Campaign.ShipOrder={"vanguard","kestrel","bulwark","wraith","arcwing","haven","lancer"}
Campaign.Ships={
    vanguard={id="vanguard",name="Vanguard",role="Balanced cruiser",hull=108,shield=52,fireRate=1,weapons={pulse=1,seeker=1},signature="aegis",description="Gets stronger after each world.",unlock="Available from the start",color={77,218,255}},
    kestrel={id="kestrel",name="Kestrel",role="Interceptor",hull=85,shield=40,fireRate=1.25,weapons={pulse=2},signature="overdrive",description="Guns fire 25% faster.",unlock="Defeat the Harvester in World 1",stat="maxWorld",target=1,color={111,245,187}},
    bulwark={id="bulwark",name="Bulwark",role="Fortress",hull=160,shield=80,fireRate=1,weapons={pulse=1},signature="deflector",description="Takes half damage from beams and missiles. Hits bosses harder.",unlock="Prevent 500 damage in one run",stat="maxPrevented",target=500,color={241,190,92}},
    wraith={id="wraith",name="Wraith",role="Missile boat",hull=85,shield=40,fireRate=1.2,weapons={seeker=2},signature="barrage",description="One extra missile every time, and each picks its own target. Guns fire 20% faster.",unlock="Reach Seeker rank 10 in a run",stat="maxSeeker",target=10,color={255,106,115}},
    arcwing={id="arcwing",name="Arcwing",role="Chain fighter",hull=88,shield=50,fireRate=1.05,weapons={pulse=1,arc=1},signature="nova",description="Lightning is 30% stronger. If there's nobody left to jump to, it hits the same enemy again.",unlock="Reach Arc rank 10 in a run",stat="maxArc",target=10,color={169,147,255}},
    haven={id="haven",name="Haven",role="Hive carrier",hull=125,shield=65,fireRate=.95,weapons={},signature="wing_drones",description="Two drones always fight with you. They get stronger as you level up and take drone abilities.",unlock="Have two drone abilities in one run",stat="swarm",target=1,color={93,232,150}},
    lancer={id="lancer",name="Lancer",role="Beam frigate",hull=100,shield=50,fireRate=1,weapons={lance=1},signature="prism",description="Prism Lance hits twice as hard and fires twice as often.",unlock="Costs 120 Cores",cost=120,color={247,130,228}},
}
Campaign.Worlds={
    {id="debris_belt",name="DEBRIS BELT",subtitle="The outer wrecks",boss="boss",bossName="Harvester",bossAt=55,timeout=150,bossHp=360,damage=1,spawn=1,
        description="Scrap, gunships and charging beams.",enemies={"drone","gunship","sniper","interceptor","rusher","missile_bomber","carrier","shieldguard","minelayer","boulder","station"},color={72,166,225}},
    {id="ion_storm",name="ION STORM",subtitle="The electric frontier",boss="boss2",bossName="Storm Carrier",bossAt=60,timeout=155,bossHp=760,damage=1.35,spawn=1.12,
        description="Ion shots stop your shield recharging. Corrosion eats your hull.",enemies={"ion_frigate","corroder","disruptor","arc_spire","storm_weaver"},modules={"Left launch bay","Right launch bay"},moduleHp=125,color={124,152,255}},
    {id="solar_foundry",name="SOLAR FOUNDRY",subtitle="The burning machine",boss="boss3",bossName="Crucible Engine",bossAt=65,timeout=160,bossHp=1350,damage=1.65,spawn=1.23,
        description="Heat slows your guns. Watch for slag bombs and enemies that split.",enemies={"forge_turret","slag_bomber","ember_hunter","splitter"},modules={"Left cooling vent","Right cooling vent"},moduleHp=210,color={255,147,72}},
    {id="void_citadel",name="VOID CITADEL",subtitle="The last stronghold",boss="boss4",bossName="Void Regent",bossAt=70,timeout=170,bossHp=2200,damage=1.95,spawn=1.38,
        description="Stalkers that blink around, gravity fields and big beams.",enemies={"phase_stalker","void_lancer","gravity_sentinel","echo_carrier"},modules={"Left shield pylon","Right shield pylon"},moduleHp=330,color={187,103,255}},
}
-- hp, damage, firing interval, speed, projectile type, status, XP.
Campaign.Enemies={
    scout={22,5,2.8,3.5,"chaff",nil,1},fighter={42,9,3.1,2.2,"chaff",nil,1},
    drone={22,5,2.7,3.5,"chaff",nil,1},gunship={75,15,3.8,1.2,"ordnance",nil,2},
    sniper={48,13,5.2,1.4,"chaff",nil,2},interceptor={32,7,3,4.2,"chaff",nil,1},rusher={25,8,4.5,5.0,"chaff",nil,1},
    missile_bomber={85,16,4.4,1.6,"ordnance",nil,2},carrier={110,13,5.5,1.1,"ordnance",nil,3},shieldguard={95,10,3.7,1.5,"chaff",nil,2},
    minelayer={73,15,3.5,1.6,"mine",nil,2},boulder={92,0,0,2.5,"chaff",nil,1},station={140,14,4.6,.9,"ordnance",nil,3},
    ion_frigate={100,11,3.7,2.2,"chaff","ion",2},corroder={112,10,4,2.8,"chaff","corrosion",2},
    disruptor={120,13,4.5,2.1,"chaff","disrupt",3},arc_spire={150,16,4.3,1.2,"chaff","ion",3},storm_weaver={118,10,3.5,3.4,"chaff","ion",2},
    forge_turret={235,20,4.5,1.2,"chaff","heat",3},slag_bomber={185,23,3.9,2,"slag","heat",3},
    ember_hunter={138,15,2.9,4.1,"chaff","heat",2},splitter={165,12,3.6,3.0,"chaff",nil,3},splitling={40,6,3,4.1,"chaff",nil,1},
    phase_stalker={210,18,3.3,3.8,"chaff","gravity",3},void_lancer={270,26,5.8,1.9,"ordnance","gravity",4},
    gravity_sentinel={290,22,4.7,1.5,"chaff","gravity",4},echo_carrier={330,23,5.8,1.3,"ordnance","disrupt",4},
    archive_relay={360,16,5.8,1.3,"ordnance",nil,0},archive_shard={205,12,4,3,"chaff",nil,0},archive_courier={240,10,5.4,1.5,"chaff",nil,0},
}
function Campaign.isBoss(kind)
    return kind=="boss" or kind=="boss2" or kind=="boss3" or kind=="boss4" or kind=="boss_warden"
end
function Campaign.isHeavy(kind)
    return kind=="ordnance" or kind=="mine" or kind=="slag"
end
function Campaign.owned(profile,id)
    local spec=Campaign.Ships[id]
    if not spec then return false end
    if id=="vanguard" then return true end
    if spec.cost then return profile.purchasedShips and profile.purchasedShips[id]==true end
    return (profile.stats and profile.stats[spec.stat] or 0)>=spec.target
end
function Campaign.escortCount(s,sources)
    if s.shipId~="haven" then return 0 end
    local n=2
    for _,id in ipairs({"mend","guard_drones"}) do if sources[id] then n+=1 end end
    return math.min(4,n)
end
return Campaign
