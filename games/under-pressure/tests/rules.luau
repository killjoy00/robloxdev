local R=require("../src/shared/Rules")
local function setup(rng,n)
 local s=R.new(100,rng or function() return .99 end,function()return .5 end)
 for i=1,n or 3 do assert(R.add(s,tostring(i),"Diver "..i,false)) end
 assert(R.start(s,"1",0));return s
end
local function choose(s,id,c,seq)
 return R.choose(s,id,s.match,s.round,s.turn,c,seq or 1,s.started)
end
local s=setup()
assert(choose(s,"1","stay"));assert(R.snapshot(s,"2").ownChoice==nil);assert(R.snapshot(s,"2").failure==nil)
assert(R.advance(s,s.deadline));assert(s.phase=="dive" and s.players["2"].total==1 and s.players["1"].status=="aboard")
assert(choose(s,"1","escape"));R.advance(s,s.deadline);assert(s.players["1"].total==4)
local draws=0
s=setup(function()draws+=1;return draws==7 and .01 or .99 end)
for _=1,8 do assert(choose(s,"1","stay"));R.advance(s,s.deadline) end
assert(s.last.depth==800)
assert(s.players["1"].total==0 and s.players["1"].status=="lost" and s.last.imploded)
s=setup(function()return .01 end)
assert(choose(s,"1","stay"));assert(choose(s,"2","stay"));R.advance(s,s.deadline)
assert(choose(s,"1","escape"));assert(choose(s,"2","stay"));R.advance(s,s.deadline)
assert(s.players["1"].total==6 and s.players["2"].total==0)
s=setup()
assert(choose(s,"1","stay",2));assert(not choose(s,"1","escape",1));assert(not R.choose(s,"2",s.match,s.round,s.turn,"stay",1,s.deadline))
s=setup(nil,100)
for round=1,6 do R.advance(s,s.deadline);if round<6 then R.advance(s,s.deadline) end end
assert(s.phase=="finished")
for _,p in pairs(s.players) do assert(p.total==6) end
print("Under Pressure: privacy, solo escape, solo implosion, deadlines, 100-player rules and six dives passed")

