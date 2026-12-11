-- Server-only lobby directory and expiring private invitation codes.
local Players=game:GetService("Players")
local Memory=game:GetService("MemoryStoreService")
local Teleport=game:GetService("TeleportService")
local Http=game:GetService("HttpService")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Routing=require(RS:WaitForChild("Shared"):WaitForChild("Routing"))
local M={}
local ttl=25;local partyTTL=7200
function M.new(state,notify,canLeave,onParty,bays,onGuide)
 local self={state=state,notify=notify,canLeave=canLeave,onParty=onParty,partyCode=nil,busy={},last={},lastAdvertised=false,closing=false,targets={}}
 local lobby=Memory:GetSortedMap("DeepTroublePublicLobbies_v1")
 local parties=Memory:GetSortedMap("DeepTroublePartyCodes_v1")
 local invites=Memory:GetHashMap("DeepTroubleFriendInvites_v1");local issued={};local arrived={};local inviteTTL=1200
 function self:guide(p,key)
  if p.Parent~=Players or not Routing.bay(key) or not bays() then return end
  self.targets[tostring(p.UserId)]={bay=key,token=Http:GenerateGUID(false)};onGuide(p)
 end
 local function finish(p,token,msg)
  if not Routing.currentAttempt(self.busy,p.UserId,token)then return end
  self.busy[p.UserId]=nil
  if p.Parent==Players then notify(p,msg)end
 end
 local function begin(p)
  local token=Http:GenerateGUID(false);self.busy[p.UserId]=token
  task.delay(25,function()finish(p,token,"Transfer did not finish. Try again.")end)
  return token
 end
 local function send(p,options,token)
  if not Routing.currentAttempt(self.busy,p.UserId,token)then options:Destroy();return end
  if self.closing or p.Parent~=Players or not canLeave(p) then options:Destroy();return finish(p,token,"Finish the current dive and save your profile first.")end
  local ok=pcall(function()options:SetTeleportData(Routing.transferData(options:GetTeleportData(),token));Teleport:TeleportAsync(game.PlaceId,{p},options)end);options:Destroy()
  if not ok then return finish(p,token,"Transfer failed. Try again from the crew lounge.")end
  if Routing.currentAttempt(self.busy,p.UserId,token)then notify(p,"Joining crew…")end
 end
 Teleport.TeleportInitFailed:Connect(function(p,_,_,place,options)local token=self.busy[p.UserId];if place==game.PlaceId and Routing.matchesTransfer(token,options)then finish(p,token,"Roblox could not join that server. Try again.")end end)
 Players.PlayerRemoving:Connect(function(p)self.busy[p.UserId]=nil;self.last[p.UserId]=nil;issued[p.UserId]=nil;arrived[p.UserId]=nil;self.targets[tostring(p.UserId)]=nil end)
 function self:arrive(p)
  local join=p:GetJoinData();local td=join.TeleportData
  if join.SourceGameId==game.GameId and join.SourcePlaceId==game.PlaceId and type(td)=="table" and Routing.bay(td.joinBay)then self:guide(p,td.joinBay)end
  if Run:IsStudio() or game.PrivateServerId=="" or game.PrivateServerOwnerId~=0 then return end
  local data=p:GetJoinData()
  local code=Routing.code(type(data.TeleportData)=="table" and data.TeleportData.party)
  if data.SourceGameId~=game.GameId or not code then return end
  task.spawn(function()
   local ok,entry=pcall(function()return parties:GetAsync(code)end)
   if ok and Routing.partyEntry(entry,game.PlaceId,os.time()) and entry.privateId==game.PrivateServerId then self.partyCode=code;onParty()end
  end)
 end
 function self:invite(p)
  if Run:IsStudio() or self.closing or not canLeave(p) or not bays() then return {ok=false}end
  local now=os.time();local old=issued[p.UserId]
  if old and now-old.at<60 then return {ok=true,launchData="DT:"..old.token}end
  local bay="kelp";local best=-1
  for _,b in ipairs(bays() or {})do if b.open~=false and not b.launching and b.id~="practice" then
   if table.find(b.members,tostring(p.UserId))then bay=b.id;best=10000;break end
   if b.count>best then bay=b.id;best=b.count end
  end end
  local party=self.partyCode;local job=game.PrivateServerId=="" and game.JobId or nil
  if not party and not Routing.reservedId(job) then return {ok=false}end
  local token=Http:GenerateGUID(false);local entry={place=game.PlaceId,expires=now+inviteTTL,bay=bay,party=party,job=job}
  if not Routing.inviteEntry(entry,game.PlaceId,now) then return {ok=false}end
  local ok=Routing.writeMemory(invites,token,entry,inviteTTL)
  if not ok then return {ok=false}end
  issued[p.UserId]={at=now,token=token};return {ok=true,launchData="DT:"..token}
 end
 function self:acceptInvite(p)
  if Run:IsStudio() or arrived[p.UserId] or not bays() then return end;arrived[p.UserId]=true
  task.spawn(function()
   local token=nil
   for i=1,4 do if p.Parent~=Players then return end;token=Routing.inviteToken(p:GetJoinData().LaunchData);if token then break end;if i<4 then task.wait(1)end end
   if not token or not canLeave(p) or self.busy[p.UserId] then return end
   local ok,entry=pcall(function()return invites:GetAsync(token)end)
   if not ok or not Routing.inviteEntry(entry,game.PlaceId,os.time()) then return notify(p,"Friend invite expired. Ask them for a fresh invite.")end
   if entry.party and entry.party==self.partyCode or entry.job==game.JobId then self:guide(p,entry.bay);return notify(p,"You're already in your friend's harbor. Board together!")end
   local transfer=begin(p);self.last[p.UserId]=os.time()
   local opt=Instance.new("TeleportOptions")
   if entry.party then
    local found,target=pcall(function()return parties:GetAsync(entry.party)end)
    if not Routing.currentAttempt(self.busy,p.UserId,transfer)then opt:Destroy();return end
    if not found or not Routing.partyEntry(target,game.PlaceId,os.time())then opt:Destroy();return finish(p,transfer,"Friend party no longer available.")end
    if target.privateId==game.PrivateServerId then opt:Destroy();self:guide(p,entry.bay);return finish(p,transfer,"You're already in your friend's crew.")end
    opt.ReservedServerId=target.privateId;opt:SetTeleportData({party=entry.party,joinBay=entry.bay})
   else opt.ServerInstanceId=entry.job;opt:SetTeleportData({joinBay=entry.bay})end
   send(p,opt,transfer)
  end)
 end
 function self:request(p,action,raw,receipt,paint)
  if self.closing or not canLeave(p)then return {ok=false,message="Finish this expedition and wait for career storage."}end
  local id=p.UserId;local t=os.time();local wanted=raw=="mega" and "mega" or "regular"
  local localBay=action=="findCrew" and Routing.localCrew(bays(),tostring(id),workspace:GetServerTimeNow(),wanted) or nil
  if localBay and localBay.own then self:guide(p,localBay.bay);return {ok=true,localRoute=true,message="Already aboard "..localBay.name..". Keep your spot or leave explicitly."}end
  if Run:IsStudio() then if localBay then self:guide(p,localBay.bay);return {ok=true,localRoute=true,message="Follow the berth marker."}end;return {ok=false,message="Server travel requires the published Roblox client."}end
  if self.busy[id] or t-(self.last[id] or 0)<8 then return {ok=false,message="A transfer is already in progress. Try again shortly."}end
  if action=="joinParty" and not Routing.code(raw)then return {ok=false,message="Enter a 12-character crew code."}end
  self.last[id]=t;local transfer=begin(p)
  task.spawn(function()
   if action=="findCrew" then
    local ok,rows=pcall(function()return lobby:GetRangeAsync(Enum.SortDirection.Descending,30)end)
    local target=ok and Routing.bestCrew(rows,game.JobId,game.PlaceId,os.time(),wanted) or nil
    localBay=Routing.localCrew(bays(),tostring(id),workspace:GetServerTimeNow(),wanted)
    if not Routing.currentAttempt(self.busy,id,transfer)then return end
     if Routing.preferLocal(localBay,target) then self:guide(p,localBay.bay);return finish(p,transfer,"Follow the marker to "..localBay.name..(localBay.count>0 and ". Your crew is right here!" or ". Start a crew here or invite friends."))end
    if not target then return finish(p,transfer,wanted=="mega" and "No open Mega Dive crew. Check the Weekend Dive Cup." or ok and "No open crew right now. Stay here or invite friends." or "Crew discovery unavailable. Your current room is safe.")end
    local options=Instance.new("TeleportOptions");options.ServerInstanceId=target.job;options:SetTeleportData({joinBay=target.bay});return send(p,options,transfer)
   elseif action=="createParty" then
    local privateId=Http:GenerateGUID(false)
    if not Routing.reservedId(privateId)then return finish(p,transfer,"Private room unavailable. Try again.")end
    local code=string.upper(Http:GenerateGUID(false):gsub("%-",""):sub(1,12))
    local entry={privateId=privateId,place=game.PlaceId,expires=os.time()+partyTTL}
    local stored=Routing.writeMemory(parties,code,entry,partyTTL)
    if not stored then return finish(p,transfer,"Could not create a crew invitation. Try again.")end
    local options=Instance.new("TeleportOptions");options.ReservedServerId=privateId;options:SetTeleportData({party=code});return send(p,options,transfer)
   elseif action=="joinParty" then
    local code=Routing.code(raw);local ok,entry=pcall(function()return parties:GetAsync(code)end)
    if not Routing.currentAttempt(self.busy,id,transfer)then return end
    if not ok or not Routing.partyEntry(entry,game.PlaceId,os.time()) then return finish(p,transfer,"Crew code expired or not found. Ask your host for a new one.")end
    if entry.privateId==game.PrivateServerId then return finish(p,transfer,"You are already in that crew.")end
    local options=Instance.new("TeleportOptions");options.ReservedServerId=entry.privateId;options:SetTeleportData({party=code,finishedExpedition=receipt,ship=paint});return send(p,options,transfer)
   end
   finish(p,transfer,"Unknown crew action.")
  end)
  return {ok=true,message="Finding your crew…"}
 end
 if not Run:IsStudio() and game.PrivateServerId=="" and game.JobId~="" then
  task.spawn(function()
   while not self.closing do
    local s=state;local humans,bots=0,0;for _,p in pairs(s.players)do if p.connected~=false then if p.bot then bots+=1 else humans+=1 end end end
    local capacity=math.min(s.capacity,Players.MaxPlayers)
    local openBays=bays();local queueRows={};local waiting=0
    for _,b in ipairs(openBays or {})do if b.id~="practice" and b.open~=false and not b.launching and b.count>0 then local depart=b.due and os.time()+math.floor(b.due-workspace:GetServerTimeNow()) or nil;table.insert(queueRows,{id=b.id,count=b.count,min=b.min,capacity=b.capacity,open=true,depart=depart});waiting=math.max(waiting,b.count)end end
    local eligible=openBays~=nil and waiting>0 and s.phase=="lobby" and humans>0 and humans<capacity and bots==0 and not s.holdUntil and (not s.autoStartAt or s.autoStartAt-workspace:GetServerTimeNow()>=8)
    if eligible then
     local depart=s.autoStartAt and os.time()+math.floor(s.autoStartAt-workspace:GetServerTimeNow()) or nil
     local ok=Routing.writeMemory(lobby,game.JobId,{job=game.JobId,place=game.PlaceId,phase="lobby",public=true,count=humans,capacity=capacity,at=os.time(),depart=depart,bays=queueRows},ttl,waiting)
     if ok then self.lastAdvertised=true end
    elseif self.lastAdvertised then
     local ok=pcall(function()lobby:RemoveAsync(game.JobId)end);if ok then self.lastAdvertised=false end
    end
    task.wait(5)
   end
  end)
 end
 function self:close()self.closing=true;if self.lastAdvertised then pcall(function()lobby:RemoveAsync(game.JobId)end)end end
 return self
end
return M
