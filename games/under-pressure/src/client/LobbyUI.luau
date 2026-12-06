-- Compact crew lounge: actual roster, built-in friend invitations and bounded host hold.
local Players=game:GetService("Players")
local SocialService=game:GetService("SocialService")
local Workspace=game:GetService("Workspace")
local RS=game:GetService("ReplicatedStorage")
local Layout=require(RS:WaitForChild("Shared"):WaitForChild("CrewLayout"))
local Mobile=require(RS.Shared:WaitForChild("MobileLayout"))
local L={}
local C=Color3.fromRGB
local function round(x,r)local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r);c.Parent=x end
local function label(parent,text,pos,size,px)
 local q=Instance.new("TextLabel");q.BackgroundTransparency=1;q.Position=pos;q.Size=size;q.Text=text;q.TextColor3=C(232,246,226);q.Font=Enum.Font.GothamBold;q.TextSize=px;q.TextWrapped=true;q.Parent=parent;return q
end
local function button(parent,text,pos,size,cb)
 local q=Instance.new("TextButton");q.Position=pos;q.Size=size;q.BackgroundColor3=C(76,144,145);q.TextColor3=C(255,247,220);q.Font=Enum.Font.GothamBold;q.TextSize=12;q.TextWrapped=true;q.Text=text;q.Parent=parent;round(q,8);q.Activated:Connect(cb);return q
end
function L.new(parent,command,id,portrait,openLocker,react)
 local viewport=parent;parent=Instance.new("ScrollingFrame");parent.Name="CrewOfficeScroll";parent.Size=UDim2.fromScale(1,1);parent.BackgroundTransparency=1;parent.ScrollBarThickness=5;parent.ScrollingDirection=Enum.ScrollingDirection.Y;parent.CanvasSize=UDim2.fromOffset(0,240);parent.Parent=viewport
 local self={parent=viewport,body=parent,command=command,id=id,state=nil,key="",busy=false,inviteNote="",lastTick=-100,portrait=portrait}
 self.status=label(parent,"Welcome aboard!",UDim2.fromOffset(0,0),UDim2.new(1,0,0,20),12)
 self.invite=button(parent,"Invite friends",UDim2.new(0,2,0,24),UDim2.new(.34,-4,0,31),function()
  if self.busy or not self.state or self.state.tutorial or (self.state.phase~="lobby" and self.state.phase~="finished")then return end
  self.busy=true;self.invite.Text="Checking…";self.inviteNote=""
  task.spawn(function()
   local ok,allowed=pcall(function()return SocialService:CanSendGameInviteAsync(Players.LocalPlayer)end)
   local still=self.state and not self.state.tutorial and (self.state.phase=="lobby" or self.state.phase=="finished")
   if ok and allowed and still then
    local options=Instance.new("ExperienceInviteOptions");options.PromptMessage="Join my Deep Trouble crew!"
    if self.state.harbor then local good,link=pcall(function()return command:InvokeServer("inviteLink")end);if good and type(link)=="table" and link.ok and type(link.launchData)=="string" then options.LaunchData=link.launchData end end
    local success=pcall(function()SocialService:PromptGameInvite(Players.LocalPlayer,options)end);options:Destroy()
    self.inviteNote=success and "Choose friends in Roblox's invitation menu." or "Invites unavailable here. Try Roblox's Friends menu."
   else self.inviteNote="Invites unavailable on this account or device."end
   self.busy=false;self.invite.Text="Invite friends";self.status.Text=self.inviteNote
  end)
 end)
 self.locker=button(parent,"Change look",UDim2.new(.34,2,0,24),UDim2.new(.33,-4,0,31),openLocker)
 self.wave=button(parent,"Wave to crew",UDim2.new(.67,2,0,24),UDim2.new(.33,-4,0,31),react)
 self.hold=button(parent,"Hold departure",UDim2.new(0,2,0,59),UDim2.new(1,-4,0,27),function()
  if not self.state or self.state.host~=id or self.state.phase~="lobby"then return end
  task.spawn(function()local ok,accepted=pcall(function()return command:InvokeServer("holdDeparture")end);if not ok or not accepted then self.inviteNote="Departure hold is no longer available.";self.status.Text=self.inviteNote end end)
 end)
 local function travel(action,code)
  if self.travelBusy then return end;self.travelBusy=true;task.spawn(function()
   local ok,result=pcall(function()return command:InvokeServer(action,code)end)
   self.inviteNote=ok and type(result)=="table" and result.message or "Crew travel unavailable. Try again.";self.travelBusy=ok and type(result)=="table" and result.ok==true and result.localRoute~=true;self.status.Text=self.inviteNote
   task.delay(26,function()self.travelBusy=false end)
  end)
 end
 self.find=button(parent,"Find crew",UDim2.new(0,2,0,90),UDim2.new(.34,-4,0,28),function()travel("findCrew")end)
 self.mega=button(parent,"Find Mega",UDim2.new(.34,2,0,90),UDim2.new(.33,-4,0,28),function()travel("findCrew","mega")end)
 self.party=button(parent,"Private party",UDim2.new(.67,2,0,90),UDim2.new(.33,-4,0,28),function()travel("createParty")end)
 self.code=Instance.new("TextBox");self.code.PlaceholderText="12-character crew code";self.code.Text="";self.code.ClearTextOnFocus=false;self.code.TextSize=11;self.code.TextColor3=C(232,246,226);self.code.BackgroundColor3=C(48,96,110);self.code.Size=UDim2.new(.65,-4,0,27);self.code.Position=UDim2.fromOffset(2,121);self.code.Parent=parent;round(self.code,7)
 self.join=button(parent,"Join",UDim2.new(.65,2,0,121),UDim2.new(.35,-4,0,27),function()travel("joinParty",self.code.Text)end)
 self.scroll=Instance.new("Frame");self.scroll.Position=UDim2.fromOffset(0,153);self.scroll.Size=UDim2.new(1,-5,0,86);self.scroll.BackgroundTransparency=1;self.scroll.Parent=parent
 self.grid=Instance.new("UIGridLayout");self.grid.CellSize=UDim2.new(.333,-5,0,82);self.grid.CellPadding=UDim2.fromOffset(4,4);self.grid.SortOrder=Enum.SortOrder.LayoutOrder;self.grid.Parent=self.scroll
 return self
