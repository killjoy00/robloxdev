local A=require("../src/shared/AudioPlan")
local Assets=require("../src/shared/AudioAssets")
local Run=require("../src/shared/Run")
local count=0; local seen={}
for _,key in ipairs(A.Keys) do
    count+=1
    local id=Assets[key]
    if id then assert(type(id)=="string" and id:match("^%d+$") and not seen[id],key);seen[id]=true
    else assert(Assets[A.Fallback[key]],"no sound for "..key) end
end
assert(count==24 and A.VoiceCap==16)
assert(A.musicKey(nil)=="starport" and A.musicKey({world=1})=="cruise" and A.musicKey({world=2})=="ion" and A.musicKey({world=3})=="foundry" and A.musicKey({world=4})=="citadel" and A.musicKey({world=4,mode="archive"})=="archive")
for _,key in ipairs(A.SectorKeys) do assert(type(Assets[key])=="string" and Assets[key]:match("^%d+$") and not seen[Assets[key]]);seen[Assets[key]]=true;count+=1 end
assert(count==29 and #A.SectorKeys==5)
for key in pairs(Assets) do assert(table.find(A.Keys,key) or table.find(A.SectorKeys,key),"unused sound "..key) end
for _,fallback in pairs(A.Fallback) do assert(Assets[fallback]) end
assert(A.engineGain(nil)==0 and A.engineGain({phase="draft"})==0 and A.engineGain({phase="combat",beam=1})<A.engineGain({phase="combat"}))
local state=A.new()
local function snap()
    return {phase="combat",t=1,world=1,boss=false,beam=0,beamEvent=0,hitId=0,castId=0,destroyId=0,shieldBreakId=0,friendlyFireId=0,weaponEvents={},slots={"aegis"},cooldowns={aegis=4},hull=100,maxHull=100}
end
local function has(events,key,group)
    for _,e in ipairs(events) do if e.key==key and (not group or e.group==group) then return true end end
    return false
end
local s=snap()
assert(has(A.events(state,s,0),"start","result"))
assert(#A.events(state,s,0)==0)
local n=table.clone(s); n.t=2; n.weaponEvents={{id=1,kind="pulse"},{id=2,kind="pulse"},{id=3,kind="arc"}}; n.friendlyFireId=1;n.lastFriendlyFire="seeker"
local ev=A.events(state,n,1); assert(#ev==3 and has(ev,"pulse","weapon") and has(ev,"arc","weapon") and has(ev,"seeker","weapon"))
assert(#A.events(state,n,1)==0)
local cast=table.clone(n); cast.castId=1;cast.lastCast="aegis";cast.beam=1;cast.shieldBreakId=1;cast.hitId=1
ev=A.events(state,cast,2); assert(has(ev,"shield","cast") and has(ev,"warning","alert") and has(ev,"impact","alert"))
assert(ev[1].priority>=ev[#ev].priority)
local beamBlocked=table.clone(cast);beamBlocked.beam=0;beamBlocked.beamEvent=1;beamBlocked.lastBeam="fired";beamBlocked.beamOutcome="blocked"
ev=A.events(state,beamBlocked,2.5);assert(has(ev,"shield","alert") and not has(ev,"beamfire","alert"))
local beamHit=table.clone(beamBlocked);beamHit.beamEvent=2;beamHit.beamOutcome="hull"
ev=A.events(state,beamHit,2.6);assert(has(ev,"beamfire","alert"))
local destroy=table.clone(cast);destroy.beamEvent=2;destroy.destroyId=1;destroy.lastDestroy="light";destroy.cooldowns={aegis=0}
ev=A.events(state,destroy,3);assert(has(ev,"explosion","destruction") and has(ev,"ready","ui"))
local boss=table.clone(destroy);boss.boss=true;boss.beam=0
ev=A.events(state,boss,4);assert(has(ev,"warning","alert"))
local a,b=A.mix(boss);assert(a==0 and b==.58)
boss.beam=1;a,b=A.mix(boss);assert(a==0 and b>.35 and b<.45)
local draft=table.clone(boss); draft.phase="draft";draft.beam=0;assert(has(A.events(state,draft,5),"card","ui"));a,b=A.mix(draft);assert(b==.27)
local finish=table.clone(draft);finish.phase="ended";finish.win=true;assert(has(A.events(state,finish,6),"victory","result"))
assert(#A.events(state,finish,7)==0)
A.events(state,nil,8);assert(has(A.events(state,s,9),"start","result"))
local extras=A.new(); A.events(extras,s,0)
local effect=table.clone(s);effect.castId=1;effect.lastCast="chrono";assert(has(A.events(extras,effect,1),"chrono","cast"))
local heavy=table.clone(effect);heavy.destroyId=1;heavy.lastDestroy="heavy";assert(has(A.events(extras,heavy,2),"bossexplosion","destruction"))
local lost=table.clone(heavy);lost.phase="ended";lost.win=false;assert(has(A.events(extras,lost,3),"defeat","result"))
local low=table.clone(s);low.hull=20; assert(has(A.events(state,low,10),"lowhull","alert")); assert(not has(A.events(state,low,11),"lowhull","alert"));assert(has(A.events(state,low,14),"lowhull","alert"))
-- Presentation event counters don't modify gameplay or pay rewards.
local r=Run.new(5,{},"vanguard");r.openerIndex=9;r.spawnIn=999;r.need=999;r.weaponRanks={}
r.enemies={{id=1,kind="scout",hp=0,maxHp=22,x=0,z=-9,speed=0,fire=999,interval=3,pressure=true}}
Run.step(r,.1);assert(r.destroyId==1 and r.kills==0 and r.xp==0)
r.shield=1;r.bullets={{id=2,x=0,z=11.4,vx=0,vz=15,kind="ordnance",damage=2}}
Run.step(r,.1);assert(r.shieldBreakId==1)
assert(Run.snapshot(r).destroyId==1 and Run.snapshot(r).shieldBreakId==1)
print("Audio: 29 sounds, adaptive music, telegraph ducking, deduplicated shots, cast/alert/ready cues and no-reward pressure destruction passed")
return true
