local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Workspace=game:GetService("Workspace")
local Rules=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Rules"))
local remotes=Instance.new("Folder");remotes.Name="UnderPressure";remotes.Parent=ReplicatedStorage
local stateEvent=Instance.new("RemoteEvent");stateEvent.Name="State";stateEvent.Parent=remotes
local command=Instance.new("RemoteFunction");command.Name="Command";command.Parent=remotes
local s=Rules.new(100)
local lastRequest={}
local function now() return Workspace:GetServerTimeNow() end
local function publish()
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
-- Independent simple submarine interior; no other game's assets or save data.
local scene=Instance.new("Model");scene.Name="UnderPressureInterior";scene.Parent=Workspace
local function part(name,size,pos,color,material)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.Position=pos;p.Color=color;p.Material=material or Enum.Material.Metal;p.Anchored=true;p.Parent=scene;return p
end
part("Deck",Vector3.new(44,1,32),Vector3.new(0,0,0),Color3.fromRGB(39,65,79))
part("Back bulkhead",Vector3.new(44,16,1),Vector3.new(0,8,-16),Color3.fromRGB(27,47,62))
part("Port bulkhead",Vector3.new(1,16,32),Vector3.new(-22,8,0),Color3.fromRGB(35,57,70))
part("Starboard bulkhead",Vector3.new(1,16,32),Vector3.new(22,8,0),Color3.fromRGB(35,57,70))
for i=-1,1 do
 local glass=part("Porthole",Vector3.new(1,8,8),Vector3.new(i*13,9,-15.3),Color3.fromRGB(55,160,197),Enum.Material.Glass)
 glass.Shape=Enum.PartType.Cylinder;glass.Orientation=Vector3.new(0,90,0)
 local light=Instance.new("PointLight");light.Color=Color3.fromRGB(61,184,221);light.Range=15;light.Brightness=1.2;light.Parent=glass
end
local spawn=Instance.new("SpawnLocation");spawn.Name="CrewSpawn";spawn.Anchored=true;spawn.Size=Vector3.new(10,1,10);spawn.Position=Vector3.new(0,1,5);spawn.Transparency=1;spawn.Parent=scene
while true do task.wait(.05);if Rules.advance(s,now()) then publish() end end
