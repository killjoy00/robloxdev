local Run=require("../src/shared/Run")
local Profile=require("../src/shared/Profile")
local I=require("../src/shared/PilotIdentity")
local Q=require("../src/shared/Quality")
local C=Run.Convoy
local function convoy()
    local s=Run.new(124,{},"vanguard","rookie",nil,"standard",true)
    assert(Run.configureConvoy(s,{{id=1,name="One",shipId="vanguard",pilotId="rookie"},{id=2,name="Two",shipId="bulwark",pilotId="engineer"},{id=3,name="Three",shipId="kestrel",pilotId="ace"},{id=4,name="Four",shipId="haven",pilotId="rookie"}}))
    s.openerIndex=999;s.spawnIn=999;s.need=99999
    return s
end
local s=convoy()
local a,b,c,d=table.unpack(s.convoy)
assert(a.hull==s.hull and a.maxHull==s.maxHull and b.maxHull~=c.maxHull)
local own=s.hull
b.shield=0
C.hit(s,b,b.maxHull*2,"chaff")
assert(b.downed and b.hull==0 and s.hull==own)
assert(not Run.convoyCast(s,2,"aegis") and not Run.convoyRescue(s,2,2) and not Run.convoyUpgrade(s,2,"shield"))
assert(not Run.convoyRescue(s,3,999) and Run.convoyRescue(s,3,2))
assert(b.hull==b.maxHull*.35 and b.shield==b.maxShield*.15 and b.guard==2 and not b.downed and c.rescues==0)
assert(not Run.convoyRescue(s,3,2))
b.guard=0;b.shield=0
C.hit(s,b,b.maxHull*2,"chaff")
assert(b.downed and not Run.convoyRescue(s,3,2) and Run.convoyRescue(s,4,2))
s.level=6;C.tick(s,.1)
assert(b.points==2 and Run.convoyUpgrade(s,2,"weapons") and b.points==1 and b.perks.weapons==1)
local hull=b.maxHull
assert(Run.convoyUpgrade(s,2,"shield") and b.maxHull==hull+12 and not Run.convoyUpgrade(s,2,"support"))
assert(not Run.convoyUpgrade(s,1,"shield"))
local before=b.hull
assert(Run.convoyLeave(s,1) and C.captain(s.convoy,2) and s.hull==before and not a.active)
assert(not Run.convoyCast(s,2,"aegis"))
local snap=Run.snapshot(s);assert(snap.convoy[2].hull==s.hull and snap.convoy[3].perks.weapons==0)
snap.convoy[3].perks.weapons=99;assert(c.perks.weapons==0)
-- Real projectile collision targets the designated wing, then a lethal command hit promotes a survivor.
local t=convoy();local x,y=table.unpack(t.convoy)
local h=t.hull;y.guard=0;y.shield=0
t.bullets={{id=90,x=y.x,z=y.z-.6,vx=0,vz=15,kind="chaff",damage=999,convoyTarget=y.id,convoyX=y.x,convoyZ=y.z-.5}}
Run.step(t,.1);assert(y.downed and t.hull==h and t.phase=="combat")
local third=t.convoy[3];local expected=third.hull
t.hull=1;t.shield=0;t.guard=0
t.bullets={{id=91,x=0,z=11.4,vx=0,vz=15,kind="ordnance",damage=999,convoyTarget=x.id,convoyX=0,convoyZ=11.5}}
Run.step(t,.1);assert(x.downed and C.captain(t.convoy,3) and t.hull==expected)
assert(Run.convoyRescue(t,3,1) and not x.captain and x.role=="Navigator")
-- Sector hazards now apply independently to wing hulls, cooldowns and regeneration.
local hazard=convoy();hazard.world=2
local wing=hazard.convoy[2];wing.shield=0;wing.guard=0
C.hit(hazard,wing,1,"chaff","corrosion")
C.hit(hazard,wing,1,"chaff","ion")
C.hit(hazard,wing,1,"chaff","disrupt")
wing.cooldown=5;wing.regen=0
local wingHull=wing.hull
assert(C.tick(hazard,1)>0 and wing.hull<wingHull and wing.shield==0 and math.abs(wing.cooldown-4.55)<.00001)
assert(Run.convoyCast(hazard,4,"mend") and wing.statuses.corrosion==0 and wing.statuses.ion==0)
-- All-disabled termination is a normal team loss, never a solo reward.
local loss=convoy();for i=2,4 do local m=loss.convoy[i];m.shield=0;C.hit(loss,m,99999,"chaff") end
loss.hull=1;loss.shield=0;loss.guard=0
loss.bullets={{id=700,x=0,z=11.4,vx=0,vz=15,kind="ordnance",damage=99999,convoyTarget=1,convoyX=0,convoyZ=11.5}}
Run.step(loss,.1);assert(loss.phase=="ended" and not loss.win and C.reward(loss)==0)
-- Identity never accepts arbitrary player labels or unverified premium access.
local p=Profile.clean(nil);assert(p.identity.title=="cadet" and p.identity.uniform=="none" and p.settings.quality=="auto")
assert(not Profile.apply(p,"identity","raw",{slot="callsign",id="unfiltered text"}))
assert(not Profile.apply(p,"identity","paid",{slot="decal",id="gilded",verifiedPremium=false}))
p=assert(Profile.apply(p,"identity","free",{slot="callsign",id="comet"}))
p=assert(Profile.apply(p,"identity","paid",{slot="decal",id="gilded",verifiedPremium=true}))
p=Profile.clean(p)
assert(p.identity.callsign=="comet" and I.effective(p,false).decal=="none" and I.effective(p,true).decal=="gilded")
p=assert(Profile.apply(p,"preference","detail",{key="quality",value="low"}))
p=assert(Profile.apply(p,"preference","contrast",{key="highContrast",value=true}))
assert(not Profile.apply(p,"preference","invalid",{key="quality",value="ultra"}))
assert(Profile.clean(p).settings.quality=="low" and Profile.clean(p).settings.highContrast)
local q=Q.new();assert(Q.update(q,1/60,"low"));assert(not Q.update(q,1/60,"high"))
for _=1,100 do Q.update(q,1/20,"auto") end
assert(q.low)
for _=1,600 do Q.update(q,1/60,"auto") end
assert(not q.low)
-- Individual rank/slot/cooldown isolation and actual weapon damage.
local independent=convoy()
local wingA,wingB=independent.convoy[2],independent.convoy[3]
independent.level=12;C.tick(independent,.1)
assert(wingA.points==4 and wingB.points==4)
assert(C.draft(independent,2,"arc") and C.draft(independent,2,"arc"))
assert(wingA.weaponRanks.arc==2 and not wingB.weaponRanks.arc and not independent.weaponRanks.arc)
assert(C.draft(independent,2,"mend") and C.draft(independent,2,"mend"))
assert(wingA.abilityRanks.mend==2 and not wingB.abilityRanks.mend and wingA.points==0)
assert(not C.draft(independent,2,"pulse") and not C.draft(independent,1,"pulse") and not C.draft(independent,999,"arc") and not C.draft(independent,3,"unknown"))
assert(Run.convoyCast(independent,2,"mend") and C.cooldown(wingA,"mend")>0 and C.cooldown(wingA,"aegis")==0)
assert(not Run.convoyCast(independent,2,"mend") and Run.convoyCast(independent,2,"aegis"))
assert(C.cooldown(wingA,"aegis")>0 and C.cooldown(wingB,"barrage")==0)
local snap2=Run.snapshot(independent);snap2.convoy[2].weaponRanks.arc=99;snap2.convoy[2].abilityRanks.mend=99
assert(wingA.weaponRanks.arc==2 and wingA.abilityRanks.mend==2)
independent.weaponRanks={};independent.enemies={{id=812,kind="gunship",hp=10000,maxHp=10000,x=0,z=-10,speed=0,fire=999,interval=999,damage=0}}
wingA.weaponTimers.arc=0
Run.step(independent,.1)
assert(independent.enemies[1].hp<10000 and (independent.results.dealt.wing_arc or 0)>0)
-- Only the right counter unlocks a six-second opening. Missing roles cannot deadlock.
for world=1,4 do
    local raid=convoy();raid.world=world;raid.boss=true
    assert(C.raidTick(raid,4)==0 and raid.raid.state=="counter" and C.raidDamage(raid)<1)
    assert(not C.raidCast(raid,"invalid"))
    local spec=C.RaidSpecs[world]
    assert(C.raidCast(raid,spec.role) and raid.raid.state=="exposed" and C.raidDamage(raid)>1)
    assert(not C.raidCast(raid,spec.role))
    C.raidTick(raid,6);C.raidTick(raid,9)
    assert(raid.raid.state=="counter" and C.raidTick(raid,9)==spec.penalty and raid.raid.missed==1 and C.raidDamage(raid)==1)
    raid.boss=false;C.raidTick(raid,.1);assert(not raid.raid)
