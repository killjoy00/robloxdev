-- Client-rendered ocean worlds and diver figures. All geometry is cosmetic.
local Workspace=game:GetService("Workspace")
local Players=game:GetService("Players")
local TweenService=game:GetService("TweenService")
local Layout=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CrewLayout"))
local Animal=require(script.Parent:WaitForChild("AnimalCrew"))
local Rules=require(game:GetService("ReplicatedStorage").Shared:WaitForChild("Rules"))
local Mobile=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("MobileLayout"))
local Worlds=require(script.Parent:WaitForChild("DestinationArt"))
local Themes=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CabinThemes"))
local Decor=require(script.Parent:WaitForChild("CabinDecor"))
local Ship=require(game:GetService("ReplicatedStorage").Shared:WaitForChild("ShipCatalog"))
local C=Color3.fromRGB
local F={}
local palette={C(244,181,82),C(70,205,186),C(229,107,104),C(163,144,225),C(107,184,237),C(198,219,103),C(228,137,193)}
local function part(parent,name,size,cf,color,material,shape,alpha)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material or Enum.Material.SmoothPlastic;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
 if shape then p.Shape=shape end
 p.Transparency=alpha or 0;p.Parent=parent;return p
end
local function model(root,name)
 local m=Instance.new("Model");m.Name=name;m.Parent=root;return m
end
local function segment(root,name,a,b,width,color,material)
 return part(root,name,Vector3.new((a-b).Magnitude,width,width),CFrame.lookAt((a+b)/2,b)*CFrame.Angles(0,math.pi/2,0),color,material,Enum.PartType.Cylinder)
end
local function orb(root,name,pos,size,color,material,alpha)
 return part(root,name,size,CFrame.new(pos),color,material,Enum.PartType.Ball,alpha)
end
local function wedge(root,name,pos,size,color,angle)
 local p=Instance.new("WedgePart");p.Name=name;p.Size=size;p.CFrame=CFrame.new(pos)*CFrame.Angles(0,0,angle or 0);p.Color=color;p.Material=Enum.Material.SmoothPlastic;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Parent=root;return p
end
local function group(self,m,zone,origin,kind,index)
 local item={m=m,zone=zone,origin=origin,kind=kind,index=index,parts={}}
 for _,p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then table.insert(item.parts,{p=p,alpha=p.Transparency}) end end
 m:PivotTo(CFrame.new(origin));table.insert(self.scenery,item);return item
end
local function fish(root,name,size,color,glow)
 local m=model(root,name)
 local body=orb(m,"Fish body",Vector3.zero,Vector3.new(3.5,1.25,.75)*size,color)
 m.PrimaryPart=body
 wedge(m,"Tail",Vector3.new(-2.3*size,0,0),Vector3.new(.72,1.7,.33)*size,color,math.pi/2)
 wedge(m,"Fin",Vector3.new(0,.65*size,0),Vector3.new(1.0,.72,.25)*size,color,0)
 orb(m,"Eye white",Vector3.new(1.1*size,.22*size,.37*size),Vector3.new(.38,.39,.20)*size,C(245,248,222));orb(m,"Eye",Vector3.new(1.16*size,.23*size,.47*size),Vector3.new(.19,.22,.13)*size,C(35,69,89));orb(m,"Fin accent",Vector3.new(-.3*size,-.12*size,.36*size),Vector3.new(.75,.45,.18)*size,color:Lerp(C(255,255,230),.3))
 return m
