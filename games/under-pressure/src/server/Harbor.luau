-- Server-only reservation tickets; only boarded members can enter the expedition.
local Players=game:GetService("Players")
local Teleport=game:GetService("TeleportService")
local Memory=game:GetService("MemoryStoreService")
local Http=game:GetService("HttpService")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Queue=require(RS:WaitForChild("Shared"):WaitForChild("HarborQueue"))
local Layout=require(RS:WaitForChild("Shared"):WaitForChild("HarborLayout"))
local Routing=require(RS:WaitForChild("Shared"):WaitForChild("Routing"))
local Events=require(RS.Shared:WaitForChild("Events"))
local Art=require(script.Parent:WaitForChild("HarborArt"))
local H={}
local tickets=Memory:GetHashMap("DeepTroubleExpeditions_v1")
function H.ticket()
 if Run:IsStudio() or game.PrivateServerId=="" or game.PrivateServerOwnerId~=0 then return nil,"public" end
 local failure=false
 for i=1,3 do
  local ok,t=pcall(function()return tickets:GetAsync(game.PrivateServerId)end)
  if ok and t~=nil then local validated=Routing.expeditionTicket(t,game.PrivateServerId,game.PlaceId,os.time());return validated,validated and "verified" or "invalid" end
  if not ok then failure=true end
  if i<3 then task.wait(i)end
 end
 if failure then warn("[DeepTrouble] expedition ticket lookup unavailable after three attempts")end
 return nil,failure and "unavailable" or "absent"
