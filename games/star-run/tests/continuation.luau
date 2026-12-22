local Run=require("../src/shared/Run")
local C=Run.Continuation
local Checkpoint=require("../src/shared/Checkpoint")
local FlightStore=require("../src/shared/FlightStore")
local Profile=require("../src/shared/Profile")
local function eq(a,b) assert(math.abs(a-b)<.001,tostring(a).." ~= "..tostring(b)) end
local function flight()
    local s=Run.new(31,{},"vanguard","rookie",nil,"standard",true)
    assert(Run.enableExpeditions(s));s.hull=s.maxHull;s.shield=s.maxShield;s.need=99999;s.spawnIn=999;s.merchantAt=math.huge;s.openerIndex=9
    return s
end
local function boss(s,kind,hp)
    return {id=999,kind=kind,hp=hp,maxHp=math.max(100,hp),x=0,z=-14,damage=0,interval=999,fire=999,speed=0,xp=0}
end
local function victory()
    local s=flight();s.world=4;s.stageClears=3;s.worldT=90;s.t=300;s.boss=true;s.bossPhase=3;s.enemies={boss(s,"boss4",0)}
    Run.step(s,.1);assert(s.phase=="campaignChoice" and s.stageClears==4 and s.campaignPayout>0 and not Run.reward(s));return s
end
local s=flight();s.world=2;s.worldT=C.signalTime(s);s.t=100
Run.step(s,.1);assert(s.phase=="signal" and s.signalStatus=="offer")
assert(not Run.signal(s,"invalid") and Run.signal(s,"cast"));s.signalUntil=s.t+3
assert(Run.cast(s,"aegis") and s.signalCount==1 and s.signalStatus=="received")
s.world=3;s.phase="signal";s.signalStatus="offer";local rng=s.rng
assert(Run.signal(s,"courier") and s.rng==rng and not Run.signal(s,"courier"))
local xp,cores,kills=s.xp,s.salvageCores,s.kills
for _,e in ipairs(s.enemies) do if e.id==s.signalCourier then e.hp=0 end end
Run.step(s,.1);assert(s.signalCount==2 and s.signalStatus=="received" and s.xp==xp and s.salvageCores==cores and s.kills==kills)
local v=victory();assert(not Run.continueCampaign(v,"archive"))
local base=v.campaignPayout;v.weaponRanks.pulse=8;v.ranks.targeting=5;v.ranks.finisher=5
assert(Run.continueCampaign(v,"endless") and v.mode=="endless" and v.endlessDepth==1 and v.world==1 and v.stageClears==4)
assert(v.engine.tiers.execution_network==3 and Run.Passives.available(v,Run.Passives.Specs.finisher))
eq(Run.stage(v).bossHp,Run.Campaign.Worlds[4].bossHp*1.55)
v.boss=true;v.bossPhase=3;v.enemies={boss(v,"boss",0)};Run.step(v,.1)
assert(v.phase=="endlessChoice" and v.endlessCleared==1 and v.cores>=base+75)
local bank=v.cores;assert(Run.continueCampaign(v,"endless") and v.endlessDepth==2 and v.world==2)
eq(Run.stage(v).bossHp,Run.Campaign.Worlds[4].bossHp*1.55^2)
v.hull=1;v.shield=0;v.bullets={{id=1,x=0,z=11.4,vx=0,vz=15,kind="ordnance",damage=1000}}
Run.step(v,.1);assert(v.phase=="ended" and v.win and v.cores==bank and Run.reward(v).maxWorld==4 and Run.reward(v).endlessCleared==1)
local f=victory();local expected=f.campaignPayout;assert(Run.continueCampaign(f,"finish") and f.phase=="ended" and f.cores==expected)
local function archive()
    local a=victory();a.signalCount=2;assert(Run.continueCampaign(a,"archive") and a.phase=="archiveIntro" and not Run.continueCampaign(a,"endless"))
    assert(Run.continueCampaign(a,"enter") and a.mode=="archive" and Run.stage(a).boss=="boss_warden")
    return a
