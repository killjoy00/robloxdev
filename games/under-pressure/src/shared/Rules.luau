local R = {}
R.points = {1, 3, 6, 10, 15, 21, 28}
-- Baseline ladder; each dive privately samples a new hull fragility multiplier.
R.hazards = {0, .05, .10, .25, .40, .60, .60}
function R.pointsAt(turn)return turn*(turn+1)/2 end
function R.hazardAt(turn,fragility)return R.hazards[math.min(turn,#R.hazards)]*(fragility or 1) end
R.escapeBonuses={closeCall=2,soloLaunch=1}
R.animals={"otter","axolotl","cat","frog","penguin","rabbit","pufferfish","crab","seal","shark","turtle","octopus","golden_otter","moon_axolotl","coral_otter"}
R.suits={"sunshine","mint","coral","lavender","sky","rose","lime","lemon","navy","peach","plum","ice","treasure","midnight","aurora"}
R.accessories={"none","captain","beanie","bow","crown","snorkel","flower","headphones","pearl","lantern","star"}
R.pods={"classic","bubble","rocket","teacup","shell","jelly","lantern"}
R.emotes={"wave","dance","salute","facepalm","heart","cry","flex","yawn"}
R.victories={"confetti","bubble","salute","glow","spotlight","carnival","aurora"}
R.victoryNames={confetti="Confetti Splash",bubble="Bubble Burst",salute="Captain's Salute",glow="Abyssal Glow",spotlight="Last Aboard",carnival="Coral Carnival",aurora="Aurora Parade"}
R.victoryRequirements={confetti="Available from the start",bubble="Complete one expedition",salute="Finish first or tied first",glow="Escape at 600m or deeper",spotlight="Escape as the final diver",carnival="Complete ten expeditions",aurora="Complete all three weekly challenges"}
function R.earnedVictories(stats)
 local u={confetti=true};if (stats.matches or 0)>=1 then u.bubble=true end;if (stats.wins or 0)>=1 then u.salute=true end;if (stats.deepest or 0)>=600 then u.glow=true end;if (stats.solos or 0)>=1 then u.spotlight=true end;if (stats.matches or 0)>=10 then u.carnival=true end;return u
end
R.reactions={stay="I am staying!",escape="Everybody out!",trust="Trust me.",chicken="Chicken!",cheer="You got this!",panic="Oh no!",laugh="Ha ha!",respect="Respect!",wave="Wave",dance="Dance",salute="Salute",facepalm="Facepalm",heart="Heart",cry="Cry",flex="Flex",yawn="Yawn"}
-- Four voluntary public bluffs: never derived from or submitted as a choice.
R.quickCodes={"bluff_stay","bluff_go","urge_stay","urge_go"}
R.reactions.bluff_stay="I'm diving!"
R.reactions.bluff_go="Pod for me!"
R.reactions.urge_stay="One more dive!"
R.reactions.urge_go="Save your score!"
local voices={
 otter={"I'm diving!","I'm otter here!","Paddle deeper!","Save your whiskers!"},
 axolotl={"I'm diving deeper!","I'm pod-bound!","Swim deeper!","Surface now!"},
 cat={"I'll risk a life!","I'm cashing a life!","Risk another life!","Save your paws!"},
 frog={"I'm staying put!","I'm hopping out!","Leap deeper!","Hop to safety!"},
 penguin={"I'm diving on!","I'm sliding out!","Waddle deeper!","Slide to safety!"},
 rabbit={"I'm staying down!","I'm bolting out!","One more hop!","Bolt for the pod!"},
 pufferfish={"I'm puffing through!","I'm floating out!","Dive, don't blink!","Float to safety!"},
 crab={"I'm gripping tight!","I'm scuttling out!","Claw for more!","Scuttle to safety!"},
 seal={"I'm in, flippers!","I'm off in a pod!","Dive with me!","Flippers up, out!"},
 shark={"I'm cruising deeper!","I'm fin-ished!","Keep hunting points!","Swim to safety!"},
 turtle={"I'm safe in here!","I'm turtling out!","Slow dive onward!","Shellter in a pod!"},
 octopus={"I'm hanging on!","I'm outta here!","Eight arms, more points!","Ink and escape!"},
 golden_otter={"I'm chasing gold!","I'm banking gold!","Go for treasure!","Bank that treasure!"},
 moon_axolotl={"I'm diving for moons!","I'm surfacing!","Chase the moon!","Back to the surface!"},
 coral_otter={"I'm reef diving!","I'm reef retreating!","Deeper to the reef!","Race to safety!"},
}
function R.quickIndex(code)return table.find(R.quickCodes,code)end
function R.smallCrew(players)
 local n=0;for _,p in pairs(players or {})do if p.status~="spectator" then n+=1 end end
 return n<=8
end
function R.reactionText(code,kind,small)
 local i=R.quickIndex(code)
 return small and i and voices[kind] and voices[kind][i] or R.reactions[code] or ""
end
function R.quickEmotion(code)
 local i=R.quickIndex(code)
 return i and ({"salute","panic","cheer","wave"})[i] or code
end
R.bots={{"Captain Clam","Steady"},{"Pebble","Cautious"},{"Fin","Daredevil"},{"Miso","Sneaky"},{"Bubbles","Cheerleader"},{"Waffles","Reckless"},{"Pip","Careful"}}
local function reset(p) p.status="ready";p.total=0;p.earned=0;p.deepest=0;p.early=0;p.implosions=0;p.soloEscapes=0;p.closeCalls=0;p.soloLaunches=0;p.basePoints=0;p.closeCallBonus=0;p.soloLaunchBonus=0;p.rank=nil;p.previousRank=nil;p.dives={} end
function R.completed(p)
 if type(p)~="table" or type(p.dives)~="table" or #p.dives~=6 then return false end
 local seen={}
 for _,d in ipairs(p.dives)do
  if type(d)~="table" or type(d.round)~="number" or d.round%1~=0 or d.round<1 or d.round>6 or seen[d.round] or (d.outcome~="escaped" and d.outcome~="lost")then return false end
  seen[d.round]=true
 end
 return true
end
local function ranks(s,completeOnly)
 local a={};for _,p in pairs(s.players) do if p.status~="spectator" and (not completeOnly or R.completed(p))then table.insert(a,p)else p.rank=nil end end
 table.sort(a,function(x,y)return x.total==y.total and x.id<y.id or x.total>y.total end)
 local rank=0;local total=nil;for i,p in ipairs(a) do if p.total~=total then rank=i;total=p.total end;p.rank=rank end
end
function R.identity(s,id,animal,suit,accessory,pod,victory)
 local p=s.players[id];if not p or (s.phase~="lobby" and s.phase~="finished") or not table.find(R.animals,animal) or not table.find(R.suits,suit) then return false end
 if accessory~=nil and not table.find(R.accessories,accessory) or pod~=nil and not table.find(R.pods,pod) then return false end
 if victory~=nil and not table.find(R.victories,victory) then return false end
 p.animal=animal;p.suit=suit;p.accessory=accessory or "none";p.pod=pod or "classic";p.victory=victory or p.victory or "confetti";s.revision+=1;return true
end
function R.react(s,id,code,now)
 local p=s.players[id]
 if not p or type(code)~="string" or not R.reactions[code] or now-(s.lastReaction[id] or -math.huge)<1.6 then return false end
 if R.quickIndex(code) and (s.phase~="dive" or p.status~="aboard" or p.connected==false) then return false end
 s.lastReaction[id]=now;s.messageId+=1;table.insert(s.messages,{id=s.messageId,player=id,code=code,at=now})
 while #s.messages>24 or (#s.messages>0 and now-s.messages[1].at>12) do table.remove(s.messages,1) end
 s.revision+=1;return true
end
function R.new(capacity, random, riskRandom)
 return {capacity=capacity or 100, random=random or math.random,riskRandom=riskRandom or random or math.random, players={}, phase="lobby", match=0, round=0, turn=0, deadline=0, started=0, revision=0, choices={}, host=nil,last=nil,messages={},lastReaction={},messageId=0,solo=nil,soloOutcome=nil,autoStartAt=nil}
end
function R.add(s,id,name,bot)
 if s.players[id] then return false end
 local count=0
 for _ in pairs(s.players) do count+=1 end
 if count>=s.capacity then return false end
 local p={id=id,name=name,bot=bot==true,connected=true};reset(p);if s.phase~="lobby" then p.status="spectator" end;s.players[id]=p
 if not s.host and not bot then s.host=id end
 s.revision+=1
 return true
end
-- Bot strategy may depend only on public round/score/crew information.
function R.botStayChance(turn,personality,round,total,leader,aboard)
 local curves={
  Steady={.98,.90,.74,.54,.35,.16,.08},
  Cautious={.89,.68,.42,.20,.08,.02,.01},
  Careful={.95,.77,.53,.30,.14,.05,.02},
  Daredevil={.99,.98,.94,.81,.64,.42,.28},
  Reckless={.99,.96,.86,.75,.60,.40,.24},
  Sneaky={.96,.92,.75,.48,.28,.17,.11},
  Cheerleader={.98,.88,.65,.46,.25,.10,.05},
 }
 local curve=curves[personality] or curves.Steady
 local chance=curve[math.min(turn,#curve)]
 if turn>7 then chance*=.85^(math.min(10,turn-7)) end
 if round>=4 and leader-total>=12 and turn>1 then chance+=personality=="Cautious" and .03 or .08 end
 if leader==total and leader>0 and round>=5 and turn>2 then chance-=.06 end
 if aboard==1 and turn>1 then chance+=personality=="Daredevil" and .10 or personality=="Reckless" and .06 or -.10 end
 return math.clamp(chance,.005,.995)
end
local function open(s,now)
 s.started=now
 s.deadline=now+6.5
 s.choices={}
 local aboard,leader=0,0
 for _,q in pairs(s.players)do if q.status=="aboard" then aboard+=1 end;if q.status~="spectator" then leader=math.max(leader,q.total)end end
 for id,p in pairs(s.players) do
  if p.bot and p.status=="aboard" then
   local chance=R.botStayChance(s.turn,p.personality,s.round,p.total,leader,aboard)
   s.choices[id]={choice=s.random()<chance and "stay" or "escape",seq=0}
  end
 end
 if s.turn>1 then
  local bots={};for _,p in pairs(s.players) do if p.bot and p.status~="spectator" then table.insert(bots,p) end end;table.sort(bots,function(a,b)return a.id<b.id end)
  if #bots>0 then local p=bots[(s.round+s.turn)%#bots+1];R.react(s,p.id,p.status~="aboard" and "cheer" or R.quickCodes[(s.round+s.turn)%4+1],now) end
 end
 s.revision+=1
end
local function begin(s,now)
 s.phase="dive"
 s.round+=1
 s.turn=1
 s.last=nil;s.solo=nil;s.soloOutcome=nil
 s.fragility=.65+.70*math.clamp(s.riskRandom(),0,1)
 for _,p in pairs(s.players) do
  if p.status~="spectator" then p.status=p.connected==false and not p.bot and "away" or "aboard";p.earned=0;p.basePoints=0;p.closeCallBonus=0;p.soloLaunchBonus=0;p.previousRank=p.rank end
 end
 open(s,now)
end
function R.start(s,id,now,admitted)
 if s.host~=id or (s.phase~="lobby" and s.phase~="finished") then return false end
 local count=0
 for key,p in pairs(s.players)do if (p.bot or p.connected~=false) and (p.bot or not admitted or admitted[key])then count+=1 end end
 if count<3 or admitted and not admitted[id]then return false end
 for key,p in pairs(s.players)do if p.connected==false and not p.bot then s.players[key]=nil end end
 s.match+=1
 s.round=0;s.autoStartAt=nil;s.messages={};s.lastReaction={}
 for key,p in pairs(s.players) do reset(p);if admitted and not p.bot and not admitted[key]then p.status="spectator" end end
 begin(s,now)
 return true
end
-- Disconnect does not erase accepted decisions.
function R.disconnect(s,id)
 local p=s.players[id];if not p then return false end
 p.connected=false;if s.phase=="lobby" then s.players[id]=nil end;s.revision+=1;return true
end
function R.choiceReceipt(s,id,match,round,turn,accepted)
 local same=s.match==match and s.round==round and s.turn==turn and s.phase=="dive"
 local c=same and s.choices[id] or nil
 return {accepted=accepted==true,match=s.match,round=s.round,turn=s.turn,phase=s.phase,seq=c and c.seq or 0,choice=c and c.choice or nil}
end
function R.choose(s,id,match,round,turn,choice,seq,now)
 local p=s.players[id]
 if not p or p.connected==false or p.status~="aboard" or s.phase~="dive" or now>=s.deadline or match~=s.match or round~=s.round or turn~=s.turn then return false end
 if (choice~="stay" and choice~="escape") or type(seq)~="number" or seq~=math.floor(seq) or seq<1 or seq>1e9 then return false end
 local prev=s.choices[id]
 if prev and seq<=prev.seq then return seq==prev.seq and choice==prev.choice end
 s.choices[id]={choice=choice,seq=seq}
 return true
end
function R.advance(s,now)
 if s.phase=="break" and now>=s.deadline then begin(s,now);return true end
 if s.phase~="dive" or now<s.deadline then return false end
 local escaped,lost,aboard={},{},{}
 for id,p in pairs(s.players) do
  if p.status=="aboard" then
   local c=s.choices[id]
   if not c or c.choice=="escape" then
    p.status="escaped";table.insert(escaped,id)
   else table.insert(aboard,p) end
  end
 end
 -- One private shared roll; bonuses are calculated only once the simultaneous batch resolves.
 local risk=R.hazardAt(s.turn,s.fragility)
 local imploded=#aboard>0 and risk>0 and s.random()<risk
 local bonuses={}
 for _,id in ipairs(escaped) do
  local p=s.players[id];local c=s.choices[id];local explicit=c and c.choice=="escape"
  p.basePoints=R.pointsAt(s.turn);p.closeCallBonus=explicit and imploded and R.escapeBonuses.closeCall or 0;p.soloLaunchBonus=explicit and #escaped==1 and R.escapeBonuses.soloLaunch or 0
  p.earned=p.basePoints+p.closeCallBonus+p.soloLaunchBonus;p.total+=p.earned;p.deepest=math.max(p.deepest,s.turn*100);if s.turn==1 then p.early+=1 end
  if p.closeCallBonus>0 then p.closeCalls+=1 end;if p.soloLaunchBonus>0 then p.soloLaunches+=1 end
  table.insert(p.dives,{round=s.round,depth=s.turn*100,points=p.earned,basePoints=p.basePoints,closeCallBonus=p.closeCallBonus,soloLaunchBonus=p.soloLaunchBonus,outcome="escaped",solo=s.solo==id})
  if s.solo==id then p.soloEscapes+=1;s.soloOutcome={id=id,escaped=true,points=p.earned,depth=s.turn*100} end
  if p.closeCallBonus+p.soloLaunchBonus>0 then table.insert(bonuses,{id=id,closeCall=p.closeCallBonus,soloLaunch=p.soloLaunchBonus})end
 end
 if imploded then
  for _,p in ipairs(aboard) do p.status="lost";p.implosions+=1;table.insert(p.dives,{round=s.round,depth=(s.turn+1)*100,points=0,outcome="lost",solo=s.solo==p.id});table.insert(lost,p.id);if s.solo==p.id then s.soloOutcome={id=p.id,escaped=false,points=0,depth=(s.turn+1)*100} end end
 end
 s.last={depth=s.turn*100,escaped=escaped,lost=lost,bonuses=bonuses,imploded=imploded}
 s.choices={};ranks(s)
 if imploded or #aboard==0 then
  s.phase=s.round==6 and "finished" or "break"
  if s.phase=="finished"then ranks(s,true)end
  s.started=now
  s.deadline=s.phase=="break" and now+20 or 0
  s.revision+=1
 else s.turn+=1;if #aboard==1 then s.solo=aboard[1].id end;open(s,now) end
 return true
end
function R.snapshot(s,id)
 local players={}
 for _,p in pairs(s.players) do table.insert(players,table.clone(p)) end
 return {phase=s.phase,host=s.host,match=s.match,round=s.round,turn=s.turn,started=s.started,deadline=s.deadline,depth=math.max(1,s.turn)*100,points=R.pointsAt(math.max(1,s.turn)),nextPoints=R.pointsAt(math.max(1,s.turn)+1),revision=s.revision,players=players,last=s.last,solo=s.solo,soloOutcome=s.soloOutcome,messages=s.messages,autoStartAt=s.autoStartAt,ownChoice=s.choices[id]}
end
return R
