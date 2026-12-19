-- Public reactions, identity picker and live scorecards. No player-entered public chat text.
local RS=game:GetService("ReplicatedStorage")
local Mobile=require(RS:WaitForChild("Shared"):WaitForChild("MobileLayout"))
local Rules=require(RS:WaitForChild("Shared"):WaitForChild("Rules"))
local Cosmetics=require(RS:WaitForChild("Shared"):WaitForChild("CosmeticCatalog"))
local Layout=require(RS:WaitForChild("Shared"):WaitForChild("CrewLayout"))
local Animal=require(script.Parent:WaitForChild("AnimalCrew"))
local PodArt=require(script.Parent:WaitForChild("PodArt"))
local VictoryArt=require(script.Parent:WaitForChild("VictoryArt"))
local RescueParty=require(script.Parent:WaitForChild("RescueParty"))
local LobbyUI=require(script.Parent:WaitForChild("LobbyUI"))
local ProgressUI=require(script.Parent:WaitForChild("ProgressionUI"))
local S={}
local C=Color3.fromRGB
local icons={otter="OTTER",axolotl="AXOLOTL",cat="CAT",frog="FROG",penguin="PENGUIN",rabbit="RABBIT",pufferfish="PUFFER",crab="CRAB",seal="SEAL",shark="SHARK",turtle="TURTLE",octopus="OCTOPUS",golden_otter="GOLDEN OTTER",moon_axolotl="MOON AXOLOTL",coral_otter="CORAL OTTER"}
local colors={C(242,174,98),C(97,189,175),C(231,127,136),C(163,148,212),C(113,182,221),C(236,161,185),C(146,191,125),C(243,212,123),C(82,109,146),C(239,183,154),C(153,114,165),C(183,220,225),C(232,181,60),C(47,72,128),C(119,150,211)}
local function rounded(x,r)local c=x:FindFirstChildOfClass("UICorner") or Instance.new("UICorner");c.CornerRadius=UDim.new(0,r or 9);c.Parent=x end
local function label(parent,txt,pos,size,font)
 local n=Instance.new("TextLabel");n.BackgroundTransparency=1;n.Position=pos;n.Size=size;n.TextColor3=C(236,247,234);n.Text=txt;n.TextSize=font or 13;n.Font=Enum.Font.GothamBold;n.TextWrapped=true;n.Parent=parent;return n
end
local function btn(parent,txt,pos,size,fn)
 local b=Instance.new("TextButton");b.Text=txt;b.Position=pos;b.Size=size;b.BackgroundColor3=C(61,119,132);b.TextColor3=C(244,250,232);b.Font=Enum.Font.GothamBold;b.TextSize=12;b.TextWrapped=true;b.Parent=parent;rounded(b);b.Activated:Connect(fn);return b
end
local function send(command,...)
 local args=table.pack(...);task.spawn(function()pcall(function()command:InvokeServer(table.unpack(args,1,args.n))end)end)
end
local function sorted(s)local a={};for _,p in ipairs(s.players) do if p.status~="spectator" and (s.phase~="finished" or s.tutorial or Rules.completed(p))then table.insert(a,p) end end;table.sort(a,function(x,y)return x.total==y.total and x.id<y.id or x.total>y.total end);local n=0;local t=nil;for i,p in ipairs(a) do if t~=p.total then n=i;t=p.total end;p.displayRank=n end;return a end
local function animalPortrait(parent,q)
 local kind,color=Layout.kind(q.id,q.animal,q.suit)
 local view=Instance.new("ViewportFrame");view.Size=UDim2.fromScale(1,.67);view.BackgroundColor3=colors[color];view.BackgroundTransparency=.2;view.Ambient=C(222,235,228);view.LightColor=C(255,244,214);view.LightDirection=Vector3.new(-1,-1,-1);view.Parent=parent;rounded(view,9)
 local world=Instance.new("WorldModel");world.Parent=view
 local rig=Animal.create(world,q.id,q.name,kind,color,false,q.accessory);rig.tag:Destroy()
 local camera=Instance.new("Camera");camera.CFrame=CFrame.lookAt(Vector3.new(0,2.9,9.1),Vector3.new(0,2.05,0));camera.FieldOfView=42;camera.Parent=view;view.CurrentCamera=camera
 return view
