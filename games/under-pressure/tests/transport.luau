local R=require("../src/shared/Rules")
local s=R.new(100,function()return .99 end)
for i=1,100 do assert(R.add(s,tostring(i),"Diver "..i,false))end
assert(R.start(s,"1",0))
assert(R.choose(s,"1",s.match,s.round,s.turn,"stay",1,1))
assert(R.choose(s,"2",s.match,s.round,s.turn,"escape",1,1))
local public=R.snapshot(s,nil)
assert(#public.players==100 and public.ownChoice==nil and public.choices==nil and public.fragility==nil)
for _,p in ipairs(public.players)do assert(p.choice==nil and p.ownChoice==nil and p.fragility==nil)end
assert(R.snapshot(s,"1").ownChoice.choice=="stay" and R.snapshot(s,"2").ownChoice.choice=="escape")
for i=1,100 do assert(R.react(s,tostring(i),"wave",2))end
assert(#s.messages==24 and s.messages[#s.messages].id==100)
assert(R.snapshot(s,nil).ownChoice==nil)
print("100-diver public snapshot privacy and bounded reaction history passed")

local Routing=require("../src/shared/Routing")
local id="f062b018-436f-4fae-8445-0432518c82f3";local place=111700655370661;local now=1000
assert(Routing.reservedId(id)==id and not Routing.reservedId("access-code") and not Routing.reservedId(id.."x"))
local ticket={privateId=id,place=place,expires=now+1800,mode="practice",ids={"17"}}
assert(Routing.expeditionTicket(ticket,id,place,now)==ticket)
assert(not Routing.expeditionTicket(ticket,"f062b018-436f-4fae-8445-0432518c82f4",place,now))
assert(not Routing.expeditionTicket(ticket,id,place+1,now))
assert(not Routing.expeditionTicket(ticket,id,place,now+1800))
ticket.ids={"17","18"};assert(not Routing.expeditionTicket(ticket,id,place,now));ticket.mode="public";assert(not Routing.expeditionTicket(ticket,id,place,now));ticket.ids={"17","18","19"};assert(Routing.expeditionTicket(ticket,id,place,now));ticket.ids={"17","18","17"};assert(not Routing.expeditionTicket(ticket,id,place,now))
assert(Routing.partyEntry({privateId=id,place=place,expires=now+7200},place,now));assert(not Routing.partyEntry({privateId="access",place=place,expires=now+7200},place,now))
assert(Routing.retryDelay(1,"TransferError")==1.5 and Routing.retryDelay(2,"Flooded")==5 and not Routing.retryDelay(3,"Failure") and not Routing.retryDelay(1,"Unauthorized"))
print("Modern reserved-server ID, ticket roster and bounded transfer retries passed")

-- Match the documented engine API: first insert returns false, overwrite
-- returns true, service failure throws. Both success values must proceed.
local function fakeMemory(sorted)
 local entries={};local mock={entries=entries,fail=false,calls=0}
 function mock:SetAsync(key,value,expiry,...)
  self.calls+=1
  if self.fail then error("mock storage unavailable")end
  if sorted then assert(select("#",...)<=1)else assert(select("#",...)==0)end
  local old=entries[key]~=nil
  entries[key]={value=value,ttl=expiry,sortKey=(...)}
  return old
 end
 return mock
end
local hm=fakeMemory(false);local sm=fakeMemory(true)
-- Real departure shape, including a newly generated reservation and a
-- roster rewrite after a member leaves. Successful writes are not confused
-- with the API's overwrite flag.
local trip={privateId=id,place=place,expires=now+1800,mode="public",ids={"17","18","19","20"}}
assert(Routing.writeMemory(hm,id,trip,1800)==true)
assert(hm.calls==1 and hm.entries[id].value==trip and hm.entries[id].ttl==1800)
local reduced=table.clone(trip);reduced.ids={"17","18","19"}
assert(Routing.writeMemory(hm,id,reduced,1800)==true and #hm.entries[id].value.ids==3)
local invite={place=place,expires=now+1200,bay="kelp",job=id}
assert(Routing.writeMemory(hm,"invite",invite,1200) and hm.entries.invite.value==invite)
local party={privateId=id,place=place,expires=now+7200}
assert(Routing.writeMemory(sm,"party",party,7200) and sm.entries.party.ttl==7200)
local directory={job=id,count=3}
assert(Routing.writeMemory(sm,"lobby",directory,25,3) and sm.entries.lobby.sortKey==3)
assert(Routing.writeMemory(sm,"lobby",directory,25,4) and sm.entries.lobby.sortKey==4)
hm.fail=true;sm.fail=true
assert(not Routing.writeMemory(hm,"unavailable",trip,1800) and hm.entries.unavailable==nil)
assert(not Routing.writeMemory(hm,id,trip,1800) and hm.entries[id].value==reduced)
assert(not Routing.writeMemory(sm,"unavailable",party,7200) and sm.entries.unavailable==nil)
assert(not Routing.writeMemory(sm,"lobby",directory,25,8) and sm.entries.lobby.sortKey==4)
print("MemoryStore first insert, overwrite, roster rewrite, invite, party, discovery and thrown-failure contract passed")


local Crew=require("../src/shared/CrewSession")
local crew=Crew.new();local players={a={connected=true},b={connected=true},c={connected=true},bot={bot=true,connected=true}}
local ready=function(_)return true end
Crew.client(crew,"a");Crew.client(crew,"b")
local view,go=Crew.arrival(crew,players,ready,3,3,35,1);assert(view.ready==2 and not go and not view.due)
Crew.client(crew,"c");view,go=Crew.arrival(crew,players,ready,3,3,35,2);assert(view.due==6 and not go)
players.c.connected=false;view,go=Crew.arrival(crew,players,ready,3,3,35,5);assert(not view.due and not go)
players.c.connected=true;view,go=Crew.arrival(crew,players,ready,3,3,35,7);assert(view.due==11);view,go=Crew.arrival(crew,players,ready,3,3,35,11);assert(go)
Crew.reset(crew);assert(not Crew.vote(crew,"bot",1,1,players));assert(not Crew.vote(crew,"a",0,1,players))
assert(Crew.vote(crew,"a",1,1,players));assert(Crew.vote(crew,"b",1,1,players));view,go=Crew.rematch(crew,players,ready,3,20);assert(view.votes==2 and not go and not view.due)
assert(Crew.vote(crew,"c",1,1,players));view,go=Crew.rematch(crew,players,function(id)return id~="c"end,3,21);assert(not view.due and view.rematchReady==2)
view,go=Crew.rematch(crew,players,ready,3,22);assert(view.due==27 and not go)
Crew.unvote(crew,"b");view,go=Crew.rematch(crew,players,ready,3,26);assert(not view.due and not go)
assert(Crew.vote(crew,"b",1,1,players));view,go=Crew.rematch(crew,players,ready,3,30);assert(view.due==35);view,go=Crew.rematch(crew,players,ready,3,35);assert(go)
Crew.remove(crew,"c");players.c.connected=false;view,go=Crew.rematch(crew,players,ready,3,36);assert(not go and not view.due)
local solo=Crew.new();Crew.client(solo,"a");assert(Crew.vote(solo,"a",1,1,{a=players.a,bot=players.bot}));view,go=Crew.rematch(solo,{a=players.a,bot=players.bot},ready,1,40);assert(view.due==45 and view.humans==1)
local Recap=require("../src/shared/ExpeditionRecap")
local recap=Recap.build({id="rec",total=9,rank=2,dives={{round=2,depth=500,outcome="lost",points=0},{round=1,depth=300,points=9,outcome="escaped",basePoints=6,closeCallBonus=2,soloLaunchBonus=1,solo=true}}})
assert(recap.dives[1].points==9 and recap.dives[2].total==9 and recap.dives[6].outcome=="not played")
assert(recap.banked==1 and recap.lost==1 and recap.bonuses==3 and recap.biggestLoss==10 and recap.deepest==300 and recap.lastAboard==1 and not recap.complete)
assert(not Recap.build({dives={}}))
print("Arrival readiness, opt-in rematch, disconnect cancellation, save gate and personal recap passed")

local HQ=require("../src/shared/HarborQueue");local mega=HQ.new(100);assert(not HQ.board(mega,"1","mega",0));HQ.setMega(mega,true,0);for i=1,11 do assert(HQ.board(mega,tostring(i),"mega",0))end;assert(not mega.bays.mega.due);assert(HQ.board(mega,"12","mega",0));assert(mega.bays.mega.due==20);assert(not HQ.begin(mega,"mega",19,function()return true end));local roster=HQ.begin(mega,"mega",20,function()return true end);assert(#roster==12);HQ.finish(mega,"mega");local small=HQ.new(11);HQ.setMega(small,true,0);assert(not HQ.board(small,"1","mega",0));HQ.board(mega,"1","mega",21);local released=HQ.setMega(mega,false,22);assert(#released==1 and not mega.byPlayer["1"]);assert(Routing.minimum("mega")==12)
local mt={privateId=id,place=place,expires=now+1800,mode="mega",ids={}};for i=1,11 do table.insert(mt.ids,tostring(i))end;assert(not Routing.expeditionTicket(mt,id,place,now));table.insert(mt.ids,"12");assert(Routing.expeditionTicket(mt,id,place,now))
local hl=require("../src/shared/HarborLayout");assert(hl.onDock(77,-9) and hl.inBay("mega",80,-25) and not hl.inBay("coral",80,-25))
local rows={{value={job="a",place=place,public=true,phase="lobby",count=50,capacity=100,at=now,bays={{id="kelp",count=1,min=3,capacity=100,open=true}}}},{value={job="b",place=place,public=true,phase="lobby",count=10,capacity=100,at=now,bays={{id="mega",count=10,min=12,capacity=100,open=true}}}},{value={job="c",place=place,public=true,phase="lobby",count=3,capacity=100,at=now,bays={{id="kelp",count=3,min=3,capacity=100,open=true,depart=now+4}}}}}
assert(Routing.bestCrew(rows,"own",place,now).job=="b");assert(Routing.bestCrew(rows,"own",place,now,"mega").bay=="mega");assert(not Routing.bestCrew(rows,"own",place,now+21,"mega"))
assert(Routing.inviteToken("DT:"..id)==id and not Routing.inviteToken("DT:bad"))
assert(Routing.inviteEntry({job=id,bay="kelp",place=place,expires=now+30},place,now));assert(not Routing.inviteEntry({job=id,bay="kelp",place=place,expires=now},place,now));assert(not Routing.inviteEntry({job="bad",bay="kelp",place=place,expires=now+30},place,now))
local G=require("../src/shared/RescueGames");local game=G.new(17);local before=game.bubble;assert(not G.pop(game,before%6+1));assert(G.pop(game,before) and game.pops==1 and game.bubble~=before);local a,c;for i=2,6 do if game.tiles[i]==game.tiles[1]then a=i else c=i end end;assert(G.flip(game,1,0) and G.flip(game,c,0));assert(not G.flip(game,a,.1));assert(G.tick(game,.7));assert(G.flip(game,1,1) and G.flip(game,a,1) and game.pairs==1);assert(not G.flip(game,a,2))
print("Mega event admission and capacity, live queue ranking, invite validation, and local rescue games passed")

-- The HUD joins idempotently; only the physical toggle can disembark.
local q=HQ.new(100);assert(HQ.board(q,"pilot","kelp",0,true));assert(HQ.board(q,"pilot","kelp",1,true));assert(q.byPlayer.pilot=="kelp" and HQ.count(q.bays.kelp)==1)
assert(HQ.board(q,"pilot","kelp",2));assert(not q.byPlayer.pilot)
HQ.board(q,"other","coral",3,true);local localBay=Routing.localCrew(HQ.snapshot(q),"pilot",3,"regular");assert(localBay.bay=="coral" and localBay.count==1)
assert(Routing.preferLocal(localBay,{score=localBay.score+100}));assert(not Routing.preferLocal(localBay,{score=localBay.score+300}))
HQ.board(q,"pilot","kelp",4,true);assert(Routing.localCrew(HQ.snapshot(q),"pilot",4,"regular").own)
assert(Routing.bestCrew(rows,"own",place,now,"regular").job=="a")
assert(not Routing.localCrew(HQ.snapshot(q),"stranger",4,"mega"))
print("Idempotent boarding, local queue preference and regular/Mega discovery separation passed")

-- Capture is a replay of the existing publicly accessible guided lesson.
local CapturePlan=require("../src/shared/CapturePlan");local TR=require("../src/shared/Tutorial");local RR=require("../src/shared/Rules")
assert(CapturePlan.safeHarbor({harbor=true,phase="lobby",bays={}},"u"))
assert(not CapturePlan.safeHarbor({harbor=true,phase="lobby",bays={{members={"u"}}}},"u"))
assert(not CapturePlan.safeHarbor({harbor=false,phase="lobby"},"u"))
assert(not CapturePlan.choice(1,.5) and CapturePlan.choice(1,.65)=="stay" and CapturePlan.choice(2,.7)=="stay" and CapturePlan.choice(3,.7)=="escape")
local demo=TR.new(RR,"u","Practice",nil,-100);assert(TR.start(demo,100))
for turn=1,3 do
 local state=demo.state;assert(state.turn==turn and state.phase=="dive")
 local action=CapturePlan.choice(turn,.8);assert(TR.choose(demo,state.match,state.round,state.turn,action,1,state.started+.8))
 assert(TR.advance(demo,state.deadline))
end
local shot=TR.snapshot(demo);assert(shot.tutorial and shot.phase=="finished" and shot.rounds==1)
assert(demo.state.players.u.status=="escaped" and demo.state.players.u.total>0 and demo.state.last.imploded)
assert(CapturePlan.intro+3*6.5+CapturePlan.hold<CapturePlan.limit and CapturePlan.limit<30)
print("Capture replay uses the actual guided lesson, preserves normal timing, and fits the native capture limit")

-- Responsive phone HUD: model the actual core-safe sizes after Roblox top bar/notches.
local ML=require("../src/shared/MobileLayout");local CL=require("../src/shared/CrewLayout")
for _,size in ipairs({{570,240},{667,284},{780,320},{844,350},{390,650},{320,480},{768,1024},{1280,720}})do
 local w,h=size[1],size[2];local p=ML.plan(w,h)
 assert(p.console<h and p.sceneHeight>0)
 if p.compact then assert(p.sceneHeight>=h*.43,"mobile world squeezed");assert(p.console<=h*.34 or not p.short);assert(p.harbor<h*.46);assert(p.short and p.console*.65>=44 or not p.short and p.console*.31>=44)end
 for _,count in ipairs({1,3,8,12,32,100})do
  local roster={};for i=1,count do table.insert(roster,{id=tostring(i)})end
  local fit=ML.fit(CL.seats(roster),w/h,p.sceneHeight/h);assert(fit and fit.distance>=13 and fit.distance<350 and fit.y>0)
 end
end
assert(ML.plan(667,284).short and ML.plan(390,650).compact and not ML.plan(1280,720).compact)
print("Phone safe-area budgets, touch decision height and actual-seat camera fit passed for 1–100 divers")

-- Phone result presentation and drawer lifecycle: a new active choice takes
-- precedence, but reaction/private/profile snapshots do not close menus.
assert(ML.closeForDecision(true,"4:2:3:dive","4:2:4:dive",true))
assert(not ML.closeForDecision(true,"4:2:3:dive","4:2:3:dive",true))
assert(not ML.closeForDecision(true,"4:2:3:dive","4:2:4:dive",false))
assert(not ML.closeForDecision(false,"4:2:3:dive","4:2:4:dive",true))
for _,phase in ipairs({"break","finished"})do
 local result,console=ML.presentation(true,phase,false,false,true);assert(result and not console)
 result,console=ML.presentation(true,phase,false,true,true);assert(not result and not console)
 result,console=ML.presentation(true,phase,false,false,false);assert(not result and console)
 result,console=ML.presentation(false,phase,false,false,true);assert(result and console)
end
local result,console=ML.presentation(true,"dive",true,true,true);assert(not result and console)
result,console=ML.presentation(true,"dive",false,true,false);assert(not result and not console)
result,console=ML.presentation(true,"dive",false,true,false,true);assert(not result and console)
result,console=ML.presentation(true,"break",false,true,true,true);assert(not result and console)
local watchPlayers={{id="own",status="escaped",total=12},{id="tie",status="aboard",total=12},{id="lead",status="aboard",total=20},{id="late",status="spectator",total=100}};for i=1,96 do table.insert(watchPlayers,{id="bot"..i,status="aboard",total=0})end
local watchState={phase="dive",points=6,players=watchPlayers,fragility=.7,ownChoice={choice="stay"}}
local live=ML.rescueView(watchState,"own");assert(live.watching and live.rank==2 and live.leader==20 and live.points==6 and #live.preview==4 and live.preview[1].id=="lead" and live.fragility==nil and live.ownChoice==nil)
live=ML.rescueView(watchState,"own","tie");assert(live.focus=="tie" and #live.preview==1 and live.preview[1].id=="tie")
assert(ML.rescueView(watchState,"own","late").focus==nil);assert(ML.rescueView(watchState,"own","own").focus==nil)
local soloView=ML.rescueView({phase="dive",points=8,players={watchPlayers[1],watchPlayers[2]}},"own");assert(#soloView.preview==1 and soloView.preview[1].id=="tie")
watchState.phase="break";assert(not ML.rescueView(watchState,"own","tie").watching)
print("Rescue public score, tied ranks, last aboard and bounded Mega preview passed")
for _,size in ipairs({{570,240},{667,284},{780,320},{844,350},{390,650},{320,480}})do
 local plan=ML.plan(size[1],size[2]);local h=ML.outcomeHeight(plan)
 assert(h>=130 and plan.strip+4+h+52+8<=plan.h,"outcome clipped or too small")
end
print("Phone result sizing, drawer coexistence and timed-choice priority passed")

-- A phone shows a readable close-up, not a miniature 100-diver crowd.
for _,count in ipairs({1,2,3,4,8,12,32,100})do
 local roster={};for i=1,count do table.insert(roster,{id=tostring(i)})end
 for _,i in ipairs({1,math.ceil(count/2),count})do
  for _,size in ipairs({{570,240},{667,284},{780,320},{390,650},{320,480}})do
   local plan=ML.plan(size[1],size[2]);local limit=ML.stageLimit(plan.w/plan.h)
   local stage=ML.stage(roster,tostring(i),nil,limit)
   assert(#stage==math.min(count,limit));assert(table.find(stage,roster[i]))
   local seen={};for _,p in ipairs(stage)do assert(not seen[p.id]);seen[p.id]=true end
   if count>limit and limit==3 then assert(stage[2]==roster[i])end
   local watch=ML.stage(roster,"spectator",tostring(i),limit);assert(#watch==1 and watch[1]==roster[i])
   local center,clear=ML.cameraBand(plan,36,plan.h+54)
   assert(center>0 and center<1 and clear>=.16)
   local fit=ML.fit(CL.seats(stage),plan.w/(plan.h+54),clear);assert(fit and fit.distance<75)
   assert(#roster==count and ML.stage(roster,"spectator",nil,nil)==roster)
  end
 end
end
assert(#ML.stage({},"me",nil,3)==0)
print("Phone close-up retains the local diver, selected spectator target, public count and safe viewport band")

-- Exact short-landscape control sizes and transition budget.
for _,size in ipairs({{570,240},{667,284},{780,320},{390,650},{320,480}})do
 local plan=ML.plan(size[1],size[2]);local passage=ML.passage(plan);local rescue=ML.rescue(true)
 assert(plan.strip==44 and passage.view>=120 and passage.height<=plan.h-12)
 assert(passage.header+passage.footer+passage.view==passage.height)
 assert(rescue.tap==44 and rescue.header==44 and rescue.view>=110 and rescue.live>=88 and rescue.base>=rescue.header+rescue.live+rescue.view+2*rescue.tap+16 and rescue.base<=400 and rescue.game>=170)
 assert(plan.harbor<plan.h*.46)
end
print("Mobile transition scene and touch target budgets passed")

-- Crew office targets and outcome geometry must fit both rotated layouts.
for _,size in ipairs({{570,240},{667,284},{780,320},{390,650},{320,480}})do
 local plan=ML.plan(size[1],size[2]);local q=ML.resultLayout(plan)
 assert(q.reactionH-4>=44 and q.h+plan.strip+4+4+q.reactionH+8<=plan.h)
 assert(q.contentY>=48 and q.contentY+q.contentH<=q.h and q.detailY+q.detailH<=q.clockY and q.clockY+q.clockH<=q.h)
 if not q.side then assert(q.contentY+q.contentH<=q.detailY)end
 for _,hold in ipairs({false,true})do for _,count in ipairs({0,3,12,100})do
  local c=ML.crewOffice(true,hold,count)
  assert(c.tap>=44 and c.holdTap>=44 and c.findTap>=44 and c.codeTap>=44)
  assert(c.first+c.tap<=c.holdY and (not hold or c.holdY+c.holdTap<=c.findY) and c.findY+c.findTap<=c.codeY and c.codeY+c.codeTap<=c.rosterY and c.rosterY+c.rosterH<=c.canvas)
 end end
end
print("Mobile crew office and result layout preserve 44px touch targets and disjoint rows")

-- Local accessibility policy and locker geometry, not actual rendering.
assert(ML.reducedMotion(true,false) and ML.reducedMotion(false,true) and not ML.reducedMotion(false,false))
assert(ML.backgroundTransparency(.10,0)==0 and ML.backgroundTransparency(.10,1)==.10)
assert(math.abs(ML.backgroundTransparency(.10,.5)-.05)<.0001)
for _,w in ipairs({216,240,280,320,390,570,667,1024})do
 local g=ML.locker(w)
 assert(w/g.cols-g.gap>=44,"locker tabs must remain touch sized")
 assert(g.choiceY>=g.previewY+g.previewH and g.summaryY>=g.choiceY+g.tap)
 assert(g.footerY>=g.summaryY+g.summaryH and g.height>=g.footerY+g.tap)
end
print("Accessibility preferences and locker geometry passed")

-- Compact harbor and four primary navigation buttons; secondary screens never shrink decisions.
for _,d in ipairs({{320,480},{390,650},{570,240},{667,284},{1024,768}})do
 local p=ML.plan(d[1],d[2]);assert(p.harbor==98 and p.strip==44)
 assert(ML.navWidth(d[1],p.compact)>=44)
 local r=ML.rescue(p.compact);assert(r.base>=r.header+r.view+2*r.tap and r.game>0)
end
print("Compact harbor, four-button navigation, and optional rescue layout passed")

-- Recovery regression: a fourth slow client cannot strand a ready three-human crew.
local waiting=Crew.new();local waitingPlayers={a={connected=true},b={connected=true},c={connected=true},d={connected=true}}
for _,k in ipairs({"a","b","c"})do Crew.client(waiting,k)end
local v,go=Crew.arrival(waiting,waitingPlayers,ready,3,4,35,34);assert(not go and not v.due)
v,go=Crew.arrival(waiting,waitingPlayers,ready,3,4,35,35);assert(v.due==39 and not go and #v.readyIds==3)
v,go=Crew.arrival(waiting,waitingPlayers,ready,3,4,35,39);assert(go and not v.shortfall)
Crew.remove(waiting,"b");v,go=Crew.arrival(waiting,waitingPlayers,ready,3,4,35,40);assert(not go and v.shortfall and not v.due)
Crew.client(waiting,"d");v,go=Crew.arrival(waiting,waitingPlayers,ready,3,4,35,41);assert(v.due==45 and not go)
-- An unready player spectates, and never banks points or earns completed credit.
local rr=R.new(8,function()return .99 end);for _,k in ipairs({"a","b","c","d"})do assert(R.add(rr,k,k,false))end
assert(not R.start(rr,"a",0,{a=true,b=true}));assert(R.start(rr,"a",0,{a=true,b=true,c=true}))
assert(rr.players.d.status=="spectator")
assert(R.choose(rr,"a",rr.match,rr.round,rr.turn,"stay",1,1))
local receipt=R.choiceReceipt(rr,"a",rr.match,rr.round,rr.turn,false);assert(receipt.accepted==false and receipt.choice=="stay" and receipt.seq==1)
assert(R.disconnect(rr,"a") and rr.choices.a.choice=="stay")
assert(R.advance(rr,rr.deadline) and rr.players.a.status=="aboard" and rr.players.a.total==0)
assert(not R.choose(rr,"a",rr.match,rr.round,rr.turn,"escape",2,rr.started+.1))
assert(R.advance(rr,rr.deadline));assert(rr.players.a.status=="escaped" and rr.players.a.earned==3)
assert(R.advance(rr,rr.deadline));assert(rr.players.a.status=="away" and rr.players.d.status=="spectator")
assert(R.advance(rr,rr.deadline));rr.players.a.connected=true
while rr.phase~="finished"do assert(R.advance(rr,rr.deadline))end
assert(not R.completed(rr.players.a) and rr.players.a.rank==nil and rr.players.d.rank==nil)
assert(R.completed(rr.players.b) and R.completed(rr.players.c) and rr.players.b.rank==1)
local tokenA=id;local tokenB="f062b018-436f-4fae-8445-0432518c82f4";local active={[17]=tokenA}
local opt={GetTeleportData=function()return Routing.transferData({expeditionId=id},tokenA)end}
assert(Routing.matchesTransfer(active[17],opt))
active[17]=tokenB;assert(not Routing.currentAttempt(active,17,tokenA) and not Routing.matchesTransfer(active[17],opt))
assert(Routing.currentAttempt(active,17,tokenB) and not Routing.matchesTransfer(nil,opt))
local ss={loading=false,queue={{record={}}},failedSince=10}
assert(not Routing.canRecoverSave(ss,19.9) and Routing.canRecoverSave(ss,20))
ss.queue={};assert(not Routing.canRecoverSave(ss,100))
print("Readiness cutoff, disconnected choice, authoritative receipt, six-dive rank, stale transfer and save recovery passed")

-- Complete actual production Rules solo path with seven existing practice bots.
-- No teleport / DataStore claim. Use real queue, ticket, readiness, rule and ledger code.
local soloQ=HQ.new(100);assert(HQ.board(soloQ,"17","practice",0))
local soloIds=HQ.begin(soloQ,"practice",5,function()return true end)
assert(#soloIds==1 and soloIds[1]=="17")
local soloTicket={privateId=id,place=place,expires=now+1800,mode="practice",ids=soloIds};assert(Routing.expeditionTicket(soloTicket,id,place,now))
local soloState=R.new(100,function()return .99 end,function()return .5 end);assert(R.add(soloState,"17","Solo test",false))
local soloCrew=Crew.new();Crew.client(soloCrew,"17")
local a,go=Crew.arrival(soloCrew,soloState.players,ready,1,1,35,0);assert(not go and a.due==4)
a,go=Crew.arrival(soloCrew,soloState.players,ready,1,1,35,4);assert(go)
for i=1,7 do assert(R.add(soloState,"bot-"..i,R.bots[i][1],true));soloState.players["bot-"..i].personality=R.bots[i][2]end
assert(R.start(soloState,"17",4,{["17"]=true}))
local transitions=0
while soloState.phase~="finished" do
 if soloState.phase=="dive" and soloState.players["17"].status=="aboard"then assert(R.choose(soloState,"17",soloState.match,soloState.round,soloState.turn,"escape",1,soloState.started+.1))end
 assert(R.advance(soloState,soloState.deadline));transitions+=1;assert(transitions<500)
end
local q=soloState.players["17"];assert(R.completed(q) and #q.dives==6 and q.total>=6)
local Ledger=require("../src/shared/ProfileLedger")
local profile=Ledger.copy(nil);local result={id="solo-regression",at=123456,rank=q.rank,total=q.total,practice=true,dives=q.dives}
Ledger.apply(profile,result,nil,0);Ledger.apply(profile,result,nil,0)
assert(Ledger.summary(profile).practice==1 and Ledger.summary(profile).matches==1 and Ledger.summary(profile).dives==6)
Crew.reset(soloCrew);assert(Crew.vote(soloCrew,"17",1,1,soloState.players))
a,go=Crew.rematch(soloCrew,soloState.players,ready,1,50);assert(not go and a.due==55)
a,go=Crew.rematch(soloCrew,soloState.players,ready,1,55);assert(go and R.start(soloState,"17",55))
assert(soloState.round==1 and soloState.players["17"].total==0)
print("Solo expedition: one human, seven bots, six resolved dives, idempotent save model, rematch passed")

-- A completed winner leaving after the final receipt must not promote another
-- player or mutate historical ranks; the next match prunes disconnected divers.
local Awards=require("../src/shared/RoundAwards")
local finalState=R.new(4,function()return .99 end)
for _,k in ipairs({"a","b","c","d"})do assert(R.add(finalState,k,k,false))end
assert(R.start(finalState,"a",0))
while finalState.phase~="finished"do assert(R.advance(finalState,finalState.deadline))end
assert(R.completed(finalState.players.a));finalState.players.a.total=100;finalState.players.a.rank=1;for _,k in ipairs({"b","c","d"})do finalState.players[k].rank=2 end
assert(R.disconnect(finalState,"a") and finalState.players.a~=nil)
local winners,score=Awards.winners(R.snapshot(finalState,nil),true);assert(score==100 and #winners==1 and winners[1].id=="a")
finalState.host="b";assert(R.start(finalState,"b",200) and finalState.players.a==nil)
local harborState=R.new(4);R.add(harborState,"a","A",false);assert(R.disconnect(harborState,"a") and not harborState.players.a)
print("Finished roster retains departed completed winner until rematch")

local DM=require("../src/shared/DiveMotion")
local before=DM.pose(100,0,true,false);local middle=DM.pose(150,.15,true,false);local after=DM.pose(200,1,true,false)
assert(before.travel<middle.travel and middle.travel<after.travel and middle.drop<before.drop and middle.tilt>before.tilt)
assert(DM.pose(200,0,true,false).travel==after.travel)
assert(DM.bandY(0,10,2,100)>DM.bandY(0,0,2,100))
assert(DM.bandY(0,10,2,100)>DM.bandY(0,10,0,100))
assert(DM.pose(175,.15,true,true).travel==0 and DM.pose(175,.15,true,true).tilt==0)
assert(DM.pose(750,0,true,false).dark>DM.pose(200,0,true,false).dark)
print("Depth-linked upward parallax, checkpoint continuity, nose-down pulse and reduced motion passed")

-- Public checkpoint composition does not alter decision windows or read choices.
assert(DM.beat("dive",.1,10,0,false)=="approach")
assert(DM.beat("dive",.25,10,0,false)=="decision")
assert(DM.beat("dive",.1,.1,3,false)=="release")
assert(DM.beat("break",1,.2,3,true)=="release")
assert(DM.beat("break",1,.45,3,true)=="collapse")
assert(DM.beat("break",1,3,3,false)=="complete")
local megaIds={};for i=1,100 do megaIds[i]=string.format("%03d",i)end
local visible=DM.visiblePods(megaIds,"100");assert(#visible==12 and visible[1]=="100" and #megaIds==100)
assert(#DM.visiblePods({"a","b"},"b")==2 and DM.visiblePods({"a","b"},"b")[1]=="b")
print("Checkpoint beats and bounded public pod display OK")


-- Crew-first camera and four public bluff intents, without choice leakage.
do
 local M=require("../src/shared/MobileLayout")
 local L=require("../src/shared/CrewLayout")
 for _,size in ipairs({{570,240},{667,284},{780,320},{844,350},{390,650},{320,480},{768,1024},{1280,720},{1920,1080}})do
  local plan=M.plan(size[1],size[2])
  local cabin,ext=M.sceneRegions(plan,true,true)
  local disjoint=cabin.x+cabin.w<=ext.x or ext.x+ext.w<=cabin.x or cabin.y+cabin.h<=ext.y or ext.y+ext.h<=cabin.y
  assert(disjoint and cabin.w*cabin.h>ext.w*ext.h*2,"exterior must not cover the crew")
  for _,region in ipairs({cabin,ext})do assert(region.x>=0 and region.x+region.w<=plan.w and region.y>=plan.sceneTop and region.y+region.h<=plan.sceneBottom and region.h>=1)end
  local full,empty=M.sceneRegions(plan,false,true);assert(full.w==empty.w and full.h==empty.h)
  local whole,hidden=M.sceneRegions(plan,true,false);assert(not hidden and whole.w==plan.w-8)
  local bar=M.quickBar(plan);assert(bar.tap>=44 and bar.height>=44 and bar.menu>=44 and bar.tap*4+bar.gap*4+bar.menu<=bar.width)
  for _,n in ipairs({1,3,8,32,100})do
   local crew={};for i=1,n do table.insert(crew,{id=tostring(i)})end
   local stage=M.stage(crew,"1",nil,plan.compact and M.stageLimit(plan.w/plan.h) or nil)
   local cx,cy,w,h=M.cameraRegion(plan,cabin,0,36,plan.w,plan.h+36,#stage<n or n>8)
   assert(cx>0 and cx<1 and cy>0 and cy<1 and w>0 and h>0)
   local fit=M.fit(L.seats(stage),plan.w/(plan.h+36),h,w)
   assert(fit and fit.distance>=13 and fit.distance<350)
   assert(table.find(stage,crew[1]))
  end
 end
 local q=R.new(100,function()return .99 end,function()return .5 end)
 for i=1,3 do assert(R.add(q,tostring(i),"Crew "..i,false))end
 assert(#R.quickCodes==4 and not R.react(q,"1",R.quickCodes[1],0))
 assert(R.start(q,"1",0))
 assert(R.choose(q,"1",q.match,q.round,q.turn,"escape",1,.1))
 assert(R.react(q,"1","bluff_stay",.2),"bluff may disagree with choice")
 assert(not R.react(q,"1","urge_go",.3),"public reaction rate limit")
 assert(R.react(q,"2","bluff_go",.4))
 assert(q.choices["1"].choice=="escape" and q.choices["2"]==nil)
 local pub=R.snapshot(q,nil);assert(pub.choices==nil and pub.ownChoice==nil and pub.fragility==nil)
 assert(pub.messages[1].code=="bluff_stay" and pub.messages[1].player=="1" and pub.messages[1].choice==nil)
 assert(not R.react(q,"2","custom text",2))
 assert(R.react(q,"1","urge_stay",2) and R.react(q,"2","urge_go",2))
 assert(R.smallCrew(pub.players))
 for i=4,9 do assert(R.add(q,tostring(i),"Late",false))end
 assert(R.smallCrew(q.players),"late spectators do not change small-crew wording")
 local nine={};for i=1,9 do nine[i]={status="aboard"}end;assert(not R.smallCrew(nine))
 for _,code in ipairs(R.quickCodes)do
  local seen={};for _,kind in ipairs(R.animals)do local line=R.reactionText(code,kind,true);assert(#line>0 and #line<=27 and not seen[line],kind.." missing unique voice for "..code);seen[line]=true;assert(R.reactionText(code,kind,false)==R.reactions[code])end
  assert(R.reactionText(code,"unknown",true)==R.reactions[code])
 end
 assert(R.advance(q,q.deadline));assert(q.players["1"].status=="escaped")
 assert(not R.react(q,"1","bluff_go",8),"escaped diver must not claim an active bluff")
end
print("Crew-first split viewport, five touch targets, fifteen unique animal voices, four public bluff intents and private decision isolation passed")
