-- Second, non-blocking viewpoint of the authoritative expedition.
-- No hidden failure or choice data enters this view.
local PodArt=require(script.Parent:WaitForChild("PodArt"))
local E={}
local C=Color3.fromRGB
local function part(parent,name,size,pos,color,shape)
 local p=Instance.new("Part");p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Material=Enum.Material.SmoothPlastic;p.Size=size;p.CFrame=CFrame.new(pos);p.Color=color;p.Shape=shape or Enum.PartType.Ball;p.Parent=parent;return p
end
function E.new(gui)
 local frame=Instance.new("Frame");frame.Name="OutsideCamera";frame.AnchorPoint=Vector2.new(0,1);frame.Position=UDim2.new(.035,0,.98,-237);frame.Size=UDim2.fromOffset(145,90);frame.BackgroundColor3=C(34,101,135);frame.Visible=false;frame.Parent=gui
 local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,10);c.Parent=frame
 local stroke=Instance.new("UIStroke");stroke.Color=C(152,222,220);stroke.Thickness=2;stroke.Parent=frame
 local caption=Instance.new("TextButton");caption.Size=UDim2.new(1,0,0,20);caption.Text="OUTSIDE  ▾";caption.TextSize=10;caption.Font=Enum.Font.GothamBold;caption.TextColor3=C(255,242,206);caption.BackgroundTransparency=1;caption.Parent=frame
 local view=Instance.new("ViewportFrame");view.Position=UDim2.fromOffset(0,20);view.Size=UDim2.new(1,0,1,-20);view.BackgroundColor3=C(66,164,201);view.Ambient=C(193,219,220);view.LightColor=C(255,238,203);view.LightDirection=Vector3.new(-1,-1,-1);view.Parent=frame
 local world=Instance.new("WorldModel");world.Parent=view;local camera=Instance.new("Camera");camera.CFrame=CFrame.lookAt(Vector3.new(0,2,17),Vector3.new(0,0,0));camera.FieldOfView=43;camera.Parent=view;view.CurrentCamera=camera
 local sub=Instance.new("Model");sub.Name="ToySubmarine";sub.Parent=world;local base=part(sub,"Hull",Vector3.new(8.4,3.6,3.0),Vector3.zero,C(241,193,113));sub.PrimaryPart=base
 part(sub,"Cabin stripe",Vector3.new(7.8,.68,3.05),Vector3.new(0,-.98,0),C(92,184,193));part(sub,"Conning tower",Vector3.new(2.4,1.25,2),Vector3.new(-.9,1.72,0),C(114,199,201))
 part(sub,"Periscope",Vector3.new(.43,1.35,.43),Vector3.new(-1.2,2.5,0),C(252,223,157),Enum.PartType.Block);part(sub,"Periscope top",Vector3.new(1,.4,.45),Vector3.new(-.85,3.05,0),C(114,199,201),Enum.PartType.Block)
 part(sub,"Tail",Vector3.new(1.5,2.45,1.1),Vector3.new(-4.2,0,0),C(232,164,119))
 for _,x in ipairs({-2.45,0,2.45})do part(sub,"Porthole rim",Vector3.new(1.75,1.7,.45),Vector3.new(x,.18,1.15),C(251,229,181));part(sub,"Porthole",Vector3.new(1.36,1.33,.5),Vector3.new(x,.18,1.37),C(82,163,198));part(sub,"Glass gleam",Vector3.new(.45,.18,.12),Vector3.new(x-.2,.5,1.65),C(184,237,233))end
 local bubbles={};for i=1,15 do local q=part(world,"Sea bubble",Vector3.one*(.10+i%4*.055),Vector3.zero,C(202,243,235));q.Transparency=.38;bubbles[i]=q end
 local self={frame=frame,caption=caption,view=view,world=world,sub=sub,bubbles=bubbles,pods={},key="",dive="",at=-100,failed=false,collapsed=false,lastFrame=0}
 caption.Activated:Connect(function()self.collapsed=not self.collapsed;view.Visible=not self.collapsed;frame.Size=UDim2.fromOffset(145,self.collapsed and 20 or 90);caption.Text=self.collapsed and "OUTSIDE  ▸" or "OUTSIDE  ▾"end)
 return self
end
function E.update(self,s)
 self.frame.Visible=s.phase=="dive" or s.phase=="break"
 local dive=s.match..":"..s.round;local key=dive..":"..tostring(s.last and s.last.depth)..":"..tostring(s.last and s.last.imploded)
 if key==self.key then return end;self.key=key
 if dive~=self.dive then self.dive=dive;self.failed=false;self.sub:ScaleTo(1)end
 for _,pod in ipairs(self.pods)do pod:Destroy()end;self.pods={}
 self.at=os.clock();self.failed=s.last and s.last.imploded or false
 if not s.last then return end
 local byId={};for _,q in ipairs(s.players)do byId[q.id]=q end
 for _,id in ipairs(s.last.escaped)do local q=byId[id];if q then local m=PodArt.create(self.world,q);m:ScaleTo(#s.last.escaped>16 and .18 or .32);table.insert(self.pods,m)end end
end
function E.frame(self,s,depth,reduced)
 local now=os.clock();if now-self.lastFrame<.06 then return end;self.lastFrame=now
 if not self.frame.Visible or self.collapsed then return end
 local t=reduced and 0 or now;local stress=math.clamp((depth-100)/600,0,1);self.view.BackgroundColor3=C(66,178,210):Lerp(C(50,76,128),stress)
 local age=reduced and 2.1 or math.max(0,now-self.at);local scale=self.failed and math.max(.025,1-age*2.1) or 1
 self.sub:ScaleTo(scale);self.sub:PivotTo(CFrame.new(0,-.15+math.sin(t*1.4)*.17,0)*CFrame.Angles(0,0,-.08+math.sin(t*.7)*.03))
 for i,q in ipairs(self.bubbles)do local a=(t*.45+i/15)%1;local theta=i*2.399;local r=self.failed and math.min(1.9,age)*2.5 or .35;q.Position=self.failed and Vector3.new(math.cos(theta)*r,math.sin(theta)*r*.55,1) or Vector3.new(-4.7-a*3,1.5+a*2.2+math.sin(i)*.65,-.5+i%3*.32)end
 for i,pod in ipairs(self.pods)do local a=math.clamp(age/1.8,0,1);local x=((i-1)%12-5.5)*.48+(i%2==0 and 1 or -1)*a*1.7;pod:PivotTo(CFrame.new(x,.5+a*7,-.4-i%3*.5)*CFrame.Angles(0,0,i%2==0 and -.15 or .15))end
end
return E
