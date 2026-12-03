-- Dedicated central presentation; never shown during a timed decision.
local RS=game:GetService("ReplicatedStorage")
local Awards=require(RS:WaitForChild("Shared"):WaitForChild("RoundAwards"))
local Victory=require(script.Parent:WaitForChild("VictoryArt"))
local O={}
local C=Color3.fromRGB
local function label(parent,name,pos,size,px)
 local t=Instance.new("TextLabel");t.Name=name;t.Position=pos;t.Size=size;t.BackgroundTransparency=1;t.TextColor3=C(255,242,206);t.Font=Enum.Font.GothamBlack;t.TextScaled=true;t.TextWrapped=true;t.Parent=parent;local c=Instance.new("UITextSizeConstraint");c.MaxTextSize=px;c.MinTextSize=11;c.Parent=t;return t
end
local function part(parent,size,pos,color,shape)
 local p=Instance.new("Part");p.Size=size;p.Position=pos;p.Color=color;p.Shape=shape or Enum.PartType.Ball;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Parent=parent;return p
end
function O.new(gui)
 local self={key="",at=0,art=nil,stage="",dismissed=false}
 local frame=Instance.new("Frame");frame.Name="DiveOutcome";frame.AnchorPoint=Vector2.new(.5,.5);frame.Position=UDim2.fromScale(.5,.34);frame.Size=UDim2.new(.88,0,.36,0);frame.BackgroundColor3=C(13,48,77);frame.Visible=false;frame.ZIndex=12;frame.Parent=gui
 local cap=Instance.new("UISizeConstraint");cap.MaxSize=Vector2.new(540,330);cap.Parent=frame
 local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,18);corner.Parent=frame
 local stroke=Instance.new("UIStroke");stroke.Color=C(245,192,80);stroke.Thickness=3;stroke.Parent=frame
 self.frame=frame;self.heading=label(frame,"Heading",UDim2.fromScale(.03,.02),UDim2.fromScale(.94,.17),29);self.heading.ZIndex=13
 self.detail=label(frame,"Detail",UDim2.fromScale(.04,.76),UDim2.fromScale(.92,.22),19);self.detail.ZIndex=13
 local content=Instance.new("Frame");content.Position=UDim2.fromScale(.05,.20);content.Size=UDim2.fromScale(.90,.55);content.BackgroundTransparency=1;content.ZIndex=13;content.Parent=frame;self.content=content
 local close=Instance.new("TextButton");close.Name="Dismiss";close.Size=UDim2.fromOffset(29,29);close.Position=UDim2.new(1,-33,0,3);close.Text="×";close.TextSize=22;close.Font=Enum.Font.GothamBold;close.BackgroundColor3=C(33,80,107);close.TextColor3=C(255,255,245);close.ZIndex=15;close.Parent=frame;close.Activated:Connect(function()self.dismissed=true;frame.Visible=false end)
 return self
end
local function clear(self)
 self.content:ClearAllChildren();self.art=nil;self.hull=nil;self.bubbles=nil
end
local function collapse(self)
 clear(self);self.stage="collapse";self.heading.Text="HULL IMPLOSION!";self.detail.Text=tostring(#self.state.last.lost).." divers lost this dive's points"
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
 self.heading.Text=overall and "EXPEDITION CHAMPION" or "DIVE "..self.state.round.." WINNER"
 if #winners==0 then self.heading.Text=overall and "EXPEDITION COMPLETE" or "NO POINTS BANKED";self.detail.Text="Everyone scored zero";label(self.content,"Zero",UDim2.fromScale(0,0),UDim2.fromScale(1,1),54).Text="0";return end
 if #winners>1 then self.heading.Text=overall and "EXPEDITION CO-CHAMPIONS" or "DIVE "..self.state.round.." TIE"end
 local names={};for i=1,math.min(3,#winners)do table.insert(names,winners[i].name)end
 self.detail.Text=table.concat(names,", ")..(#winners>3 and " +"..(#winners-3) or "").."  •  "..points.." pts"..(overall and " total" or " this dive")
 self.art=Victory.create(self.content,winners[1],winners[1].victory);self.art.view.ZIndex=14
end
function O.update(self,s)
 self.state=s
 if s.tutorial or (s.phase~="break" and s.phase~="finished") then self.frame.Visible=false;self.key="";clear(self);return end
 local key=s.match..":"..s.round..":"..s.phase;if self.key==key then return end
 self.key=key;self.at=os.clock();self.dismissed=false;self.frame.Visible=true
 if s.last and s.last.imploded then collapse(self)else awards(self,false)end
end
function O.frame(self,reduced)
 if not self.frame.Visible or self.dismissed then return end
 local age=os.clock()-self.at
 if self.stage=="collapse" then
  local a=reduced and 1 or math.clamp(age/1.05,0,1);local squeeze=math.clamp(a/.42,0,1)
  self.hull:ScaleTo(math.max(.025,1-squeeze*squeeze*.975));self.hull:PivotTo(CFrame.new(0,0,0)*CFrame.Angles(0,0,-.12*squeeze))
  if a>=.42 then self.hull:PivotTo(CFrame.new(0,-40,0))end
  local burst=math.clamp((a-.35)/.65,0,1)
  for i,q in ipairs(self.bubbles)do local angle=i*2.399;local r=burst^.45*(.5+i%5*.13);q.Position=Vector3.new(math.cos(angle)*6*r,math.sin(angle)*3.2*r,1+i%3*.12);q.Size=Vector3.one*(.16+i%5*.12)*(1+burst*.55);q.Transparency=a<.35 and 1 or .12+burst*.6 end
  if age>=1.25 then awards(self,false)end
 elseif self.stage=="round" and self.state.phase=="finished" and age>=3.1 then awards(self,true)
 else Victory.frame(self.art,reduced)end
end
return O