end
-- Reconnect retains the old pilot's resources and never promotes twice.
local reconnect=convoy();local saved=reconnect.convoy[1];saved.rescues=0;reconnect.hull=57
assert(Run.convoyLeave(reconnect,1) and C.captain(reconnect.convoy,2))
assert(C.rejoin(reconnect,1) and saved.active and not saved.captain and saved.hull==57 and saved.rescues==0)
assert(not C.rejoin(reconnect,1) and C.captain(reconnect.convoy,2))
reconnect.phase="ended";assert(Run.convoyLeave(reconnect,1) and not C.rejoin(reconnect,1))
-- Bounded seeded stress scenarios: solo simulation, two- and four-pilot teams.
for _,size in ipairs({2,4}) do
    for seed=1,12 do
        local stress=Run.new(seed,{},"vanguard","rookie",nil,"standard",true)
        local roster={}
        for j=1,size do roster[j]={id=j,name="P"..j,shipId=({"vanguard","bulwark","arcwing","lancer"})[j],pilotId="rookie"} end
        assert(Run.configureConvoy(stress,roster))
        for step=1,300 do
            if stress.phase~="combat" then break end
            Run.step(stress,.1)
            assert(#stress.enemies<=40 and #stress.friendly<=96 and #stress.bullets<=120)
            for _,member in ipairs(stress.convoy) do
                assert(member.hull>=0 and member.hull<=member.maxHull+.001 and member.shield>=0 and member.shield<=member.maxShield+.001)
            end
        end
    end
end
assert(I.owned(p,"uniform","arctic",true) and not I.owned(p,"uniform","arctic",false))
assert(not I.owned(p,"departure","glacier",false) and I.owned(p,"departure","glacier",true))
print("Convoy III: independent weapons and actives, 4 fail-open raid mechanics, reconnect, 24 seeded bounded scenarios and cosmetic authority passed")
print("Convoy II: independent targeted hulls, rescue charges, personal wing training, promotion, identity entitlement and adaptive quality passed")
return true
