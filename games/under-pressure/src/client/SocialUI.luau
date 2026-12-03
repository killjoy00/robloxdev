-- Public reactions, identity picker and live scorecards. No player-entered public chat text.
local RS=game:GetService("ReplicatedStorage")
local Rules=require(RS:WaitForChild("Shared"):WaitForChild("Rules"))
local Layout=require(RS:WaitForChild("Shared"):WaitForChild("CrewLayout"))
local S={}
local C=Color3.fromRGB
local icons={otter="OTTER",axolotl="AXOLOTL",cat="CAT",frog="FROG",penguin="PENGUIN",rabbit="RABBIT",pufferfish="PUFFER",crab="CRAB"}
local colors={C(242,174,98),C(97,189,175),C(231,127,136),C(163,148,212),C(113,182,221),C(236,161,185),C(146,191,125),C(243,212,123)}
local function rounded(x,r)local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r or 9);c.Parent=x end
local function label(parent,txt,pos,size,font)
 local n=Instance.new("TextLabel");n.BackgroundTransparency=1;n.Position=pos;n.Size=size;n.TextColor3=C(236,247,234);n.Text=txt;n.TextSize=font or 13;n.Font=Enum.Font.GothamBold;n.TextWrapped=true;n.Parent=parent;return n
end
local function btn(parent,txt,pos,size,fn)
 local b=Instance.new("TextButton");b.Text=txt;b.Position=pos;b.Size=size;b.BackgroundColor3=C(61,119,132);b.TextColor3=C(244,250,232);b.Font=Enum.Font.GothamBold;b.TextSize=12;b.TextWrapped=true;b.Parent=parent;rounded(b);b.Activated:Connect(fn);return b
end
local function send(command,...)
 local args=table.pack(...);task.spawn(function()pcall(function()command:InvokeServer(table.unpack(args,1,args.n))end)end)
