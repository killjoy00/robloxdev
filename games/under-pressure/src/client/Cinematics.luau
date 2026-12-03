-- Client-rendered ocean worlds and diver figures. All geometry is cosmetic.
local Workspace=game:GetService("Workspace")
local Players=game:GetService("Players")
local TweenService=game:GetService("TweenService")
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
 orb(m,"Eye",Vector3.new(1.1*size,.22*size,.37*size),Vector3.new(.18,.18,.14)*size,glow or C(170,237,224),Enum.Material.Neon)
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
local function diver(root,id,name,index)
 local m=model(root,"Diver "..id)
 local color=palette[(index-1)%#palette+1]
 local body=part(m,"Suit",Vector3.new(1.65,1.6,.95),CFrame.new(0,2,0),color,Enum.Material.SmoothPlastic,Enum.PartType.Ball);m.PrimaryPart=body
 orb(m,"Helmet",Vector3.new(0,3.25,0),Vector3.new(1.9,1.75,1.65),color)
 orb(m,"Visor",Vector3.new(0,3.25,.68),Vector3.new(1.42,1.2,.5),C(55,125,155),Enum.Material.Glass,.13)
 for _,x in ipairs({-.3,.3}) do
  orb(m,"Eye",Vector3.new(x,3.37,.94),Vector3.new(.15,.19,.1),C(233,255,244),Enum.Material.Neon)
  part(m,"Boot",Vector3.new(.63,.65,.93),CFrame.new(x*1.8,.65,.17),C(30,58,72),Enum.Material.SmoothPlastic)
  segment(m,"Sleeve",Vector3.new(x*2.7,2.35,0),Vector3.new(x*3.6,1.45,.12),.46,color)
 end
 part(m,"Suit computer",Vector3.new(.76,.48,.12),CFrame.new(0,2.1,.49),C(20,53,65))
 part(m,"Computer screen",Vector3.new(.5,.19,.08),CFrame.new(0,2.16,.59),C(133,232,198),Enum.Material.Neon)
 local nameplate=Instance.new("BillboardGui");nameplate.Name="BotName";nameplate.Size=UDim2.fromOffset(100,23);nameplate.StudsOffset=Vector3.new(0,2.45,0);nameplate.AlwaysOnTop=false;nameplate.MaxDistance=52;nameplate.Adornee=body;nameplate.Parent=body
 local text=Instance.new("TextLabel");text.Size=UDim2.fromScale(1,1);text.BackgroundColor3=C(14,35,48);text.BackgroundTransparency=.2;text.Text=name;text.TextColor3=C(231,248,243);text.TextSize=12;text.Font=Enum.Font.GothamBold;text.Parent=nameplate;local round=Instance.new("UICorner");round.CornerRadius=UDim.new(0,6);round.Parent=text
 return m
end
function F.new(interior)
 local self={root=Instance.new("Folder"),scenery={},bots={},tags={},zone=0,lastFrame=0,reduced=false}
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
 for i=1,12 do local m=fish(self.root,"Reef fish",.45+i%3*.14,C(65+i%4*16,174,186));group(self,m,1,Vector3.new(-30+i*5,6+i%5*2,-34-i%3*3),"fish",i) end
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
 self.needle=interior:FindFirstChild("PressureNeedle",true)
 self.sea=interior:FindFirstChild("Distant sea",true)
 return self
end
function F.update(self,s)
 local depth=s.depth or 100
 self.zone=depth>=600 and 4 or depth>=400 and 3 or depth>=200 and 2 or 1
 self.depth=depth
 self.phase=s.phase
 for _,item in ipairs(self.scenery) do
  local visible=item.zone==self.zone or item.zone==3 and self.zone==4
  if item.visible~=visible then item.visible=visible;for _,v in ipairs(item.parts) do v.p.Transparency=visible and v.alpha or 1 end end
 end
 if self.sea then local colors={C(17,103,134),C(15,68,108),C(16,42,79),C(9,24,51)};self.sea.Color=colors[self.zone] end
 local active={}
 local roster={}
 for _,p in ipairs(s.players) do if p.bot and (p.status=="aboard" or s.phase=="lobby" and p.status=="ready") then table.insert(roster,p)end end
 table.sort(roster,function(a,b)return a.id<b.id end)
 for i=1,math.min(8,#roster) do
  local p=roster[i];active[p.id]=true
  if not self.bots[p.id] then self.bots[p.id]={model=diver(self.root,p.id,p.name,i),index=i}end
  self.bots[p.id].index=i
 end
 for id,b in pairs(self.bots) do if not active[id] then b.model:Destroy();self.bots[id]=nil end end
 -- Crew badges reveal only resolved public status; actual Roblox avatars retain their controls.
 local statuses={};for _,p in ipairs(s.players) do if not p.bot then statuses[p.id]=p.status end end
 self.statuses=statuses
 self:refreshTags()
end
function F:refreshTags()
 local localPlayer=Players.LocalPlayer
 for _,p in ipairs(Players:GetPlayers()) do
  local id=tostring(p.UserId);local head=p.Character and p.Character:FindFirstChild("Head")
  local existing=self.tags[id]
  if existing and (not existing.gui.Parent or existing.head~=head) then existing.gui:Destroy();self.tags[id]=nil;existing=nil end
  local status=self.statuses and self.statuses[id]
  if head and status and p~=localPlayer then
   if not existing then
    local g=Instance.new("BillboardGui");g.Name="CrewStatus";g.Size=UDim2.fromOffset(86,20);g.StudsOffset=Vector3.new(0,2.6,0);g.AlwaysOnTop=false;g.MaxDistance=48;g.Adornee=head;g.Parent=head
    local l=Instance.new("TextLabel");l.Size=UDim2.fromScale(1,1);l.BackgroundTransparency=.14;l.Font=Enum.Font.GothamBold;l.TextSize=11;l.TextColor3=C(240,251,249);l.Parent=g;local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,5);c.Parent=l
    existing={gui=g,head=head,label=l};self.tags[id]=existing
   end
   existing.label.Text=status=="aboard" and "ABOARD" or status=="escaped" and "SAFE" or status=="lost" and "LOST" or "CREW"
   existing.label.BackgroundColor3=status=="escaped" and C(32,112,92) or status=="lost" and C(114,55,54) or C(28,70,91)
  end
 end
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
  elseif o.kind=="wreck" then p+=Vector3.new(0,math.clamp((depth-200)*.018,0,3),0)
  elseif o.kind=="mote" then p+=Vector3.new(math.sin(clock+o.index)*.65,math.sin(clock*.6+o.index)*.8,0) end
  o.m:PivotTo(CFrame.new(p)*(o.kind=="kelp" and CFrame.Angles(0,0,math.sin(clock*.75+o.index)*.07) or CFrame.new()))
 end end
 for _,b in pairs(self.bots) do
  local i=b.index;local x=(i-4.5)*3.25;local z=-8+math.sin(i*1.9)*1.7
  b.model:PivotTo(CFrame.new(x,2+math.sin(clock*2+i)*.1,z)*CFrame.Angles(0,math.sin(clock*.7+i)*.09,0))
 end
 if self.needle then
  local center=self.needle:GetAttribute("DialCenter")
  if center then local a=math.rad(210-math.clamp((depth-100)/700,0,1)*240);local dir=Vector3.new(math.cos(a),math.sin(a),0);self.needle.CFrame=CFrame.lookAt(center+dir*.825,center+dir*1.65)*CFrame.Angles(0,math.pi/2,0) end
 end
 if not self.tagAt or t-self.tagAt>.6 then self.tagAt=t;self:refreshTags() end
end
return F
