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
 if not s.players[id] then Rules.add(s,id,p.DisplayName,false) end
 publish()
end
Players.PlayerAdded:Connect(add)
Players.PlayerRemoving:Connect(function(p)
 local id=tostring(p.UserId)
 lastRequest[id]=nil
 -- A departing player never stalls a dive. Preserve their current match result.
 if s.host==id then
  s.host=nil
  for _,candidate in ipairs(Players:GetPlayers()) do
   local other=tostring(candidate.UserId)
   if other~=id and s.players[other] then s.host=other;break end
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
  for i=1,7 do Rules.add(s,"bot-"..i,"Bot "..i,true) end
  publish();return true
 elseif action=="start" then
  if Rules.start(s,id,t) then publish();return true end
 elseif action=="choose" then return Rules.choose(s,id,a,b,c,d,e,t) end
 return false
end
while true do task.wait(.05);if Rules.advance(s,now()) then publish() end end
