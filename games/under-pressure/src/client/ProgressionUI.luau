-- Separate harbor station pages. All authoritative values arrive privately.
local RS=game:GetService("ReplicatedStorage")
local Ship=require(RS.Shared:WaitForChild("ShipCatalog"))
local ShipArt=require(RS.Shared:WaitForChild("ShipArt"))
local Dest=require(RS.Shared:WaitForChild("Destinations"))
local Events=require(RS.Shared:WaitForChild("Events"))
local C=Color3.fromRGB;local P={}
local function rounded(p)local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,8);c.Parent=p end
local function label(p,txt,h,col)
 local l=Instance.new("TextLabel");l.Size=UDim2.new(1,-8,0,h);l.BackgroundColor3=col or C(48,103,119);l.TextColor3=C(251,242,205);l.Text=txt;l.TextSize=14;l.TextWrapped=true;l.Font=Enum.Font.GothamBold;l.Parent=p;rounded(l);if txt~="" then l.AutomaticSize=Enum.AutomaticSize.Y;local cap=Instance.new("UISizeConstraint");cap.MinSize=Vector2.new(0,math.max(h,44));cap.Parent=l;local pad=Instance.new("UIPadding");pad.PaddingTop=UDim.new(0,6);pad.PaddingBottom=UDim.new(0,6);pad.PaddingLeft=UDim.new(0,8);pad.PaddingRight=UDim.new(0,8);pad.Parent=l end;return l
end
local function button(p,txt,cb)
 local b=Instance.new("TextButton");b.Size=UDim2.new(1,-8,0,44);b.AutomaticSize=Enum.AutomaticSize.Y;b.BackgroundColor3=C(38,99,105);b.TextColor3=C(255,245,211);b.Font=Enum.Font.GothamBold;b.TextSize=14;b.TextWrapped=true;b.Text=txt;b.Parent=p;rounded(b);local cap=Instance.new("UISizeConstraint");cap.MinSize=Vector2.new(0,44);cap.Parent=b;b.Activated:Connect(cb);return b
end
local function scroll(p)
 local s=Instance.new("ScrollingFrame");s.Size=UDim2.fromScale(1,1);s.BackgroundTransparency=1;s.ScrollBarThickness=6;s.AutomaticCanvasSize=Enum.AutomaticSize.Y;s.CanvasSize=UDim2.new();s.Parent=p;local l=Instance.new("UIListLayout");l.Padding=UDim.new(0,5);l.Parent=s;return s
end
local function clear(s)for _,v in ipairs(s:GetChildren())do if v:IsA("GuiObject")then v:Destroy()end end end
local function showShip(parent,key)
 local v=Instance.new("ViewportFrame");v.Size=UDim2.new(1,-8,0,145);v.BackgroundColor3=C(51,147,168);v.Ambient=C(210,227,222);v.LightColor=C(255,231,177);v.LightDirection=Vector3.new(-1,-1,-1);v.Parent=parent;rounded(v)
 local world=Instance.new("WorldModel");world.Parent=v;local m=ShipArt.create(world,Ship.catalog[key]);m:PivotTo(CFrame.Angles(0,-.24,0))
 local cam=Instance.new("Camera");cam.CFrame=CFrame.lookAt(Vector3.new(0,3,14),Vector3.new(0,1.2,0));cam.FieldOfView=47;cam.Parent=v;v.CurrentCamera=cam;return m
end
function P.new(pages,command)
 local self={pages={},state=nil,command=command,period="day",kind="score",shipIndex=1,request=0,lastRefresh=-100}
 for key,page in pairs(pages)do self.pages[key]=scroll(page)end;return self
end
local function rows(p,items)
 for _,v in ipairs(items or {})do label(p,(v.done and "✓  " or "")..v.label.."    "..v.value.."/"..v.goal,36,v.done and C(53,134,104) or nil)end
