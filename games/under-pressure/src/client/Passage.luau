-- Non-blocking transition viewport. No change to expedition timers or decisions.
local RS=game:GetService("ReplicatedStorage");local Ship=require(RS.Shared:WaitForChild("ShipCatalog"));local Art=require(RS.Shared:WaitForChild("ShipArt"))
local Mobile=require(RS.Shared:WaitForChild("MobileLayout"))
local P={};local C=Color3.fromRGB
local function text(parent,pos,size,value,px)
 local t=Instance.new("TextLabel");t.BackgroundTransparency=1;t.Position=pos;t.Size=size;t.Text=value;t.TextColor3=C(255,242,202);t.Font=Enum.Font.GothamBlack;t.TextWrapped=true;t.TextScaled=true;t.ZIndex=31;t.Parent=parent;local c=Instance.new("UITextSizeConstraint");c.MinTextSize=10;c.MaxTextSize=px;c.Parent=t;return t
end
local function piece(parent,n,pos,size,color,shape)
 local p=Instance.new("Part");p.Name=n;p.Position=pos;p.Size=size;p.Color=color;p.Shape=shape or Enum.PartType.Block;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Parent=parent;return p
end
function P.new(gui)
 local root=Instance.new("Frame");root.Name="ExpeditionPassage";root.AnchorPoint=Vector2.new(.5,.5);root.Position=UDim2.fromScale(.5,.44);root.Size=UDim2.fromScale(.92,.45);root.BackgroundColor3=C(23,76,99);root.ZIndex=30;root.Visible=false;root.Parent=gui;local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,18);corner.Parent=root;local size=Instance.new("UISizeConstraint");size.MaxSize=Vector2.new(680,340);size.Parent=root
 local title=text(root,UDim2.fromScale(.04,.02),UDim2.fromScale(.85,.15),"",24)
 local v=Instance.new("ViewportFrame");v.Size=UDim2.fromScale(.94,.63);v.Position=UDim2.fromScale(.03,.18);v.BackgroundColor3=C(113,202,215);v.Ambient=C(204,223,217);v.LightColor=C(255,236,179);v.LightDirection=Vector3.new(-1,-1,-1);v.ZIndex=31;v.Parent=root;local cr=Instance.new("UICorner");cr.Parent=v
 local world=Instance.new("WorldModel");world.Parent=v;local cam=Instance.new("Camera");cam.FieldOfView=48;cam.CFrame=CFrame.lookAt(Vector3.new(0,5,22),Vector3.new(0,1,0));cam.Parent=v;v.CurrentCamera=cam
 local detail=text(root,UDim2.fromScale(.03,.83),UDim2.fromScale(.94,.14),"",17)
 local close=Instance.new("TextButton");close.Size=UDim2.fromOffset(30,30);close.Position=UDim2.new(1,-34,0,4);close.BackgroundColor3=C(45,105,124);close.TextColor3=C(255,244,216);close.Text="×";close.TextSize=24;close.Font=Enum.Font.GothamBold;close.ZIndex=32;close.Parent=root;close.Activated:Connect(function()root.Visible=false end)
 return {root=root,title=title,detail=detail,world=world,view=v,camera=cam,close=close,cap=size,mode="",start=0,seen={},last=-100}
end
function P.resize(self,plan)
 self.plan=plan
 if plan.compact then
  local layout=Mobile.passage(plan)
  self.root.Position=UDim2.fromScale(.5,.5);self.root.Size=UDim2.new(.96,0,0,layout.height);self.cap.MaxSize=Vector2.new(680,layout.height)
  self.title.Position=UDim2.fromOffset(8,4);self.title.Size=UDim2.new(1,-68,0,40)
  self.close.Position=UDim2.new(1,-48,0,2);self.close.Size=UDim2.fromOffset(44,44)
  self.view.Position=UDim2.new(.02,0,0,layout.header);self.view.Size=UDim2.new(.96,0,0,layout.view)
  self.detail.Position=UDim2.new(.03,0,0,layout.height-layout.footer+2);self.detail.Size=UDim2.new(.94,0,0,layout.footer-4)
 else
  self.root.Position=UDim2.fromScale(.5,.44);self.root.Size=UDim2.fromScale(.92,.45);self.cap.MaxSize=Vector2.new(680,340)
  self.title.Position=UDim2.fromScale(.04,.02);self.title.Size=UDim2.fromScale(.85,.15)
  self.close.Position=UDim2.new(1,-34,0,4);self.close.Size=UDim2.fromOffset(30,30)
  self.view.Position=UDim2.fromScale(.03,.18);self.view.Size=UDim2.fromScale(.94,.63)
  self.detail.Position=UDim2.fromScale(.03,.83);self.detail.Size=UDim2.fromScale(.94,.14)
 end