end
function S.new(gui,command,id)
 local self={command=command,id=id,key="",lastMsg=0,animal=1,suit=1,accessory=1,pod=1,victory=1,nextReaction=0,unlocked={confetti=true}}
 local strip=Instance.new("Frame");strip.Name="SocialControls";strip.AnchorPoint=Vector2.new(.5,0);strip.Position=UDim2.new(.5,0,0,49);strip.Size=UDim2.new(.94,0,0,38);strip.BackgroundTransparency=1;strip.Parent=gui;self.strip=strip
 local max=Instance.new("UISizeConstraint");max.MaxSize=Vector2.new(650,38);max.Parent=strip
 local panel=Instance.new("Frame");panel.Name="SocialDrawer";panel.AnchorPoint=Vector2.new(.5,0);panel.Position=UDim2.new(.5,0,0,149);panel.Size=UDim2.new(.92,0,0,210);panel.BackgroundColor3=C(32,77,94);panel.BackgroundTransparency=.05;panel.Visible=false;panel.ZIndex=5;panel.ClipsDescendants=true;panel.Parent=gui;rounded(panel,14);local lim=Instance.new("UISizeConstraint");lim.MaxSize=Vector2.new(560,210);lim.Parent=panel;self.panel=panel;self.panelLimit=lim
 local heading=label(panel,"Chat",UDim2.new(0,10,0,5),UDim2.new(1,-58,0,23),15);self.heading=heading
 self.close=btn(panel,"X",UDim2.new(1,-44,0,3),UDim2.fromOffset(40,31),function()panel.Visible=false end)
 self.pages={}
 local function page(name,scroll)local f=Instance.new(scroll and "ScrollingFrame" or "Frame");if scroll then f.CanvasSize=UDim2.new();f.AutomaticCanvasSize=Enum.AutomaticSize.Y;f.ScrollingDirection=Enum.ScrollingDirection.Y;f.ScrollBarThickness=6 end;f.BackgroundTransparency=1;f.Position=UDim2.new(0,8,0,37);f.Size=UDim2.new(1,-16,1,-43);f.Visible=false;f.Parent=panel;self.pages[name]=f;return f end
 local function toggle(name,title)if panel.Visible and self.page==name then panel.Visible=false;return end;self.page=name;panel.Visible=true;heading.Text=title;for k,p in pairs(self.pages) do p.Visible=k==name end end
 self.open=toggle
 self.progressUI=ProgressUI.new({journal=page("journal"),trophy=page("trophy"),showroom=page("showroom"),boards=page("boards"),events=page("events"),patron=page("patron")},command)
 function self:resize(plan,harbor,decision)
  self.compact=plan.compact
  local lesson=self.state and (self.state.tutorial or self.state.phase=="lobby" or self.state.phase=="finished");local k=plan.w..":"..plan.h..":"..tostring(harbor)..":"..tostring(decision)..":"..tostring(self.quick)..":"..tostring(lesson)
  if self.resizeKey==k then return end;self.resizeKey=k
  if plan.compact then
   strip.AnchorPoint=Vector2.zero;strip.Position=UDim2.new(.02,0,0,1);strip.Size=UDim2.new(.96,0,0,plan.strip);max.MaxSize=Vector2.new(820,plan.strip)
   local top=harbor and 6 or plan.strip+4;local bottom=decision and plan.console+9 or 8
   local h=math.max(70,math.min(430,plan.h-top-bottom));panel.Position=UDim2.new(.5,0,0,top);panel.Size=UDim2.new(.96,0,0,h);lim.MaxSize=Vector2.new(620,h)
  else
   strip.AnchorPoint=Vector2.new(.5,0);strip.Position=UDim2.new(.5,0,0,1);strip.Size=UDim2.new(.96,0,0,44);max.MaxSize=Vector2.new(650,44)
   local h=math.max(100,math.min(430,plan.h-52-(decision and plan.console+9 or 8)));panel.Position=UDim2.new(.5,0,0,harbor and 6 or 49);panel.Size=UDim2.new(.94,0,0,h);lim.MaxSize=Vector2.new(620,h)
  end
  local head=plan.compact and 50 or 37
  self.close.Size=UDim2.fromOffset(plan.compact and 44 or 40,plan.compact and 44 or 31);self.close.Position=UDim2.new(1,-(plan.compact and 48 or 44),0,3)
  self.heading.Size=UDim2.new(1,-58,0,plan.compact and 42 or 23)
  for _,page in pairs(self.pages)do page.Position=UDim2.fromOffset(8,head);page.Size=UDim2.new(1,-16,1,-head-6)end
  if self.layoutLocker then self.layoutLocker(plan,math.max(1,panel.Size.Y.Offset-head-6)) end
  if self.party then RescueParty.resize(self.party,plan)end
  if self.lounge then LobbyUI.resize(self.lounge,plan)end
  if self.chatButtons then
   local tap=plan.compact and 44 or 25;for i,b in ipairs(self.chatButtons)do local col=(i-1)%4;local row=math.floor((i-1)/4);b.Position=UDim2.new(col*.25,2,0,row*(tap+3));b.Size=UDim2.new(.25,-4,0,tap)end
   self.feed.Position=UDim2.fromOffset(4,math.ceil(#self.chatButtons/4)*(tap+3)+2)
  end
  if self.deckScroll then for _,b in ipairs(self.deckScroll:GetChildren())do if b:IsA("TextButton")then b.Size=UDim2.new(1,-8,0,plan.compact and 44 or 29)end end end
  if self.helpLabel then self.helpLabel.Position=UDim2.new(.02,0,0,not harbor and (lesson and 102 or 52) or 0);self.helpLabel.Size=UDim2.new(.94,0,0,164);self.helpLabel.TextSize=14;self.helpLabel.AutomaticSize=Enum.AutomaticSize.Y end
  for _,v in ipairs(strip:GetChildren())do if v:IsA("TextButton")then v.TextSize=plan.compact and 11 or 12 end end
   if self.quick then
    local q=Mobile.quickBar(plan)
    for i,b in ipairs(self.quickButtons)do b.Position=UDim2.fromOffset((i-1)*(q.tap+q.gap),0);b.Size=UDim2.fromOffset(q.tap,q.height)end
    self.menuButton.Position=UDim2.fromOffset(4*(q.tap+q.gap),0);self.menuButton.Size=UDim2.fromOffset(q.menu,q.height)
   end
 end
 function self:station(key)
  if key=="look" then if self.savedLook then for k,v in pairs(self.savedLook)do self[k]=v end end;self.refresh();panel.Visible=false;toggle("look","Customize")
  elseif key=="career" then panel.Visible=false;toggle("career","Profile")
  elseif key=="crew" then panel.Visible=false;toggle("lounge","Crew office");if self.state then LobbyUI.update(self.lounge,self.state)end
  elseif key=="help" then panel.Visible=false;toggle("help","How to play")
  elseif key=="social" then panel.Visible=false;toggle("chat","Chat")
  elseif key=="journal" or key=="trophy" or key=="showroom" or key=="boards" or key=="events" or key=="patron" then panel.Visible=false;toggle(key,({journal="Collector journal & challenges",trophy="Trophy hall",showroom="Submarine showroom",boards="Expedition record boards",events="Weekend Dive Cup",patron="Harbor Patron"})[key]);ProgressUI.open(self.progressUI,key,self.state)end
 end
 self.chatButton=btn(strip,"Chat",UDim2.fromScale(0,0),UDim2.fromScale(.19,1),function()toggle("chat","Chat · choices are private")end)
 self.scoresButton=btn(strip,"Scores",UDim2.fromScale(.2025,0),UDim2.fromScale(.19,1),function()toggle("scores","Live standings")end)
 self.lookButton=btn(strip,"Locker",UDim2.fromScale(.6075,0),UDim2.fromScale(.19,1),function()local opening=not panel.Visible or self.page~="look";if opening and self.savedLook then for k,v in pairs(self.savedLook) do self[k]=v end;self.refresh()end;toggle("look","Customize")end)
 self.helpButton=btn(strip,"Help",UDim2.fromScale(.81,0),UDim2.fromScale(.19,1),function()toggle("help","How to play")end)
 self.deckButton=btn(strip,"Dive log",UDim2.fromScale(.405,0),UDim2.fromScale(.19,1),function()toggle("deck",self.watching and "Rescue" or "Dive history")end)
 local lounge=page("lounge");self.loungeButton=btn(strip,"Crew",UDim2.fromScale(0,0),UDim2.fromScale(.15,1),function()toggle("lounge","Crew");if self.state then LobbyUI.update(self.lounge,self.state)end end)
 self.lounge=LobbyUI.new(lounge,command,id,animalPortrait,function()if self.savedLook then for k,v in pairs(self.savedLook)do self[k]=v end;self.refresh()end;toggle("look","Customize")end,function()if os.clock()>=self.nextReaction then self.nextReaction=os.clock()+1.6;send(command,"react","wave")end end)
 local career=page("career");local careerScroll=Instance.new("ScrollingFrame");careerScroll.Size=UDim2.fromScale(1,1);careerScroll.BackgroundTransparency=1;careerScroll.ScrollBarThickness=4;careerScroll.AutomaticCanvasSize=Enum.AutomaticSize.Y;careerScroll.CanvasSize=UDim2.new();careerScroll.Parent=career;local cl=Instance.new("UIListLayout");cl.Padding=UDim.new(0,4);cl.Parent=careerScroll;self.careerScroll=careerScroll
 self.careerButton=btn(strip,"Profile",UDim2.fromScale(0,0),UDim2.fromScale(.14,1),function()toggle("career","Profile")end)
 local menu=page("menu",true);self.menuPage=menu;self.menuButton=btn(strip,"Menu",UDim2.fromScale(.75,0),UDim2.fromScale(.24,1),function()toggle("menu","Menu")end)
 self.quickButtons={}
  for i,code in ipairs(Rules.quickCodes)do
   local b=btn(strip,Rules.reactions[code],UDim2.new(),UDim2.fromOffset(60,44),function()
    if self.quick and os.clock()>=self.nextReaction then self.nextReaction=os.clock()+1.6;send(command,"react",code)end
   end)
   b.Name="Quick_"..code;b.TextScaled=true;b.BackgroundColor3=i<=2 and C(43,103,119) or C(92,89,136);b.Visible=false
   local cap=Instance.new("UITextSizeConstraint");cap.MinTextSize=10;cap.MaxTextSize=14;cap.Parent=b;self.quickButtons[i]=b
  end
  self.quickFeed=label(gui,"",UDim2.new(),UDim2.fromOffset(100,20),12);self.quickFeed.Name="PublicCallout";self.quickFeed.BackgroundColor3=C(33,76,94);self.quickFeed.BackgroundTransparency=.12;self.quickFeed.TextTruncate=Enum.TextTruncate.AtEnd;self.quickFeed.TextWrapped=false;self.quickFeed.ZIndex=2;self.quickFeed.Visible=false;rounded(self.quickFeed,7)
  local deck=page("deck");local deckScroll=Instance.new("ScrollingFrame");deckScroll.Size=UDim2.fromScale(1,1);deckScroll.BackgroundTransparency=1;deckScroll.ScrollBarThickness=4;deckScroll.AutomaticCanvasSize=Enum.AutomaticSize.Y;deckScroll.CanvasSize=UDim2.new();deckScroll.Parent=deck;local dl=Instance.new("UIListLayout");dl.Padding=UDim.new(0,4);dl.Parent=deckScroll;self.deckScroll=deckScroll
 self.party=RescueParty.new(deckScroll,id,function(code)if os.clock()>=self.nextReaction then self.nextReaction=os.clock()+1.6;send(command,"react",code)end end)
 local chat=page("chat",true);self.chatButtons={};local codes={"stay","escape","trust","chicken","cheer","panic","laugh","respect"};for _,code in ipairs(Rules.emotes)do table.insert(codes,code)end
 for i,code in ipairs(codes) do local col=(i-1)%4;local row=math.floor((i-1)/4);self.chatButtons[i]=btn(chat,Rules.reactions[code],UDim2.new(col*.25,2,0,row*28),UDim2.new(.25,-4,0,25),function()if os.clock()>=self.nextReaction then self.nextReaction=os.clock()+1.6;send(command,"react",code)end end)end
 self.feed=label(chat,"No messages",UDim2.new(0,4,0,114),UDim2.new(1,-8,0,70),11);self.feed.TextYAlignment=Enum.TextYAlignment.Top
 local scores=page("scores");local scroll=Instance.new("ScrollingFrame");scroll.Size=UDim2.fromScale(1,1);scroll.BackgroundTransparency=1;scroll.ScrollBarThickness=5;scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y;scroll.CanvasSize=UDim2.new();scroll.Parent=scores;local list=Instance.new("UIListLayout");list.Padding=UDim.new(0,3);list.Parent=scroll;self.scoreScroll=scroll
 local lookPage=page("look",true);local look=Instance.new("Frame");look.Name="LockerContents";look.BackgroundTransparency=1;look.Size=UDim2.new(1,-5,0,167);look.Parent=lookPage;self.lookBody=look
 local preview=Instance.new("Frame");preview.Position=UDim2.fromScale(.02,.03);preview.Size=UDim2.fromScale(.39,.76);preview.BackgroundTransparency=1;preview.Parent=look
 local category=1;local options={{key="animal",title="Animal",values=Rules.animals},{key="suit",title="Suit",values=Rules.suits},{key="accessory",title="Gear",values=Rules.accessories},{key="pod",title="Pod",values=Rules.pods},{key="victory",title="Win",values=Rules.victories}}
 local tabButtons={};local choice=label(look,"",UDim2.fromScale(.57,.29),UDim2.fromScale(.28,.23),14)
 local summary=label(look,"",UDim2.fromScale(.44,.54),UDim2.fromScale(.54,.22),13);local equip
 local function canWear()
  if not self.unlocked[Rules.victories[self.victory]] then return false end
  for _,o in ipairs(options)do if o.key~="victory" and not Cosmetics.allowed(self.unlocked,o.key,o.values[self[o.key]]) then return false end end;return true
 end
 local function refresh()
  local opt=options[category];choice.Text=category==5 and Rules.victoryNames[opt.values[self[opt.key]]] or string.upper(opt.values[self[opt.key]]);choice.BackgroundTransparency=0;choice.BackgroundColor3=category==2 and colors[self.suit] or C(222,235,218);choice.TextColor3=C(38,68,83);rounded(choice,8)
  local v=Rules.victories[self.victory];local allowed=canWear();local requirement=Cosmetics.requirement(opt.key,opt.values[self[opt.key]],self.state and self.state.logbook or {});summary.Text=requirement and ((Cosmetics.allowed(self.unlocked,opt.key,opt.values[self[opt.key]]) and "Unlocked • " or "Locked • ")..requirement) or category==5 and ((allowed and "Unlocked • " or "Locked • ")..Rules.victoryRequirements[v]) or icons[Rules.animals[self.animal]].." / "..Rules.suits[self.suit].."\n"..Rules.accessories[self.accessory].." / "..Rules.pods[self.pod];if equip then equip.Active=allowed and not self.equipBusy;equip.Text=self.equipBusy and "Saving…" or allowed and "Wear this look" or "Locked look";equip.BackgroundColor3=allowed and C(61,119,132) or C(111,130,134)end
  for i,b in ipairs(tabButtons) do b.BackgroundColor3=i==category and C(235,206,143) or C(42,99,114);b.TextColor3=i==category and C(38,68,83) or C(244,250,232);b.Text=(i==category and "✓ " or "")..options[i].title end
  preview:ClearAllChildren();self.victoryPreview=nil
  local q={id="preview",name="",animal=Rules.animals[self.animal],suit=Rules.suits[self.suit],accessory=Rules.accessories[self.accessory],pod=Rules.pods[self.pod]}
  if category==5 then self.victoryPreview=VictoryArt.create(preview,q,Rules.victories[self.victory])
  elseif category==4 then
   local v=Instance.new("ViewportFrame");v.Size=UDim2.fromScale(1,1);v.BackgroundColor3=C(162,208,203);v.Ambient=C(222,235,228);v.LightColor=C(255,244,214);v.LightDirection=Vector3.new(-1,-1,-1);v.Parent=preview;rounded(v,9)
   local world=Instance.new("WorldModel");world.Parent=v;PodArt.create(world,q);local camera=Instance.new("Camera");camera.CFrame=CFrame.lookAt(Vector3.new(2,1,8),Vector3.zero);camera.FieldOfView=40;camera.Parent=v;v.CurrentCamera=camera
  else local v=animalPortrait(preview,q);v.Size=UDim2.fromScale(1,1)end
 end;self.refresh=refresh
 for i,opt in ipairs(options) do tabButtons[i]=btn(look,opt.title,UDim2.fromScale(.43+(i-1)*.112,.02),UDim2.fromScale(.108,.2),function()category=i;refresh()end)end
 local function move(delta)local o=options[category];self[o.key]=(self[o.key]-1+delta)%#o.values+1;refresh()end
 local prev=btn(look,"‹",UDim2.fromScale(.44,.29),UDim2.fromScale(.12,.23),function()move(-1)end);local nextChoice=btn(look,"›",UDim2.fromScale(.86,.29),UDim2.fromScale(.12,.23),function()move(1)end);prev.Name="PreviousCosmetic";nextChoice.Name="NextCosmetic"
 local random=btn(look,"Surprise me",UDim2.fromScale(.02,.81),UDim2.fromScale(.39,.17),function()for _,o in ipairs(options)do if o.key~="victory" then local available={};for j,value in ipairs(o.values)do if Cosmetics.allowed(self.unlocked,o.key,value) then table.insert(available,j)end end;self[o.key]=available[math.random(#available)]end end;refresh()end)
 equip=btn(look,"Wear this look",UDim2.fromScale(.44,.81),UDim2.fromScale(.54,.17),function()
  if self.equipBusy or not canWear() then return end
  self.equipBusy=true;equip.Active=false;equip.Text="Saving…"
  local args={Rules.animals[self.animal],Rules.suits[self.suit],Rules.accessories[self.accessory],Rules.pods[self.pod],Rules.victories[self.victory]}
  task.spawn(function()
   local ok,accepted=pcall(function()return command:InvokeServer("identity",table.unpack(args))end)
   self.equipBusy=false;refresh()
   if ok and accepted then if self.page=="look" then panel.Visible=false end else summary.Text="Look could not be saved. Try again." end
  end)
 end);refresh()
 self.layoutLocker=function(plan,available)
  if plan.compact then
   local g=Mobile.locker(math.min(plan.w*.96-24,620-24))
   look.Size=UDim2.new(1,-5,0,g.height)
   for i,b in ipairs(tabButtons)do
    local col=(i-1)%g.cols;local row=math.floor((i-1)/g.cols)
    b.Position=UDim2.new(col/g.cols,2,0,row*(g.tap+g.gap));b.Size=UDim2.new(1/g.cols,-g.gap,0,g.tap);b.TextSize=12
   end
   preview.Position=UDim2.new(.18,0,0,g.previewY);preview.Size=UDim2.new(.64,0,0,g.previewH)
   prev.Position=UDim2.fromOffset(2,g.choiceY);prev.Size=UDim2.fromOffset(g.tap,g.tap)
   nextChoice.Position=UDim2.new(1,-g.tap-2,0,g.choiceY);nextChoice.Size=UDim2.fromOffset(g.tap,g.tap)
   choice.Position=UDim2.fromOffset(g.tap+7,g.choiceY);choice.Size=UDim2.new(1,-2*g.tap-14,0,g.tap)
   summary.Position=UDim2.new(.03,0,0,g.summaryY);summary.Size=UDim2.new(.94,0,0,g.summaryH);summary.TextSize=14
   random.Position=UDim2.new(.02,0,0,g.footerY);random.Size=UDim2.new(.46,0,0,g.tap)
   equip.Position=UDim2.new(.51,0,0,g.footerY);equip.Size=UDim2.new(.47,0,0,g.tap)
  else
   look.Size=UDim2.new(1,-5,0,math.max(167,available))
   for i,b in ipairs(tabButtons)do b.Position=UDim2.fromScale(.43+(i-1)*.112,.02);b.Size=UDim2.fromScale(.108,.2);b.TextSize=12 end
   preview.Position=UDim2.fromScale(.02,.03);preview.Size=UDim2.fromScale(.39,.76)
   prev.Position=UDim2.fromScale(.44,.29);prev.Size=UDim2.fromScale(.12,.23);nextChoice.Position=UDim2.fromScale(.86,.29);nextChoice.Size=UDim2.fromScale(.12,.23)
   choice.Position=UDim2.fromScale(.57,.29);choice.Size=UDim2.fromScale(.28,.23);summary.Position=UDim2.fromScale(.44,.54);summary.Size=UDim2.fromScale(.54,.22);summary.TextSize=13
   random.Position=UDim2.fromScale(.02,.81);random.Size=UDim2.fromScale(.39,.17);equip.Position=UDim2.fromScale(.44,.81);equip.Size=UDim2.fromScale(.54,.17)
  end
 end
 local help=page("help",true);self.helpLabel=label(help,"SIX DIVES\nEscape to bank the points shown. Stay to risk those points for the next depth.\n\nYour choice is private; change it until the timer ends. The four top buttons are public bluffs, not decisions. No input = base escape.\n\n+1 Solo Launch: only deliberate escape. +2 Close Call: escape just before collapse. Bonuses stack.\n\nHull risk varies secretly. Collapse costs all unbanked points for that dive. Highest total after six dives wins. Cheer from the rescue pod party.",UDim2.fromScale(0,0),UDim2.new(1,0,0,164),14);self.helpLabel.AutomaticSize=Enum.AutomaticSize.Y;self.helpLabel.TextXAlignment=Enum.TextXAlignment.Left;self.helpLabel.TextYAlignment=Enum.TextYAlignment.Top
 return setmetatable(self,{__index=S})
end
function S:update(s)
 self.state=s;if self.panel.Visible then ProgressUI.update(self.progressUI,s,self.page)end;self.strip.Visible=not s.harbor
 local p=nil;local nameBy={};local byId={};local aboard={}
 for _,q in ipairs(s.players)do nameBy[q.id]=q.name;byId[q.id]=q;if q.id==self.id then p=q end;if q.status=="aboard" then table.insert(aboard,q)end end
 local ready=not s.tutorial and (s.phase=="lobby" or s.phase=="finished")
 local quick=not s.harbor and s.phase=="dive" and p~=nil and p.status=="aboard"
 self.quick=quick;self.loungeButton.Visible=ready;self.careerButton.Visible=ready;self.menuButton.Visible=ready or quick
 local small=Rules.smallCrew(s.players);local kind=p and Layout.kind(p.id,p.animal,p.suit)
 for i,b in ipairs(self.quickButtons)do b.Visible=quick;b.Text=Rules.reactionText(Rules.quickCodes[i],kind,small)end
 -- One row of four voluntary comments + Menu while choosing. Utilities
 -- remain available from Menu; Rescue keeps its existing observer controls.
 self.lookButton.Parent=self.menuPage;self.careerButton.Parent=self.menuPage
 local menuButtons=ready and {self.lookButton,self.careerButton,self.deckButton,self.helpButton} or quick and {self.chatButton,self.scoresButton,self.deckButton,self.helpButton} or {}
 local inMenu={};for i,b in ipairs(menuButtons)do inMenu[b]=true;b.Parent=self.menuPage;b.Position=UDim2.new(.02,0,0,(i-1)*48);b.Size=UDim2.new(.96,0,0,44);b.TextSize=14 end
 for _,b in ipairs({self.chatButton,self.scoresButton,self.deckButton,self.helpButton})do if not inMenu[b]then b.Parent=self.strip end end
 if not quick then
  local buttons=ready and {self.loungeButton,self.scoresButton,self.chatButton,self.menuButton} or {self.chatButton,self.scoresButton,self.deckButton,self.helpButton}
  for i,b in ipairs(buttons)do local n=#buttons;b.Position=UDim2.fromScale((i-1)/n,0);b.Size=UDim2.fromScale(1/n-.008,1)end
 end
 if not ready and (self.page=="lounge" or self.page=="career" or self.page=="menu" and not quick)then self.panel.Visible=false end;LobbyUI.update(self.lounge,s)
 if s.harbor then self.quickFeed.Visible=false end
 if ready then
  local data=s.career or {};local stats=s.logbook or {};local bits={tostring(stats.matches),tostring(s.logbookSaved),tostring(data.online),tostring(data.practice),tostring(s.recentRecap and s.recentRecap.id)};for _,r in ipairs(data.rivals or {})do table.insert(bits,r.id..":"..r.wins..":"..r.losses..":"..r.ties)end;local k=table.concat(bits,"|")
  if self.careerKey~=k then self.careerKey=k;for _,v in ipairs(self.careerScroll:GetChildren())do if v:IsA("GuiObject")then v:Destroy()end end
   local function line(t,col)local x=label(self.careerScroll,t,UDim2.new(),UDim2.new(1,-8,0,31),12);x.BackgroundTransparency=0;x.BackgroundColor3=col or C(47,101,117);rounded(x,7)end
   line("CAREER • "..(s.careerTitle or "New Diver"),C(36,84,105));line("Expeditions "..(stats.matches or 0).."  |  Wins / ties "..(stats.wins or 0));line("Best "..(stats.best or 0).." pts  |  Deepest "..(stats.deepest or 0).."m");line("Solo escapes "..(stats.solos or 0).."  |  Implosions "..(stats.implosions or 0));line("Online "..(data.online or 0).."  |  Practice "..(data.practice or 0));line("Close calls "..(stats.closeCalls or 0).."  |  Solo launches "..(stats.soloLaunches or 0));line(s.logbookSaved and "Saved" or "Not saved yet",C(36,84,105));local recap=s.recentRecap;if recap then line("LAST EXPEDITION • "..(recap.practice and "Practice" or "Online"),C(36,84,105));line(tostring(recap.total).." pts • Place "..tostring(recap.rank).." • "..recap.deepest.."m deepest");line(recap.banked.." safe • "..recap.lost.." lost • "..recap.bonuses.." bonus points");for _,d in ipairs(recap.dives)do line("Dive "..d.round.." • "..(d.outcome=="escaped" and (d.depth.."m / +"..d.points.." pts") or d.outcome=="lost" and (d.depth.."m / implosion") or "Not played").." • "..d.total.." total",d.outcome=="lost" and C(126,78,87) or nil)end;line("Biggest missed score: "..recap.biggestLoss.." pts • Last aboard escapes: "..recap.lastAboard)end;line("Rivals · last 100 matches",C(36,84,105));if #(data.rivals or {})==0 then line("Complete an online match to add rivals.")end;for _,r in ipairs(data.rivals or {})do line(r.name.."  •  "..r.wins.." W / "..r.losses.." L / "..r.ties.." T")end
  end
 end
 self.unlocked=s.unlockedVictories or {confetti=true};local unlockKey="";local ownedKeys={};for v,owned in pairs(self.unlocked)do if owned then table.insert(ownedKeys,v)end end;table.sort(ownedKeys);unlockKey=table.concat(ownedKeys,";");local unlockChanged=unlockKey~=self.unlockKey;self.unlockKey=unlockKey;local lobby=s.phase=="lobby" or s.phase=="finished";self.lookButton.Visible=ready
 if not lobby and self.page=="look" then self.panel.Visible=false end
 if lobby and p then local k=tostring(p.animal)..":"..tostring(p.suit)..":"..tostring(p.accessory)..":"..tostring(p.pod)..":"..tostring(p.victory);if self.lookKey~=k then self.lookKey=k;local a,c=Layout.kind(p.id,p.animal,p.suit);self.animal=table.find(Rules.animals,a) or 1;self.suit=c;self.accessory=table.find(Rules.accessories,p.accessory) or 1;self.pod=table.find(Rules.pods,p.pod) or 1;self.victory=table.find(Rules.victories,p.victory) or 1;self.savedLook={animal=self.animal,suit=self.suit,accessory=self.accessory,pod=self.pod,victory=self.victory};self.refresh()elseif unlockChanged and self.panel.Visible and self.page=="look" then self.refresh()end end
 local ranks=sorted(s);local final=s.phase=="finished"
 local diveKey=tostring(s.match)..":"..tostring(s.round);if self.focusDive~=diveKey then self.focusDive=diveKey;self.focus=nil;self.rescueOpened=false end
 local live=Mobile.rescueView(s,self.id,self.focus);self.watching=live.watching;self.focus=live.focus;self.deckButton.Text=self.watching and "Rescue" or "Dive log";RescueParty.update(self.party,s,live)
 local deckKey=tostring(s.revision)..":"..s.phase..":"..tostring(s.logbook and s.logbook.matches)..":"..tostring(s.logbookSaved)..":"..tostring(self.focus)
 if deckKey~=self.deckKey then self.deckKey=deckKey
  for _,v in ipairs(self.deckScroll:GetChildren()) do if v:IsA("GuiObject") and v~=self.party.root then v:Destroy()end end
  local function line(txt,bg)local n=label(self.deckScroll,txt,UDim2.new(),UDim2.new(1,-8,0,28),12);n.BackgroundColor3=bg or C(58,103,117);n.BackgroundTransparency=0;rounded(n,7);return n end
  local dives=p and p.dives or {};local cells={};for i=1,6 do local d=nil;for _,v in ipairs(dives) do if v.round==i then d=v;break end end;cells[i]=d and ("D"..i..": "..d.points.." pts ("..d.depth.."m)"..(d.solo and " ★" or "")..(((d.soloLaunchBonus or 0)+(d.closeCallBonus or 0))>0 and (" +"..((d.soloLaunchBonus or 0)+(d.closeCallBonus or 0)).." bonus") or "")) or ("D"..i..": —") end
  line(table.concat({cells[1],cells[2],cells[3]},"  •  "));line(table.concat({cells[4],cells[5],cells[6]},"  •  "))
  if self.watching then
   line("Follow a diver · "..#aboard.." aboard",C(45,87,104))
   local all=btn(self.deckScroll,self.focus and "Watch crew" or "✓ Watching crew",UDim2.new(),UDim2.new(1,-8,0,self.compact and 44 or 29),function()self.focus=nil;self.deckKey="";self:update(self.state)end);all.BackgroundColor3=not self.focus and C(178,137,71) or C(61,119,132)
   for _,q in ipairs(live.aboard) do local target=q;local n=btn(self.deckScroll,(self.focus==q.id and "✓ " or "")..q.name.." • "..q.total.." pts",UDim2.new(),UDim2.new(1,-8,0,self.compact and 44 or 29),function()if self.focus==target.id then self.focus=nil else self.focus=target.id end;self.deckKey="";self:update(self.state)end);n.BackgroundColor3=self.focus==q.id and C(178,137,71) or C(61,119,132) end
   line("Escaped divers",C(45,87,104));for _,q in ipairs(s.players) do if q.status=="escaped" then line(q.name.." • +"..q.earned.." pts"..((q.soloLaunchBonus or 0)>0 and " • Solo +1" or "")..((q.closeCallBonus or 0)>0 and " • Close Call +2" or ""),C(59,119,101))end end
  elseif s.logbook then local l=s.logbook;line("Expeditions "..l.matches.."  •  Wins/ties "..l.wins);line("Best "..l.best.." pts  •  Deepest "..l.deepest.." m");line("Solo escapes "..l.solos.."  •  Dives "..l.dives);line(s.logbookSaved and "Career saved" or "History not saved",C(45,87,104))
   for _,milestone in ipairs({{"First Expedition",l.matches>=1},{"Into the Abyss",l.deepest>=600},{"Last Aboard Legend",l.solos>=1},{"Captain",l.wins>=1},{"Veteran",l.dives>=60}}) do line((milestone[2] and "✓ " or "○ ")..milestone[1],milestone[2] and C(147,112,58) or C(58,103,117)) end
  else line("No dives yet.") end
 end
 local messages={};self.latestQuick=nil
 for i,m in ipairs(s.messages or {})do
  local q=byId[m.player];local speaker=q and Layout.kind(q.id,q.animal,q.suit)
  local line=(nameBy[m.player] or "Diver")..": "..Rules.reactionText(m.code,speaker,small)
  if i>=#s.messages-2 then table.insert(messages,line)end
  if Rules.quickIndex(m.code)then self.latestQuick={text=line,at=m.at}end
 end
 self.feed.Text=#messages>0 and table.concat(messages,"\n") or "No messages"
 local key=tostring(s.revision)..":"..s.phase..":"..s.round
 if key~=self.key then self.key=key;self.winnerArt=nil
  for _,v in ipairs(self.scoreScroll:GetChildren()) do if v:IsA("GuiObject") then v:Destroy() end end
  if final then
   local featured=ranks[1];for _,q in ipairs(ranks)do if q.displayRank==1 and q.id==self.id then featured=q;break end end
   if featured then local frame=Instance.new("Frame");frame.Size=UDim2.new(1,-8,0,128);frame.BackgroundTransparency=1;frame.Parent=self.scoreScroll;self.winnerArt=VictoryArt.create(frame,featured,featured.victory);self.winnerArt.view.Size=UDim2.fromScale(1,.80);label(frame,featured.name.." • "..(Rules.victoryNames[featured.victory] or Rules.victoryNames.confetti),UDim2.fromScale(0,.80),UDim2.fromScale(1,.20),12)end
   local podium=Instance.new("Frame");podium.Name="WinnerPodium";podium.Size=UDim2.new(1,-8,0,116);podium.BackgroundTransparency=1;podium.Parent=self.scoreScroll
   for i=1,math.min(3,#ranks) do local q=ranks[i];local card=Instance.new("Frame");card.Position=UDim2.new((i-1)/3,2,0,2);card.Size=UDim2.new(1/3,-4,1,-4);card.BackgroundColor3=q.displayRank==1 and C(235,196,117) or C(117,173,177);card.Parent=podium;rounded(card,10);animalPortrait(card,q);local title=label(card,"#"..q.displayRank.." "..q.name.."\n"..q.total.." pts",UDim2.fromScale(.03,.68),UDim2.fromScale(.94,.30),12);title.TextColor3=C(31,57,74) end
  end
  for _,q in ipairs(ranks) do
   local a,c=Layout.kind(q.id,q.animal,q.suit);local line=Instance.new("Frame");line.Name="ScoreRow";line.Size=UDim2.new(1,-8,0,48);line.BackgroundColor3=C(225,237,224);line.Parent=self.scoreScroll;rounded(line,7)
   local stripe=Instance.new("Frame");stripe.BackgroundColor3=colors[c];stripe.BorderSizePixel=0;stripe.Size=UDim2.fromOffset(5,48);stripe.Parent=line;rounded(stripe,3)
   local delta=q.previousRank and q.previousRank-q.displayRank or 0
   local rankName=label(line,"#"..q.displayRank.."  "..(q.id==self.id and "YOU • " or "")..q.name,UDim2.new(0,10,0,0),UDim2.new(1,-128,0,26),13);rankName.TextColor3=C(25,48,60);rankName.TextXAlignment=Enum.TextXAlignment.Left;rankName.TextWrapped=false;rankName.TextTruncate=Enum.TextTruncate.AtEnd
   local species=label(line,icons[a] or a,UDim2.new(0,10,0,26),UDim2.new(1,-128,0,20),11);species.TextColor3=C(49,78,86);species.TextXAlignment=Enum.TextXAlignment.Left
   local score=label(line,q.total.." pts  "..(s.phase=="break" and (delta>0 and "↑"..delta or delta<0 and "↓"..(-delta) or "") or "").."\n"..q.status,UDim2.new(1,-115,0,0),UDim2.fromOffset(108,48),13);score.Name="ScoreAndStatus";score.TextColor3=C(25,48,60);score.TextXAlignment=Enum.TextXAlignment.Right
  end
  if final then for _,award in ipairs({{"deepest","Deepest Diver"},{"early","Early Bird"},{"implosions","Deep Trouble"},{"soloEscapes","Last Aboard Legend"},{"closeCalls","Close Call Champion"},{"soloLaunches","Lone Launch Legend"}}) do
   local top=0;local names={};for _,q in ipairs(ranks) do local val=q[award[1]] or 0;if val>top then top=val;names={q.name} elseif val==top and val>0 then table.insert(names,q.name)end end
   if top>0 then local x=label(self.scoreScroll,award[2].." • "..table.concat(names,", "),UDim2.new(),UDim2.new(1,-8,0,30),12);x.BackgroundTransparency=.2;x.BackgroundColor3=C(65,112,121);rounded(x) end
  end end
 end
 local phaseKey=s.match..":"..s.round..":"..s.phase
 if self.phaseKey~=phaseKey then self.phaseKey=phaseKey end -- Main closes optional drawers on a new compact timed choice.
 if live.watching and live.escaped and not s.tutorial and not self.rescueOpened then self.rescueOpened=true;if not(self.panel.Visible and self.page=="deck")then self.open("deck","Rescue")end end
 if self.wasWatching and not live.watching and self.page=="deck" then self.panel.Visible=false end;self.wasWatching=live.watching
end
function S:showQuickFeed(region,enabled)
 local m=self.latestQuick
 local show=enabled and m and type(m.at)=="number" and workspace:GetServerTimeNow()-m.at<3.2
 self.quickFeed.Visible=show==true
 if show then self.quickFeed.Text=m.text;self.quickFeed.Position=UDim2.fromOffset(region.x,region.y+region.h-20);self.quickFeed.Size=UDim2.fromOffset(region.w,20)end
end
function S:frame(reduced)if self.panel.Visible then if self.page=="look" then VictoryArt.frame(self.victoryPreview,reduced) elseif self.page=="scores" then VictoryArt.frame(self.winnerArt,reduced) elseif self.page=="deck" then RescueParty.frame(self.party,reduced)end end end
return S