end
local function jelly(root,i,size)
 local m=model(root,"Moon jelly "..i)
 local bell=orb(m,"Translucent bell",Vector3.zero,Vector3.new(2.8,1.5,2.8)*size,C(104,212,221),Enum.Material.Glass,.35);m.PrimaryPart=bell
 orb(m,"Bioluminescent core",Vector3.new(0,-.13,0),Vector3.new(1.1,.62,1.1)*size,C(150,235,217),Enum.Material.Neon,.35)
 for j=1,6 do
  local a=j*math.pi/3;local d=Vector3.new(math.cos(a),0,math.sin(a))*size
  segment(m,"Tentacle",d*.85+Vector3.new(0,-.55*size,0),d*.62+Vector3.new(0,-2*size,0),.12*size,C(124,218,225),Enum.Material.Neon)
  segment(m,"Tentacle tip",d*.62+Vector3.new(0,-2*size,0),d*.94+Vector3.new(0,-2.65*size,0),.08*size,C(94,181,205),Enum.Material.Neon)
 end
 return m
end
function F.new(interior)
 local self={root=Instance.new("Folder"),scenery={},crew={},seats={},benches={},zone=0,lastFrame=0,reduced=false,stress=0,emotions={},reactionId=0,round=0}
 self.root.Name="CinematicArt";self.root.Parent=interior
 self.world=Worlds.new(self.root,false);Worlds.set(self.world,1)
 self.needle=interior:FindFirstChild("PressureNeedle",true)
 self.sea=interior:FindFirstChild("Distant sea",true)
 return setmetatable(self,{__index=F})
end
function F.configure(self,compact,aspect,watch)
 local limit=compact and Mobile.stageLimit(aspect) or nil
 local focus=compact and watch or nil
 if self.stageLimit==limit and self.stageFocus==focus then return false end
 self.stageLimit=limit;self.stageFocus=focus;self.renderRevision=nil
 return true
