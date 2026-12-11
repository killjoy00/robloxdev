-- Animated safe-crew pod party. The six visible seats are a paged view of real escaped divers.
local RS=game:GetService("ReplicatedStorage")
local Layout=require(RS:WaitForChild("Shared"):WaitForChild("CrewLayout"))
local Animal=require(script.Parent:WaitForChild("AnimalCrew"))
local PodArt=require(script.Parent:WaitForChild("PodArt"))
local Workspace=game:GetService("Workspace")
local Games=require(RS.Shared:WaitForChild("RescueGames"))
local Mobile=require(RS.Shared:WaitForChild("MobileLayout"))
local P={}
local C=Color3.fromRGB
local function rounded(x,r)local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r or 9);c.Parent=x end
local function button(parent,txt,pos,size,fn)
 local b=Instance.new("TextButton");b.Position=pos;b.Size=size;b.BackgroundColor3=C(236,208,151);b.TextColor3=C(60,83,85);b.Font=Enum.Font.GothamBold;b.TextSize=10;b.Text=txt;b.Parent=parent;rounded(b,7);b.Activated:Connect(fn);return b
end
function P.new(parent,id,react)
 local root=Instance.new("Frame");root.Name="RescuePodParty";root.Size=UDim2.new(1,-8,0,322);root.LayoutOrder=-100;root.BackgroundColor3=C(22,93,117);root.Parent=parent;root.Visible=false;rounded(root,10)
 local caption=Instance.new("TextLabel");caption.Position=UDim2.fromOffset(5,1);caption.Size=UDim2.new(1,-78,0,20);caption.Font=Enum.Font.GothamBold;caption.TextColor3=C(255,244,213);caption.BackgroundTransparency=1;caption.TextSize=11;caption.TextXAlignment=Enum.TextXAlignment.Left;caption.Text="Rescue";caption.Parent=root
 local view=Instance.new("ViewportFrame");view.Position=UDim2.new(0,4,0,22);view.Size=UDim2.new(1,-8,0,145);view.BackgroundColor3=C(39,150,190);view.Ambient=C(75,107,141);view.LightColor=C(255,226,180);view.LightDirection=Vector3.new(-1,-1,-1);view.Parent=root;rounded(view,8)
 local world=Instance.new("WorldModel");world.Parent=view
 local cam=Instance.new("Camera");cam.CFrame=CFrame.lookAt(Vector3.new(0,4,16),Vector3.new(0,1,0));cam.FieldOfView=37;cam.Parent=view;view.CurrentCamera=cam
 local broadcast=Instance.new("TextLabel");broadcast.Position=UDim2.fromOffset(6,169);broadcast.Size=UDim2.new(1,-12,0,23);broadcast.BackgroundColor3=C(13,65,97);broadcast.TextColor3=C(255,240,186);broadcast.Font=Enum.Font.GothamBold;broadcast.TextSize=11;broadcast.Parent=root;rounded(broadcast,5)
 -- The broadcast is a second, isolated 3D reconstruction of actual remaining
 -- divers. Nothing in it is an additional occupant of the submarine cabin.
 local live=Instance.new("ViewportFrame");live.Name="LiveSurvivorBroadcast";live.Position=UDim2.fromOffset(6,196);live.Size=UDim2.new(.48,-8,0,88);live.BackgroundColor3=C(14,57,90);live.Ambient=C(86,115,146);live.LightColor=C(255,220,168);live.LightDirection=Vector3.new(-1,-1,-1);live.Parent=root;rounded(live,8)
 local liveWorld=Instance.new("WorldModel");liveWorld.Parent=live
 local liveCam=Instance.new("Camera");liveCam.FieldOfView=42;liveCam.CFrame=CFrame.lookAt(Vector3.new(0,3,15),Vector3.new(0,1.6,0));liveCam.Parent=live;live.CurrentCamera=liveCam
 local liveText=Instance.new("TextLabel");liveText.Position=UDim2.new(.48,4,0,196);liveText.Size=UDim2.new(.52,-12,0,88);liveText.BackgroundColor3=C(14,57,90);liveText.TextColor3=C(255,237,190);liveText.TextWrapped=true;liveText.TextScaled=true;liveText.Font=Enum.Font.GothamBold;liveText.Parent=root;rounded(liveText,8);local cap=Instance.new("UITextSizeConstraint");cap.MinTextSize=10;cap.MaxTextSize=15;cap.Parent=liveText
 local self={root=root,baseHeight=322,gameHeight=145,reactionButtons={},caption=caption,view=view,world=world,camera=cam,broadcast=broadcast,live=live,liveWorld=liveWorld,liveCam=liveCam,liveText=liveText,liveRigs={},liveKey="",id=id,roster={},page=1,key="",rigs={},last=0,emotion={},msgs={}}
 -- The four reaction buttons below the live feed are the only reaction row.
 self.next=button(root,"Next ›",UDim2.new(1,-71,0,2),UDim2.fromOffset(67,18),function()self.page=self.page%math.max(1,math.ceil(#self.roster/6))+1;P.build(self)end)
 for i,entry in ipairs({{"Dance","dance"},{"Love","heart"},{"Cheer","cheer"},{"Respect","respect"}})do self.reactionButtons[i]=button(root,entry[1],UDim2.new((i-1)*.25,3,0,290),UDim2.new(.25,-6,0,26),function()react(entry[2]);self.celebrate=os.clock()end)end
 local gameBox=Instance.new("Frame");gameBox.Name="RescueMinigames";gameBox.Position=UDim2.fromOffset(5,322);gameBox.Size=UDim2.new(1,-10,0,145);gameBox.BackgroundColor3=C(15,67,96);gameBox.Visible=false;gameBox.Parent=root;rounded(gameBox,8);self.gameBox=gameBox;self.gameMode="bubble";self.gameKey="";self.gamesOpen=false;self.tiles={}
 self.gamesButton=button(root,"Play minigames",UDim2.new(0,4,0,0),UDim2.new(1,-8,0,44),function()if not self.canPlay then return end;self.gamesOpen=not self.gamesOpen;self.gameBox.Visible=self.gamesOpen;self.gamesButton.Text=self.gamesOpen and "Hide minigames" or "Play minigames";self.root.Size=UDim2.new(1,-8,0,self.baseHeight+(self.gamesOpen and self.gameHeight+5 or 0));if self.gamesOpen then P.gameFrame(self)end end)
 local score=Instance.new("TextLabel");score.Size=UDim2.new(1,-8,0,20);score.Position=UDim2.fromOffset(4,30);score.BackgroundTransparency=1;score.Font=Enum.Font.GothamBold;score.TextSize=11;score.TextColor3=C(255,238,195);score.Parent=gameBox;self.gameScore=score
 self.bubbleTab=button(gameBox,"Bubble pop",UDim2.new(0,4,0,3),UDim2.new(.5,-6,0,25),function()self.gameMode="bubble";P.gameFrame(self)end)
 self.memoryTab=button(gameBox,"Shell match",UDim2.new(.5,2,0,3),UDim2.new(.5,-6,0,25),function()self.gameMode="memory";P.gameFrame(self)end)
 for i=1,6 do local col=(i-1)%3;local row=math.floor((i-1)/3);self.tiles[i]=button(gameBox,"",UDim2.new(col/3,4,0,54+row*40),UDim2.new(1/3,-8,0,36),function()
  if not self.gameBox.Visible or not self.game or not self.root.Visible then return end
  if self.gameMode=="bubble"then Games.pop(self.game,i)else if self.game.pairs==3 then self.game=Games.new(self.game.pops+math.floor(os.clock()*1000))else Games.flip(self.game,i,os.clock())end end;P.gameFrame(self)
 end)end
 return self
end
function P.resize(self,plan)
 local compact=plan.compact
 local l=Mobile.rescue(compact);self.baseHeight=l.base;self.gameHeight=l.game
 local header=l.header;local liveY=header+2;local viewY=liveY+l.live+4;local viewH=l.view
 self.caption.Position=UDim2.fromOffset(5,1);self.caption.Size=UDim2.new(1,-84,0,header);self.caption.TextSize=compact and 13 or 11
 self.next.Position=UDim2.new(1,-75,0,1);self.next.Size=UDim2.fromOffset(71,compact and 44 or 18)
 self.next.TextSize=compact and 13 or 10
 self.view.Position=UDim2.new(0,4,0,viewY);self.view.Size=UDim2.new(1,-8,0,viewH)
 local y=viewY+viewH+2
 self.broadcast.Visible=false;self.live.Visible=true;self.liveText.Visible=true
 self.live.Position=UDim2.fromOffset(4,liveY);self.live.Size=UDim2.new(.47,-6,0,l.live)
 self.liveText.Position=UDim2.new(.47,2,0,liveY);self.liveText.Size=UDim2.new(.53,-6,0,l.live)
 for i,b in ipairs(self.reactionButtons)do b.Position=UDim2.new((i-1)*.25,3,0,viewY+viewH+4);b.Size=UDim2.new(.25,-6,0,l.tap);b.TextSize=compact and 12 or 10 end
 self.gamesButton.Position=UDim2.new(0,4,0,viewY+viewH+l.tap+8);self.gamesButton.Size=UDim2.new(1,-8,0,l.tap)
 self.gameBox.Position=UDim2.fromOffset(5,l.base);self.gameBox.Size=UDim2.new(1,-10,0,l.game)
 local tab=compact and 44 or 25;self.bubbleTab.Size=UDim2.new(.5,-6,0,tab);self.memoryTab.Size=UDim2.new(.5,-6,0,tab)
 self.bubbleTab.TextSize=compact and 13 or 10;self.memoryTab.TextSize=self.bubbleTab.TextSize
 self.gameScore.Position=UDim2.fromOffset(4,tab+5)
 for i,b in ipairs(self.tiles)do
  local col=(i-1)%3;local row=math.floor((i-1)/3);local tile=compact and 44 or 36
  b.Position=UDim2.new(col/3,4,0,tab+29+row*(tile+4));b.Size=UDim2.new(1/3,-8,0,tile);b.TextSize=compact and 14 or 10
 end
 self.root.Size=UDim2.new(1,-8,0,self.baseHeight+(self.gameBox.Visible and self.gameHeight+5 or 0))
end
function P.gameFrame(self)
 if not self.game then return end;local g=self.game;local bubble=self.gameMode=="bubble";local colors={C(236,184,102),C(228,131,163),C(119,202,177)};local names={"Star","Shell","Pearl"}
 self.gameScore.Text=bubble and ("Popped: "..g.pops.."") or (g.pairs==3 and "Matched. Tap to replay." or ("Pairs: "..g.pairs.."/3"));self.bubbleTab.BackgroundColor3=bubble and C(142,219,189) or C(236,208,151);self.memoryTab.BackgroundColor3=not bubble and C(142,219,189) or C(236,208,151)
 for i,button in ipairs(self.tiles)do if bubble then button.Text=i==g.bubble and "POP!" or "○";button.BackgroundColor3=i==g.bubble and C(161,232,218) or C(98,156,173) else local visible=Games.visible(g,i);button.Text=visible and names[g.tiles[i]] or "?";button.BackgroundColor3=visible and colors[g.tiles[i]] or C(98,156,173) end end
end
function P.build(self)
 self.world:ClearAllChildren();self.rigs={};self.balloons={}
 local function decoration(name,size,pos,color,shape,angle)
  local q=Instance.new("Part");q.Name=name;q.Size=size;q.Anchored=true;q.CanCollide=false;q.CanTouch=false;q.CanQuery=false;q.CastShadow=false;q.Shape=shape or Enum.PartType.Block;q.Material=Enum.Material.SmoothPlastic;q.Color=color;q.CFrame=CFrame.new(pos)*CFrame.Angles(0,0,angle or 0);q.Parent=self.world;return q
 end
 -- Small painted pennants and a floating cushion under each real rescued crew member.
 local colors={C(255,184,58),C(236,91,121),C(111,210,137),C(157,112,227)}
 decoration("Floating party pontoon",Vector3.new(24,1,5.2),Vector3.new(0,-1.85,0),C(23,100,145),Enum.PartType.Ball);decoration("Sunshine floating deck",Vector3.new(23.5,.32,4.8),Vector3.new(0,-1.33,0),C(235,177,79),Enum.PartType.Ball)
 for _,side in ipairs({-1,1})do
  decoration("Inflatable side bumper",Vector3.new(23,.66,.62),Vector3.new(0,-1.43,side*2.1),C(236,109,112),Enum.PartType.Ball)
  if side==1 then for i=0,5 do decoration("Deck stripe",Vector3.new(.16,.04,3.8),Vector3.new(-10+i*4,-1.14,0),C(255,220,145))end end
  decoration("Beach parasol pole",Vector3.new(.18,5,.18),Vector3.new(side*8,1.25,-1.6),C(23,92,116))
  decoration("Beach parasol canopy",Vector3.new(4.4,.75,3.4),Vector3.new(side*8,3.8,-1.6),side==1 and C(237,107,128) or C(83,191,167),Enum.PartType.Ball)
  decoration("Parasol cap",Vector3.new(.35,.42,.35),Vector3.new(side*8,4.2,-1.6),C(255,224,150),Enum.PartType.Ball)
 end
 for _,x in ipairs({-11,11})do decoration("Party lantern pole",Vector3.new(.22,6,.22),Vector3.new(x,1.25,-2.4),C(31,85,105));decoration("Party lantern",Vector3.one*.78,Vector3.new(x,4.35,-2.4),C(255,195,68),Enum.PartType.Ball)end
 for i=1,12 do local x=(i-6.5)*1.8;local y=4.5+.48*math.abs(x)/10;decoration("Party pennant",Vector3.new(.85,.72,.09),Vector3.new(x,y,-2.3),colors[(i-1)%4+1],nil,(i%2==0 and .10 or -.10))end
 for i=1,9 do local q=decoration("Rescue party bubble",Vector3.one*(.16+i%3*.10),Vector3.new(-10+i*2.1,2.8,-1),colors[i%4+1],Enum.PartType.Ball);q.Transparency=.2;table.insert(self.balloons,{part=q,base=q.Position,i=i})end
 local first=(self.page-1)*6+1;local count=math.min(6,#self.roster-first+1)
 if count<=0 then self.next.Visible=false;return end
 local scale=count<=3 and 1.12 or .83
 for i=1,count do
  local q=self.roster[first+i-1];local kind,color=Layout.kind(q.id,q.animal,q.suit)
  local pod=PodArt.create(self.world,q);pod:ScaleTo(scale*.72)
  local x=(i-(count+1)/2)*3.6;local cushion=decoration("Floating celebration cushion",Vector3.new(2.9,.35,2.2)*scale,Vector3.new(x,-1.30,0),C(246,213,151),Enum.PartType.Ball)
  local rig=Animal.create(self.world,q.id,q.name,kind,color,q.id==self.id,q.accessory);rig.model:ScaleTo(scale*.78);if rig.tag.Parent then rig.tag.Enabled=false end
  table.insert(self.rigs,{q=q,pod=pod,rig=rig,x=x,scale=scale*.78,i=i,cushion=cushion})
 end
 self.next.Visible=#self.roster>6;self.next.Text=tostring(self.page).."/"..math.ceil(#self.roster/6).." ›"
end
function P.update(self,s,live)
 local roster={};local aboard=#live.aboard;local survivors=live.preview;local me=nil
 for _,q in ipairs(s.players)do if q.id==self.id then me=q end;if q.status=="escaped" then table.insert(roster,q)end end
 self.root.Visible=live.watching==true
 if not self.root.Visible then self.gameBox.Visible=false;self.gamesOpen=false;self.canPlay=false;return end
 local canPlay=me~=nil and me.status=="escaped" and s.phase=="dive" and not s.tutorial
 self.canPlay=canPlay;if not canPlay then self.gamesOpen=false end
 self.gameBox.Visible=canPlay and self.gamesOpen;self.gamesButton.Visible=canPlay;self.gamesButton.Text=self.gamesOpen and "Hide minigames" or "Play minigames";self.root.Size=UDim2.new(1,-8,0,self.baseHeight+(self.gameBox.Visible and self.gameHeight+5 or 0))
 if canPlay then local key=tostring(s.match)..":"..tostring(s.round);if self.gameKey~=key then self.gameKey=key;self.game=Games.new(s.match*97+s.round*113+(tonumber(self.id) or 1)%100000);self.gameMode="bubble"end;P.gameFrame(self)end
 table.sort(roster,function(a,b)if a.id==self.id then return b.id~=self.id elseif b.id==self.id then return false end;return a.id<b.id end)
 local keys={};for _,q in ipairs(roster)do table.insert(keys,q.id)end
 local k=s.match..":"..s.round..":"..table.concat(keys,",");self.roster=roster
 if k~=self.key then self.key=k;self.page=1;P.build(self)end
 self.caption.Text=tostring(#roster).." rescued • "..aboard.." aboard"
 self.broadcast.Text=""
 table.sort(survivors,function(a,b)return a.id<b.id end)
 local ids={};for _,q in ipairs(survivors)do table.insert(ids,q.id)end
 local lk=s.match..":"..s.round..":"..table.concat(ids,",")..":"..tostring(live.focus)
 if self.liveKey~=lk then
  self.liveKey=lk;self.liveWorld:ClearAllChildren();self.liveRigs={}
  if #survivors>0 then
   local scale=#survivors==1 and 1 or .62
   for i,q in ipairs(survivors)do local kind,color=Layout.kind(q.id,q.animal,q.suit);local rig=Animal.create(self.liveWorld,q.id,q.name,kind,color,false,q.accessory);rig.model:ScaleTo(scale);rig.tag.Enabled=false;table.insert(self.liveRigs,{rig=rig,x=(i-(#survivors+1)/2)*2.4,scale=scale,index=i})end
  else
   local hull=Instance.new("Part");hull.Name="LiveSubmarine";hull.Shape=Enum.PartType.Ball;hull.Size=Vector3.new(8,3.2,3);hull.Position=Vector3.new(0,1.3,0);hull.Anchored=true;hull.Color=C(244,180,83);hull.Parent=self.liveWorld
   for i=-1,1 do local window=Instance.new("Part");window.Shape=Enum.PartType.Ball;window.Size=Vector3.new(1.4,1.4,.35);window.Position=Vector3.new(i*2.2,1.5,1.45);window.Anchored=true;window.Color=C(39,130,162);window.Parent=self.liveWorld end
  end
 end
 local title=live.focus and ("Following "..survivors[1].name) or aboard==1 and ("Last aboard: "..survivors[1].name) or (aboard.." aboard")
 self.liveText.Text=title.."\n"..live.points.." pts to bank\n"..(live.rank and ("You #"..live.rank.." · "..live.total.." pts\n") or "").."Lead: "..live.leader.." pts"
 self.emotion={};for _,m in ipairs(s.messages or {})do if Workspace:GetServerTimeNow()-m.at<5 then self.emotion[m.player]=m.code end end
 -- Lost/late spectators can watch the party; only escaped crew get its dedicated action row.
 for _,b in ipairs(self.root:GetChildren())do if b:IsA("TextButton") and b~=self.next and b~=self.gamesButton then b.Visible=me~=nil and me.status=="escaped" end end
end
function P.frame(self,reduced)
 if not self.root.Visible then return end
 local t=os.clock();if self.gameBox.Visible and self.game and Games.tick(self.game,t)then P.gameFrame(self)end;if t-self.last<.045 then return end;self.last=t
 local aspect=self.view.AbsoluteSize.X/math.max(1,self.view.AbsoluteSize.Y);local distance=math.max(13,12.5/(math.tan(math.rad(18.5))*math.max(.4,aspect)));self.camera.CFrame=CFrame.lookAt(Vector3.new(0,4,distance),Vector3.new(0,1,0))
 local liveAspect=self.live.AbsoluteSize.X/math.max(1,self.live.AbsoluteSize.Y);local liveDistance=math.max(12,6/(math.tan(math.rad(21))*math.max(.4,liveAspect)))
 self.liveCam.CFrame=CFrame.lookAt(Vector3.new(0,2.8,liveDistance),Vector3.new(0,1.6,0))
 for _,a in ipairs(self.liveRigs)do local feeling=#self.liveRigs==1 and "salute" or math.floor(t*.65+a.index)%4==0 and "panic" or nil;Animal.pose(a.rig,{x=a.x,y=0,z=0,scale=a.scale,col=a.index,row=0},t,.45,reduced,#self.liveRigs,feeling);a.rig.tag.Enabled=false end
 local celebrating=self.celebrate and t-self.celebrate<2.4
 for _,b in ipairs(self.balloons or {})do local f=not reduced and (math.sin(t*1.8+b.i)*.25+(celebrating and (t-self.celebrate)*1.2 or 0)) or 0;b.part.Position=b.base+Vector3.new(0,f,0)end
 for _,a in ipairs(self.rigs)do
  local bob=reduced and 0 or math.sin(t*2+a.i)*.11
  a.cushion.Position=Vector3.new(a.x,-1.30+bob,0);a.pod:PivotTo(CFrame.new(a.x,-.7+bob,0)*CFrame.Angles(0,0,reduced and 0 or math.sin(t*1.7+a.i)*.06))
  Animal.pose(a.rig,{x=a.x,y=.6+bob,z=.13,scale=a.scale,col=a.i,row=0},t,0,reduced,#self.rigs,self.emotion[a.q.id] or (celebrating and a.q.id==self.id and "dance") or (not reduced and math.floor(t*.45+a.i)%5==0 and "wave" or nil))
  if a.rig.tag.Parent then a.rig.tag.Enabled=false end
 end
end
return P
