-- Client-rendered ocean worlds and diver figures. All geometry is cosmetic.
local Workspace=game:GetService("Workspace")
local Players=game:GetService("Players")
local TweenService=game:GetService("TweenService")
local Layout=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CrewLayout"))
local Animal=require(script.Parent:WaitForChild("AnimalCrew"))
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
 -- Kelp grove and a school of fish; vegetation recedes as the dive deepens.
 for i=1,12 do
  local m=model(self.root,"Kelp garden")
  local base=part(m,"Root",Vector3.new(1,1,1),CFrame.new(),C(22,85,90),nil,nil,1);m.PrimaryPart=base
  local h=7+i%5
  for j=1,4 do
   local a=Vector3.new(math.sin(j*.9+i)*.9,(j-1)*h/4,0);local b=Vector3.new(math.sin((j+1)*.9+i)*.9,j*h/4,0)
   segment(m,"Kelp stem",a,b,.16,C(44,130,115))
   orb(m,"Kelp leaf",b+Vector3.new((j%2==0 and 1 or -1)*.75,0,0),Vector3.new(2.1,.65,.26),C(54,157,135),nil,.15)
  end
  group(self,m,1,Vector3.new(-30+i*5,-2,-35-i%3*4),"kelp",i)
 end
 for i=1,12 do local m=fish(self.root,"Reef fish",.45+i%3*.14,({C(103,204,198),C(246,197,121),C(234,153,164),C(148,187,223)})[i%4+1]);group(self,m,1,Vector3.new(-30+i*5,6+i%5*2,-34-i%3*3),"fish",i) end
 -- Ghostly shipwreck, framed so that its outline is visible through the panoramic glass.
 local wreck=model(self.root,"Wreck of the Mariner")
 local core=part(wreck,"Broken hull",Vector3.new(27,4,7),CFrame.new(),C(26,65,78),Enum.Material.CorrodedMetal);wreck.PrimaryPart=core
 wedge(wreck,"Broken bow",Vector3.new(16,0,0),Vector3.new(5,4,7),C(30,75,84),-math.pi/2)
 part(wreck,"Bridge",Vector3.new(9,4,5),CFrame.new(-6,4,0),C(37,82,90),Enum.Material.CorrodedMetal)
 for i=1,3 do part(wreck,"Bridge window",Vector3.new(1.6,1.4,.2),CFrame.new(-10+i*2.3,4.5,2.6),C(9,33,50))end
 segment(wreck,"Bent mast",Vector3.new(0,2,0),Vector3.new(3,13,0),.55,C(44,92,104),Enum.Material.CorrodedMetal)
 segment(wreck,"Mast crossbar",Vector3.new(-4,8,0),Vector3.new(7,10,0),.32,C(44,92,104))
 group(self,wreck,2,Vector3.new(0,4,-47),"wreck",1)
 -- Moon jellies and a deep-sea fish at crush depth.
 for i=1,7 do local m=jelly(self.root,i,.7+i%3*.27);group(self,m,3,Vector3.new(-30+i*8,6+i%4*3,-35-i%3*5),"jelly",i) end
 local angler=fish(self.root,"Abyssal angler",1.7,C(14,38,58),C(166,255,198))
 segment(angler,"Lure stem",Vector3.new(1.6,1.1,0),Vector3.new(3,2.8,0),.14,C(74,147,149))
 orb(angler,"Lure",Vector3.new(3,2.8,0),Vector3.new(.7,.7,.7),C(174,255,203),Enum.Material.Neon)
 group(self,angler,4,Vector3.new(-20,12,-43),"angler",1)
 for i=1,16 do local m=model(self.root,"Abyssal mote");local o=orb(m,"Light",Vector3.zero,Vector3.one*(.13+i%4*.09),C(97,223,181),Enum.Material.Neon,.3);m.PrimaryPart=o;group(self,m,4,Vector3.new(-34+i*4.1,5+i%5*2,-35-i%3*5),"mote",i)end
 -- Round-specific scenery groups, independent of the hidden failure checkpoint.
 for r=1,6 do
  if r==1 or r==2 then for i=1,6 do local m=model(self.root,"Excursion coral "..r);m.PrimaryPart=orb(m,"Base",Vector3.zero,Vector3.one*1.8,C(67,129,132));local color=r==1 and C(102,191,165) or ({C(239,153,160),C(238,198,114),C(151,180,215)})[i%3+1];for j=-1,1 do segment(m,"Coral",Vector3.zero,Vector3.new(j*1.5,2.8+math.abs(j),0),.48,color);orb(m,"Coral tip",Vector3.new(j*1.5,2.8+math.abs(j),0),Vector3.one*.7,color)end;local g=group(self,m,0,Vector3.new(-30+i*10,3+i%3*2,-40),"excursion",i);g.round=r end
  elseif r==3 then local m=model(self.root,"Sunken snack bar");m.PrimaryPart=part(m,"Snack shack",Vector3.new(12,6,3),CFrame.new(),C(102,167,180));part(m,"Awning",Vector3.new(14,1,4),CFrame.new(0,3.3,0),C(235,158,146));for j=-1,1 do part(m,"Window",Vector3.new(2.2,2.4,.2),CFrame.new(j*3,0,1.6),C(163,215,221))end;local g=group(self,m,0,Vector3.new(-20,9,-40),"excursion",1);g.round=r
  elseif r==4 then for i=1,5 do local g=group(self,jelly(self.root,i,1.5),0,Vector3.new(-28+i*10,8+i%3*3,-39),"jelly",i);g.round=r end
  elseif r==5 then for i=1,5 do local m=model(self.root,"Canyon spire");m.PrimaryPart=orb(m,"Rock",Vector3.zero,Vector3.new(5,12+i%3*4,5),C(55,101,133));local g=group(self,m,0,Vector3.new(-28+i*12,3,-45),"excursion",i);g.round=r end
  else local m=fish(self.root,"Friendly giant",3.8,C(91,152,175));local g=group(self,m,0,Vector3.new(-21,10,-43),"angler",1);g.round=r end
 end
 self.needle=interior:FindFirstChild("PressureNeedle",true)
 self.sea=interior:FindFirstChild("Distant sea",true)
 return setmetatable(self,{__index=F})