end
function H.new(notify,activate,canBoard,changed,partyCode,shipFor)
 local self={queue=Queue.new(math.min(100,Players.MaxPlayers)),pending={},shells={},activities={},closed=false,lastTick=0}
 Queue.setMega(self.queue,Events.view(DateTime.now().UnixTimestampMillis).active,workspace:GetServerTimeNow())
 local function msg(p,t)if p and p.Parent==Players then notify(p,t)end end
 local function position(p)
  local char=p and p.Character;local root=char and char:FindFirstChild("HumanoidRootPart");local hum=char and char:FindFirstChildOfClass("Humanoid")
  if root and hum and hum.Health>0 then return root.Position,root end
  return nil
 end
 local function atBay(p,key)
  local pos=position(p);return pos~=nil and pos.Y>=-.7 and pos.Y<=14 and Layout.inBay(key,pos.X,pos.Z-Layout.originZ)
 end
 local function eligible(id)
  local p=Players:GetPlayerByUserId(tonumber(id));local key=self.queue.byPlayer[id]
  return p and p.Parent==Players and canBoard(p) and not self.pending[id] and (not key or atBay(p,key))
 end
 function self:leave(p)local id=tostring(p.UserId);if Queue.leave(self.queue,id,workspace:GetServerTimeNow())then changed();msg(p,"Disembarked. Explore the harbor.");return true end;return false end
 function self:remove(p)local id=tostring(p.UserId);self.pending[id]=nil;self.shells[id]=nil;self.activities[id]=nil;if Queue.remove(self.queue,id,workspace:GetServerTimeNow())then changed()end end
 function self:busy(p)local id=tostring(p.UserId);local key=self.queue.byPlayer[id];return self.pending[id]~=nil or (key~=nil and self.queue.bays[key].launching) end
 function self:board(p,key,joinOnly)
  if not Queue.specs[key] then return false end
  if self.closed or self:busy(p) or not canBoard(p) then msg(p,"Wait for your profile or current transfer.");return false end
  if not atBay(p,key)then msg(p,"Follow the marker onto the boarding pier.");return false end
  local id=tostring(p.UserId);local previous=self.queue.byPlayer[id]
  local ok,note=Queue.board(self.queue,id,key,workspace:GetServerTimeNow(),joinOnly);msg(p,note)
  if ok and previous~=self.queue.byPlayer[id] then if self.queue.byPlayer[id]==key then activate(p,"boarded",Queue.specs[key].mode)end;changed()end
  return ok
 end
 self.art=Art.build(function(p,key)
  if self.closed or self:busy(p)then return end
  self:leave(p)
  if string.sub(key,1,6)=="shell:" then
   local shell=string.sub(key,7);local known=false;for _,v in ipairs(Layout.shells)do if v.id==shell then known=true;break end end;if not known then return end
   local id=tostring(p.UserId);local found=self.shells[id] or {};self.shells[id]=found
   if not found[shell]then found[shell]=true;local count=0;for _ in pairs(found)do count+=1 end;activate(p,"shell",{id=shell,count=count,total=#Layout.shells})end
  elseif string.sub(key,1,9)=="activity:" then
   local id=tostring(p.UserId);local action=string.sub(key,10);local a=self.activities[id] or {last=-100,hop=0};self.activities[id]=a;local now=os.clock();if now-a.last<.45 then return end;a.last=now
   local _,root=position(p);if action=="ball" and root and self.art.ball then local ball=self.art.ball;if (root.Position-ball.Position).Magnitude>10 then return end;local dir=ball.Position-root.Position;local flat=Vector3.new(dir.X,0,dir.Z);if flat.Magnitude<.1 then flat=Vector3.new(0,0,-1)end;ball.AssemblyLinearVelocity=flat.Unit*12+Vector3.new(0,9,0);activate(p,"activity","Nice bounce!")
   elseif action=="aquarium" then activate(p,"activity",{kind="aquarium",message="The fish love their snack!"})
   elseif action=="splash" and root and self.art.spring then local delta=root.Position-self.art.spring.Position;if math.abs(delta.X)>1.5 or math.abs(delta.Z)>2.4 or delta.Y<1.5 or delta.Y>5.5 then return activate(p,"activity","Climb onto the splash board first.")end;root.AssemblyLinearVelocity=Vector3.new(0,33,-14);activate(p,"activity","Splash time!")
   elseif string.sub(action,1,4)=="hop:" then local n=tonumber(string.sub(action,5));local step=n and self.art.hops[n];if not root or not step then return end;local delta=root.Position-step.Position;if math.abs(delta.X)>1.55 or math.abs(delta.Z)>1.7 or delta.Y<1.5 or delta.Y>5.5 then return activate(p,"activity","Stand on the checkpoint first.")end;if n==1 then a.hop=1;a.started=now;activate(p,"activity","Hop 1/4")elseif n==a.hop+1 and a.started and now-a.started<60 then a.hop=n;if n==4 then activate(p,"activity",string.format("Hop course complete! %.1fs",now-a.started));a.hop=0 else activate(p,"activity","Hop "..n.."/4")end else activate(p,"activity","Start at checkpoint 1.")end end
  else activate(p,key)end
 end,function(p,key)self:board(p,key)end)
 function self:snapshot()return Queue.snapshot(self.queue)end
 local function fail(p,reason,expected)
  local id=tostring(p.UserId);if not self.pending[id] or expected and self.pending[id]~=expected then return end
  self.pending[id]=nil;Queue.remove(self.queue,id,workspace:GetServerTimeNow());msg(p,reason);changed()
 end
 -- Bounded retries preserve the original destination and roster. A stale
 -- callback cannot redirect a player into another expedition.
 local sendBatch
 local function retry(p,pending,reason)
  local id=tostring(p.UserId)
  if self.pending[id]~=pending or pending.retryScheduled or p.Parent~=Players then return end
  warn("[DeepTrouble] departure "..reason.." attempt "..pending.attempts)
  local delay=Routing.retryDelay(pending.attempts,reason)
  if not delay or self.closed or os.clock()+delay>=pending.deadline then
   fail(p,"Departure failed ("..reason.."). Board again to retry.",pending);return
  end
  pending.retryScheduled=true
  msg(p,"Roblox transfer interrupted. Retrying your submarine...")
  task.delay(delay,function()
   if self.pending[id]~=pending then return end;pending.retryScheduled=false
   if self.closed or p.Parent~=Players then return end
   if not atBay(p,pending.key) then return fail(p,"You left the boarding area. Board again.",pending)end
   sendBatch({p},pending.serverId)
  end)
 end
 sendBatch=function(players,serverId)
  local batch,attempts={},{};local token=Http:GenerateGUID(false)
  for _,p in ipairs(players)do
   local id=tostring(p.UserId);local pending=self.pending[id]
   if pending and pending.serverId==serverId and p.Parent==Players then
    if not atBay(p,pending.key)then fail(p,"You left the boarding area. Board again.")
    else pending.attempts+=1;pending.retryScheduled=false;pending.attemptToken=token;table.insert(batch,p);attempts[id]=pending end
   end
  end
  if #batch==0 then return end
  local options=Instance.new("TeleportOptions")
  local ok=pcall(function()
   options.ReservedServerId=serverId;options:SetTeleportData(Routing.transferData({expeditionId=serverId},token))
   Teleport:TeleportAsync(game.PlaceId,batch,options)
  end)
  options:Destroy()
  if not ok then for _,p in ipairs(batch)do local a=attempts[tostring(p.UserId)];if a and a.attemptToken==token then retry(p,a,"TransferError")end end end
 end
 Teleport.TeleportInitFailed:Connect(function(p,result,_,place,options)
  local pending=self.pending[tostring(p.UserId)];if place~=game.PlaceId or not pending or not pending.serverId then return end
  local ok,destination=pcall(function()return options.ReservedServerId end)
  if not ok or destination~=pending.serverId or not Routing.matchesTransfer(pending.attemptToken,options)then return end
  local reason=typeof(result)=="EnumItem" and result.Name or "TransferError"
  retry(p,pending,reason)
 end)
 local function launch(key,ids)
  if Run:IsStudio() then for _,id in ipairs(ids)do msg(Players:GetPlayerByUserId(tonumber(id)),"Server travel requires the published Roblox client.")end;Queue.finish(self.queue,key);changed();return end
  local crew,original={},{}
  for _,id in ipairs(ids)do if eligible(id) then local p=Players:GetPlayerByUserId(tonumber(id));self.pending[id]={key=key,attempts=0,deadline=os.clock()+65};original[p]=self.pending[id];table.insert(crew,p);msg(p,"Preparing your submarine...")end end
  local function abort(reason)for _,p in ipairs(crew)do fail(p,reason,original[p])end;Queue.finish(self.queue,key);changed()end
  if #crew<Queue.specs[key].min then return abort("Not enough ready divers. Board again.")end
  local privateId=Http:GenerateGUID(false)
  if not Routing.reservedId(privateId) then return abort("Submarine unavailable. Board again.")end
  local memberIds,ready={},{};for _,p in ipairs(crew)do if p.Parent==Players and canBoard(p) and atBay(p,key) and Routing.currentAttempt(self.pending,tostring(p.UserId),original[p])then table.insert(ready,p);table.insert(memberIds,tostring(p.UserId))else fail(p,"You left the boarding area. Board again when ready.",original[p])end end
  if #ready<Queue.specs[key].min then return abort("Crew changed before departure.")end
  local t={place=game.PlaceId,privateId=privateId,ids=memberIds,mode=Queue.specs[key].mode,expires=os.time()+1800,partyCode=partyCode(),ship=shipFor(memberIds[1]),originJob=game.PrivateServerId=="" and game.JobId or nil,bay=key}
  if not Routing.expeditionTicket(t,privateId,game.PlaceId,os.time())then return abort("Submarine crew ticket invalid. Board again.")end
  local saved=Routing.writeMemory(tickets,privateId,t,1800)
  if not saved then warn("[DeepTrouble] departure ticket write failed");return abort("Departure service unavailable. Your profile is safe.")end
  for _,p in ipairs(ready)do if p.Parent==Players then activate(p,"passage",{id=privateId,bay=key,ship=t.ship,count=#ready})end end
  task.wait(3.8)
  local remaining,remainingIds={},{};for _,p in ipairs(ready)do if p.Parent==Players and atBay(p,key) and Routing.currentAttempt(self.pending,tostring(p.UserId),original[p])then table.insert(remaining,p);table.insert(remainingIds,tostring(p.UserId))else fail(p,"You left the boarding area.",original[p])end end
  if #remaining<Queue.specs[key].min then pcall(function()tickets:RemoveAsync(privateId)end);return abort("Crew changed during departure.")end
  if #remaining<#ready then t.ids=remainingIds;local updated=Routing.writeMemory(tickets,privateId,t,1800);if not updated then return abort("Departure service unavailable. Board again.")end end
  ready=remaining
  for _,p in ipairs(ready)do local pending=original[p];if Routing.currentAttempt(self.pending,tostring(p.UserId),pending)then pending.serverId=privateId;pending.deadline=os.clock()+45 end end
  task.delay(45,function()for p,pending in pairs(original)do if Routing.currentAttempt(self.pending,tostring(p.UserId),pending)then fail(p,"Departure timed out. Board again.",pending)end end end)
  for first=1,#ready,50 do
   local batch={};for i=first,math.min(first+49,#ready)do local p=ready[i];if p.Parent==Players and atBay(p,key) and Routing.currentAttempt(self.pending,tostring(p.UserId),original[p])then table.insert(batch,p)else fail(p,"You left the boarding area.",original[p])end end
   if #batch>0 then sendBatch(batch,privateId)end
  end
  Queue.finish(self.queue,key);changed()
 end
 function self:tick(now)
  if now-self.lastTick<.25 then return end;self.lastTick=now
  local released,eventChanged=Queue.setMega(self.queue,Events.view(DateTime.now().UnixTimestampMillis).active,now);if eventChanged then changed();for _,id in ipairs(released)do msg(Players:GetPlayerByUserId(tonumber(id)),"Mega Dive event closed. Try the next Weekend Dive Cup.")end end
  local disembark={}
  for id,key in pairs(self.queue.byPlayer)do
   local p=Players:GetPlayerByUserId(tonumber(id))
   if not self.queue.bays[key].launching and (not p or not atBay(p,key))then table.insert(disembark,id)end
  end
  local dirty=false;for _,id in ipairs(disembark)do if Queue.leave(self.queue,id,now)then dirty=true;msg(Players:GetPlayerByUserId(tonumber(id)),"Left the pier; your boarding spot is released.")end end
  if dirty then changed()end
  -- Recover swimmers/fallen avatars, with no damage or score penalty in the hub.
  for _,p in ipairs(Players:GetPlayers())do
   local pos,root=position(p)
   if pos and root and not self:busy(p) and (pos.Y< -3 or (pos.Y<.25 and not Layout.onDock(pos.X,pos.Z-Layout.originZ)))then
    self:leave(p);root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
    p.Character:PivotTo(CFrame.new(self.art.spawn.Position+Vector3.new(math.random(-3,3),4,math.random(-2,2))))
    msg(p,"Back on the boardwalk!")
   end
  end
  Art.update(self.art,self:snapshot(),now)
  for _,key in ipairs(Queue.order)do
   local ids,dirty=Queue.begin(self.queue,key,now,eligible);if dirty then changed()end;if ids then task.spawn(function()
   local ok=pcall(launch,key,ids);if not ok then warn("[DeepTrouble] unexpected departure setup failure");for _,id in ipairs(ids)do local who=Players:GetPlayerByUserId(tonumber(id));if who then if self.pending[id] and self.pending[id].key==key then fail(who,"Departure failed (SetupError). Board again.")else msg(who,"Departure failed (SetupError). Board again.")end end end;Queue.finish(self.queue,key);changed()end
  end)end
  end
 end
 return self
end
return H
