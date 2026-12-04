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
local HttpService=game:GetService("HttpService")
local serverSession=HttpService:GenerateGUID(false)
local profiles={};local profileLoaded={};local identityChanged={};local recorded={};local saveStatus={}
local function personalSnapshot(id)
 local snap=Rules.snapshot(s,id);snap.capacity=s.capacity;snap.publicServer=game.PrivateServerId=="";snap.holdUntil=s.holdUntil;snap.holdUsed=s.holdUsed==true;local data=profiles[id];if data then snap.logbook=Profiles.summary(data);snap.career=Career.summary(data.records);snap.logbookSaved=saveStatus[id]==true end;snap.unlockedVictories=Profiles.unlocked(data);return snap
end
local Interior=require(script.Parent:WaitForChild("Interior"))
local interior=Interior.build()
local lastRequest={}
local function now() return Workspace:GetServerTimeNow() end
local function publish()
 Interior.refresh(interior,s)
 for _,p in ipairs(Players:GetPlayers()) do stateEvent:FireClient(p,personalSnapshot(tostring(p.UserId))) end
end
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
 if not profileLoaded[id] then profileLoaded[id]=true;task.spawn(function()
  local data,ok=Profiles.load(id)
  profiles[id]=Profiles.combine(profiles[id],data);saveStatus[id]=ok
  if not identityChanged[id] and restoreLook(id) then publish()
  elseif p.Parent==Players then stateEvent:FireClient(p,personalSnapshot(id))end
 end)end
end
Players.PlayerAdded:Connect(add)
Players.PlayerRemoving:Connect(function(p)
 local id=tostring(p.UserId)
 lastRequest[id]=nil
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
 if action=="state" then return personalSnapshot(id) end
 if lastRequest[id] and t-lastRequest[id]<.06 then return false end
 lastRequest[id]=t
 if action=="holdDeparture" then if Departure.hold(s,id,t,game.PrivateServerId=="") then publish();return true end
 elseif action=="practice" and s.host==id and s.phase=="lobby" then
  Departure.release(s);s.autoStartAt=nil;for i=1,7 do if Rules.add(s,"bot-"..i,Rules.bots[i][1],true) then local p=s.players["bot-"..i];p.personality=Rules.bots[i][2];p.animal=Rules.animals[i];p.suit=Rules.suits[i];p.accessory=Rules.accessories[i%#Rules.accessories+1];p.pod=Rules.pods[(i-1)%#Rules.pods+1] end end
  publish();return true
 elseif action=="start" then
  if Rules.start(s,id,t) then Departure.release(s);publish();return true end
 elseif action=="choose" then return Rules.choose(s,id,a,b,c,d,e,t)
 elseif action=="react" then if Rules.react(s,id,a,t) then publish();return true end
 elseif action=="identity" then if not Profiles.unlocked(profiles[id])[e or "confetti"] then return false end;if Rules.identity(s,id,a,b,c,d,e or "confetti") then
  identityChanged[id]=true;local look={animal=a,suit=b,accessory=s.players[id].accessory,pod=s.players[id].pod,victory=s.players[id].victory};local stamp=DateTime.now().UnixTimestampMillis
  profiles[id]=Profiles.apply(profiles[id] or {records={}},nil,look,stamp);publish()
  task.spawn(function()local saved,ok=Profiles.save(id,nil,look,stamp);if ok then profiles[id]=Profiles.combine(profiles[id],saved) end;saveStatus[id]=ok;if p.Parent==Players then stateEvent:FireClient(p,personalSnapshot(id))end end)
  return true end end
 return false
end
while true do
 task.wait(.05);local t=now()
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
    profiles[id]=Profiles.apply(profiles[id] or {records={}},record,nil,0)
    task.spawn(function()local saved,ok=Profiles.save(id,record,nil,0);if ok then profiles[id]=Profiles.combine(profiles[id],saved) end;saveStatus[id]=ok;local player=Players:GetPlayerByUserId(tonumber(id));if player then stateEvent:FireClient(player,personalSnapshot(id))end end)
   end end
  end
  publish()
 end
end
