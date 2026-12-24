-- Endless: its own areas, mixed fleets, Ascendant bosses, rewards and old saves.
local Run=require("../src/shared/Run")
local Checkpoint=require("../src/shared/Checkpoint")
local Career=require("../src/shared/Career")
local Profile=require("../src/shared/Profile")
local Catalog=Run.Continuation.Endless
local E=Catalog
local Campaign=Run.Campaign
local Formations=require("../src/shared/Formations")
local function near(a,b) assert(math.abs(a-b)<1e-6*math.max(1,math.abs(b)),a.." is not "..b) end
local function enter(seed,curve)
    local s=Run.new(seed,{},"vanguard","rookie",nil,"standard",true)
    if curve then assert(Run.enableExpeditions(s) and Run.configureCurve(s)) end
    s.world=4;s.stageClears=4;s.phase="campaignChoice";s.campaignPayout=100
    assert(Run.continueCampaign(s,"endless"));return s
end
local function boss(s) for _,e in ipairs(s.enemies) do if Campaign.isBoss(e.kind) then return e end end end
-- Four areas, each with its own name, backdrop and color.
local scenes={}
assert(#E.Areas==4)
for i,area in ipairs(E.Areas) do assert(area.scene==5+i and not scenes[area.name] and #area.name<=16);scenes[area.name]=true end
for d=1,9 do assert(E.area(d)==E.Areas[(d-1)%4+1]) end
-- Every group is new, uses real ships and mixes at least two worlds.
local known={}
for _,world in ipairs(Formations.Worlds) do for _,f in ipairs(world) do known[f.name]=true;local k=table.clone(f.ships);table.sort(k);known[table.concat(k,",")]=true end end
for _,f in ipairs(E.Formations) do
    local k=table.clone(f.ships);table.sort(k)
    assert(not known[f.name] and not known[table.concat(k,",")] and Formations.Shapes[f.shape] and #f.ships==3,f.name)
    local worlds={};for _,kind in ipairs(f.ships) do assert(E.Home[kind],kind);worlds[E.Home[kind]]=true end
    local n=0;for _ in pairs(worlds) do n+=1 end;assert(n>=2,f.name.." comes from one world")
end
local seen={};for i=0,11 do seen[E.formation(77,3,i).name]=true end
local n=0;for _ in pairs(seen) do n+=1 end;assert(n==12,"a sector repeats groups early")
-- Every sector is harder than the last, by the same step.
for d=1,30 do
    local a,b=E.stage((d-1)%4+1,d),E.stage(d%4+1,d+1)
    near(b.bossHp/a.bossHp,E.Scale.bossStep);near(b.damage/a.damage,E.Scale.damageStep);assert(b.spawn>=a.spawn)
    local h1,d1=E.ships("rusher",d);local h2,d2=E.ships("rusher",d+1);near(h2/h1,E.Scale.healthStep);assert(d1==d2)
end
assert(E.stage(4,1000000).bossHp<math.huge)
-- Special attacks play in order, stay on screen and grow with each phase.
for world=1,4 do
    assert(E.Cues[world])
    for phase=1,3 do
        local list=E.Specials[world][phase];local last=0
        assert(#list>=8 and #list<=40 and (phase==1 or #list>=#E.Specials[world][phase-1]))
        for _,v in ipairs(list) do assert(v.t>=last and math.abs(v.x)<=13 and v.z<=0 and v.damage>0);last=v.t end
        assert(E.Breakout+last+2.5<E.GateLimit)
    end
end
-- Only flights on the current curve get the new Endless.
local old=enter(5);assert(old.ascent==nil and not E.on(old) and Run.stage(old).bossAt==55)
local s=enter(9,true);assert(s.ascent==E.Version and E.on(s))
local stage=Run.stage(s);assert(stage.bossName=="Ascendant Harvester" and stage.name=="ENDLESS 1 · SHIP GRAVEYARD" and stage.bossAt==E.BossAt)
assert(Run.snapshot(s).ascent==E.Version)
-- A saved sector comes back the same. Forged versions don't.
local copy=Checkpoint.restore(Checkpoint.pack("endless",1,s,0));assert(copy.ascent==E.Version and Run.stage(copy).bossHp==stage.bossHp)
for _,change in ipairs({{"ascent",2},{"mode","campaign"},{"endlessDepth",0},{"endlessDepth",1.5}}) do
    local bad=Checkpoint.restore(Checkpoint.pack("endless",1,s,0));bad[change[1]]=change[2]
    assert(not pcall(function() return Checkpoint.restore(Checkpoint.pack("endless",1,bad,0)) end),change[1])
end
-- Ascendant bosses: huge damage can't skip a phase, all three specials play,
-- even for a boss that is jammed the whole time.
for world=1,4 do for _,jam in ipairs({false,true}) do
    local r=enter(100+world,true);r.world=world;r.endlessDepth=world;r.worldT=E.BossAt;r.maxHull=1e9;r.hull=1e9
    local phases,specials,guard={},{},0
    while r.phase=="combat" and guard<4000 do
        guard+=1;r.hull=r.maxHull;r.shield=r.maxShield
        local c=boss(r)
        if c then
            phases[r.bossPhase]=true;if r.bossSpecial then specials[r.bossPhase]=true end
            assert(r.bossPhase==3 or c.hp>=c.maxHp*E.Floors[r.bossPhase]-1,"skipped a phase")
            if r.bossGate then assert(c.hp>=c.maxHp*E.Floors[r.bossPhase]-1) end
            if jam then c.jammedUntil=r.t+5 end
        end
        for _,e in ipairs(r.enemies) do if e.kind=="module" then e.hp=math.min(e.hp,1) end end
        -- Slow damage: wear the boss down to its floor, never past it.
        if c then c.hp=math.max(Run.Bosses.floor(r,c),c.hp-c.maxHp*.004) end
        if r.phase=="draft" and #r.offers>0 then break end
        Run.step(r,.05)
        if r.phase=="draft" then Run.choose(r,r.offers[1].id or r.offers[1]) end
    end
    assert(phases[1] and phases[2] and phases[3],"world "..world.." phases")
    assert(specials[1] and specials[2] and specials[3],"world "..world.." specials")
    assert(r.phase=="endlessChoice" and r.endlessCleared==1,"world "..world.." "..r.phase)
end end
-- Slow fights speed up instead of running out the clock.
assert(E.strain({worldT=E.BossAt})==1 and E.strain({worldT=E.BossAt+30})==1 and E.strain({worldT=E.BossAt+120})>10)
-- Rewards: three paints and three titles, earned by depth in one run.
local function pilot(depth) return Profile.clean({firstFlightSeen=true,stats={maxEndless=depth}}) end
local want={{2,"style","derelict"},{3,"title","deepflyer"},{5,"style","borealis"},{7,"title","endlessace"},{10,"style","singularity"},{12,"title","ascendant"}}
for i,v in ipairs(want) do
    local function has(p) if v[2]=="style" then return Career.styleOwned(p,v[3],nil,"vanguard") end return Career.Identity.owned(p,v[2],v[3]) end
    assert(has(pilot(v[1])) and not has(pilot(v[1]-1)),v[3])
    local name,_,target=Career.nextEndless(pilot(v[1]-1));assert(target==v[1] and name==Career.look(v[2]..":"..v[3]).name)
    assert(Career.Identity.requirement(Career.look(v[2]..":"..v[3]),pilot(1))=="Clear "..v[1].." Endless sectors in one run. (1/"..v[1]..")")
end
assert(Career.nextEndless(pilot(12))==nil and select(3,Career.nextEndless(pilot(0),4))==5)
print("Endless: areas, mixed groups, steady difficulty, phased Ascendant bosses, jamming, old saves and rewards passed")
return true
