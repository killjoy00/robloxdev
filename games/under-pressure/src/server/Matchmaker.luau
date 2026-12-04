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
function M.new(state,notify,canLeave,onParty)
 local self={state=state,notify=notify,canLeave=canLeave,onParty=onParty,partyCode=nil,busy={},last={},lastAdvertised=false,closing=false}
 local lobby=Memory:GetSortedMap("DeepTroublePublicLobbies_v1")
 local parties=Memory:GetSortedMap("DeepTroublePartyCodes_v1")
 local function finish(p,msg)
  self.busy[p.UserId]=nil
  if p.Parent==Players then notify(p,msg)end
 end
 local function send(p,options)
  if self.closing or p.Parent~=Players or not canLeave(p) then options:Destroy();return finish(p,"Finish the current dive and save your profile first.")end
  local ok=pcall(function()Teleport:TeleportAsync(game.PlaceId,{p},options)end);options:Destroy()
  if not ok then return finish(p,"Transfer failed. Try again from the crew lounge.")end
  notify(p,"Joining crew…")
  task.delay(25,function()if self.busy[p.UserId] and p.Parent==Players then finish(p,"Transfer did not finish. Try again.")end end)
 end
 Teleport.TeleportInitFailed:Connect(function(p,_,_,place)if place==game.PlaceId and self.busy[p.UserId] then finish(p,"Roblox could not join that server. Try again.")end end)
 Players.PlayerRemoving:Connect(function(p)self.busy[p.UserId]=nil;self.last[p.UserId]=nil end)
 function self:arrive(p)
  if Run:IsStudio() or game.PrivateServerId=="" or game.PrivateServerOwnerId~=0 then return end
  local data=p:GetJoinData()
  local code=Routing.code(type(data.TeleportData)=="table" and data.TeleportData.party)
  if data.SourceGameId~=game.GameId or not code then return end
  task.spawn(function()
   local ok,entry=pcall(function()return parties:GetAsync(code)end)
   if ok and type(entry)=="table" and entry.privateId==game.PrivateServerId and entry.place==game.PlaceId and entry.expires>os.time() then self.partyCode=code;onParty()end
  end)
 end
 function self:request(p,action,raw,receipt,paint)
  if Run:IsStudio() then return {ok=false,message="Server travel requires the published Roblox client."}end
  if self.closing or not canLeave(p)then return {ok=false,message="Finish this expedition and wait for career storage."}end
  local id=p.UserId;local t=os.time()
  if self.busy[id] or t-(self.last[id] or 0)<8 then return {ok=false,message="A transfer is already in progress. Try again shortly."}end
  if action=="joinParty" and not Routing.code(raw)then return {ok=false,message="Enter a 12-character crew code."}end
  self.last[id]=t;self.busy[id]=true
  task.spawn(function()
   if action=="findCrew" then
    local ok,rows=pcall(function()return lobby:GetRangeAsync(Enum.SortDirection.Descending,30)end)
    local target=ok and Routing.best(rows,game.JobId,game.PlaceId,os.time()) or nil
    if not target then return finish(p,ok and "No other ready crew right now. Stay here or invite friends." or "Crew discovery unavailable. Your current room is safe.")end
    local options=Instance.new("TeleportOptions");options.ServerInstanceId=target.job;return send(p,options)
   elseif action=="createParty" then
    local ok,access,privateId=pcall(function()return Teleport:ReserveServerAsync(game.PlaceId)end)
    if not ok or type(access)~="string" or type(privateId)~="string" then return finish(p,"Private room unavailable. Try again.")end
    local code=string.upper(Http:GenerateGUID(false):gsub("%-",""):sub(1,12))
    local entry={access=access,privateId=privateId,place=game.PlaceId,expires=os.time()+partyTTL}
    local stored,result=pcall(function()return parties:SetAsync(code,entry,partyTTL)end)
    if not stored or result==false then return finish(p,"Could not create a crew invitation. Try again.")end
    local options=Instance.new("TeleportOptions");options.ReservedServerAccessCode=access;options:SetTeleportData({party=code});return send(p,options)
   elseif action=="joinParty" then
    local code=Routing.code(raw);local ok,entry=pcall(function()return parties:GetAsync(code)end)
    if not ok or type(entry)~="table" or entry.place~=game.PlaceId or type(entry.access)~="string" or type(entry.expires)~="number" or entry.expires<=os.time() then return finish(p,"Crew code expired or not found. Ask your host for a new one.")end
    if entry.privateId==game.PrivateServerId then return finish(p,"You are already in that crew.")end
    local options=Instance.new("TeleportOptions");options.ReservedServerAccessCode=entry.access;options:SetTeleportData({party=code,finishedExpedition=receipt,ship=paint});return send(p,options)
   end
   finish(p,"Unknown crew action.")
  end)
  return {ok=true,message="Finding your crew…"}
 end
 if not Run:IsStudio() and game.PrivateServerId=="" and game.JobId~="" then
  task.spawn(function()
   while not self.closing do
    local s=state;local humans,bots=0,0;for _,p in pairs(s.players)do if p.connected~=false then if p.bot then bots+=1 else humans+=1 end end end
    local capacity=math.min(s.capacity,Players.MaxPlayers)
    local eligible=s.phase=="lobby" and humans>0 and humans<capacity and bots==0 and not s.holdUntil and (not s.autoStartAt or s.autoStartAt-workspace:GetServerTimeNow()>=8)
    if eligible then
     local depart=s.autoStartAt and os.time()+math.floor(s.autoStartAt-workspace:GetServerTimeNow()) or nil
     local ok,result=pcall(function()return lobby:SetAsync(game.JobId,{job=game.JobId,place=game.PlaceId,phase="lobby",public=true,count=humans,capacity=capacity,at=os.time(),depart=depart},ttl,humans)end)
     if ok and result~=false then self.lastAdvertised=true end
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
