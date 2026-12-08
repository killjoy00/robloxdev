-- Dedicated central presentation; never shown during a timed decision.
local RS=game:GetService("ReplicatedStorage")
local Workspace=game:GetService("Workspace")
local Players=game:GetService("Players")
local Destinations=require(RS:WaitForChild("Shared"):WaitForChild("Destinations"))
local Awards=require(RS:WaitForChild("Shared"):WaitForChild("RoundAwards"))
local Recap=require(RS.Shared:WaitForChild("ExpeditionRecap"))
local Mobile=require(RS.Shared:WaitForChild("MobileLayout"))
local Victory=require(script.Parent:WaitForChild("VictoryArt"))
local O={}
local C=Color3.fromRGB
local function label(parent,name,pos,size,px)
 local t=Instance.new("TextLabel");t.Name=name;t.Position=pos;t.Size=size;t.BackgroundTransparency=1;t.TextColor3=C(255,242,206);t.Font=Enum.Font.GothamBlack;t.TextScaled=true;t.TextWrapped=true;t.Parent=parent;local c=Instance.new("UITextSizeConstraint");c.MaxTextSize=px;c.MinTextSize=11;c.Parent=t;return t
end
local function part(parent,size,pos,color,shape)
 local p=Instance.new("Part");p.Size=size;p.Position=pos;p.Color=color;p.Shape=shape or Enum.PartType.Ball;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Parent=parent;return p
end
function O.new(gui,react,id)
 local self={key="",at=0,art=nil,stage="",dismissed=false,stageAt=0,arts={},id=id or tostring(Players.LocalPlayer.UserId)}
 local frame=Instance.new("Frame");frame.Name="DiveOutcome";frame.AnchorPoint=Vector2.new(.5,.5);frame.Position=UDim2.fromScale(.5,.36);frame.Size=UDim2.new(.94,0,.43,0);frame.BackgroundColor3=C(13,48,77);frame.Visible=false;frame.ZIndex=12;frame.Parent=gui
 local cap=Instance.new("UISizeConstraint");cap.MaxSize=Vector2.new(620,380);cap.Parent=frame
 local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,18);corner.Parent=frame
 local stroke=Instance.new("UIStroke");stroke.Color=C(245,192,80);stroke.Thickness=3;stroke.Parent=frame
 self.frame=frame;self.cap=cap;self.heading=label(frame,"Heading",UDim2.fromScale(.03,.02),UDim2.fromScale(.94,.17),29);self.heading.ZIndex=13
 self.detail=label(frame,"Detail",UDim2.fromScale(.04,.76),UDim2.fromScale(.92,.22),19);self.detail.ZIndex=13;self.detail.Position=UDim2.fromScale(.04,.76);self.detail.Size=UDim2.fromScale(.92,.14)
 self.clock=label(frame,"NextDiveCountdown",UDim2.fromScale(.04,.91),UDim2.fromScale(.92,.075),15);self.clock.ZIndex=14;self.clock.TextColor3=C(150,235,213)
 local content=Instance.new("Frame");content.Position=UDim2.fromScale(.05,.20);content.Size=UDim2.fromScale(.90,.55);content.BackgroundTransparency=1;content.ZIndex=13;content.Parent=frame;self.content=content
 local close=Instance.new("TextButton");close.Name="Dismiss";close.Size=UDim2.fromOffset(29,29);close.Position=UDim2.new(1,-33,0,3);close.Text="×";close.TextSize=22;close.Font=Enum.Font.GothamBold;close.BackgroundColor3=C(33,80,107);close.TextColor3=C(255,255,245);close.ZIndex=15;close.Parent=frame;self.close=close;close.Activated:Connect(function()self.dismissed=true;frame.Visible=false end)
 local reactions=Instance.new("Frame");self.reactions=reactions;reactions.Size=UDim2.new(.96,0,0,28);reactions.Position=UDim2.new(.02,0,1,6);reactions.BackgroundColor3=C(17,57,84);reactions.ZIndex=14;reactions.Parent=frame
 for i,item in ipairs({{"Cheer","cheer"},{"Respect","respect"},{"Dance","dance"},{"Wave","wave"}})do local button=Instance.new("TextButton");button.Size=UDim2.new(.25,-4,1,-4);button.Position=UDim2.new((i-1)*.25,2,0,2);button.Text=item[1];button.TextColor3=C(255,239,195);button.BackgroundColor3=C(32,106,124);button.Font=Enum.Font.GothamBold;button.TextSize=12;button.ZIndex=15;button.Parent=reactions;button.Activated:Connect(function()if self.state and (self.state.phase=="break" or self.state.phase=="finished") and os.clock()>=(self.nextReact or 0) then self.nextReact=os.clock()+1.6;react(item[2])end end)end
 return self
