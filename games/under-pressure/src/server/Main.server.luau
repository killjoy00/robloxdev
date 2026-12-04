local Players=game:GetService("Players")
Players.CharacterAutoLoads=false
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Workspace=game:GetService("Workspace")
local Rules=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Rules"))
local Departure=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Departure"))
local remotes=Instance.new("Folder");remotes.Name="UnderPressure";remotes.Parent=ReplicatedStorage
local stateEvent=Instance.new("RemoteEvent");stateEvent.Name="State";stateEvent.Parent=remotes
local command=Instance.new("RemoteFunction");command.Name="Command";command.Parent=remotes
local s=Rules.new(100)
local Profiles=require(script.Parent:WaitForChild("Profiles"))
local Career=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Career"))
local Cosmetics=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CosmeticCatalog"))
local Matchmaker=require(script.Parent:WaitForChild("Matchmaker"))
local travel
local HttpService=game:GetService("HttpService")
local serverSession=HttpService:GenerateGUID(false)
local profiles={};local sessions={};local identityChanged={};local recorded={};local saveStatus={};local privateVersions={}
local function privateSnapshot(id)
 local data=profiles[id];local stats=data and Profiles.summary(data) or nil;local career=data and Career.summary(data.records) or nil
 if career and stats then career.online=stats.online;career.practice=stats.practice end
 return {version=privateVersions[id] or 0,logbook=stats,career=career,logbookSaved=saveStatus[id]==true,unlockedVictories=Profiles.unlocked(data),careerTitle=Cosmetics.title(stats or {})}
end
local function publicSnapshot()
 local snap=Rules.snapshot(s,nil);snap.capacity=s.capacity;snap.publicServer=game.PrivateServerId=="";snap.holdUntil=s.holdUntil;snap.holdUsed=s.holdUsed==true;snap.partyCode=travel and travel.partyCode or nil;return snap
end
local function pushPrivate(id)
 privateVersions[id]=(privateVersions[id] or 0)+1
 local p=Players:GetPlayerByUserId(tonumber(id));if p then stateEvent:FireClient(p,"private",privateSnapshot(id)) end
end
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
   if ok then session.base=saved;session.loadedOK=true;table.remove(session.queue,1);retry=1;refreshProfile(id)
   else session.loadedOK=false;refreshProfile(id);task.wait(retry);retry=math.min(30,retry*2) end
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
local lastRequest={};local lastStateRequest={}
local function now() return Workspace:GetServerTimeNow() end
local reactionDirty=false;local reactionAt=0
local function publish()
 Interior.refresh(interior,s);reactionDirty=false
 stateEvent:FireAllClients("shared",publicSnapshot())
end
travel=Matchmaker.new(s,function(p,msg)stateEvent:FireClient(p,"travel",msg)end,function(p)
 local id=tostring(p.UserId);local session=sessions[id]
 return s.players[id]~=nil and (s.phase=="lobby" or s.phase=="finished") and session~=nil and not session.loading and #session.queue==0
end,publish)
local function restoreLook(id)
 local q=s.players[id];local data=profiles[id];local look=data and data.identity
 if not q or not look or (s.phase~="lobby" and s.phase~="finished") then return false end
 local victory=Profiles.unlocked(data)[look.victory] and look.victory or "confetti"
 return Rules.identity(s,id,look.animal,look.suit,look.accessory,look.pod,victory)
end
local function add(p)
 local id=tostring(p.UserId)
 if not s.players[id] then Rules.add(s,id,p.DisplayName,false);restoreLook(id) else s.players[id].connected=true end
 if not s.host and s.players[id] then s.host=id end;s.revision+=1
 publish()
 travel:arrive(p)
 if not sessions[id] then
  sessions[id]={base=Profiles.copy(nil),queue={},loading=true,loadedOK=false};local session=sessions[id]
  task.spawn(function()
   local data,ok=Profiles.load(id);session.base=data;session.loadedOK=ok;session.loading=false;refreshProfile(id)
   if not identityChanged[id] and restoreLook(id) then publish() end
   flush(id)
  end)
 else pushPrivate(id) end