end
function P.render(self,key)
 local p=self.pages[key];if not p then return end;clear(p);local s=self.state or {};local v=s.progress;local stats=s.logbook or {}
 if key=="journal" then
  if not v then label(p,"Loading your expedition journal...",38);return end
  label(p,"DIVER LEVEL "..v.level.level.."   •   "..v.level.xp.." XP",38,C(37,84,105))
  local track=label(p,"",12,C(33,75,88));local fill=Instance.new("Frame");fill.Size=UDim2.fromScale(math.clamp((v.level.xp-v.level.from)/(v.level.next-v.level.from),0,1),1);fill.BackgroundColor3=C(240,191,91);fill.Parent=track;rounded(fill)
  label(p,"Next level at "..v.level.next.." XP • cosmetic only",30)
  label(p,"DAILY CHALLENGES • UTC midnight reset",35,C(37,84,105));rows(p,v.daily)
  label(p,"WEEKLY CHALLENGES • Monday UTC reset",35,C(37,84,105));rows(p,v.weekly)
  label(p,v.weeklyReward and "Aurora collection unlocked" or "Complete all three for permanent Aurora paint, suit and victory",44,C(85,105,156))
  label(p,"DISCOVERY JOURNAL • Bank an escape in each destination",42,C(37,84,105))
  for i=1,6 do label(p,(v.discoveries[tostring(i)] and "✓ Discovered: " or "○ Still to discover: ")..Dest.at(i).name,34)end
  label(p,s.logbookSaved and "Career storage confirmed" or "Progress pending storage confirmation",35)
 elseif key=="trophy" then
  label(p,"YOUR TROPHY COLLECTION",40,C(37,84,105))
  for _,a in ipairs({{"Expeditions",stats.matches or 0},{"First places",stats.wins or 0},{"Best score",stats.best or 0},{"Deepest banked escape",(stats.deepest or 0).."m"},{"Last aboard escapes",stats.solos or 0},{"Close calls",stats.closeCalls or 0},{"Solo launches",stats.soloLaunches or 0}})do label(p,a[1].."  •  "..a[2],37)end
  local n=0;for _,owned in pairs(s.unlockedVictories or {})do if owned then n+=1 end end;label(p,"Earned celebration and cosmetic flags: "..n,36)
 elseif key=="showroom" then
  local k=Ship.order[self.shipIndex];local q=Ship.catalog[k];local available=Ship.allowed(k,stats,{weeklyReward=v and v.weeklyReward,eventCount=v and v.cup and v.cup.completed or 0},s.patron)
  self.model=showShip(p,k);label(p,q.label..(s.personalShip==k and "  •  SELECTED" or ""),40)
  label(p,(available and "Available • " or "Locked • ")..Ship.describe(k),42)
  button(p,"Next submarine appearance",function()self.shipIndex=self.shipIndex%#Ship.order+1;P.render(self,key)end)
  if available then button(p,s.personalShip==k and "Selected for your crew" or "Select this submarine paint",function()task.spawn(function()local ok,result=pcall(function()return self.command:InvokeServer("ship",k)end);if ok and result then self.notice="Paint selected; storage may still be pending."else self.notice="Selection unavailable."end;P.render(self,key)end)end)end
  label(p,self.notice or "Your paint is used when you are first in the boarded crew's sorted roster.",44)
 elseif key=="events" then
  local event=Events.view(DateTime.now().UnixTimestampMillis);local cup=v and v.cup or {};label(p,"WEEKEND DIVE CUP",44,C(37,84,105));label(p,event.active and "ACTIVE NOW • Ends Monday 00:00 UTC" or "Starts Saturday 18:00 UTC • next Cup",40)
  label(p,"Free entry. Board a public submarine during the Cup and finish all six dives with at least three connected humans. Best total score counts. Mega Mariner is a special 12–100 human event berth during the Cup, subject to server capacity. No extra lives or paid bonuses.",83)
  label(p,"Your best Cup score: "..tostring(cup.key==event.key and cup.best or 0).." pts • completed Cups: "..tostring(cup.completed or 0),44)
  label(p,"MEGA DIVE • "..(event.active and "OPEN: Find Mega in Crew Office or board Mega Mariner." or "Opens Saturday 18:00 UTC."),51,C(82,109,156));label(p,"Earn Cup Challenger paint after three qualifying expeditions.",40,C(82,109,156));button(p,"View Cup rankings",function()self.period="event";self.kind="score";P.render(self,"events");local result=label(p,"Reading Cup rankings...",35);task.spawn(function()local ok,data=pcall(function()return self.command:InvokeServer("leaderboard","event","score")end);if not result.Parent then return end;if not ok or not data or not data.available then result.Text="Rankings unavailable; try again."else result.Text=#data.rows==0 and "No qualifying saved results yet." or "Top 10 • best score";for i,q in ipairs(data.rows)do label(p,i..". "..q.name.." • "..q.value.." pts",33)end end end)end)
 elseif key=="patron" then
  label(p,"HARBOR PATRON",44,C(87,96,153));showShip(p,"patron");label(p,"Pearlescent Patron paint • purely cosmetic. No XP, score, risk or leaderboard advantage.",55)
  local offerLabel=label(p,"Checking availability...",35);task.spawn(function()local ok,o=pcall(function()return self.command:InvokeServer("patronOffer")end);if not offerLabel.Parent then return end
   if not ok or not o or not o.configured then offerLabel.Text="Not on sale yet.";return end
   if o.owned then offerLabel.Text="Patron access confirmed. Choose this paint in the showroom.";return end
   if not o.available then offerLabel.Text="Unavailable right now.";return end
   offerLabel.Text=tostring(o.price).." Robux • one-time pass";button(p,"Open Roblox purchase confirmation",function()task.spawn(function()local success,result=pcall(function()return self.command:InvokeServer("patronBuy")end);if offerLabel.Parent and (not success or not result)then offerLabel.Text="Purchase unavailable; try again later."end end)end)
  end)
 elseif key=="boards" then
  label(p,"GLOBAL • HUMAN-ONLY COMPLETED EXPEDITIONS",42,C(37,84,105))
  button(p,"Period: "..(self.period=="day" and "Daily UTC" or "Weekly UTC").."  •  change",function()self.period=self.period=="day" and "week" or "day";P.render(self,key)end)
  button(p,"Ranking: "..(self.kind=="score" and "Best total score" or "Deepest banked escape").."  •  change",function()self.kind=self.kind=="score" and "depth" or "score";P.render(self,key)end)
  local result=label(p,"Reading rankings...",38);self.request+=1;local token=self.request;local period,kind=self.period,self.kind
  task.spawn(function()local ok,data=pcall(function()return self.command:InvokeServer("leaderboard",period,kind)end);if token~=self.request or not result.Parent then return end
   if not ok or not data or not data.available then result.Text="Rankings unavailable or refreshing. Try again.";button(p,"Refresh",function()P.render(self,key)end);return end
   result.Text=#data.rows==0 and "No qualifying saved results yet." or "Top 10 • saved scores only"
   for i,q in ipairs(data.rows)do label(p,i..". "..q.name.."  •  "..q.value..(kind=="depth" and "m" or " pts"),34)end
  end)
 end
end
function P.open(self,key,s)self.state=s;if key=="boards" and self.period=="event" then self.period="day" end;P.render(self,key);if key=="journal" then task.spawn(function()pcall(function()self.command:InvokeServer("refreshProgress")end)end)end end
function P.update(self,s,key)
 self.state=s
 if key~="journal" and key~="trophy" and key~="showroom" then return end
 local v=s.progress;local l=s.logbook or {};local stamp=table.concat({tostring(s.privateVersion),tostring(v and v.day),tostring(l.matches),tostring(s.personalShip),tostring(s.logbookSaved)},":")
 if self.stamp~=stamp then self.stamp=stamp;P.render(self,key)end
end
return P