local earned=R.earnedVictories({matches=10,wins=1,deepest=600,solos=1});for _,id in ipairs(R.victories)do if id=="aurora" then assert(not earned[id])else assert(earned[id])end end
assert(not R.earnedVictories({matches=0}).bubble)
s=R.new(12,function()return .99 end);for i=1,3 do assert(R.add(s,tostring(i),"Diver",false))end
assert(R.identity(s,"1","octopus","plum","crown","teacup","spotlight"))
assert(not R.identity(s,"1","octopus","plum","crown","teacup","invalid"))
assert(R.start(s,"1",0));assert(not R.identity(s,"1","seal","mint","none","classic","confetti"))
assert(choose(s,"1","stay"));assert(R.react(s,"1","dance",0));assert(not R.react(s,"1","wave",.1));assert(R.snapshot(s,"2").ownChoice==nil)
R.advance(s,s.deadline);assert(s.solo=="1");assert(R.react(s,"2","heart",s.started));assert(choose(s,"1","escape"));R.advance(s,s.deadline);assert(s.soloOutcome.escaped and s.players["1"].soloEscapes==1)
for round=2,6 do R.advance(s,s.deadline);R.advance(s,s.deadline)end
assert(s.phase=="finished" and #s.players["1"].dives==6 and s.players["1"].total==9)
assert(R.add(s,"late","Late",false));assert(s.players.late.status=="spectator");assert(R.start(s,"1",s.started+1));assert(s.match==2 and s.players["1"].total==0 and s.players["1"].victory=="spotlight" and s.players.late.status=="aboard")
print("Cosmetic identity, unlock conditions, emote throttling, spectator interaction, full expedition and rematch passed")

-- The final diver can pass 800m and continue far beyond the old limit.
s=setup()
for i=1,10 do assert(choose(s,"1","stay"));assert(R.advance(s,s.deadline));assert(s.phase=="dive");local snap=R.snapshot(s,"1");assert(snap.points==R.pointsAt(s.turn) and snap.nextPoints==R.pointsAt(s.turn+1));assert(snap.failure==nil and R.hazardAt(s.turn)<1);if snap.depth==800 then assert(snap.points==36 and snap.nextPoints==45)end;if snap.depth==900 then assert(snap.points==45 and snap.nextPoints==55)end end
assert(R.snapshot(s,"1").depth==1100);assert(choose(s,"1","escape"));R.advance(s,s.deadline);assert(s.players["1"].total==67 and s.soloOutcome.depth==1100 and s.soloOutcome.escaped);assert(R.hazardAt(10000)==.60)
-- A single roll applies to every remaining diver; escapes are resolved first.
draws=0;s=setup(function()draws+=1;return draws==7 and .01 or .99 end)
for i=1,7 do for id in pairs(s.players) do assert(choose(s,id,"stay"))end;assert(R.advance(s,s.deadline))end
assert(R.snapshot(s,"1").depth==800);assert(choose(s,"1","escape"));assert(choose(s,"2","stay"));assert(choose(s,"3","stay"));R.advance(s,s.deadline);assert(draws==7 and s.last.imploded and #s.last.lost==2 and s.players["1"].total==39 and s.players["2"].total==0 and s.players["3"].total==0)
print("Unbounded descent, shared deep-water implosion and deep cash-out passed")

-- Escape incentives are batch-resolved, deliberate-only, and never retroactive.
s=setup();assert(choose(s,"1","escape"));assert(choose(s,"2","stay"));assert(choose(s,"3","stay"));R.advance(s,s.deadline);assert(s.players["1"].earned==2 and s.players["1"].soloLaunchBonus==1 and #s.last.bonuses==1)
s=setup();assert(choose(s,"1","stay"));assert(choose(s,"2","stay"));R.advance(s,s.deadline);assert(s.players["3"].earned==1 and #s.last.bonuses==0)
s=setup(function()return .01 end,4);for i=1,3 do assert(choose(s,tostring(i),"stay"))end;assert(choose(s,"4","escape"));R.advance(s,s.deadline);assert(choose(s,"1","escape"));assert(choose(s,"2","escape"));assert(choose(s,"3","stay"));R.advance(s,s.deadline);assert(s.players["1"].total==5 and s.players["2"].total==5 and s.players["3"].total==0 and s.players["4"].total==2);assert(#s.last.bonuses==2 and s.players["4"].closeCalls==0);assert(not R.advance(s,s.started));assert(s.players["1"].total==5)
local function profile(sample)
 local q=R.new(3,function()return .05 end,function()return sample end);for i=1,3 do assert(R.add(q,tostring(i),"Diver",false))end;R.start(q,"1",0)
 for i=1,2 do assert(choose(q,"1","stay"));assert(choose(q,"2","stay"));R.advance(q,q.deadline)end
 return q
end
local sturdy,fragile=profile(0),profile(1);assert(sturdy.phase=="dive" and fragile.phase=="break")
for _,q in ipairs({sturdy,fragile})do local snap=R.snapshot(q,"1");assert(snap.fragility==nil and snap.riskRandom==nil and snap.risk==nil and snap.failure==nil)end
assert(R.hazardAt(10000,fragile.fragility)<1)
local samples=0;s=R.new(3,function()return .99 end,function()samples+=1;return samples==1 and 0 or 1 end);for i=1,3 do R.add(s,tostring(i),"Diver",false)end;R.start(s,"1",0);assert(s.fragility==.65);R.advance(s,s.deadline);R.advance(s,s.deadline);assert(math.abs(s.fragility-1.35)<.00001)
print("Solo Launch, Close Call, timeout protection, private varying risk and resampling passed")

local T=require("../src/shared/Tutorial")
local function lesson(choices)
 local t=T.new(R,"learn","Learner",{animal="rabbit",suit="rose",accessory="bow",pod="bubble"},-1)
 assert(T.start(t,100));local snap=T.snapshot(t);assert(snap.tutorial and snap.rounds==1 and #snap.players==3 and snap.ownChoice==nil)
 local n=0;while t.state.phase=="dive"do n+=1;local c=choices[n];if c and t.state.players.learn.status=="aboard" then assert(T.choose(t,t.state.match,t.state.round,t.state.turn,c,1,t.state.started))end;assert(T.advance(t,t.state.deadline));assert(n<=3)end
 assert(t.state.phase=="finished" and #t.state.players.learn.dives==1);return t
end
local guided=lesson({"stay","stay","escape"});assert(guided.state.players.learn.total==9 and guided.state.last.imploded and guided.state.players["lesson-fin"].total==0)
assert(lesson({"stay","stay","stay"}).state.players.learn.total==0)
assert(lesson({"escape"}).state.players.learn.total==1)
assert(lesson({}).state.players.learn.total==1)
print("Guided training: real choice/deadline/bonus rules; isolated single dive; alternate choices and timeout passed")

local intermission=R.new(12);for _,id in ipairs({"a","b","c"})do assert(R.add(intermission,id,id,false))end
assert(R.start(intermission,"a",100));assert(intermission.deadline-intermission.started==6.5)
local endAt=intermission.deadline;assert(R.advance(intermission,endAt));assert(intermission.phase=="break" and intermission.deadline-endAt==20)
assert(not R.advance(intermission,endAt+19.99));assert(intermission.round==1)
assert(R.advance(intermission,endAt+20));assert(intermission.round==2 and intermission.deadline-intermission.started==6.5)
print("Twenty-second intermission and unchanged 6.5-second decision window verified")

local cautious=R.botStayChance(5,"Cautious",3,0,0,4);local dare=R.botStayChance(5,"Daredevil",3,0,0,4)
assert(dare>cautious and R.botStayChance(5,"Daredevil",5,0,20,4)>dare)
assert(R.botStayChance(5,"Cautious",3,0,0,1)<cautious and R.botStayChance(5,"Daredevil",3,0,0,1)>dare)
assert(R.botStayChance(100,"Reckless",3,0,0,3)<R.botStayChance(7,"Reckless",3,0,0,3))
for _,entry in ipairs(R.bots)do for turn=1,100 do local chance=R.botStayChance(turn,entry[2],6,10,50,1);assert(chance>0 and chance<1)end end
print("Distinct bot risk curves, score-aware decisions and solo personalities passed")

-- Preserve legacy cosmetic defaults and make new rewards explicit and monotonic.
local C=require("../src/shared/CosmeticCatalog")
local Route=require("../src/shared/Routing")
assert(C.allowed({},"animal","otter") and C.allowed({},"suit","ice") and C.allowed({},"pod","teacup"))
assert(not C.allowed({},"animal","golden_otter") and not C.allowed({},"pod","jelly"))
local owned=C.earn({wins=5,deepest=800,matches=5,online=10,closeCalls=5,solos=3,soloLaunches=5,dives=60},{confetti=true})
local expanded=C.earn({wins=5,deepest=800,matches=15,online=10,closeCalls=5,solos=5,soloLaunches=5,dives=90,weekly=1},owned)
for category,values in pairs(C.rewards)do for value,rule in pairs(values)do
 local expected=({wins=5,deepest=800,matches=5,online=10,closeCalls=5,solos=3,soloLaunches=5,dives=60})[rule.stat] or 0
 assert(C.allowed(owned,category,value)==(expected>=rule.goal))
 assert(C.allowed(expanded,category,value));assert(C.allowed(C.earn({},expanded),category,value));assert(not C.allowed({},category,value))
end end
assert(C.title({solos=3})=="Last Aboard Legend")
assert(Route.code("0123-4567-abcd")=="01234567ABCD" and not Route.code("bad") and not Route.code({}))
local function lobby(job,count,phase,at,depart)return {value={job=job,count=count,capacity=100,public=true,phase=phase,place=123,at=at,depart=depart}}end
local found=Route.best({lobby("self",99,"lobby",100),lobby("full",100,"lobby",100),lobby("active",90,"dive",100),lobby("stale",80,"lobby",70),lobby("leaving",50,"lobby",100,104),lobby("smaller",3,"lobby",100),lobby("best",12,"lobby",100,110)},"self",123,100)
assert(found and found.job=="best")
assert(not Route.best({lobby("self",99,"lobby",100)},"self",123,100))
print("Earned cosmetic catalog, grandfathered free looks, monotonic ownership, party code and lobby selection passed")
-- CPU benchmark for actual game rules; not a network or graphics benchmark.
local started=os.clock();local advances=0;local reactions=0;local snapshots=0
for gameIndex=1,20 do
 local m=R.new(100,function()return .999 end,function()return .5 end)
 for j=1,100 do assert(R.add(m,tostring(j),"Diver "..j,false))end
 assert(R.start(m,"1",0))
 while m.phase~="finished" do
  if m.phase=="dive" then
   for j=1,100 do local id=tostring(j);local p=m.players[id];if p.status=="aboard" then assert(R.choose(m,id,m.match,m.round,m.turn,(m.turn>=3 or (j%3==0 and m.turn==1)) and "escape" or "stay",1,m.started))end;if R.react(m,id,"wave",m.started)then reactions+=1 end end
   local public=R.snapshot(m,nil);assert(#public.players==100 and public.ownChoice==nil and public.fragility==nil);snapshots+=1
  end
  assert(R.advance(m,m.deadline));advances+=1;assert(advances<1000)
 end
end
print(string.format("100-diver rule stress: 20 matches, %d transitions, %d reactions, %d snapshots, %.4fs CPU",advances,reactions,snapshots,os.clock()-started))

local HQ=require("../src/shared/HarborQueue")
local hq=HQ.new(100)
assert(HQ.board(hq,"a","kelp",0));assert(HQ.board(hq,"b","kelp",0));assert(not hq.bays.kelp.due)
assert(HQ.board(hq,"c","kelp",0));assert(hq.bays.kelp.due==12)
assert(HQ.board(hq,"d","coral",0));assert(HQ.board(hq,"e","coral",1));assert(HQ.board(hq,"f","coral",2));assert(hq.bays.coral.due==14)
assert(HQ.board(hq,"c","coral",3));assert(not hq.bays.kelp.due and HQ.count(hq.bays.coral)==4)
assert(HQ.board(hq,"c","kelp",4));assert(hq.bays.kelp.due==16)
assert(HQ.board(hq,"solo","practice",0));assert(not HQ.board(hq,"other","practice",0))
assert(not HQ.begin(hq,"practice",4,function()return true end));local ids=HQ.begin(hq,"practice",5,function()return true end);assert(#ids==1 and ids[1]=="solo")
assert(not HQ.board(hq,"solo","kelp",6));HQ.finish(hq,"practice");assert(not hq.byPlayer.solo)
local coral=HQ.begin(hq,"coral",14,function(id)return id~="e"end);assert(not coral and not hq.byPlayer.e and not hq.bays.coral.due)
local kelp=HQ.begin(hq,"kelp",16,function()return true end);assert(#kelp==3 and kelp[1]=="a" and kelp[3]=="c")
HQ.finish(hq,"kelp");assert(not hq.byPlayer.a and hq.byPlayer.d=="coral")
for i=1,100 do assert(HQ.board(hq,"p"..i,"kelp",20))end
assert(not HQ.board(hq,"overflow","kelp",20));local group=HQ.begin(hq,"kelp",32,function()return true end);assert(#group==100)
HQ.finish(hq,"kelp");assert(HQ.count(hq.bays.kelp)==0 and HQ.count(hq.bays.coral)==2)
print("Harbor: independent queues, switching, cancellation, solo, capacity 100, no unboarded launch passed")

-- The physical boundaries match the visible piers and leave the shoreline walkable.
local HL=require("../src/shared/HarborLayout")
assert(HL.inBay("kelp",-40,-25) and HL.inBay("coral",0,-14) and HL.inBay("practice",40,-25))
assert(not HL.inBay("kelp",0,-25) and not HL.inBay("kelp",-40,18) and not HL.inBay("invalid",0,0))
assert(HL.onDock(0,29) and HL.onDock(-40,-28) and not HL.onDock(-20,-29) and not HL.onDock(0,-45))
local shellIds={};for _,shell in ipairs(HL.shells)do assert(not shellIds[shell.id] and HL.onDock(shell.x,shell.z));shellIds[shell.id]=true end;assert(#HL.shells==5)
print("Harbor layout: visible boarding boundaries, safe dock and five distinct reachable shell locations passed")

local Progress=require("../src/shared/Progression")
local ShipCatalog=require("../src/shared/ShipCatalog")
local t=86400000*21000;local progress=Progress.normalize(nil);local dives={};for i=1,6 do dives[i]={round=i,outcome="escaped",depth=400,closeCallBonus=2,solo=true}end
for i=1,7 do Progress.add(progress,{id=tostring(i),at=t+i,rank=1,total=42,practice=i>3,eligibleOnline=i<=3,dives=dives})end
local view=Progress.view(progress,{matches=7,dives=42},t);assert(view.weeklyDone==3 and view.weeklyReward and view.weekScore==42 and view.weekDepth==400 and view.discoveries["6"] and view.level.level>1)
assert(ShipCatalog.allowed("aurora",{},progress) and not ShipCatalog.allowed("gold",{wins=4},progress) and not ShipCatalog.allowed("bad",{},progress))
local practice=Progress.normalize(nil);Progress.add(practice,{at=t,practice=true,rank=1,total=999,dives=dives});assert(Progress.view(practice,{},t).dayScore==0)
local later=Progress.view(progress,{},t+86400000*8);assert(later.weeklyDone==0 and later.weeklyReward and later.discoveries["1"])
print("Progression: UTC windows, online-only boards, permanent journal and weekly unlock passed")

local Events=require("../src/shared/Events");local dayMs=86400000;local monday=4*dayMs;local saturday=monday+5*dayMs+18*3600000
assert(not Events.view(saturday-1).active and Events.view(saturday).active and not Events.view(monday+7*dayMs).active)
assert(Events.admit(saturday,saturday+1000,true)==tostring(saturday) and not Events.admit(saturday,saturday+1000,false))
assert(not Events.admit(saturday-1,saturday+1000,true) and not Events.admit(saturday,monday+7*dayMs+1800001,true))
local cupP=Progress.normalize(nil);for i=1,3 do Progress.add(cupP,{id="cup"..i,at=saturday+10000+i,startedAt=saturday,rank=1,total=30+i,practice=false,eligibleOnline=true,dives=dives})end
local cupV=Progress.view(cupP,{},saturday+20000).cup;assert(cupV.best==33 and cupV.completed==3 and ShipCatalog.allowed("cup",{},cupP))
assert(not ShipCatalog.allowed("patron",{},cupP,false) and ShipCatalog.allowed("patron",{},cupP,true))
local Patron=require("../src/shared/PatronCatalog");assert(Patron.configured() and Patron.id==2108767654 and Patron.recommendedRobux==79)
print("Weekend Cup boundaries, human-only admission, earned event paint and exact cosmetic patron pass passed")