end
function P.hide(self)self.root.Visible=false end
function P.play(self,mode,data)
 if type(data)~="table" then return end
 local id=mode..":"..tostring(data.id or data.bay or "passage");if self.seen[id] then return end;self.seen[id]=true
 self.world:ClearAllChildren();self.start=os.clock();self.mode=mode;self.root.Visible=true;self.view.BackgroundColor3=C(127,205,218)
 local skin=Ship.catalog[data.ship] or Ship.catalog.classic;self.ship=Art.create(self.world,skin)
 self.hatch=piece(self.ship,"Closing hatch lid",Vector3.new(-.6,2.75,0),Vector3.new(1.52,.18,1.52),C(table.unpack(skin.trim)),Enum.PartType.Ball);self.hatchOffset=self.ship:GetPivot():ToObjectSpace(self.hatch.CFrame)
 local w=self.world;piece(w,"Harbor water",Vector3.new(0,-2.8,-3),Vector3.new(48,.25,18),C(65,173,192))
 piece(w,"Harbor pier",Vector3.new(8,-1.1,-4),Vector3.new(15,1.3,5),C(200,159,112))
 for i=0,5 do piece(w,"Pier post",Vector3.new(1+i*2.6,0,-2),Vector3.new(.35,3,.35),C(65,99,108))end
 for i=0,3 do piece(w,"Lighthouse stripe",Vector3.new(11,-.2+i*1.4,-7),Vector3.new(2.2-i*.18,1.4,2.2-i*.18),i%2==0 and C(255,229,184) or C(219,111,103),Enum.PartType.Ball)end
 piece(w,"Lighthouse lantern",Vector3.new(11,5.4,-7),Vector3.new(1.35,1,1.35),C(255,220,125),Enum.PartType.Ball)
 self.wake={};for i=1,16 do local p=piece(w,"Wake bubble",Vector3.zero,Vector3.one*(.12+i%5*.07),C(220,249,239),Enum.PartType.Ball);p.Transparency=.18;table.insert(self.wake,p)end
 self.title.Text=mode=="departure" and "ALL ABOARD!" or data.rank==1 and "WELCOME HOME, CHAMPION!" or "WELCOME BACK TO DIVE CLUB"
 self.detail.Text=mode=="departure" and (skin.label.."  •  "..tostring(data.count or 1).." boarded  •  Hatch closing") or (tostring(data.total or 0).." banked points  •  "..(data.rank==1 and "First place / tied first" or "Expedition complete"))
 self.duration=mode=="departure" and 7 or 5.5
end
function P.frame(self,reduced)
 if not self.root.Visible then return end
 local now=os.clock();if now-self.last<.035 then return end;self.last=now
 local age=now-self.start;if age>self.duration then P.hide(self);return end
 local a=math.clamp(age/3.7,0,1);local e=a*a*(3-2*a);local leaving=self.mode=="departure"
 local x=leaving and 4-e*11 or -7+e*11;local y=leaving and -e*2.6 or -2.6+e*2.6
 if reduced then x=leaving and 0 or 3;y=0 end
 local cf=CFrame.new(x,y,0)*CFrame.Angles(0,leaving and .12 or -.12,reduced and 0 or math.sin(age*3)*.035)
 self.ship:PivotTo(cf)
 if self.plan and self.plan.compact then
  local l=Mobile.passage(self.plan);local aspect=math.max(.35,math.min(680,self.plan.w*.96)*.96/l.view)
  local tan=math.tan(math.rad(24));local dist=math.max(11,5.7/(tan*aspect)+2,3.0/tan+2)
  self.camera.CFrame=CFrame.lookAt(Vector3.new(x,y+3.4,dist),Vector3.new(x,y+1,0))
 else self.camera.CFrame=CFrame.lookAt(Vector3.new(0,5,22),Vector3.new(0,1,0)) end
 local hatch=leaving and math.clamp(age/.75,0,1) or math.clamp((age-2.4)/.8,0,1)
 self.hatch.CFrame=cf*self.hatchOffset*CFrame.Angles(0,0,reduced and 0 or (leaving and (1-hatch) or hatch)*1.05)
 self.view.BackgroundColor3=C(127,205,218):Lerp(C(37,119,157),leaving and e*.78 or (1-e)*.65)
 for i,p in ipairs(self.wake)do local q=reduced and i/16 or (i/16+age*.42)%1;p.Position=Vector3.new(x+4+q*4,y+q*2.4-1,.5+math.sin(i)*.7);p.Transparency=.22+q*.60 end
end
return P
