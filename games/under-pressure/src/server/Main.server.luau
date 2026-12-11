local Players=game:GetService("Players")
Players.CharacterAutoLoads=false
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Workspace=game:GetService("Workspace")
local Rules=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Rules"))
local Departure=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Departure"))
local Harbor=require(script.Parent:WaitForChild("Harbor"))
local expedition,ticketStatus=Harbor.ticket()
local Crew=require(ReplicatedStorage.Shared:WaitForChild("CrewSession"))
local Routing=require(ReplicatedStorage.Shared:WaitForChild("Routing"))
local Recap=require(ReplicatedStorage.Shared:WaitForChild("ExpeditionRecap"))
local crew=Crew.new();local arrivalView=nil;local rematchView=nil;local crewStamp=""
local harbor=nil
local harborMode=expedition==nil
local Teleport=game:GetService("TeleportService")
local remotes=Instance.new("Folder");remotes.Name="UnderPressure";remotes.Parent=ReplicatedStorage
local stateEvent=Instance.new("RemoteEvent");stateEvent.Name="State";stateEvent.Parent=remotes
local command=Instance.new("RemoteFunction");command.Name="Command";command.Parent=remotes
local s=Rules.new(math.min(100,Players.MaxPlayers))
local Profiles=require(script.Parent:WaitForChild("Profiles"))
local Career=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Career"))
local Cosmetics=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CosmeticCatalog"))
local ShipCatalog=require(ReplicatedStorage.Shared:WaitForChild("ShipCatalog"))
local Progress=require(ReplicatedStorage.Shared:WaitForChild("Progression"))
local Boards=require(script.Parent:WaitForChild("Leaderboards"))
local Events=require(ReplicatedStorage.Shared:WaitForChild("Events"))
local Telemetry=require(script.Parent:WaitForChild("Telemetry"))
local Patron=require(script.Parent:WaitForChild("Patron"))
local PatronCatalog=require(ReplicatedStorage.Shared:WaitForChild("PatronCatalog"))
local patronActive={};local lessonStarted={};local lessonDone={};local firstChoice={};local firstResultSeen={};local secondDiveSeen={};local lastOffer={};local matchStartedAt=0
local Matchmaker=require(script.Parent:WaitForChild("Matchmaker"))
local travel;local returning={}
local HttpService=game:GetService("HttpService")
local serverSession=HttpService:GenerateGUID(false)
local profiles={};local sessions={};local identityChanged={};local recorded={};local saveStatus={};local privateVersions={};local homecomings={}
local function privateSnapshot(id)
 local data=profiles[id];local stats=data and Profiles.summary(data) or nil;local career=data and Career.summary(data.records) or nil
 if career and stats then career.online=stats.online;career.practice=stats.practice end
 return {version=privateVersions[id] or 0,logbook=stats,career=career,logbookSaved=saveStatus[id]==true,unlockedVictories=Profiles.unlocked(data),careerTitle=Cosmetics.title(stats or {}),progress=Profiles.progress(data,DateTime.now().UnixTimestampMillis),ship=data and data.identity and data.identity.ship or "classic",homecoming=homecomings[id],recentRecap=data and Recap.build(data.records and data.records[1]),patron=patronActive[id]==true,patronConfigured=PatronCatalog.configured(),routeTarget=travel and travel.targets[id],pendingSaves=sessions[id] and #sessions[id].queue or 0,saveFailed=Routing.canRecoverSave(sessions[id],os.clock())}
end
local function publicSnapshot()
 local snap=Rules.snapshot(s,nil);snap.capacity=s.capacity;snap.publicServer=game.PrivateServerId=="";snap.holdUntil=s.holdUntil;snap.holdUsed=s.holdUsed==true;snap.partyCode=travel and travel.partyCode or nil;snap.harbor=harborMode;snap.bays=harbor and harbor:snapshot() or nil;snap.expedition=expedition and expedition.mode or nil;snap.ship=expedition and expedition.ship or nil;snap.arrival=arrivalView;snap.rematch=rematchView;return snap
end
local function pushPrivate(id)
 privateVersions[id]=(privateVersions[id] or 0)+1
 local p=Players:GetPlayerByUserId(tonumber(id));if p then stateEvent:FireClient(p,"private",privateSnapshot(id)) end
end
Patron.bind(function(p)local id=tostring(p.UserId);patronActive[id]=Patron.owns(p);pushPrivate(id);if patronActive[id] then Telemetry.event(p,"PatronAccessConfirmed",1)end end)
local function refreshProfile(id)
 local session=sessions[id];local view=Profiles.copy(session.base)
 for _,item in ipairs(session.queue)do view=Profiles.apply(view,item.record,item.look,item.at)end
 profiles[id]=view;saveStatus[id]=session.loadedOK and #session.queue==0;pushPrivate(id)
end
local function flush(id)
 local session=sessions[id];if session.loading or session.running or #session.queue==0 then return end
 session.running=true
 task.spawn(function()
  local retry=1
  while #session.queue>0 do
   local item=session.queue[1];local saved,ok=Profiles.save(id,item.record,item.look,item.at)
   if ok then session.base=saved;session.loadedOK=true;session.failedSince=nil;table.remove(session.queue,1);retry=1;refreshProfile(id);if item.record then Boards.enqueue(id,Profiles.progress(saved,DateTime.now().UnixTimestampMillis))end
   else session.loadedOK=false;session.failedSince=session.failedSince or os.clock();refreshProfile(id);task.wait(retry);retry=math.min(30,retry*2) end
  end
  session.running=false
 end)
end
local function enqueue(id,record,look,at)
 local session=sessions[id];if not session then return end
 -- A user can change looks repeatedly while storage is throttled. Keep the
 -- in-flight write and coalesce consecutive queued appearance-only updates.
 local tail=session.queue[#session.queue]
 if look and tail and tail.look and not tail.record and (#session.queue>1 or not session.running) then tail.look=look;tail.at=at
 else table.insert(session.queue,{record=record,look=look,at=at})end
 refreshProfile(id);flush(id)
end
local Interior=require(script.Parent:WaitForChild("Interior"))
local interior=Interior.build()
local lastRequest={};local lastStateRequest={};local lastBoard={};local lastReturn={};local lastProgress={}
local function now() return Workspace:GetServerTimeNow() end
local reactionDirty=false;local reactionAt=0
local function publish()
 if not harborMode then Interior.refresh(interior,s)end;reactionDirty=false
 stateEvent:FireAllClients("shared",publicSnapshot())
end
travel=Matchmaker.new(s,function(p,msg)stateEvent:FireClient(p,"travel",msg)end,function(p)
 local id=tostring(p.UserId);local session=sessions[id]
 return s.players[id]~=nil and (s.phase=="lobby" or s.phase=="finished") and session~=nil and not session.loading and #session.queue==0 and not returning[p.UserId] and not (harbor and harbor:busy(p))
end,publish,function()return harbor and harbor:snapshot() or nil end,function(p)pushPrivate(tostring(p.UserId))end)
local function readyForTravel(p)
 local session=sessions[tostring(p.UserId)]
 return p.Parent==Players and session~=nil and not session.loading and #session.queue==0 and not travel.busy[p.UserId]
end
local function notify(p,message)if p.Parent==Players then stateEvent:FireClient(p,"travel",message)end end
if harborMode then
 harbor=Harbor.new(notify,function(p,key,payload)if key=="shell" then stateEvent:FireClient(p,"shell",payload)elseif key=="activity" then if type(payload)=="table" then notify(p,payload.message);stateEvent:FireClient(p,"activity",payload.kind)else notify(p,payload)end elseif key=="passage" then stateEvent:FireClient(p,"passage",payload);Telemetry.event(p,"DepartureReady",1)elseif key=="boarded" then Telemetry.step(p,2);Telemetry.event(p,"SubmarineBoarded",1,payload)else stateEvent:FireClient(p,"station",key);if key=="events" then Telemetry.event(p,"CupBoardOpened",1)elseif key=="patron" then Telemetry.event(p,"PatronShopOpened",1)end end end,readyForTravel,function()s.revision+=1;publish()end,function()return travel.partyCode end,function(id)local data=profiles[id];local key=data and data.identity and data.identity.ship or "classic";return ShipCatalog.allowed(key,data and Profiles.summary(data) or {},data and data.progress,key=="patron" and Patron.owns(Players:GetPlayerByUserId(tonumber(id)))) and key or "classic" end)
end
local function spawnHarbor(p)
 if not harborMode then return end
 local function onCharacter(character)
  local root=character:WaitForChild("HumanoidRootPart",10);if not root or not harborMode then return end
  character:PivotTo(CFrame.new(harbor.art.spawn.Position+Vector3.new(math.random(-4,4),4,math.random(-3,3))))
  local humanoid=character:FindFirstChildOfClass("Humanoid");if humanoid then humanoid.WalkSpeed=19;humanoid.Died:Connect(function()
   if harborMode and p.Parent==Players then harbor:leave(p);task.delay(2,function()if p.Parent==Players then pcall(function()p:LoadCharacterAsync()end)end end)end
  end)end
 end
 p.CharacterAdded:Connect(onCharacter)
 if p.Character then task.spawn(onCharacter,p.Character)else task.spawn(function()pcall(function()p:LoadCharacterAsync()end)end)end
end
local arrivalDeadline=nil;local attemptedParty={};local attemptedOrigin={}
local function homecoming(p,id,data)
 if not harborMode or homecomings[id] then return end
 local join=p:GetJoinData();local td=join.TeleportData
 if join.SourceGameId~=game.GameId or join.SourcePlaceId~=game.PlaceId or type(td)~="table" or type(td.finishedExpedition)~="string" then return end
 local rec=data.records and data.records[1];if not rec or rec.id~=td.finishedExpedition or #rec.dives~=6 or DateTime.now().UnixTimestampMillis-(rec.at or 0)>1200000 then return end
 local ship=type(td.ship)=="string" and ShipCatalog.catalog[td.ship] and td.ship or "classic"
 local welcome={id=rec.id,rank=rec.rank,total=rec.total,ship=ship};homecomings[id]=welcome
 local q=s.players[id];if q then q.welcomeUntil=now()+20;q.welcomeRank=rec.rank;s.revision+=1;publish()end
 if rec.rank==1 then if harbor.art.champion then harbor.art.champion.Text=p.DisplayName.." • "..rec.total.." pts" end;stateEvent:FireAllClients("champion",{name=p.DisplayName,total=rec.total})end
 pushPrivate(id)
end
Teleport.TeleportInitFailed:Connect(function(p,_,_,place,options)if place==game.PlaceId and Routing.matchesTransfer(returning[p.UserId],options)then returning[p.UserId]=nil;notify(p,"Return to harbor failed. Try again.")end end)
local function restoreLook(id)
 local q=s.players[id];local data=profiles[id];local look=data and data.identity
 if not q or not look or (s.phase~="lobby" and s.phase~="finished") then return false end
 local victory=Profiles.unlocked(data)[look.victory] and look.victory or "confetti"
 return Rules.identity(s,id,look.animal,look.suit,look.accessory,look.pod,victory)
end
local function add(p)
 local id=tostring(p.UserId)
 if expedition and not table.find(expedition.ids,id) then p:Kick("This submarine has departed with its assigned crew. Rejoin the experience to visit the harbor.");return end
 if expedition and s.phase=="lobby" then arrivalDeadline=arrivalDeadline or now()+35 end
 if harborMode then spawnHarbor(p);Telemetry.step(p,1);Telemetry.event(p,"HarborVisit",1)else Telemetry.step(p,3);Telemetry.event(p,"ExpeditionArrival",1,expedition and expedition.mode or "public")end
task.spawn(function()local owned=Patron.owns(p);if p.Parent==Players then patronActive[id]=owned;pushPrivate(id)end end)
 if not s.players[id] then Rules.add(s,id,p.DisplayName,false);restoreLook(id) else s.players[id].connected=true end
 if not s.host and s.players[id] then s.host=id end;s.revision+=1
 publish()
 travel:arrive(p)
 -- A transfer may have landed after ticket storage became unavailable. Do not
 -- trust teleport data as authorization: only use it to explain safe recovery.
 if harborMode and game.PrivateServerId~="" then
  local joined=p:GetJoinData();local td=joined.TeleportData
  if joined.SourceGameId==game.GameId and joined.SourcePlaceId==game.PlaceId and type(td)=="table" and td.expeditionId==game.PrivateServerId then task.delay(3,function()notify(p,"Expedition ticket unavailable. You are safe in the harbor. Please board again.")end)end
 end
 -- A returning crew can re-enter the very same harbor process. Its cached
 -- pre-expedition profile must be refreshed from storage before showing rewards
 -- or verifying the saved homecoming receipt. Never discard pending writes.
 local session=sessions[id]
 if not session or (harborMode and not session.loading and not session.running and #session.queue==0) then
  if not session then session={base=Profiles.copy(nil),queue={},loading=true,loadedOK=false};sessions[id]=session end
  session.loading=true;session.loadedOK=false;identityChanged[id]=nil
  task.spawn(function()
   local data,ok=Profiles.load(id)
   if ok then session.base=data end
   session.loadedOK=ok;session.loading=false;refreshProfile(id)
   if not identityChanged[id] and restoreLook(id) then publish() end
   if ok then Boards.enqueue(id,Profiles.progress(data,DateTime.now().UnixTimestampMillis));local current=Players:GetPlayerByUserId(p.UserId);if current then homecoming(current,id,data)end end
   if harborMode and p.Parent==Players then travel:acceptInvite(p)end
   flush(id)
  end)
 else pushPrivate(id) end
end
Players.PlayerAdded:Connect(add)
Players.PlayerRemoving:Connect(function(p)
 local id=tostring(p.UserId)
 Crew.remove(crew,id);Telemetry.departed(p,s.phase,expedition and expedition.mode);patronActive[id]=nil;lessonStarted[id]=nil;lessonDone[id]=nil;firstChoice[id]=nil;firstResultSeen[id]=nil;secondDiveSeen[id]=nil;lastOffer[id]=nil;lastRequest[id]=nil;lastStateRequest[id]=nil;lastBoard[id]=nil;lastProgress[id]=nil;returning[p.UserId]=nil;attemptedParty[p.UserId]=nil;attemptedOrigin[p.UserId]=nil;homecomings[id]=nil;if harbor then harbor:remove(p)end
 Rules.disconnect(s,id)
 -- A departing player never stalls a dive. Preserve their current match result.
 if s.host==id then
  Departure.release(s);s.host=nil
  for _,candidate in ipairs(Players:GetPlayers()) do
   local other=tostring(candidate.UserId)
   if other~=id and s.players[other] and s.players[other].connected then s.host=other;break end
  end
 end
 -- Finished roster remains immutable for standings; Rules.start removes disconnected members on rematch.
 publish()
end)
for _,p in ipairs(Players:GetPlayers()) do add(p) end
command.OnServerInvoke=function(p,action,a,b,c,d,e)
 local id=tostring(p.UserId);local t=now()
 if action=="state" then if lastStateRequest[id] and t-lastStateRequest[id]<.5 then return nil end;lastStateRequest[id]=t;return {public=publicSnapshot(),private=privateSnapshot(id),ownChoice=s.choices[id]} end
 if lastRequest[id] and t-lastRequest[id]<.06 then if action=="choose" then return Rules.choiceReceipt(s,id,a,b,c,false)end;return false end
 lastRequest[id]=t
 if harbor and harbor:busy(p) then return false end
 if action=="inviteLink" and harbor then return travel:invite(p)
 elseif action=="clientReady" and not harborMode then
  local q=s.players[id];if q and not q.bot and q.connected~=false and a==s.match then Crew.client(crew,id);return true end;return false
 elseif action=="firstResultViewed" and not harborMode then
  local q=s.players[id];if a~=s.match or s.round~=1 or not q or q.bot or q.connected==false or (q.status~="escaped" and q.status~="lost") or (s.phase~="dive" and s.phase~="break") then return false end
  if firstResultSeen[id]~=s.match then firstResultSeen[id]=s.match;Telemetry.event(p,"FirstDiveResultViewed",1,expedition and expedition.mode)end;return true
 elseif action=="lessonStarted" and harbor then if not lessonStarted[id] then lessonStarted[id]=t;Telemetry.event(p,"GuidedLessonStarted",1)end;return true
 elseif action=="lessonCompleted" and harbor then if lessonStarted[id] and t-lessonStarted[id]>=6 and not lessonDone[id]then lessonDone[id]=true;Telemetry.event(p,"GuidedLessonSelfReportedComplete",1)end;return true
 elseif action=="lessonSkipped" and harbor then if not lessonStarted[id] and not lessonDone[id]then lessonDone[id]=true;Telemetry.event(p,"GuidedLessonSkipped",1)end;return true
 elseif action=="patronOffer" and harbor then if lastOffer[id] and t-lastOffer[id]<2 then return {configured=PatronCatalog.configured(),available=false}end;lastOffer[id]=t;local offer=Patron.offer(p);patronActive[id]=offer.owned==true;pushPrivate(id);return offer
 elseif action=="patronBuy" and harbor then return Patron.prompt(p)
 elseif action=="leaderboard" and harbor then
  if lastBoard[id] and t-lastBoard[id]<2 then return {available=false,rows={},loading=true}end;lastBoard[id]=t;local day,week=Progress.keys(DateTime.now().UnixTimestampMillis);local cup=Events.view(DateTime.now().UnixTimestampMillis);return Boards.read(a,b,a=="day" and day or a=="event" and cup.key or week)
 elseif action=="refreshProgress" and harbor then if lastProgress[id] and t-lastProgress[id]<5 then return false end;lastProgress[id]=t;pushPrivate(id);return true
 elseif action=="ship" and harbor and type(a)=="string" then
  local session=sessions[id];local data=profiles[id];if not session or session.loading or not data or travel.busy[p.UserId] or not ShipCatalog.allowed(a,Profiles.summary(data),data.progress,a=="patron" and Patron.owns(p)) then return false end
  local q=s.players[id];if not q then return false end;local look={animal=q.animal,suit=q.suit,accessory=q.accessory,pod=q.pod,victory=q.victory or "confetti",ship=a};if data.identity then for k,v in pairs(data.identity)do if k~="ship" then look[k]=v end end end;enqueue(id,nil,look,DateTime.now().UnixTimestampMillis);return true
 elseif action=="boardBay" and harbor and type(a)=="string" and Routing.bay(a) then return harbor:board(p,a,true)
 elseif action=="leaveBay" and harbor then return harbor:leave(p)
 elseif action=="findCrew" or action=="createParty" or action=="joinParty" then if harbor and action~="findCrew" then harbor:leave(p)end;local result=travel:request(p,action,a);if result.ok and not harborMode then Crew.unvote(crew,id);rematchView=nil;s.revision+=1;publish()end;return result
 elseif (action=="returnHarbor" or action=="returnHarborUnsaved") and not harborMode and (s.phase=="lobby" or s.phase=="finished") then
  local session=sessions[id]
  local unsaved=action=="returnHarborUnsaved" and Routing.canRecoverSave(session,os.clock()) and not travel.busy[p.UserId]
  if returning[p.UserId] or not (readyForTravel(p) or unsaved)then return false end
  Crew.unvote(crew,id);rematchView=nil;s.revision+=1;publish()
  local receipt=s.phase=="finished" and recorded[id] or nil;local paint=expedition and expedition.ship or "classic"
  if not unsaved and expedition and expedition.partyCode and not attemptedParty[p.UserId] then attemptedParty[p.UserId]=true;local result=travel:request(p,"joinParty",expedition.partyCode,receipt,paint);if result.ok then return true end end
  -- Return to the original public harbor if it still exists. On a failed attempt,
  -- the next explicit return uses public matchmaking; private party fallback remains.
  local origin=not unsaved and expedition and expedition.originJob;local target=type(origin)=="string" and origin~="" and not attemptedOrigin[p.UserId] and origin or nil
  if target then attemptedOrigin[p.UserId]=true end
  local token=HttpService:GenerateGUID(false);returning[p.UserId]=token
  task.delay(25,function()if Routing.currentAttempt(returning,p.UserId,token)then returning[p.UserId]=nil;notify(p,"Return timed out. Try again.")end end)
  task.spawn(function()
   if not Routing.currentAttempt(returning,p.UserId,token) or p.Parent~=Players then return end
   local opt=Instance.new("TeleportOptions");local ok=pcall(function()
    if target then opt.ServerInstanceId=target else opt.ForcePublicServer=true end
    opt:SetTeleportData(Routing.transferData(not unsaved and receipt and {finishedExpedition=receipt,ship=paint} or {},token))
    Teleport:TeleportAsync(game.PlaceId,{p},opt)
   end);opt:Destroy()
   if not ok and Routing.currentAttempt(returning,p.UserId,token)then returning[p.UserId]=nil;notify(p,"Harbor return failed. Try again for a public harbor.")end
  end);return true
 elseif action=="holdDeparture" and not harborMode then if Departure.hold(s,id,t,game.PrivateServerId=="") then publish();return true end
 elseif action=="start" and not harborMode and s.phase=="finished" then
  if returning[p.UserId] or travel.busy[p.UserId] then return false end
  if Crew.vote(crew,id,a,s.match,s.players) then local q=s.players[id];if crew.votes[id] then Telemetry.event(p,"RematchOptIn",1,expedition and expedition.mode)end;return true end;return false
 elseif action=="choose" then local accepted=Rules.choose(s,id,a,b,c,d,e,t);if accepted and not firstChoice[id]then firstChoice[id]=true;Telemetry.step(p,4);Telemetry.event(p,"FirstChoiceAccepted",1,expedition and expedition.mode)end;if accepted and s.round==2 and secondDiveSeen[id]~=s.match then secondDiveSeen[id]=s.match;Telemetry.event(p,"SecondDiveChoiceAccepted",1,expedition and expedition.mode)end;return Rules.choiceReceipt(s,id,a,b,c,accepted)
 elseif action=="react" then if Rules.react(s,id,a,t) then reactionDirty=true;return true end
 elseif action=="identity" then if returning[p.UserId] or travel.busy[p.UserId] then return false end;local owned=Profiles.unlocked(profiles[id]);if not owned[e or "confetti"] or not Cosmetics.allowed(owned,"animal",a) or not Cosmetics.allowed(owned,"suit",b) or not Cosmetics.allowed(owned,"accessory",c) or not Cosmetics.allowed(owned,"pod",d) then return false end;if Rules.identity(s,id,a,b,c,d,e or "confetti") then
  identityChanged[id]=true;local data=profiles[id];local look={animal=a,suit=b,accessory=s.players[id].accessory,pod=s.players[id].pod,victory=s.players[id].victory,ship=data and data.identity and data.identity.ship or "classic"};local stamp=DateTime.now().UnixTimestampMillis
  enqueue(id,nil,look,stamp);publish()
  return true end end
 return false
end
game:BindToClose(function()
 if harbor then harbor.closed=true end;task.spawn(function()travel:close()end)
 local deadline=os.clock()+25
 while os.clock()<deadline do
  local pending=false
  for id,session in pairs(sessions)do if #session.queue>0 then pending=true;flush(id)end end
  if not pending then break end
  task.wait(.2)
 end
end)
local function available(id,rematch)
 local p=Players:GetPlayerByUserId(tonumber(id));local ss=sessions[id]
 return p~=nil and p.Parent==Players and ss~=nil and not ss.loading and not returning[p.UserId] and not travel.busy[p.UserId] and (not rematch or #ss.queue==0)
end
local function announce(v,kind)
 local stamp=kind..Crew.stamp(v);if crewStamp==stamp then return end;crewStamp=stamp;s.revision+=1;publish()
end
local function launchMatch(t,admitted)
 if admitted and not admitted[s.host]then
  local ids={};for id in pairs(admitted)do table.insert(ids,id)end;table.sort(ids);s.host=ids[1]
 end
 if not s.host or not Rules.start(s,s.host,t,admitted)then return false end
 Crew.reset(crew);arrivalView=nil;rematchView=nil;crewStamp="";arrivalDeadline=nil;s.waitingNotice=nil
 matchStartedAt=DateTime.now().UnixTimestampMillis;firstChoice={};Departure.release(s)
 for _,who in ipairs(Players:GetPlayers())do local q=s.players[tostring(who.UserId)];if q and q.status~="spectator"then Telemetry.event(who,s.match>1 and "ExpeditionRematch" or "ExpeditionStarted",1,expedition and expedition.mode)end end;publish();return true
end
local currentDay=Progress.keys(DateTime.now().UnixTimestampMillis);local clockCheck=0
while true do
 task.wait(.05);local t=now()
 if t>=clockCheck then clockCheck=t+10;local day=Progress.keys(DateTime.now().UnixTimestampMillis);if day~=currentDay then currentDay=day;for _,player in ipairs(Players:GetPlayers())do pushPrivate(tostring(player.UserId))end end end
 if reactionDirty and t>=reactionAt then reactionDirty=false;reactionAt=t+.25;stateEvent:FireAllClients("reactions",{revision=s.revision,messages=s.messages}) end
 if harborMode then harbor:tick(t)
 elseif s.phase=="lobby" and expedition and arrivalDeadline then
  local minimum=Routing.minimum(expedition.mode)
  local view,go=Crew.arrival(crew,s.players,function(id)return available(id,false)end,minimum,#expedition.ids,arrivalDeadline,t)
  arrivalView=view;announce(view,"arrival:")
  if go then
   if expedition.mode=="practice" then for i=1,math.min(7,s.capacity-1) do if Rules.add(s,"bot-"..i,Rules.bots[i][1],true) then local q=s.players["bot-"..i];q.personality=Rules.bots[i][2];q.animal=Rules.animals[i];q.suit=Rules.suits[i];q.accessory=Rules.accessories[i%8+1];q.pod=Rules.pods[(i-1)%4+1]end end end
   local admitted={};for _,id in ipairs(view.readyIds)do admitted[id]=true end
   launchMatch(t,admitted)
  elseif view.shortfall and not s.waitingNotice then
   s.waitingNotice=true;for _,p in ipairs(Players:GetPlayers())do notify(p,"Not enough crew arrived. Return to harbor to regroup, or wait for more players.")end
  end
 elseif s.phase=="finished" and expedition then
  local minimum=Routing.minimum(expedition.mode)
  local view,go=Crew.rematch(crew,s.players,function(id)return available(id,true)end,minimum,t)
  rematchView=view;announce(view,"rematch:")
  if go then launchMatch(t)end
 end
 if not harborMode and Rules.advance(s,t) then
  if s.phase=="finished" then
   Crew.reset(crew);rematchView=nil;crewStamp=""
   local gameId=serverSession..":"..s.match
   local hasBots=false;for _,q in pairs(s.players) do if q.bot then hasBots=true end end
   for id,q in pairs(s.players) do if not q.bot and q.status~="spectator" and Rules.completed(q) and recorded[id]~=gameId then
    recorded[id]=gameId;local record={id=gameId,rank=q.rank or 1,total=q.total,dives=table.clone(q.dives),practice=hasBots,mode=expedition and expedition.mode or "public",startedAt=matchStartedAt,eligibleOnline=not hasBots and q.connected==true and (function()local n=0;for _,other in pairs(s.players)do if not other.bot and other.connected and Rules.completed(other) then n+=1 end end;return n>=3 end)(),opponents=Career.opponents(s.players,id),at=DateTime.now().UnixTimestampMillis}
    enqueue(id,record,nil,0);local who=Players:GetPlayerByUserId(tonumber(id));if who and #q.dives==6 then Telemetry.step(who,5);Telemetry.event(who,"ExpeditionCompleted",1,hasBots and "practice" or "online");Telemetry.event(who,"ExpeditionDurationSeconds",math.max(0,math.floor((record.at-matchStartedAt)/1000)),hasBots and "practice" or "online");if Events.admit(record.startedAt,record.at,record.eligibleOnline)then Telemetry.event(who,"CupExpeditionCompleted",1)end end
   end end
  end
  publish()
 end
end