end
function F.update(self,s)
 local depth=s.depth or 100
 self.zone=depth>=600 and 4 or depth>=400 and 3 or depth>=200 and 2 or 1
 self.depth=depth
 self.phase=s.phase;self.round=s.round
 for _,m in ipairs(s.messages or {}) do if m.id>self.reactionId then self.reactionId=m.id;self.emotions[m.player]={code=m.code,untilAt=os.clock()+1.5}end end
 for _,item in ipairs(self.scenery) do
  local visible=item.round and item.round==s.round or not item.round and (item.zone==self.zone or item.zone==3 and self.zone==4)
  if item.visible~=visible then item.visible=visible;for _,v in ipairs(item.parts) do v.p.Transparency=visible and v.alpha or 1 end end
 end
 if self.sea then local colors={C(45,164,191),C(40,118,161),C(37,80,132),C(28,52,94)};self.sea.Color=colors[self.zone] end
 self.stress=math.clamp((depth-100)/600,0,1)
 local roster=Layout.roster(s)
 local seats=Layout.seats(roster);self.seats=seats
 local active={}
 local id=tostring(Players.LocalPlayer.UserId)
 local rowData={}
 for _,seat in ipairs(seats) do
  local p=seat.player;active[p.id]=true
  local kind,color=Layout.kind(p.id,p.animal,p.suit);local appearance=kind..":"..color..":"..tostring(p.accessory)
  if self.crew[p.id] and self.crew[p.id].appearance~=appearance then self.crew[p.id].model:Destroy();self.crew[p.id]=nil end
  if not self.crew[p.id] then self.crew[p.id]=Animal.create(self.root,p.id,p.name,kind,color,p.id==id,p.accessory);self.crew[p.id].appearance=appearance end
  local rig=self.crew[p.id];local k=seat.x..":"..seat.y..":"..seat.z..":"..seat.scale
  if not rig.drawSeat then rig.drawSeat=seat;rig.targetKey=k;rig.model:ScaleTo(seat.scale);rig.scale=seat.scale;Animal.pose(rig,seat,0,self.stress,true,#seats)
  elseif rig.targetKey~=k then rig.fromSeat=rig.drawSeat;rig.targetKey=k;rig.seatChanged=os.clock()end
  if not rowData[seat.row] then rowData[seat.row]=seat end
 end
 for key,rig in pairs(self.crew) do if not active[key] then rig.model:Destroy();self.crew[key]=nil end end
 local layoutKey=tostring(#seats)
 if self.layoutKey~=layoutKey then self.layoutKey=layoutKey
 for _,bench in pairs(self.benches) do bench:Destroy() end;self.benches={}
 -- Lightweight tiered benches, each row derived from the actual seated roster.
 for row,seat in pairs(rowData) do
  local bench=model(self.root,"Crew bench "..row)
  local y=seat.y-.12;local z=seat.z
  local width=55;local cushion=C(84,181,193);local rail=C(176,232,224)
  part(bench,"Seat base",Vector3.new(width,.55,2.7),CFrame.new(0,y-.26,z),C(65,139,160),Enum.Material.SmoothPlastic)
  part(bench,"Seat cushion",Vector3.new(width,.67,2.8),CFrame.new(0,y+.08,z),cushion,Enum.Material.SmoothPlastic)
  segment(bench,"Padded front lip",Vector3.new(-width/2,y+.19,z+1.34),Vector3.new(width/2,y+.19,z+1.34),.66,rail)
  part(bench,"Backrest",Vector3.new(width,1.72,.60),CFrame.new(0,y+.86,z-1.35),C(74,162,181),Enum.Material.SmoothPlastic)
  segment(bench,"Rounded backrest cap",Vector3.new(-width/2,y+1.72,z-1.35),Vector3.new(width/2,y+1.72,z-1.35),.65,rail)
  if #seats<=12 then for _,q in ipairs(seats)do if q.row==row then orb(bench,"Seat upholstery",Vector3.new(q.x,y+.82,z-1.02),Vector3.new(3.6*q.scale,1.6,.75),C(113,199,203));orb(bench,"Upholstery top",Vector3.new(q.x,y+1.58,z-1.04),Vector3.new(3.4*q.scale,.36,.72),C(169,227,218))end end end
  table.insert(self.benches,bench)
 end
 end
 self.root:SetAttribute("RenderedCrewCount",#seats)
 local few=s.phase=="dive" and #seats>=1 and #seats<=4
 for _,seat in ipairs(seats) do local rig=self.crew[seat.player.id];local light=rig.model.PrimaryPart:FindFirstChild("FinalSurvivorSpotlight");if few then if not light then light=Instance.new("PointLight");light.Name="FinalSurvivorSpotlight";light.Color=C(255,222,152);light.Parent=rig.model.PrimaryPart end;light.Brightness=#seats==1 and 2.1 or 1.25;light.Range=#seats==1 and 21 or 14 elseif light then light:Destroy()end end
end
function F.frame(self,reduced,depth)
 local t=os.clock()
 if t-self.lastFrame<.05 then return end
 self.lastFrame=t
 local clock=reduced and 0 or t
 for _,o in ipairs(self.scenery) do if o.visible then
  local p=o.origin
  if o.kind=="fish" or o.kind=="angler" then
   local x=((o.origin.X+36+clock*(o.kind=="angler" and 2.5 or 5+o.index%3))%72)-36;p=Vector3.new(x,p.Y+math.sin(clock+o.index)*.5,p.Z)
  elseif o.kind=="jelly" then p+=Vector3.new(math.sin(clock*.45+o.index)*1.5,math.sin(clock*.65+o.index)*1.3,0)
  elseif o.kind=="excursion" then p+=Vector3.new(0,((depth-100)*.035)%18,0)
  elseif o.kind=="wreck" then p+=Vector3.new(0,math.clamp((depth-200)*.018,0,3),0)
  elseif o.kind=="mote" then p+=Vector3.new(math.sin(clock+o.index)*.65,math.sin(clock*.6+o.index)*.8,0) end
  o.m:PivotTo(CFrame.new(p)*(o.kind=="kelp" and CFrame.Angles(0,0,math.sin(clock*.75+o.index)*.07) or CFrame.new()))
 end end
 for _,seat in ipairs(self.seats) do
  local rig=self.crew[seat.player.id];if rig then
   local q=seat
   if not reduced and #self.seats<=12 and rig.fromSeat and rig.seatChanged then local a=math.clamp((t-rig.seatChanged)/.48,0,1);local ease=1-(1-a)^3;local old=rig.fromSeat;q={player=seat.player,x=old.x+(seat.x-old.x)*ease,y=old.y+(seat.y-old.y)*ease,z=old.z+(seat.z-old.z)*ease,scale=old.scale+(seat.scale-old.scale)*ease,row=seat.row,col=seat.col};if a>=1 then rig.fromSeat=nil end else rig.fromSeat=nil end
   if math.abs((rig.scale or 0)-q.scale)>.0001 then rig.model:ScaleTo(q.scale);rig.scale=q.scale end;rig.drawSeat=q
   local em=self.emotions[seat.player.id];Animal.pose(rig,q,clock,self.stress,reduced,#self.seats,em and em.untilAt>t and em.code or nil)
  end
 end
 if self.needle then
  local center=self.needle:GetAttribute("DialCenter")
  if center then local a=math.rad(210-math.clamp((depth-100)/700,0,1)*240);local dir=Vector3.new(math.cos(a),math.sin(a),0);self.needle.CFrame=CFrame.lookAt(center+dir*.825,center+dir*1.65)*CFrame.Angles(0,math.pi/2,0) end
 end
end
return F
