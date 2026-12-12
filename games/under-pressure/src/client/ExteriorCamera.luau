-- Second, non-blocking viewpoint of the authoritative expedition.
-- No hidden failure or choice data enters this view.
local PodArt=require(script.Parent:WaitForChild("PodArt"))
local RS=game:GetService("ReplicatedStorage");local Ship=require(RS.Shared:WaitForChild("ShipCatalog"));local ShipArt=require(RS.Shared:WaitForChild("ShipArt"))
local D=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Destinations"))
local Worlds=require(script.Parent:WaitForChild("DestinationArt"))
local Players=game:GetService("Players")
local E={}
local Motion=require(game:GetService("ReplicatedStorage").Shared:WaitForChild("DiveMotion"))
local C=Color3.fromRGB
local function part(parent,name,size,pos,color,shape)
 local p=Instance.new("Part");p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Material=Enum.Material.SmoothPlastic;p.Size=size;p.CFrame=CFrame.new(pos);p.Color=color;p.Shape=shape or Enum.PartType.Ball;p.Parent=parent;return p
end
local function vessel(world,paint)
 local sub=ShipArt.create(world,Ship.catalog[paint])
 part(sub,"Headlight housing",Vector3.new(.8,.82,.78),Vector3.new(-4.53,-.25,.56),C(92,76,58))
 part(sub,"Headlight lens",Vector3.new(.55,.60,.64),Vector3.new(-4.86,-.25,.58),C(244,211,150))
 return sub
end
function E.new(gui,id)
 local frame=Instance.new("Frame");frame.Name="OutsideCamera";frame.AnchorPoint=Vector2.new(0,1);frame.Position=UDim2.new(.035,0,.98,-237);frame.Size=UDim2.fromOffset(145,90);frame.BackgroundColor3=C(34,101,135);frame.Visible=false;frame.Parent=gui
 local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,10);c.Parent=frame
 local stroke=Instance.new("UIStroke");stroke.Color=C(152,222,220);stroke.Thickness=2;stroke.Parent=frame
 local caption=Instance.new("TextButton");caption.Size=UDim2.new(1,0,0,20);caption.Text="OUTSIDE  ▾";caption.TextSize=10;caption.Font=Enum.Font.GothamBold;caption.TextColor3=C(255,242,206);caption.BackgroundTransparency=1;caption.Parent=frame
 local view=Instance.new("ViewportFrame");view.Position=UDim2.fromOffset(0,20);view.Size=UDim2.new(1,0,1,-20);view.BackgroundColor3=C(66,164,201);view.Ambient=C(100,127,151);view.LightColor=C(255,236,199);view.LightDirection=Vector3.new(-1,-1,-1);view.Parent=frame
 local world=Instance.new("WorldModel");world.Parent=view;local camera=Instance.new("Camera");camera.CFrame=CFrame.lookAt(Vector3.new(0,2,17),Vector3.new(0,0,0));camera.FieldOfView=43;camera.Parent=view;view.CurrentCamera=camera
 local sub=vessel(world,"classic")
 local bubbles={};for i=1,15 do local q=part(world,"Sea bubble",Vector3.one*(.10+i%4*.055),Vector3.zero,C(202,243,235));q.Transparency=.38;bubbles[i]=q end
 local beatLabel=Instance.new("TextLabel");beatLabel.Name="CheckpointBeat";beatLabel.AnchorPoint=Vector2.new(.5,0);beatLabel.Position=UDim2.new(.5,0,0,6);beatLabel.Size=UDim2.new(.9,0,0,25);beatLabel.BackgroundTransparency=.22;beatLabel.BackgroundColor3=C(26,70,87);beatLabel.TextColor3=C(255,244,211);beatLabel.Font=Enum.Font.GothamSemibold;beatLabel.TextSize=13;beatLabel.TextScaled=true;beatLabel.Text="";beatLabel.ZIndex=2;beatLabel.Parent=frame;local cap=Instance.new("UITextSizeConstraint");cap.MinTextSize=11;cap.MaxTextSize=15;cap.Parent=beatLabel;local bc=Instance.new("UICorner");bc.CornerRadius=UDim.new(0,8);bc.Parent=beatLabel
 local self={beatLabel=beatLabel,launchCount=0,gui=gui,visible=false,collapsed=false,frame=frame,caption=caption,view=view,camera=camera,world=world,sub=sub,paint="classic",bubbles=bubbles,pods={},key="",dive="",at=-100,failed=false,lastFrame=0,worldArt=Worlds.new(world,true),id=id or tostring(Players.LocalPlayer.UserId),burst={},beams={}}
 for _,side in ipairs({-1,1})do
  local beam=Instance.new("WedgePart");beam.Name="Headlight beam";beam.Anchored=true;beam.CanCollide=false;beam.CanTouch=false;beam.CanQuery=false;beam.CastShadow=false;beam.Material=Enum.Material.Neon;beam.Size=Vector3.new(.12,1.75,8);beam.Color=C(176,158,105);beam.Transparency=1;beam.Parent=world
  self.beams[side]=beam
 end
 for i=1,24 do local q=part(world,"Collapse bubble",Vector3.one*.15,Vector3.zero,C(198,242,230));q.Transparency=1;self.burst[i]=q end
 caption.Activated:Connect(function()self.collapsed=not self.collapsed;E.resize(self,self.plan)end)
 return self