end
local function sorted(s)local a={};for _,p in ipairs(s.players) do if p.status~="spectator" then table.insert(a,p) end end;table.sort(a,function(x,y)return x.total==y.total and x.id<y.id or x.total>y.total end);local n=0;local t=nil;for i,p in ipairs(a) do if t~=p.total then n=i;t=p.total end;p.displayRank=n end;return a end
function S.new(gui,command,id)
 local self={command=command,id=id,key="",lastMsg=0,animal=1,suit=1,nextReaction=0}
 local strip=Instance.new("Frame");strip.Name="SocialControls";strip.AnchorPoint=Vector2.new(.5,0);strip.Position=UDim2.fromScale(.5,.075);strip.Size=UDim2.new(.94,0,0,38);strip.BackgroundTransparency=1;strip.Parent=gui
 local max=Instance.new("UISizeConstraint");max.MaxSize=Vector2.new(650,38);max.Parent=strip
 self.info=label(gui,"",UDim2.new(.05,0,.135,0),UDim2.new(.9,0,0,38),13);self.info.TextStrokeTransparency=.6
 local panel=Instance.new("Frame");panel.Name="SocialDrawer";panel.AnchorPoint=Vector2.new(.5,0);panel.Position=UDim2.fromScale(.5,.18);panel.Size=UDim2.new(.92,0,0,210);panel.BackgroundColor3=C(32,77,94);panel.BackgroundTransparency=.05;panel.Visible=false;panel.Parent=gui;rounded(panel,14);local lim=Instance.new("UISizeConstraint");lim.MaxSize=Vector2.new(560,210);lim.Parent=panel;self.panel=panel
 local heading=label(panel,"Crew chatter",UDim2.new(0,10,0,5),UDim2.new(1,-20,0,23),15);self.heading=heading
 self.pages={}
 local function page(name)local f=Instance.new("Frame");f.BackgroundTransparency=1;f.Position=UDim2.new(0,8,0,32);f.Size=UDim2.new(1,-16,1,-38);f.Visible=false;f.Parent=panel;self.pages[name]=f;return f end
 local function toggle(name,title)if panel.Visible and self.page==name then panel.Visible=false;return end;self.page=name;panel.Visible=true;heading.Text=title;for k,p in pairs(self.pages) do p.Visible=k==name end end
 self.open=toggle
 btn(strip,"Chatter",UDim2.fromScale(0,0),UDim2.fromScale(.235,1),function()toggle("chat","Crew chatter • bluff, not choices")end)
 btn(strip,"Standings",UDim2.fromScale(.255,0),UDim2.fromScale(.235,1),function()toggle("scores","Live standings")end)
 self.lookButton=btn(strip,"Your animal",UDim2.fromScale(.51,0),UDim2.fromScale(.235,1),function()toggle("look","Choose your diver")end)
 btn(strip,"Help",UDim2.fromScale(.765,0),UDim2.fromScale(.235,1),function()toggle("help","How to play")end)
 local chat=page("chat");local codes={"stay","escape","trust","chicken","cheer","panic","laugh","respect"}
 for i,code in ipairs(codes) do local col=(i-1)%4;local row=math.floor((i-1)/4);btn(chat,Rules.reactions[code],UDim2.new(col*.25,2,0,row*37),UDim2.new(.25,-4,0,32),function()if os.clock()>=self.nextReaction then self.nextReaction=os.clock()+1.6;send(command,"react",code)end end)end
 self.feed=label(chat,"Say something to the crew!",UDim2.new(0,4,0,78),UDim2.new(1,-8,1,-80),12);self.feed.TextYAlignment=Enum.TextYAlignment.Top
 local scores=page("scores");local scroll=Instance.new("ScrollingFrame");scroll.Size=UDim2.fromScale(1,1);scroll.BackgroundTransparency=1;scroll.ScrollBarThickness=5;scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y;scroll.CanvasSize=UDim2.new();scroll.Parent=scores;local list=Instance.new("UIListLayout");list.Padding=UDim.new(0,3);list.Parent=scroll;self.scoreScroll=scroll
 local look=page("look");self.lookAnimal=label(look,"Otter",UDim2.fromScale(.22,0),UDim2.fromScale(.56,.25),18);self.lookSuit=label(look,"Sunshine",UDim2.fromScale(.22,.29),UDim2.fromScale(.56,.25),16)
 local function refresh()self.lookAnimal.Text=icons[Rules.animals[self.animal]];self.lookSuit.Text=string.upper(Rules.suits[self.suit]);self.lookSuit.BackgroundTransparency=0;self.lookSuit.BackgroundColor3=colors[self.suit];self.lookSuit.TextColor3=C(31,57,74)end;self.refresh=refresh
 btn(look,"‹",UDim2.fromScale(0,0),UDim2.fromScale(.2,.25),function()self.animal=(self.animal-2)%8+1;refresh()end);btn(look,"›",UDim2.fromScale(.8,0),UDim2.fromScale(.2,.25),function()self.animal=self.animal%8+1;refresh()end)
 btn(look,"‹",UDim2.fromScale(0,.29),UDim2.fromScale(.2,.25),function()self.suit=(self.suit-2)%8+1;refresh()end);btn(look,"›",UDim2.fromScale(.8,.29),UDim2.fromScale(.2,.25),function()self.suit=self.suit%8+1;refresh()end)
 btn(look,"Wear this look",UDim2.fromScale(.15,.62),UDim2.fromScale(.7,.27),function()send(command,"identity",Rules.animals[self.animal],Rules.suits[self.suit]);panel.Visible=false end);refresh()
 local help=page("help");label(help,"Six dives. Stay to risk the next depth. Escape to bank points. Your real choice stays secret and can change before time runs out. No choice = escape. An implosion gives all aboard zero, even the last diver. Highest total wins. Escaped? Cheer or bluff in Chatter!",UDim2.fromScale(0,0),UDim2.fromScale(1,1),14)
 return self
