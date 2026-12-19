-- Exact published engine exercise. Local Rules instances only; never invoke a remote,
-- save a place, write storage, start a real expedition or simulate physical touch.
local RS=game:GetService("ReplicatedStorage")
local W=game:GetService("Workspace")
local Client=game:GetService("StarterPlayer").StarterPlayerScripts.GameClient
assert(game.PlaceId==111700655370661 and game.GameId==10780662763,"wrong place")
local R=require(RS.Shared.Rules)
local M=require(RS.Shared.MobileLayout)
local L=require(RS.Shared.CrewLayout)
local T=require(RS.Shared.Tutorial)
local Social=require(Client.SocialUI)
local O=require(Client.OutcomeScreen)
local E=require(Client.ExteriorCamera)
local gui=Instance.new("ScreenGui")
local noop=function()end
local id="1001"
local commands={InvokeServer=function()error("Unexpected remote call from QA")end}
local social=Social.new(gui,commands,id)
local outcome=O.new(gui,noop,id)
local exterior=E.new(gui,id)
local plan=M.plan(570,240)
local checks=0
local results={}
local function check(v,msg)assert(v,msg);checks+=1 end
local function note(k,v)results[k]=v;print("DT_PHASE",k,v)end
local function count(p,cls)local n=0;for _,x in ipairs(p:GetChildren())do if x:IsA(cls)then n+=1 end end;return n end
local function push(s)
 social:update(s);social:resize(plan,false,s.phase=="break" or s.phase=="dive")
 O.update(outcome,s);O.resize(outcome,plan,s.phase=="finished")
 E.update(exterior,s);E.resize(exterior,plan);E.setEmpty(exterior,#L.roster(s)==0)
 local show,console=M.presentation(plan.compact,s.phase,s.phase=="dive" and not social.watching,social.panel.Visible,O.pending(outcome),s.phase=="break" or social.watching==true)
 outcome.frame.Visible=show
 E.show(exterior,not show and not social.panel.Visible and (s.phase=="dive" or s.phase=="break" or s.phase=="finished" and s.last and s.last.imploded==true))
 return show,console
end
local roll=.999
local state=R.new(100,function()return roll end,function()return .5 end)
for i=1,3 do assert(R.add(state,tostring(1000+i),"Test diver "..i,false))end
local function snap()return R.snapshot(state,id)end
local function choice(q,c)assert(R.choose(state,q,state.match,state.round,state.turn,c,1,state.started+.25))end
local function advance()assert(R.advance(state,state.deadline));return snap()end
push(snap())
check(social.loungeButton.Visible and social.menuButton.Visible and social.lookButton.Parent==social.menuPage,"lobby controls unavailable")
local nav=0;for _,child in ipairs(social.strip:GetChildren())do if child:IsA("TextButton") and child.Visible then nav+=1 end end;check(nav==4,"expected four ready-room controls")
check(not O.pending(outcome),"result present before dive")
social:station("crew")
social:update(snap());social:resize(plan,false,false)
check(social.panel.Visible and social.pages.lounge.Visible,"crew drawer unavailable")
note("crew_invite_height",social.lounge.invite.Size.Y.Offset)
note("crew_join_height",social.lounge.join.Size.Y.Offset)
if EXPECT_FIXED then
 for _,v in ipairs({social.lounge.invite,social.lounge.join,social.lounge.code,social.lounge.find,social.lounge.mega,social.lounge.party,social.lounge.locker,social.lounge.wave,social.lounge.hold})do check(v.Size.Y.Offset>=44,"crew office touch target below 44px")end
 social:resize(M.plan(1280,720),false,false)
 check(social.strip.AnchorPoint==Vector2.new(.5,0),"desktop header anchor not restored")
 social:resize(plan,false,false)
 check(social.strip.AnchorPoint==Vector2.zero,"mobile header anchor not restored")
end
social.panel.Visible=false
assert(R.start(state,id,W:GetServerTimeNow()))
local escapes,losses,rounds,rotation=0,0,0,0
for round=1,6 do
 local s=snap();local show,console=push(s)
 check(s.phase=="dive" and s.round==round and console and not show,"decision not available")
 check(#L.roster(s)==3,"round roster incorrect")
 check(exterior.frame.Visible,"secondary outside view missing")
 local cabin,ext=M.sceneRegions(plan,true,true)
  check(exterior.frame.Position.X.Offset==ext.x and exterior.frame.Position.Y.Offset==ext.y and exterior.frame.Size.X.Offset==ext.w and exterior.frame.Size.Y.Offset==ext.h,"outside must match reserved region")
  check(cabin.x+cabin.w<=ext.x or ext.y+ext.h<=cabin.y,"exterior covered crew")
  check(#social.quickButtons==4 and social.menuButton.Visible and social.chatButton.Parent==social.menuPage,"quick comments or Menu missing")
  for i,b in ipairs(social.quickButtons)do check(b.Visible and b.Parent==social.strip and b.Size.Y.Offset>=44 and b.Size.X.Offset>=44 and b.Name=="Quick_"..R.quickCodes[i],"quick comment target")end
  check(social.scoresButton.Parent==social.menuPage and social.deckButton.Parent==social.menuPage,"utility access lost")
 local Worlds=require(Client.DestinationArt);local sample=exterior.worldArt.flow[1];Worlds.frame(exterior.worldArt,100,false,0);local y0=sample.q.Position.Y;Worlds.frame(exterior.worldArt,140,false,0);check(sample.q.Position.Y>y0,"terrain must rise relative to descending vessel")
 check(not social.watching and not social.party.gameBox.Visible,"aboard player offered rescue game")
 roll=.999
 if round%2==1 then
  choice(id,"escape");choice("1002","stay");choice("1003","stay");s=advance()
  show,console=push(s);escapes+=1
  check(s.phase=="dive" and social.watching and social.party.canPlay and not social.party.gameBox.Visible and console and not show,"escape did not offer optional spectator game")
  check(#exterior.pods==1,"escaped diver pod missing");for _,b in ipairs(social.quickButtons)do check(not b.Visible,"escaped diver still offered active bluffs")end
  check(social.panel.Visible and social.page=="deck","rescue did not auto-open")
  check(social.party.live.Visible and #social.party.liveRigs==2 and string.find(social.party.liveText.Text,"pts to bank",1,true)~=nil,"public live rescue missing")
  social.panel.Visible=false;push(s);check(not social.panel.Visible,"dismissed rescue reopened automatically")
  social.open("deck","Rescue")
  push(s)
  check(social.panel.Visible,"repeated same-state update closed rescue")
  check(social.focus==nil,"unexpected spectator focus")
  social.focus="1002";social.deckKey="";push(s)
  check(social.focus=="1002" and #social.party.liveRigs==1,"selected named survivor not retained")
  plan=M.plan(390,650);social:resize(plan,false,false);E.resize(exterior,plan);O.resize(outcome,plan,false)
  check(social.party.tiles[1].Size.Y.Offset>=44 and social.close.Size.Y.Offset>=44,"rotation lost touch targets")
  plan=M.plan(570,240);rotation+=1
  roll=0;choice("1002","stay");choice("1003","stay");s=advance()
 else
  choice(id,"stay");choice("1002","escape");choice("1003","stay");s=advance()
  push(s);check(not social.watching,"local stayed but became spectator")
  roll=0;choice(id,"stay");choice("1003","stay");s=advance();losses+=1
 end
 local finished=round==6
 show,console=push(s);rounds+=1
 check(s.phase==(finished and "finished" or "break") and s.last.imploded,"expected resolved implosion")
 if round%2==1 then
  check(not social.panel.Visible and show and not console,"resolved rescue should yield to result ceremony")
 end
 check(O.pending(outcome) and show and not console and outcome.stage=="collapse","result did not own mobile area after closing drawer")
 check(not social.party.gameBox.Visible and not social.party.root.Visible,"rescue game survived round")
 check(exterior.failed,"outside scene missed implosion")
 local reaction=outcome.reactions:FindFirstChildOfClass("TextButton")
 note("result_reaction_height",outcome.reactions.Size.Y.Offset+reaction.Size.Y.Offset)
 if EXPECT_FIXED then
  check(outcome.reactions.Size.Y.Offset+reaction.Size.Y.Offset>=44,"result reaction target below 44px")
  check(outcome.content.Position.Y.Offset>=48 and outcome.detail.Size.Y.Offset>0 and outcome.clock.Size.Y.Offset>=20,"result geometry invalid")
  O.resize(outcome,M.plan(390,650),finished);check(outcome.content.Size.X.Scale>=.90,"portrait result still split")
  O.resize(outcome,plan,finished);check(outcome.content.Size.X.Scale<=.60,"landscape result not split")
 end
 -- Drive actual award/recap view stages, preserving Rules record and outcomes.
 if not finished then
  local present=table.clone(s);present.deadline=W:GetServerTimeNow()+12;O.update(outcome,present);O.frame(outcome,false)
  check(outcome.stage=="podium","podium not shown")
  present.deadline=W:GetServerTimeNow()+4;O.update(outcome,present);O.frame(outcome,true)
  check(outcome.stage=="next","next destination not shown")
 else
  outcome.at=os.clock()-20;O.frame(outcome,true);check(outcome.stage=="personal","six-dive recap not shown")
 end
 social.open("scores","Live standings")
 local same=snap();show,console=push(same)
 check(social.panel.Visible and not show and (finished and not console or not finished and console),"drawer did not preserve intermission console")
 social.panel.Visible=false;show,console=push(same)
 check(show and not console,"undismissed result did not resume")
 outcome.dismissed=true;show,console=push(same)
 check(not show and console and not O.pending(outcome),"dismissed result did not restore console")
 if not finished then roll=.999;advance() end
end
check(state.phase=="finished" and #state.players[id].dives==6,"six-dive record incomplete")
local lastTotal=state.players[id].total;check(lastTotal>0,"banked scores lost")
assert(R.start(state,id,W:GetServerTimeNow()));push(snap())
check(state.round==1 and state.players[id].total==0 and not O.pending(outcome),"rematch presentation stale")
local lesson=T.new(R,id,"Test diver",nil,-12);local st=T.snapshot(lesson);push(st);check(not social.lookButton.Visible and not O.pending(outcome),"guided room incorrect")
assert(T.start(lesson,W:GetServerTimeNow()))
for i=1,3 do
 st=T.snapshot(lesson);push(st)
 assert(T.choose(lesson,st.match,st.round,st.turn,i==3 and "escape" or "stay",1,st.started+.25))
 assert(T.advance(lesson,st.deadline))
end
push(T.snapshot(lesson));check(lesson.state.phase=="finished" and not O.pending(outcome),"lesson should not show normal expedition overlay")
-- Mega launch rendering uses representative rigs, not a truncated public result.
local mega=table.clone(snap());mega.match=mega.match+100;mega.round=1;mega.phase="break";mega.players={};local escaped={}
for i=1,100 do local qid=tostring(1000+i);table.insert(escaped,qid);table.insert(mega.players,{id=qid,name="Diver "..i,animal="otter",suit="classic",status="escaped",total=1,earned=1})end
mega.last={depth=100,escaped=escaped,imploded=false};E.update(exterior,mega);E.show(exterior,true);exterior.lastFrame=-100;E.frame(exterior,mega,100,true)
check(#exterior.pods==12 and exterior.launchCount==100 and #mega.last.escaped==100,"Mega public results or exterior budget incorrect")
check(exterior.beatLabel.Text=="100 pods released","resolved public launch count not displayed")
note("checks",checks);note("resolved_rounds",rounds);note("local_escape_rounds",escapes);note("local_loss_rounds",losses);note("portrait_rotations",rotation);note("banked_total_before_rematch",lastTotal)
gui:Destroy()
return "DT_MOBILE_ENGINE_COMPLETE",results