end
function E.resize(self,plan)
 plan=plan or require(RS.Shared.MobileLayout).plan(1024,768);self.plan=plan
 if self.collapsed==nil then self.collapsed=false end
 self.wasCompact=plan.compact
 local compact=plan.compact
 -- Exterior is the primary camera, taking the clear band above the controls.
 -- Cabin remains one tap away. Never cover the decision console.
 self.frame.AnchorPoint=Vector2.new(.5,0);self.frame.Position=UDim2.new(.5,0,0,plan.sceneTop)
 self.frame.Size=UDim2.fromOffset(math.min(compact and 680 or 1180,math.floor(plan.w*.96)),plan.sceneHeight)
 self.caption.Parent=self.gui;self.caption.Position=UDim2.new(.98,-104,0,1);self.caption.Size=UDim2.fromOffset(104,44)
 self.caption.BackgroundColor3=C(25,70,90);self.caption.BackgroundTransparency=.03;self.caption.TextSize=13;self.caption.ZIndex=6
 self.view.Position=UDim2.fromOffset(0,0);self.view.Size=UDim2.fromScale(1,1)
 self.caption.Text=self.collapsed and "Outside" or "Cabin"
 self.view.Visible=not self.collapsed;E.show(self,self.visible)
end
function E.show(self,visible)
 self.visible=visible==true
 self.frame.Visible=self.visible and not self.collapsed
 self.caption.Visible=self.visible
end
function E.setEmpty(self,empty)
 if self.empty==empty then return end;self.empty=empty
 if empty then self.collapsed=false end;if self.plan then E.resize(self,self.plan) end
end
function E.update(self,s)
 local ready=s.phase=="lobby" or s.phase=="finished";if self.ready~=ready then self.ready=ready;E.resize(self,self.plan)end
 E.show(self,s.phase=="dive" or s.phase=="break" or (s.phase=="finished" and s.last and s.last.imploded==true));Worlds.set(self.worldArt,s.round)
 local paint=Ship.catalog[s.ship] and s.ship or "classic";if self.paint~=paint then self.paint=paint;self.sub:Destroy();self.sub=vessel(self.world,paint)end
 local dive=s.match..":"..s.round;local key=dive..":"..tostring(s.last and s.last.depth)..":"..tostring(s.last and s.last.imploded)
 if key==self.key then return end;self.key=key
 if dive~=self.dive then self.dive=dive;self.failed=false;self.sub:ScaleTo(1);self.collapsed=false;E.resize(self,self.plan)end
 for _,entry in ipairs(self.pods)do entry.model:Destroy()end;self.pods={};for _,q in ipairs(self.burst)do q.Transparency=1 end
 self.at=os.clock();self.failed=s.last and s.last.imploded or false;self.launchCount=s.last and #s.last.escaped or 0
 if not s.last then return end
 local byId={};for _,q in ipairs(s.players)do byId[q.id]=q end
 local escaped=Motion.visiblePods(s.last.escaped,self.id)
 for i,id in ipairs(escaped)do local q=byId[id];if q then local m=PodArt.create(self.world,q);m:ScaleTo(self.launchCount>12 and .25 or .37);if id==self.id then local halo=part(m,"Your pod marker",Vector3.new(.23,.23,.23),Vector3.new(0,1.5,.15),C(255,235,159));halo.Material=Enum.Material.Neon end;table.insert(self.pods,{model=m,delay=((i-1)%12)*.045})end end
