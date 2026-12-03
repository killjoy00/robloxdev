local Players=game:GetService("Players")
Players.CharacterAutoLoads=false
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Workspace=game:GetService("Workspace")
local Rules=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Rules"))
local remotes=Instance.new("Folder");remotes.Name="UnderPressure";remotes.Parent=ReplicatedStorage
local stateEvent=Instance.new("RemoteEvent");stateEvent.Name="State";stateEvent.Parent=remotes
local command=Instance.new("RemoteFunction");command.Name="Command";command.Parent=remotes
local s=Rules.new(100)
local Interior=require(script.Parent:WaitForChild("Interior"))
local interior=Interior.build()
local lastRequest={}
local function now() return Workspace:GetServerTimeNow() end
local function publish()
 Interior.refresh(interior,s)
 for _,p in ipairs(Players:GetPlayers()) do stateEvent:FireClient(p,Rules.snapshot(s,tostring(p.UserId))) end
end
local function add(p)
 local id=tostring(p.UserId)
 if not s.players[id] then Rules.add(s,id,p.DisplayName,false) else s.players[id].connected=true end
 if not s.host and s.players[id] then s.host=id end;s.revision+=1
 publish()
end
Players.PlayerAdded:Connect(add)
Players.PlayerRemoving:Connect(function(p)
 local id=tostring(p.UserId)
 lastRequest[id]=nil
 if s.players[id] then s.players[id].connected=false;s.choices[id]=nil;s.revision+=1 end
 -- A departing player never stalls a dive. Preserve their current match result.
 if s.host==id then
  s.host=nil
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
 if action=="state" then return Rules.snapshot(s,id) end
 if lastRequest[id] and t-lastRequest[id]<.06 then return false end
 lastRequest[id]=t
 if action=="practice" and s.host==id and s.phase=="lobby" then
  s.autoStartAt=nil;for i=1,7 do if Rules.add(s,"bot-"..i,Rules.bots[i][1],true) then local p=s.players["bot-"..i];p.personality=Rules.bots[i][2];p.animal=Rules.animals[i];p.suit=Rules.suits[i] end end
  publish();return true
 elseif action=="start" then
  if Rules.start(s,id,t) then publish();return true end
 elseif action=="choose" then return Rules.choose(s,id,a,b,c,d,e,t)
 elseif action=="react" then if Rules.react(s,id,a,t) then publish();return true end
 elseif action=="identity" then if Rules.identity(s,id,a,b) then publish();return true end end
 return false
end
while true do
 task.wait(.05);local t=now()
 if s.phase=="lobby" then
  local humans=0;local bots=0;for _,p in pairs(s.players) do if p.bot then bots+=1 elseif p.connected then humans+=1 end end
  if humans>=3 and bots==0 and game.PrivateServerId=="" then
   if not s.autoStartAt then s.autoStartAt=t+12;s.revision+=1;publish() end
   if t>=s.autoStartAt and s.host then if Rules.start(s,s.host,t) then publish() end end
  elseif s.autoStartAt then s.autoStartAt=nil;s.revision+=1;publish() end
 end
 if Rules.advance(s,t) then publish() end
end