end
Players.PlayerAdded:Connect(add)
Players.PlayerRemoving:Connect(function(p)
 local id=tostring(p.UserId)
 lastRequest[id]=nil;lastStateRequest[id]=nil
 if s.players[id] then s.players[id].connected=false;s.choices[id]=nil;s.revision+=1 end
 -- A departing player never stalls a dive. Preserve their current match result.
 if s.host==id then
  Departure.release(s);s.host=nil
  for _,candidate in ipairs(Players:GetPlayers()) do
   local other=tostring(candidate.UserId)
   if other~=id and s.players[other] and s.players[other].connected then s.host=other;break end
  end
 end
 if s.phase=="lobby" or s.phase=="finished" then s.players[id]=nil end
 publish()
end)
for _,p in ipairs(Players:GetPlayers()) do add(p) end
command.OnServerInvoke=function(p,action,a,b,c,d,e)
 local id=tostring(p.UserId);local t=now()
 if action=="state" then if lastStateRequest[id] and t-lastStateRequest[id]<.5 then return nil end;lastStateRequest[id]=t;return {public=publicSnapshot(),private=privateSnapshot(id),ownChoice=s.choices[id]} end
 if lastRequest[id] and t-lastRequest[id]<.06 then return false end
 lastRequest[id]=t
 if action=="findCrew" or action=="createParty" or action=="joinParty" then return travel:request(p,action,a)
 elseif action=="holdDeparture" then if Departure.hold(s,id,t,game.PrivateServerId=="") then publish();return true end
 elseif action=="practice" and s.host==id and s.phase=="lobby" then
  Departure.release(s);s.autoStartAt=nil;for i=1,7 do if Rules.add(s,"bot-"..i,Rules.bots[i][1],true) then local p=s.players["bot-"..i];p.personality=Rules.bots[i][2];p.animal=Rules.animals[i];p.suit=Rules.suits[i];p.accessory=Rules.accessories[i%#Rules.accessories+1];p.pod=Rules.pods[(i-1)%#Rules.pods+1] end end
  publish();return true
 elseif action=="start" then
  if Rules.start(s,id,t) then Departure.release(s);publish();return true end
 elseif action=="choose" then return Rules.choose(s,id,a,b,c,d,e,t)
 elseif action=="react" then if Rules.react(s,id,a,t) then reactionDirty=true;return true end
 elseif action=="identity" then local owned=Profiles.unlocked(profiles[id]);if not owned[e or "confetti"] or not Cosmetics.allowed(owned,"animal",a) or not Cosmetics.allowed(owned,"suit",b) or not Cosmetics.allowed(owned,"accessory",c) or not Cosmetics.allowed(owned,"pod",d) then return false end;if Rules.identity(s,id,a,b,c,d,e or "confetti") then
  identityChanged[id]=true;local look={animal=a,suit=b,accessory=s.players[id].accessory,pod=s.players[id].pod,victory=s.players[id].victory};local stamp=DateTime.now().UnixTimestampMillis
  enqueue(id,nil,look,stamp);publish()
  return true end end
 return false
end
game:BindToClose(function()
 task.spawn(function()travel:close()end)
 local deadline=os.clock()+25
 while os.clock()<deadline do
  local pending=false
  for id,session in pairs(sessions)do if #session.queue>0 then pending=true;flush(id)end end
  if not pending then break end
  task.wait(.2)
 end
end)
while true do
 task.wait(.05);local t=now()
 if reactionDirty and t>=reactionAt then reactionDirty=false;reactionAt=t+.25;stateEvent:FireAllClients("reactions",{revision=s.revision,messages=s.messages}) end
 if s.phase=="lobby" then
  local changed,depart=Departure.tick(s,t,game.PrivateServerId=="")
  if depart and s.host and Rules.start(s,s.host,t) then Departure.release(s);changed=true end
  if changed then publish()end
 end
 if Rules.advance(s,t) then
  if s.phase=="finished" then
   local gameId=serverSession..":"..s.match
   local hasBots=false;for _,q in pairs(s.players) do if q.bot then hasBots=true end end
   for id,q in pairs(s.players) do if not q.bot and q.connected and q.status~="spectator" and #q.dives>0 and recorded[id]~=gameId then
    recorded[id]=gameId;local record={id=gameId,rank=q.rank or 1,total=q.total,dives=table.clone(q.dives),practice=hasBots,opponents=Career.opponents(s.players,id),at=DateTime.now().UnixTimestampMillis}
    enqueue(id,record,nil,0)
   end end
  end
  publish()
 end
end