end
function E.frame(self,s,depth,reduced)
 local now=os.clock();if now-self.lastFrame<.06 then return end;self.lastFrame=now
 if not self.frame.Visible or self.collapsed then return end
 local age=math.max(0,now-self.at);local fraction=s.phase=="dive" and math.clamp(1-(s.deadline-workspace:GetServerTimeNow())/math.max(.1,s.deadline-s.started),0,1) or 0
 local beat=Motion.beat(s.phase,fraction,age,self.launchCount,self.failed);local labels={ready="Ready room",approach="Approaching checkpoint",decision="Checkpoint · choose now",release=self.launchCount.." pod"..(self.launchCount==1 and "" or "s").." released",collapse="Hull collapsed",complete="Dive complete"};self.beatLabel.Text=labels[beat];self.beatLabel.BackgroundColor3=beat=="collapse" and C(110,55,56) or beat=="release" and C(36,103,82) or C(26,70,87)
 if self.plan then
  local size=self.view.AbsoluteSize;local aspect=math.max(.25,size.X/math.max(1,size.Y))
  local tan=math.tan(math.rad(21.5));local dist=math.max(17,6/(tan*aspect)+2,4.6/tan+2)
  local pull=not reduced and (beat=="release" or beat=="collapse") and math.sin(math.pi*math.clamp(age/2.15,0,1))*2.5 or 0;self.camera.CFrame=CFrame.lookAt(Vector3.new(0,2,dist+pull),Vector3.zero)
 else self.camera.CFrame=CFrame.lookAt(Vector3.new(0,2,17),Vector3.zero) end
 local t=reduced and 0 or now;local pose=Motion.pose(depth,fraction,s.phase=="dive",reduced)
 self.view.BackgroundColor3=Worlds.color(s.round,depth);self.view.Ambient=C(106,127,142):Lerp(C(47,66,86),pose.dark);self.view.LightColor=C(226,213,185):Lerp(C(139,167,191),pose.dark);Worlds.frame(self.worldArt,depth,reduced,now)
 local collapse=D.collapse(math.max(0,age-(self.launchCount>0 and .45 or 0)),reduced);local scale=self.failed and collapse.scale or 1
 self.sub:ScaleTo(scale);self.sub:PivotTo(CFrame.new(0,pose.drop+math.sin(t*1.4)*.12,0)*CFrame.Angles(0,0,pose.tilt+math.sin(t*.7)*.015));if self.failed and not collapse.showHull then self.sub:PivotTo(CFrame.new(0,-35,0))end
 for side,beam in pairs(self.beams)do
  beam.Transparency=self.failed and 1 or .95-pose.dark*.18
  beam.CFrame=self.sub:GetPivot()*CFrame.new(-8.86,-.25+side*.875,.57)*CFrame.Angles(0,-math.pi/2,side==1 and math.pi or 0)
 end
 for i,q in ipairs(self.bubbles)do local a=(t*.45+i/15)%1;local theta=i*2.399;local r=self.failed and math.min(1.9,age)*2.5 or .35;q.Position=self.failed and Vector3.new(math.cos(theta)*r,math.sin(theta)*r*.55,1) or Vector3.new(4.7+a*3,1.3+a*5.0+math.sin(i)*.65,-.5+i%3*.32)end
 for i,entry in ipairs(self.pods)do local a=D.launch(age-entry.delay,i,reduced);if a.visible then local x=((i-1)%12-5.5)*.48+(i%2==0 and 1 or -1)*a.rise*2.7;entry.model:PivotTo(CFrame.new(x,.42+a.rise*6.4-a.kick*.18-(math.floor((i-1)/12)%4)*.3,-.4-i%3*.35)*CFrame.Angles(0,0,a.tilt))else entry.model:PivotTo(CFrame.new(0,-40,0))end end
 for i,q in ipairs(self.burst)do if self.failed and not reduced and collapse.burst>0 and collapse.a<1 then local a=i*2.399;local r=collapse.burst^.55;local ring=.4+i%5*.15;q.Position=Vector3.new(math.cos(a)*r*5.1*ring,math.sin(a)*r*2.9*ring+r*.65,1.2+i%3*.08);q.Size=Vector3.one*(.12+i%6*.07)*(1+r*.6);q.Transparency=.28+collapse.burst*.72 else q.Transparency=1 end end
end
return E
