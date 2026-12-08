local L=require("../src/shared/ProfileLedger")
local function record(i,practice)
 local dives={{round=1,outcome="escaped",depth=i==1 and 1500 or 100,solo=i==1,closeCallBonus=2,soloLaunchBonus=1}}
 for round=2,6 do table.insert(dives,{round=round,outcome="lost",depth=200})end
 return {id="game:"..i,at=i,rank=i==1 and 1 or 2,total=i==1 and 999 or i,practice=practice,dives=dives}
end
local p=L.normalize({records={record(1,false),record(1,false)},unlocked={spotlight=true}})
assert(p.lifetime.matches==1 and p.lifetime.best==999 and p.unlocked.spotlight)
for i=2,1200 do p=L.apply(p,record(i,i%2==0),nil,0)end
local s=L.summary(p)
assert(#p.records==100 and #p.receipts==1024 and s.matches==1200 and s.wins==1 and s.deepest==1500 and s.solos==1)
assert(s.online==600 and s.practice==600 and s.closeCalls==1200 and s.soloLaunches==1200 and s.best==1200)
L.apply(p,record(1200,true),nil,0);L.apply(p,record(1,false),nil,0)
assert(L.summary(p).matches==1200)
local copy=L.copy(p);L.apply(copy,record(1201,false),{animal="otter"},1201)
assert(L.summary(p).matches==1200 and L.summary(copy).matches==1201)
L.apply(copy,nil,{animal="cat"},1000);assert(copy.identity.animal=="otter")
assert(L.normalize(copy).lifetime.matches==1201)
print("Lifetime migration, replay, bounded history and records passed")

local Progress=require("../src/shared/Progression")
local time=86400000*21000;local six={};for i=1,6 do six[i]={round=i,outcome="escaped",depth=400}end
local a={id="new:1",at=time,rank=1,total=60,practice=false,eligibleOnline=true,dives=six}
local pp=L.normalize({records={a,a}});assert(Progress.view(pp.progress,L.summary(pp),time).daily[1].value==1)
L.apply(pp,a,nil,0);assert(pp.progress.days[tostring(Progress.keys(time))].matches==1)
L.apply(pp,{id="new:2",at=time+1,rank=1,total=999,practice=false,eligibleOnline=true,dives={{round=1,outcome="escaped",depth=900}}},nil,0);assert(Progress.view(pp.progress,L.summary(pp),time).dayScore==60 and pp.progress.days[tostring(Progress.keys(time))].matches==1)
local cp=L.copy(pp);L.apply(cp,{id="new:3",at=time+2,rank=1,total=80,practice=false,eligibleOnline=true,dives=six},nil,0);assert(Progress.view(cp.progress,L.summary(cp),time).dayScore==80 and Progress.view(pp.progress,L.summary(pp),time).dayScore==60)
print("Progression migration, incomplete-match exclusion, duplicate receipt and copy isolation passed")

assert(L.summary(pp).matches==1 and L.summary(pp).wins==1 and L.summary(pp).best==60)
local dup=table.clone(six);dup[6]=dup[5];L.apply(pp,{id="duplicate-round",at=time+10,rank=1,total=999,dives=dup},nil,0);assert(L.summary(pp).matches==1)
assert(L.summary(L.normalize({records={{id="legacy-partial",at=1,rank=1,total=5,dives={{round=1,outcome="escaped"}}}}})).matches==1,"legacy totals must not be silently rewritten")
print("New partial/duplicate-round records rejected; legacy totals retained")