end
local a=archive();local protected=a.campaignPayout;local k=a.kills;local oldXp=a.xp;local oldCores=a.salvageCores
a.enemies={{id=2,kind="archive_shard",hp=0,maxHp=200,noReward=true,x=1,z=-12,interval=999,fire=999,speed=0,xp=0}}
a.spawnIn=999;Run.step(a,.1);assert(a.kills==k and a.xp==oldXp and a.salvageCores==oldCores)
a.boss=true;a.bossPhase=1;a.enemies={boss(a,"boss_warden",100)};a.beam=2
a.cooldowns.aegis=0;local cancelled=a.beamsCancelled
assert(Run.cast(a,"aegis") and a.beam==0 and a.beamsCancelled==cancelled+1);eq(a.archiveExposedUntil-a.t,4.2)
a.weaponRanks={pulse=10};a.damage=1000000;a.fire=0
Run.step(a,.1);assert(a.bossPhase==2 and a.enemies[1].hp>0);eq(a.enemies[1].hp,68)
a.fire=0;a.archiveExposedUntil=a.t+100;Run.step(a,.1);assert(a.bossPhase==3 and a.enemies[1].hp>0);eq(a.enemies[1].hp,34)
a.fire=0;a.archiveExposedUntil=a.t+100;Run.step(a,.1)
assert(a.phase=="ended" and a.archiveWon and a.cores==protected and Run.reward(a).archiveWon and Run.reward(a).maxWorld==4)
local death=archive();death.hull=1;death.shield=0;death.bullets={{id=1,x=0,z=11.4,vx=0,vz=15,kind="ordnance",damage=1000}}
Run.step(death,.1);assert(death.phase=="ended" and death.win and not death.archiveWon and death.cores==death.campaignPayout)
-- Graph roundtrip preserves the same pack reference and sparse/mixed keys, including infinity.
local checkpoint=flight();checkpoint.phase="draft";checkpoint.offers={"pulse","aegis","hull"};checkpoint.merchantAt=math.huge
local pack={id=77,size=2,fire=3,tick=-1};checkpoint.enemies={{id=77,pack=pack},{id=78,pack=pack,packFollower=true}}
checkpoint.merchantSeen={[2]=true,[4]=false};checkpoint.routeHistory={"research"};checkpoint.signalCount=1
local record=Checkpoint.pack("run-1",1,checkpoint,.5)
local restored,id,seq,tick=Checkpoint.restore(record)
assert(id=="run-1" and seq==1 and tick==.5 and restored.phase=="draft" and restored.rng==checkpoint.rng and restored.critRng==checkpoint.critRng)
assert(restored.enemies[1].pack==restored.enemies[2].pack and restored.enemies[1].pack~=pack and restored.merchantAt==math.huge)
assert(restored.merchantSeen[2] and restored.merchantSeen[4]==false and restored.offers[3]=="hull" and restored.signalCount==1)
local bad=table.clone(record);bad.data=table.clone(record.data);bad.data.version=2;assert(not pcall(Checkpoint.restore,bad))
-- Resume identical deterministic simulation with actual enemies and timers.
local live=Run.new(123,{},"vanguard","rookie",nil,"standard",true)
Run.step(live,.1);for i=1,30 do Run.step(live,.1) end
local resumed=Checkpoint.restore(Checkpoint.pack("deterministic",1,live,0))
for _=1,20 do Run.step(live,.1);Run.step(resumed,.1) end
eq(live.t,resumed.t);eq(live.hull,resumed.hull);eq(live.shield,resumed.shield);assert(live.rng==resumed.rng and live.critRng==resumed.critRng and live.serial==resumed.serial and live.phase==resumed.phase and #live.enemies==#resumed.enemies)
-- Same profile key, lease fence, monotonic checkpoint, settlement and retry.
local p=FlightStore.claim(nil,"server-a",100)
p=assert(FlightStore.save(p,"server-a",record,true))
assert(not FlightStore.mutate(p,"server-a","purchase","buy","hull"))
assert(FlightStore.save(p,"server-a",record,true).flight.sequence==1)
local second=Checkpoint.pack("run-1",2,restored,0);p=assert(FlightStore.save(p,"server-a",second,false))
assert(not FlightStore.save(p,"server-a",record,false))
p=FlightStore.claim(p,"server-b",101)
assert(not FlightStore.claim(p,"server-a",100) and FlightStore.claim(p,"server-b",101).flightOwner=="server-b")
assert(not FlightStore.save(p,"server-a",second,false) and not FlightStore.settle(p,"server-a","reward","run-1",Run.reward(a)))
p=assert(FlightStore.settle(p,"server-b","reward","run-1",Run.reward(a)))
assert(p.flight==nil and p.cores==protected and p.stats.archiveCleared==1 and p.stats.maxWorld==4 and p.stats.finishedRuns==1)
local duplicate=assert(FlightStore.settle(p,"server-b","reward","run-1",Run.reward(a)));assert(duplicate.cores==p.cores and duplicate.stats.finishedRuns==1)
assert(not FlightStore.save(p,"server-b",record,true))
-- Even after the bounded receipt list rotates, a stale settlement cannot pay without a matching active checkpoint.
local rotated=Profile.clean(p);rotated.receipts={}
assert(not FlightStore.settle(rotated,"server-b","reward","run-1",Run.reward(a)))
local tutorial=Run.newFirstFlight(99,true);local tr=Checkpoint.pack("training",1,tutorial,0)
p=assert(FlightStore.save(p,"server-b",tr,true));p=assert(FlightStore.clearTraining(p,"server-b","training",true));assert(p.flight==nil and p.firstFlightSeen and p.cores==protected)
assert(Run.Choices.owned(Profile.clean({stats={maxWorld=4}}),"custodian_core"))
assert(not Run.Choices.owned(Profile.clean({stats={maxWorld=4},legacyCustodian=false}),"custodian_core"))
print("Continuation: two signal recovery paths, seeded courier, campaign choice, endless scaling/bank, three-phase archive and zero reward, legacy artifact migration, graph roundtrip, deterministic resume, stale-server fence and atomic settlement passed")
return true
-- Run from here so adding the test does not touch games.json, which republishes every game.
require("./curve")
