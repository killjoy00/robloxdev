-- Server-only reservation tickets; only boarded members can enter the expedition.
local Players=game:GetService("Players")
local Teleport=game:GetService("TeleportService")
local Memory=game:GetService("MemoryStoreService")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Queue=require(RS:WaitForChild("Shared"):WaitForChild("HarborQueue"))
local Art=require(script.Parent:WaitForChild("HarborArt"))
local H={}
local tickets=Memory:GetHashMap("DeepTroubleExpeditions_v1")
function H.ticket()
 if Run:IsStudio() or game.PrivateServerId=="" or game.PrivateServerOwnerId~=0 then return nil end
 for i=1,3 do
  local ok,t=pcall(function()return tickets:GetAsync(game.PrivateServerId)end)
  if ok then if type(t)=="table" and t.place==game.PlaceId and t.privateId==game.PrivateServerId and type(t.expires)=="number" and t.expires>os.time() and type(t.ids)=="table" and (t.mode=="public" or t.mode=="practice") then return t end;return nil end
  task.wait(i)
 end
 return nil
end
function H.new(notify,activate,canBoard,changed,partyCode)
 local self={queue=Queue.new(math.min(100,Players.MaxPlayers)),pending={},closed=false,lastTick=0}
 local function msg(p,t)if p and p.Parent==Players then notify(p,t)end end
 local function eligible(id)local p=Players:GetPlayerByUserId(tonumber(id));return p and p.Parent==Players and canBoard(p) and not self.pending[id]end
 function self:leave(p)local id=tostring(p.UserId);if Queue.leave(self.queue,id,workspace:GetServerTimeNow())then changed();msg(p,"Disembarked. Explore the harbor.");return true end;return false end
 function self:remove(p)local id=tostring(p.UserId);self.pending[id]=nil;if Queue.remove(self.queue,id,workspace:GetServerTimeNow())then changed()end end
 function self:busy(p)return self.pending[tostring(p.UserId)]~=nil end
 function self:board(p,key)
  if self.closed or not eligible(tostring(p.UserId))then msg(p,"Wait for your profile or current transfer.");return end
  local ok,note=Queue.board(self.queue,tostring(p.UserId),key,workspace:GetServerTimeNow());msg(p,note);if ok then changed()end
 end
 self.art=Art.build(function(p,key)if self.closed or self:busy(p)then return end;if key=="lesson" then self:leave(p)end;activate(p,key)end,function(p,key)self:board(p,key)end)
 function self:snapshot()return Queue.snapshot(self.queue)end
 local function fail(p,reason)
  local id=tostring(p.UserId);if not self.pending[id]then return end
  self.pending[id]=nil;Queue.remove(self.queue,id,workspace:GetServerTimeNow());msg(p,reason);changed()
 end
 Teleport.TeleportInitFailed:Connect(function(p,_,_,place)if place==game.PlaceId then fail(p,"Departure failed. Board again to retry.")end end)
 local function launch(key,ids)
  if Run:IsStudio() then for _,id in ipairs(ids)do msg(Players:GetPlayerByUserId(tonumber(id)),"Server travel requires the published Roblox client.")end;Queue.finish(self.queue,key);changed();return end
  local crew={}
  for _,id in ipairs(ids)do if eligible(id) then local p=Players:GetPlayerByUserId(tonumber(id));self.pending[id]=true;table.insert(crew,p);msg(p,"Preparing your submarine...")end end
  local function abort(reason)for _,p in ipairs(crew)do fail(p,reason)end;Queue.finish(self.queue,key);changed()end
  if #crew<Queue.specs[key].min then return abort("Not enough ready divers. Board again.")end
  local ok,access,privateId=pcall(function()return Teleport:ReserveServerAsync(game.PlaceId)end)
  if not ok or type(access)~="string" or type(privateId)~="string" then return abort("Submarine unavailable. Board again.")end
  local memberIds,ready={},{};for _,p in ipairs(crew)do if p.Parent==Players and canBoard(p) and self.pending[tostring(p.UserId)]then table.insert(ready,p);table.insert(memberIds,tostring(p.UserId))end end
  if #ready<Queue.specs[key].min then return abort("Crew changed before departure.")end
  local t={place=game.PlaceId,privateId=privateId,ids=memberIds,mode=Queue.specs[key].mode,expires=os.time()+1800,partyCode=partyCode()}
  local saved=pcall(function()tickets:SetAsync(privateId,t,1800)end)
  if not saved then return abort("Departure service unavailable. Your profile is safe.")end
  for first=1,#ready,50 do
   local batch={};for i=first,math.min(first+49,#ready)do local p=ready[i];if p.Parent==Players then table.insert(batch,p)end end
   if #batch>0 then local opt=Instance.new("TeleportOptions");opt.ReservedServerAccessCode=access;local sent=pcall(function()Teleport:TeleportAsync(game.PlaceId,batch,opt)end);opt:Destroy();if not sent then for _,p in ipairs(batch)do fail(p,"Transfer failed. Board again.")end end end
  end
  Queue.finish(self.queue,key);changed();task.delay(30,function()for _,p in ipairs(crew)do fail(p,"Departure did not complete. Board again.")end end)
 end
 function self:tick(now)
  if now-self.lastTick<.25 then return end;self.lastTick=now;Art.update(self.art,self:snapshot(),now)
  for _,key in ipairs(Queue.order)do
   local ids,dirty=Queue.begin(self.queue,key,now,eligible);if dirty then changed()end;if ids then task.spawn(launch,key,ids)end
  end
 end
 return self
end
return H
