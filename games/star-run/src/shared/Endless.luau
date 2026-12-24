-- Endless after the campaign: four areas of its own, fleets mixed from every world
-- and Ascendant bosses. Applies to solo flights that enter Endless on the current
-- curve. Endless flights saved before this keep the old tables in Continuation.
local Campaign=if script then require(script.Parent.Campaign) else require("./Campaign")
local E={}
E.Version=1
-- One area per boss, in campaign order. Scene is the backdrop in ShipArt.
E.Areas={
    {name="SHIP GRAVEYARD",subtitle="Nobody came back for these",scene=6,color={255,92,84}},
    {name="GREEN NEBULA",subtitle="The storm never ends here",scene=7,color={88,240,160}},
    {name="DYING SUN",subtitle="Don't fly any closer",scene=8,color={255,206,96}},
    {name="BLACK HOLE",subtitle="Nothing gets out",scene=9,color={214,150,255}},
}
E.BossAt=42
E.Timeout=260
-- Sector 1 follows the Void Regent, and every sector after it is a fixed step harder.
E.Scale={health=4.5,healthStep=1.5,damage=2,damageStep=1.38,bossHp=16000,bossStep=1.5,moduleHp=1200,spawn=1.6,spawnStep=1.05}
-- Ships from earlier worlds are brought up to Citadel strength before scaling.
local lift={{4,1.8},{2.3,1.65},{1.5,1.13},{1,1}}
local home={scout=1,fighter=1,splitling=3}
for world,stage in ipairs(Campaign.Worlds) do for _,kind in ipairs(stage.enemies) do home[kind]=world end end
E.Home=home
function E.on(s) return s.ascent~=nil and s.mode=="endless" end
function E.area(depth) return E.Areas[(math.max(1,depth or 1)-1)%4+1] end
function E.ships(kind,depth)
    local up=lift[home[kind] or 4];local d=math.max(1,depth)-1;local k=E.Scale
    return k.health*k.healthStep^math.min(d,40)*up[1],up[2]
end
function E.stage(world,depth)
    local base=Campaign.Worlds[world];local area=E.area(depth);local k=E.Scale;local d=math.min(math.max(1,depth)-1,40)
    local v=table.clone(base)
    v.id="endless_"..depth;v.name="ENDLESS "..depth.." · "..area.name;v.subtitle=area.subtitle;v.color=area.color
    v.description="Enemies from every world, all at once.";v.bossName="Ascendant "..base.bossName
    v.bossAt=E.BossAt;v.timeout=E.Timeout;v.enemies=E.Rosters[world]
    v.bossHp=k.bossHp*k.bossStep^d;v.moduleHp=k.moduleHp*k.bossStep^d
    v.damage=k.damage*k.damageStep^d;v.spawn=math.min(3,k.spawn*k.spawnStep^d)
    -- E.ships sets the real numbers for each ship; these keep the shared code path on.
    v.enemyHealth=1;v.enemyDamage=1;v.enemyFire=1.05^math.min(d,10)
    return v
end
-- Single ships between formations.
E.Rosters={
    {"gunship","ion_frigate","ember_hunter","shieldguard","corroder"},
    {"ion_frigate","storm_weaver","phase_stalker","missile_bomber","splitter"},
    {"ember_hunter","forge_turret","disruptor","gravity_sentinel","carrier"},
    {"phase_stalker","void_lancer","arc_spire","slag_bomber","minelayer"},
}
-- Groups the campaign never sends. shape is an index into Formations.Shapes.
E.Formations={
    {name="Storm escort",shape=2,ships={"carrier","storm_weaver","storm_weaver"}},
    {name="Hammer and anvil",shape=3,ships={"forge_turret","shieldguard","forge_turret"}},
    {name="Hunting pack",shape=1,ships={"phase_stalker","ember_hunter","ember_hunter"}},
    {name="Minefield",shape=5,ships={"minelayer","gravity_sentinel","minelayer"}},
    {name="Acid rain",shape=4,ships={"corroder","missile_bomber","corroder"}},
    {name="Long guns",shape=5,ships={"sniper","void_lancer","sniper"}},
    {name="Blackout",shape=1,ships={"disruptor","phase_stalker","phase_stalker"}},
    {name="Fire and ice",shape=3,ships={"slag_bomber","ion_frigate","slag_bomber"}},
    {name="Split decision",shape=2,ships={"arc_spire","splitter","splitter"}},
    {name="Siege line",shape=3,ships={"echo_carrier","missile_bomber","gunship"}},
    {name="Double carrier",shape=5,ships={"carrier","shieldguard","echo_carrier"}},
    {name="Wrecking crew",shape=4,ships={"void_lancer","slag_bomber","arc_spire"}},
}
function E.formation(seed,depth,index) return E.Formations[(seed+depth*5+index*7)%#E.Formations+1] end
-- Ascendant bosses fight in three phases. Each phase opens with normal attacks, then
-- a special attack; the boss can't drop past a phase until its special is over.
E.Floors={.66,.33,.10}
E.Breakout=6
E.GateLimit=16
local function shots(world,phase)
    local list={};local extra=phase-1
    local function add(t,x,z,kind,status,damage,angle) table.insert(list,{t=t,x=x,z=z,kind=kind,status=status,damage=damage,angle=angle or 0}) end
    if world==1 then
        -- Missiles from both edges of the screen, side by side.
        for i=0,4+extra do local side=i%2==0 and -1 or 1;for row=0,1 do add(i*.55,side*12.5,-12+row*7,"ordnance",nil,11,side*.04) end end
    elseif world==2 then
        -- A sweep of ion fire from one side to the other, then back.
        local n=16+extra*5
        for i=0,n-1 do local u=i/(n-1);local x=phase==2 and 12-24*u or -12+24*u;add(u*(2.6+extra*.3),x,-15,"chaff","ion",6.5,0) end
    elseif world==3 then
        -- Slag from the whole width of the sky.
        for i=0,7+extra*2 do add(i*.34,((i*7)%11)*2.3-11.5,-19,"slag","heat",11,((i%3)-1)*.06) end
    else
        -- Two arms of void fire that wind across the screen.
        local n=13+extra*3
        for i=0,n-1 do local a=-.62+1.24*i/(n-1);add(i*.22,0,-14,"void",nil,6,a);add(i*.22,0,-14,"chaff","gravity",5,-a) end
    end
    return list
end
-- A boss takes more damage the longer it fights, so a slow build wins or loses the
-- fight instead of running out the clock.
function E.strain(s) return 1+(math.max(0,s.worldT-E.BossAt-30)/22)^1.6 end
E.Specials={}
for world=1,4 do E.Specials[world]={};for phase=1,3 do E.Specials[world][phase]=shots(world,phase) end end
E.Cues={"Missiles from both sides","Ion sweep! Your shield can't recharge","Slag falling everywhere","Void spiral! It cuts through shields"}
return E