end
function S:update(s)
 local p=nil;local nameBy={};local aboard={}
 for _,q in ipairs(s.players) do nameBy[q.id]=q.name;if q.id==self.id then p=q end;if q.status=="aboard" then table.insert(aboard,q) end end
 local lobby=s.phase=="lobby" or s.phase=="finished";self.lookButton.Visible=lobby
 if not lobby and self.page=="look" then self.panel.Visible=false end
 if lobby and p then local k=tostring(p.animal)..":"..tostring(p.suit);if self.lookKey~=k then self.lookKey=k;local a,c=Layout.kind(p.id,p.animal,p.suit);self.animal=table.find(Rules.animals,a) or 1;self.suit=c;self.refresh()end end
 local ranks=sorted(s);local out=s.soloOutcome;local final=s.phase=="finished"
 local msg=""
 if s.phase=="dive" and #aboard==1 then msg=aboard[1].name.." • LAST ABOARD • "..s.points.." pts to bank"
 elseif out and (s.phase=="break" or final) then msg=(nameBy[out.id] or "Diver")..(out.escaped and " survived! +"..out.points.." pts" or " went down with the sub!")
 elseif s.phase=="lobby" and s.autoStartAt then msg="Public crew assembled — starting shortly"
 elseif ranks[1] then msg=ranks[1].name.." leads • "..ranks[1].total.." pts" end
 self.info.Text=msg
 local messages={};for i=math.max(1,#(s.messages or {})-2),#(s.messages or {}) do local m=s.messages[i];table.insert(messages,(nameBy[m.player] or "Diver")..": "..(Rules.reactions[m.code] or ""))end;self.feed.Text=#messages>0 and table.concat(messages,"\n") or "Say something to the crew!"
 local key=tostring(s.revision)..":"..s.phase..":"..s.round
 if key~=self.key then self.key=key
  for _,v in ipairs(self.scoreScroll:GetChildren()) do if v:IsA("GuiObject") then v:Destroy() end end
  for _,q in ipairs(ranks) do
   local a,c=Layout.kind(q.id,q.animal,q.suit);local line=Instance.new("TextLabel");line.Size=UDim2.new(1,-8,0,29);line.BackgroundColor3=colors[c];line.TextColor3=C(32,55,68);line.Font=Enum.Font.GothamBold;line.TextSize=12;line.TextXAlignment=Enum.TextXAlignment.Left;line.TextTruncate=Enum.TextTruncate.AtEnd
   local delta=q.previousRank and q.previousRank-q.displayRank or 0
   line.Text="  #"..q.displayRank.."  "..q.name..(q.id==self.id and " (you)" or "").."  ["..icons[a].."]   "..q.total.." pts  "..(s.phase=="break" and (delta>0 and "↑"..delta or delta<0 and "↓"..(-delta) or "") or "").."  "..q.status
   line.Parent=self.scoreScroll;rounded(line,7)
  end
  if final then for _,award in ipairs({{"deepest","Deepest Diver"},{"early","Early Bird"},{"implosions","Deep Trouble"},{"soloEscapes","Last Aboard Legend"}}) do
   local top=0;local names={};for _,q in ipairs(ranks) do local val=q[award[1]] or 0;if val>top then top=val;names={q.name} elseif val==top and val>0 then table.insert(names,q.name)end end
   if top>0 then local x=label(self.scoreScroll,award[2].." • "..table.concat(names,", "),UDim2.new(),UDim2.new(1,-8,0,30),12);x.BackgroundTransparency=.2;x.BackgroundColor3=C(65,112,121);rounded(x) end
  end end
 end
 local phaseKey=s.match..":"..s.round..":"..s.phase
 if self.phaseKey~=phaseKey then self.phaseKey=phaseKey;if s.phase=="break" or final then self.open("scores",final and "Final results • winners" or "Dive "..s.round.." results") elseif self.page=="scores" then self.panel.Visible=false end end
end
return S