end
function F.update(self,s)
 local depth=s.depth or 100
 self.zone=depth>=600 and 4 or depth>=400 and 3 or depth>=200 and 2 or 1
 self.depth=depth
 self.phase=s.phase;self.round=s.round;self.smallCrew=Rules.smallCrew(s.players)
 local scope=tostring(s.match)..":"..tostring(s.tutorial==true)
 if self.reactionScope~=scope then self.reactionScope=scope;self.reactionId=0;self.emotions={}end
 local now=Workspace:GetServerTimeNow()
 for _,m in ipairs(s.messages or {}) do
  if m.id>self.reactionId then
   self.reactionId=m.id
   local quick=Rules.quickIndex(m.code)~=nil
   local duration=quick and 3.2 or 1.5
   local remaining=math.clamp(duration-math.max(0,now-(m.at or now)),0,duration)
   if remaining>0 then self.emotions[m.player]={code=m.code,untilAt=os.clock()+remaining,quick=quick}end
  end
 end
 Worlds.set(self.world,s.round);if self.sea then self.sea.Color=Worlds.color(s.round,depth)end
 self.stress=math.clamp((depth-100)/600,0,1)
 local revision=tostring(s.match)..":"..tostring(s.revision)
 if revision==self.renderRevision then return end;self.renderRevision=revision
 local roster=Layout.roster(s);self.total=#roster
 local id=tostring(Players.LocalPlayer.UserId)
 local staged=Mobile.stage(roster,id,self.stageFocus,self.stageLimit)
 local seats=Layout.seats(staged);self.seats=seats
 local active={}
 local rowData={}
 for _,seat in ipairs(seats) do
  local p=seat.player;active[p.id]=true
  local kind,color=Layout.kind(p.id,p.animal,p.suit);local appearance=kind..":"..color..":"..tostring(p.accessory)
  if self.crew[p.id] and self.crew[p.id].appearance~=appearance then self.crew[p.id].model:Destroy();self.crew[p.id]=nil end
  if not self.crew[p.id] then self.crew[p.id]=Animal.create(self.root,p.id,p.name,kind,color,p.id==id,p.accessory);self.crew[p.id].appearance=appearance end
  local rig=self.crew[p.id];local k=seat.x..":"..seat.y..":"..seat.z..":"..seat.scale
  if not rig.drawSeat or (self.stageLimit and rig.targetKey~=k) then rig.fromSeat=nil;rig.drawSeat=seat;rig.targetKey=k;rig.model:ScaleTo(seat.scale);rig.scale=seat.scale;Animal.pose(rig,seat,0,self.stress,true,#seats)
  elseif rig.targetKey~=k then rig.fromSeat=rig.drawSeat;rig.targetKey=k;rig.seatChanged=os.clock()end
  local row=rowData[seat.row]
  if not row then rowData[seat.row]={seat=seat,min=seat.x,max=seat.x} else row.min=math.min(row.min,seat.x);row.max=math.max(row.max,seat.x)end
 end
 for key,rig in pairs(self.crew) do if not active[key] then rig.model:Destroy();self.crew[key]=nil end end
 Decor.set(self,self.root,s.round)
 local layoutKey=tostring(#seats)..":"..tostring(s.round)
 if self.layoutKey~=layoutKey then self.layoutKey=layoutKey
 for _,bench in pairs(self.benches) do bench:Destroy() end;self.benches={}
 -- Lightweight tiered benches, each row derived from the actual seated roster.
 for row,data in pairs(rowData) do
  local seat=data.seat;local bench=model(self.root,"Crew bench "..row)
  local y=seat.y-.12;local z=seat.z;local scale=seat.scale;local center=(data.min+data.max)/2
  local width=math.min(56,data.max-data.min+4.5*scale);local depth=math.min(3.6,2.7*scale)
  local theme=Themes.at(s.round);local cushion=C(table.unpack(theme.seat)):Lerp(C(33,55,65),.24);local rail=C(table.unpack(theme.trim)):Lerp(C(73,99,103),.62);local baseColor=cushion:Lerp(C(18,45,75),.60)
  part(bench,"Seat plinth",Vector3.new(width,.55*scale,depth),CFrame.new(center,y-.28*scale,z),baseColor,Enum.Material.SmoothPlastic)
  part(bench,"Upholstered seat",Vector3.new(width,.50*scale,depth),CFrame.new(center,y,z),cushion,Enum.Material.Fabric)
  segment(bench,"Round cream piping",Vector3.new(center-width/2,y+.19*scale,z+depth/2),Vector3.new(center+width/2,y+.19*scale,z+depth/2),.34*scale,rail)
  part(bench,"Backrest",Vector3.new(width,1.25*scale,.55*scale),CFrame.new(center,y+.64*scale,z-depth/2),cushion:Lerp(rail,.14),Enum.Material.Fabric)
  segment(bench,"Rounded backrest cap",Vector3.new(center-width/2,y+1.26*scale,z-depth/2),Vector3.new(center+width/2,y+1.26*scale,z-depth/2),.39*scale,rail)
  for _,side in ipairs({-1,1})do
   orb(bench,"Rounded armrest",Vector3.new(center+side*(width/2-.15*scale),y+.45*scale,z),Vector3.new(.48*scale,.68*scale,depth),baseColor)
  end
  if #seats<=12 then for _,q in ipairs(seats)do if q.row==row then
   orb(bench,"Tufted seat back",Vector3.new(q.x,y+.65*scale,z-depth/2+.20*scale),Vector3.new(2.95*q.scale,1.26*scale,.48*scale),cushion:Lerp(rail,.25),Enum.Material.Fabric)
   orb(bench,"Seat button",Vector3.new(q.x,y+.65*scale,z-depth/2+.49*scale),Vector3.one*.15*scale,rail)
  end end end
  table.insert(self.benches,bench)
 end
 end
 self.root:SetAttribute("RenderedCrewCount",#seats);self.root:SetAttribute("PublicCrewCount",self.total)
 local few=s.phase=="dive" and self.total>=1 and self.total<=4
 self.finalFew=few;self.paint=s.ship or "classic"
end
-- The existing nameplate carries a short public line for small crews.
-- No extra per-player rig or GUI allocation for Mega Dive.
local function speech(rig,line,width)
 local tag=rig.tag;if not tag or not tag.Parent then return end
 local name=tag:FindFirstChild("DiverName") or tag:FindFirstChildOfClass("TextLabel")
 if not name then return end;name.Name="DiverName"
 local bubble=tag:FindFirstChild("QuickSpeech")
 if line and line~="" then
  if not bubble then
   bubble=Instance.new("TextLabel");bubble.Name="QuickSpeech";bubble.BackgroundColor3=C(250,238,199);bubble.BackgroundTransparency=.03;bubble.TextColor3=C(33,63,78);bubble.Font=Enum.Font.GothamBold;bubble.TextWrapped=true;bubble.TextScaled=true;bubble.Parent=tag
   local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,7);corner.Parent=bubble
   local cap=Instance.new("UITextSizeConstraint");cap.MinTextSize=10;cap.MaxTextSize=14;cap.Parent=bubble
  end
  tag.Size=UDim2.fromOffset(math.clamp((width or 116)-6,64,128),42)
  name.Position=UDim2.fromOffset(0,0);name.Size=UDim2.new(1,0,0,18)
  bubble.Position=UDim2.fromOffset(0,20);bubble.Size=UDim2.new(1,0,0,22);bubble.Text=line;bubble.Visible=true
 else
  if bubble then bubble.Visible=false end
  tag.Size=UDim2.fromOffset(104,20);name.Position=UDim2.new();name.Size=UDim2.fromScale(1,1)
 end
end
function F.frame(self,reduced,depth,speechWidth)
 local t=os.clock()
 if t-self.lastFrame<(#self.seats>32 and .12 or #self.seats>12 and .075 or .05) then return end
 self.lastFrame=t
 local clock=reduced and 0 or t
 Decor.frame(self,depth,reduced,clock,self.paint)
 Worlds.frame(self.world,depth,reduced,t);if self.sea then self.sea.Color=Worlds.color(self.round,depth)end
 for _,seat in ipairs(self.seats) do
  local rig=self.crew[seat.player.id];if rig then
   local q=seat
   if not reduced and #self.seats<=12 and rig.fromSeat and rig.seatChanged then local a=math.clamp((t-rig.seatChanged)/.48,0,1);local ease=1-(1-a)^3;local old=rig.fromSeat;q={player=seat.player,x=old.x+(seat.x-old.x)*ease,y=old.y+(seat.y-old.y)*ease,z=old.z+(seat.z-old.z)*ease,scale=old.scale+(seat.scale-old.scale)*ease,row=seat.row,col=seat.col};if a>=1 then rig.fromSeat=nil end else rig.fromSeat=nil end
   if math.abs((rig.scale or 0)-q.scale)>.0001 then rig.model:ScaleTo(q.scale);rig.scale=q.scale end;rig.drawSeat=q
   local em=self.emotions[seat.player.id];local expression=em and em.untilAt>t and Rules.quickEmotion(em.code) or nil
   if self.finalFew and not expression then local beat=math.floor(clock*.65+seat.col*1.7)%5;expression=beat==0 and "salute" or beat==2 and "panic" or nil end
   Animal.pose(rig,q,clock,self.stress,reduced,#self.seats,expression)
    if self.smallCrew and self.phase=="dive" and em and em.quick and em.untilAt>t then speech(rig,Rules.reactionText(em.code,rig.kind,true),speechWidth)elseif rig.tag:FindFirstChild("QuickSpeech") then speech(rig,nil,speechWidth)end
  end
 end
 if self.needle then
  local center=self.needle:GetAttribute("DialCenter")
  if center then local a=math.rad(210-math.clamp((depth-100)/700,0,1)*240);local dir=Vector3.new(math.cos(a),math.sin(a),0);self.needle.CFrame=CFrame.lookAt(center+dir*.825,center+dir*1.65)*CFrame.Angles(0,math.pi/2,0) end
 end
end
return F