end
function L.resize(self,plan)
 self.compact=plan.compact
 self.lastTick=-100
 L.applyLayout(self)
end
function L.applyLayout(self)
 local q=Mobile.crewOffice(self.compact,self.hold.Visible,self.rosterCount)
 local function set(v,x,y,w,h) v.Position=UDim2.new(x,2,0,y);v.Size=UDim2.new(w,-4,0,h)end
 self.status.Position=UDim2.fromOffset(2,0);self.status.Size=UDim2.new(1,-4,0,q.header)
 for i,v in ipairs({self.invite,self.locker,self.wave})do set(v,(i-1)/3,q.first,1/3,q.tap)end
 set(self.hold,0,q.holdY,1,q.holdTap)
 for i,v in ipairs({self.find,self.mega,self.party})do set(v,(i-1)/3,q.findY,1/3,q.findTap)end
 set(self.code,0,q.codeY,.65,q.codeTap);set(self.join,.65,q.codeY,.35,q.codeTap)
 self.scroll.Position=UDim2.fromOffset(0,q.rosterY);self.scroll.Size=UDim2.new(1,-5,0,q.rosterH)
 self.body.CanvasSize=UDim2.fromOffset(0,q.canvas)
 self.code.TextSize=self.compact and 13 or 11
end
function L.frame(self)
 local s=self.state;if not s or not self.parent.Visible then return end
 local now=Workspace:GetServerTimeNow();if now-self.lastTick<.25 then return end;self.lastTick=now
 local humans,bots=0,0;for _,q in ipairs(s.players)do if q.connected~=false then if q.bot then bots+=1 else humans+=1 end end end
 local held=s.holdUntil and now<s.holdUntil
 self.hold.Visible=not s.harbor and s.phase=="lobby" and s.host==self.id and s.publicServer==true and bots==0 and (held or not s.holdUsed)
 self.hold.Text=held and ("Release departure • "..math.ceil(s.holdUntil-now).."s left") or "Hold departure for friends (90s)"
 L.applyLayout(self)
 if s.partyCode and self.code.Text=="" and not self.code:IsFocused() then self.code.Text=s.partyCode end
 local text=humans.." human"..(humans==1 and "" or "s")..(bots>0 and " + "..bots.." bots" or "").." • "..(humans+bots).."/"..(s.capacity or 100)
 if held then text=text.." • waiting for friends"
 elseif s.autoStartAt then text=text.." • sails in "..math.max(0,math.ceil(s.autoStartAt-now)).."s"
 elseif humans+bots<3 and not s.harbor then text=text.." • need "..(3-humans-bots).." more"end
 self.status.Text=self.inviteNote~="" and self.inviteNote or s.partyCode and ("Private crew • share "..s.partyCode) or text
end
function L.update(self,s)
 local was=self.state;self.state=s
 if not was or was.phase~=s.phase or was.match~=s.match then self.inviteNote=""end
 if s.tutorial or (s.phase~="lobby" and s.phase~="finished") then self.key="";return end
 if not self.parent.Visible then return end
 local roster={};for _,q in ipairs(s.players)do if q.connected~=false then table.insert(roster,q)end end
 table.sort(roster,function(a,b)if a.id==b.id then return false end;if a.id==self.id then return true elseif b.id==self.id then return false end;if a.id==s.host then return true elseif b.id==s.host then return false end;if a.bot~=b.bot then return not a.bot end;return a.id<b.id end)
 self.rosterCount=#roster;local bits={tostring(s.host)};for _,q in ipairs(roster)do table.insert(bits,table.concat({q.id,q.name,tostring(q.animal),tostring(q.suit),tostring(q.accessory),tostring(q.bot)},":"))end;local key=table.concat(bits,"|")
 if key~=self.key then
  self.key=key;for _,q in ipairs(self.scroll:GetChildren())do if q~=self.grid then q:Destroy()end end
  for i,q in ipairs(roster)do
   local tile=Instance.new("Frame");tile.LayoutOrder=i;tile.BackgroundColor3=q.id==self.id and C(85,135,128) or C(53,100,115);tile.Parent=self.scroll;round(tile,8)
   -- Limit costly 3D portraits in very large rooms; every occupant still has a roster entry.
   if i<=12 then self.portrait(tile,q)else label(tile,"DIVER",UDim2.fromScale(0,.12),UDim2.fromScale(1,.42),13)end
   local badge=q.id==self.id and "YOU" or q.id==s.host and "HOST" or q.bot and "BOT" or "CREW"
   local name=label(tile,q.name,UDim2.fromScale(.04,.65),UDim2.fromScale(.92,.19),11);name.TextTruncate=Enum.TextTruncate.AtEnd;name.TextWrapped=false
   label(tile,badge,UDim2.fromScale(0,.84),UDim2.fromScale(1,.14),9)
  end
 end
 L.frame(self)
end
return L