end
local function clear(self)
 self.content:ClearAllChildren();self.art=nil;self.arts={};self.hull=nil;self.bubbles=nil;self.stageAt=os.clock()
end
local function collapse(self)
 clear(self);self.stage="collapse";self.heading.Text="Hull collapsed";self.detail.Text=tostring(#self.state.last.lost).." divers lost this dive's points • Banked scores safe"
 local v=Instance.new("ViewportFrame");v.Size=UDim2.fromScale(1,1);v.BackgroundColor3=C(14,75,119);v.Ambient=C(101,130,158);v.LightColor=C(255,221,165);v.LightDirection=Vector3.new(-1,-1,-1);v.ZIndex=14;v.Parent=self.content
 local world=Instance.new("WorldModel");world.Parent=v;local cam=Instance.new("Camera");cam.CFrame=CFrame.lookAt(Vector3.new(0,1,17),Vector3.zero);cam.FieldOfView=42;cam.Parent=v;v.CurrentCamera=cam
 local m=Instance.new("Model");m.Parent=world;local base=part(m,Vector3.new(8,3.6,3),Vector3.zero,C(245,166,48));m.PrimaryPart=base
 part(m,Vector3.new(7.5,.65,3.05),Vector3.new(0,-1,0),C(21,144,161));part(m,Vector3.new(2,1.4,1.9),Vector3.new(-.7,1.7,0),C(22,156,175))
 for _,x in ipairs({-2.5,0,2.5})do part(m,Vector3.new(1.6,1.6,.44),Vector3.new(x,.18,1.28),C(255,225,145));part(m,Vector3.new(1.25,1.25,.48),Vector3.new(x,.18,1.47),C(26,112,168))end
 self.hull=m;self.bubbles={};for i=1,32 do local q=part(world,Vector3.one*.2,Vector3.zero,i%3==0 and C(255,219,130) or C(152,228,239));q.Transparency=1;self.bubbles[i]=q end
end
local function awards(self,overall)
 clear(self);self.stage=overall and "overall" or "round"
 local winners,points=Awards.winners(self.state,overall)
 self.heading.Text=overall and "Winner" or "DIVE "..self.state.round.." WINNER"
 if #winners==0 then self.heading.Text=overall and "EXPEDITION COMPLETE" or "NO POINTS BANKED";self.detail.Text=overall and #Awards.standings(self.state,true)==0 and "No completed expeditions" or "Everyone scored zero";label(self.content,"Zero",UDim2.fromScale(0,0),UDim2.fromScale(1,1),54).Text="0";return end
 if #winners>1 then self.heading.Text=overall and "Tied for first" or "DIVE "..self.state.round.." TIE"end
 local names={};for i=1,math.min(3,#winners)do table.insert(names,winners[i].name)end
 self.detail.Text=table.concat(names,", ")..(#winners>3 and " +"..(#winners-3) or "").."  •  "..points.." pts"..(overall and " total" or " this dive")
 local featured=winners[1];for _,q in ipairs(winners)do if q.id==self.id then featured=q;break end end;self.art=Victory.create(self.content,featured,featured.victory);self.art.view.ZIndex=14;self.art.view.BackgroundColor3=C(24,109,120)
 if not overall and self.state.soloOutcome and self.state.soloOutcome.escaped then
  local solo=self.state.soloOutcome
  local name="Diver";for _,q in ipairs(self.state.players)do if q.id==solo.id then name=q.name;break end end
  self.detail.Text=self.detail.Text.."\nLAST ABOARD: "..name.." escaped • +"..solo.points.." pts"
 end
end
local function podium(self)
 clear(self);self.stage="podium";self.heading.Text="DIVE "..self.state.round.." PODIUM"
 local rows=Awards.standings(self.state,false);local shown=math.min(3,#rows);local own=nil
 for _,r in ipairs(rows)do if r.player.id==self.id then own=r;break end end
 self.detail.Text=own and ("YOU  •  +"..own.points.." this dive  •  "..(own.player.total or 0).." total") or "Round results"
 if shown==0 then return end
 if rows[1].points==0 then self.heading.Text="NO POINTS BANKED";return end
 for i=1,shown do
  local r=rows[i];local slot=Instance.new("Frame");slot.Position=UDim2.fromScale((i-1)/shown+.008,.02);slot.Size=UDim2.fromScale(1/shown-.016,.96);slot.BackgroundColor3=r.rank==1 and C(137,92,32) or C(30,86,112);slot.ZIndex=14;slot.Parent=self.content
  local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,9);corner.Parent=slot
  local artHolder=Instance.new("Frame");artHolder.Size=UDim2.fromScale(1,.64);artHolder.BackgroundTransparency=1;artHolder.ZIndex=15;artHolder.Parent=slot
  local v=Victory.create(artHolder,r.player,r.player.victory);v.view.ZIndex=16;table.insert(self.arts,v)
  local name=label(slot,"Name",UDim2.fromScale(.03,.66),UDim2.fromScale(.94,.16),15);name.Text="#"..r.rank.." "..r.player.name;name.ZIndex=16
  local score=label(slot,"Points",UDim2.fromScale(.03,.83),UDim2.fromScale(.94,.16),17);score.Text="+"..r.points.." pts";score.ZIndex=16
 end
 if #rows>shown and rows[shown+1].rank==rows[shown].rank then self.detail.Text=self.detail.Text.."  •  more tied divers in Scores"end
 local solo=self.state.soloOutcome
 if solo and solo.escaped then for _,q in ipairs(self.state.players)do if q.id==solo.id then self.detail.Text=self.detail.Text.."\nLast aboard: "..q.name.." • +"..solo.points;break end end end
end
local function highlights(self)
 clear(self);self.stage="highlights";self.heading.Text="Match highlights";local h=Awards.highlights(self.state);local items={{"DEEPEST ESCAPE",h.deepest,"m"},{"BIGGEST GAMBLE",h.gamble," pts risked"},{"DEEPEST CLOSE CALL",h.close,"m • +2 bonus"},{"LAST ABOARD",h.solo," pts"}};for i,item in ipairs(items)do local q=item[2];local l=label(self.content,"Highlight"..i,UDim2.fromScale(.02,(i-1)*.25),UDim2.fromScale(.96,.24),17);l.ZIndex=15;l.Text=item[1].."  •  "..(q and (q.player.name.." / "..q.value..item[3]) or "None this match")end;self.detail.Text="Final scores in Scores"
end
local function personal(self)
 clear(self);self.stage="personal";self.heading.Text="Your results";local own=nil;for _,q in ipairs(self.state.players)do if q.id==self.id then own=q;break end end;local rec=Recap.build(own)
 if not rec then self.detail.Text="No dives played.";return end
 local max=1;for _,d in ipairs(rec.dives)do max=math.max(max,d.points)end
 for i,d in ipairs(rec.dives)do
  local x=(i-1)/6;local slot=Instance.new("Frame");slot.Position=UDim2.fromScale(x+.012,.025);slot.Size=UDim2.fromScale(1/6-.024,.95);slot.BackgroundColor3=d.outcome=="lost" and C(136,76,91) or d.outcome=="escaped" and C(38,118,119) or C(53,82,107);slot.ZIndex=14;slot.Parent=self.content;local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,7);c.Parent=slot
  local heading=label(slot,"Dive",UDim2.fromScale(.04,.025),UDim2.fromScale(.92,.18),13);heading.Text="D"..i;heading.ZIndex=15
  local fill=Instance.new("Frame");fill.AnchorPoint=Vector2.new(0,1);fill.Position=UDim2.fromScale(.17,.7);fill.Size=UDim2.fromScale(.66,math.max(.035,.40*d.points/max));fill.BackgroundColor3=d.outcome=="escaped" and C(245,196,91) or C(208,138,142);fill.BorderSizePixel=0;fill.ZIndex=15;fill.Parent=slot
  local pts=label(slot,"Points",UDim2.fromScale(.02,.72),UDim2.fromScale(.96,.25),14);pts.Text=d.outcome=="escaped" and ("+"..d.points) or d.outcome=="lost" and "0" or "—";pts.ZIndex=16
 end
 self.detail.Text=(not rec.complete and "Incomplete · no career credit\n" or "")..rec.total.." pts • "..rec.banked.." safe • "..rec.lost.." lost • "..rec.deepest.."m deepest\n"..rec.bonuses.." bonus pts • "..rec.lastAboard.." last aboard"
end
local function nextDive(self)
 clear(self);self.stage="next";local destination=Destinations.at(self.state.round+1);self.heading.Text="Next dive"
 local title=label(self.content,"Destination",UDim2.fromScale(.04,.06),UDim2.fromScale(.92,.38),32);title.Text=destination.name;title.ZIndex=14
 local rows=Awards.standings(self.state,true);local names={};local top=rows[1] and rows[1].points or 0
 for _,r in ipairs(rows)do if r.rank==1 and #names<3 then table.insert(names,r.player.name)end end
 local lead=label(self.content,"Leader",UDim2.fromScale(.04,.50),UDim2.fromScale(.92,.42),20);lead.ZIndex=14;lead.Text=top>0 and ("Overall lead: "..table.concat(names,", ").." • "..top.." pts") or "No points banked yet"
 local h=Awards.highlights(self.state);self.detail.Text=h.solo and ("Last aboard: "..h.solo.player.name.." • +"..h.solo.value.." pts") or h.deepest and ("Deepest escape: "..h.deepest.player.name.." • "..h.deepest.value.."m") or ("Dive "..(self.state.round+1).." of 6")
end
function O.resize(self,plan,finished)
 local key=plan.w..":"..plan.h..":"..tostring(finished)
 if self.resizeKey==key then return end;self.resizeKey=key
 if plan.compact then
  local top=plan.strip+4;local q=Mobile.resultLayout(plan);local h=q.h
  self.frame.Size=UDim2.new(.94,0,0,h);self.frame.Position=UDim2.new(.5,0,0,top+h/2);self.cap.MaxSize=Vector2.new(620,h)
  self.close.Size=UDim2.fromOffset(88,44);self.close.Position=UDim2.new(1,-92,0,3);self.close.Text=finished and "Continue" or "Close";self.close.TextSize=14
  self.heading.Position=UDim2.new(.03,0,0,3);self.heading.Size=UDim2.new(.94,-92,0,44)
  self.content.Position=UDim2.new(.03,0,0,q.contentY)
  self.content.Size=UDim2.new(q.side and .55 or .94,0,0,q.contentH)
  self.detail.Position=UDim2.new(q.side and .60 or .03,0,0,q.detailY)
  self.detail.Size=UDim2.new(q.side and .37 or .94,0,0,q.detailH)
  self.clock.Position=UDim2.new(q.side and .60 or .03,0,0,q.clockY)
  self.clock.Size=UDim2.new(q.side and .37 or .94,0,0,q.clockH)
  self.reactions.Size=UDim2.new(.96,0,0,q.reactionH);self.reactions.Position=UDim2.new(.02,0,1,4)
 else
  self.frame.Size=UDim2.new(.94,0,.43,0);self.frame.Position=UDim2.fromScale(.5,.36);self.cap.MaxSize=Vector2.new(620,380)
  self.close.Size=UDim2.fromOffset(29,29);self.close.Position=UDim2.new(1,-33,0,3);self.close.Text="×";self.close.TextSize=22
  self.heading.Position=UDim2.fromScale(.03,.02);self.heading.Size=UDim2.fromScale(.94,.17);self.content.Position=UDim2.fromScale(.05,.20);self.content.Size=UDim2.fromScale(.90,.55);self.detail.Position=UDim2.fromScale(.04,.76);self.detail.Size=UDim2.fromScale(.92,.14);self.clock.Position=UDim2.fromScale(.04,.91);self.clock.Size=UDim2.fromScale(.92,.075);self.reactions.Size=UDim2.new(.96,0,0,28);self.reactions.Position=UDim2.new(.02,0,1,6)
 end
end
function O.pending(self)
 return self.key~="" and not self.dismissed
end
function O.update(self,s)
 self.state=s
 if s.tutorial or (s.phase~="break" and s.phase~="finished") then self.frame.Visible=false;if self.key~="" then self.key="";clear(self)end;return end
 local key=s.match..":"..s.round..":"..s.phase;if self.key==key then return end
 self.key=key;self.at=os.clock();self.dismissed=false;self.frame.Visible=true
 if s.last and s.last.imploded then collapse(self)else awards(self,false)end
end
function O.frame(self,reduced)
 if not self.frame.Visible or self.dismissed then return end
 local s=self.state
 local age=s.phase=="break" and math.max(0,20-(s.deadline-Workspace:GetServerTimeNow())) or os.clock()-self.at
 self.clock.Text=s.phase=="break" and ("NEXT DIVE IN "..math.max(0,math.ceil(s.deadline-Workspace:GetServerTimeNow())).."s") or "EXPEDITION COMPLETE"
 local stage=s.phase=="finished" and age>=19 and "personal" or s.phase=="finished" and age>=13 and "highlights" or Awards.stage(age,s.last and s.last.imploded,s.phase=="finished")
 if stage~=self.stage then
  if stage=="round" then awards(self,false)elseif stage=="overall" then awards(self,true)elseif stage=="podium" then podium(self)elseif stage=="next" then nextDive(self)elseif stage=="highlights" then highlights(self)elseif stage=="personal" then personal(self)end
 end
 if self.stage=="collapse" then
  local t=os.clock()-self.stageAt;local a=reduced and 1 or math.clamp(t/2.3,0,1);local squeeze=math.clamp(a/.40,0,1)
  self.hull:ScaleTo(math.max(.025,1-squeeze*squeeze*.975));self.hull:PivotTo(CFrame.new(0,0,0)*CFrame.Angles(0,0,-.16*squeeze))
  if a>=.40 then self.hull:PivotTo(CFrame.new(0,-40,0))end
  local burst=math.clamp((a-.35)/.65,0,1)
  for i,q in ipairs(self.bubbles)do local angle=i*2.399;local r=burst^.45*(.5+i%5*.13);q.Position=Vector3.new(math.cos(angle)*6*r,math.sin(angle)*3.2*r,1+i%3*.12);q.Size=Vector3.one*(.16+i%5*.12)*(1+burst*.55);q.Transparency=a<.35 and 1 or .12+burst*.6 end
 else Victory.frame(self.art,reduced);for _,v in ipairs(self.arts)do Victory.frame(v,reduced)end end
end
return O
