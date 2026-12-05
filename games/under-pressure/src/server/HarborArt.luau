-- A handcrafted, sunny harbor: actual shoreline, three individual submarine
-- piers, distinct activity buildings and a spacious pedestrian promenade.
local RS=game:GetService("ReplicatedStorage")
local Layout=require(RS:WaitForChild("Shared"):WaitForChild("HarborLayout"))
local ShipCatalog=require(RS.Shared:WaitForChild("ShipCatalog"))
local ShipArt=require(RS.Shared:WaitForChild("ShipArt"))
local H={}
local C=Color3.fromRGB;local O=Vector3.new(0,0,Layout.originZ)
local navy=C(27,66,82);local teal=C(52,129,137);local cream=C(255,234,189);local sand=C(226,190,140)
local wood=C(170,119,86);local coral=C(223,105,97);local mint=C(104,188,158);local gold=C(237,183,87)
local function part(root,name,x,y,z,a,b,c,col,solid,shape,mat,alpha)
 local p=Instance.new("Part");p.Name=name;p.Size=Vector3.new(a,b,c);p.CFrame=CFrame.new(O+Vector3.new(x,y,z));p.Anchored=true;p.Shape=shape or Enum.PartType.Block;p.Material=mat or Enum.Material.SmoothPlastic;p.Color=col;p.CanCollide=solid==true;p.CanTouch=false;p.CanQuery=solid==true;p.CastShadow=solid==true;p.Transparency=alpha or 0;p.Parent=root;return p
end
local function orb(root,n,x,y,z,a,b,c,col,mat,alpha)return part(root,n,x,y,z,a,b,c,col,false,Enum.PartType.Ball,mat,alpha)end
local function box(root,n,x,y,z,a,b,c,col,solid,mat,alpha)return part(root,n,x,y,z,a,b,c,col,solid,nil,mat,alpha)end
local function cylinder(root,n,x,y,z,height,diam,col,solid,mat)
 local p=part(root,n,x,y,z,height,diam,diam,col,solid,Enum.PartType.Cylinder,mat);p.CFrame*=CFrame.Angles(0,0,math.pi/2);return p
end
local function beam(root,n,a,b,r,col,mat,solid)
 local d=b-a;local mid=(a+b)/2;local p=part(root,n,mid.X,mid.Y,mid.Z,d.Magnitude,r,r,col,solid,Enum.PartType.Cylinder,mat);p.CFrame=CFrame.lookAt(O+mid,O+b)*CFrame.Angles(0,math.pi/2,0);return p
end
local function sign(root,name,x,y,z,w,h,sub,color,headingColor)
 local p=box(root,name.." frame",x,y,z,w+.55,h+.55,.62,wood,false)
 local board=box(root,name.." board",x,y,z+.35,w,h,.22,color or navy,false)
 local surf=Instance.new("SurfaceGui");surf.Face=Enum.NormalId.Back;surf.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;surf.PixelsPerStud=38;surf.LightInfluence=0;surf.Parent=board
 local title=Instance.new("TextLabel");title.Size=UDim2.fromScale(.96,.57);title.Position=UDim2.fromScale(.02,0);title.BackgroundTransparency=1;title.Font=Enum.Font.GothamBlack;title.TextScaled=true;title.TextColor3=headingColor or cream;title.Text=name;title.Parent=surf
 local d=Instance.new("TextLabel");d.Position=UDim2.fromScale(.035,.57);d.Size=UDim2.fromScale(.93,.38);d.BackgroundTransparency=1;d.Font=Enum.Font.GothamBold;d.TextScaled=true;d.TextColor3=C(225,244,223);d.Text=sub;d.Parent=surf
 return d,board
end
local function floorMark(root,text,x,z,w,h,col)
 local p=box(root,"Deck direction • "..text,x,.61,z,w,.035,h,col,false)
 local surf=Instance.new("SurfaceGui");surf.Face=Enum.NormalId.Top;surf.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;surf.PixelsPerStud=38;surf.LightInfluence=0;surf.Parent=p
 local l=Instance.new("TextLabel");l.Size=UDim2.fromScale(1,1);l.BackgroundTransparency=1;l.Text=text;l.TextColor3=navy;l.Font=Enum.Font.GothamBlack;l.TextScaled=true;l.Parent=surf
end
local function prompt(parent,label,action,cb,distance)
 local p=Instance.new("ProximityPrompt");p.Name="HarborPrompt";p.ActionText=action;p.ObjectText=label;p.MaxActivationDistance=distance or 11;p.HoldDuration=.14;p.RequiresLineOfSight=false;p.Exclusivity=Enum.ProximityPromptExclusivity.OnePerButton;p.Parent=parent
 p.Triggered:Connect(function(player)
  local r=player.Character and player.Character:FindFirstChild("HumanoidRootPart");local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
  if p.Enabled and r and hum and hum.Health>0 and (r.Position-parent.Position).Magnitude<=p.MaxActivationDistance+3 then cb(player)end
 end);return p
end
local function lantern(root,x,y,z,accent)
 cylinder(root,"Lantern post",x,y/2,z,y,.7,navy,true);orb(root,"Lantern cap",x,y+.65,z,1.65,.52,1.65,accent or navy)
 orb(root,"Warm globe",x,y-.03,z,1.30,1.18,1.30,C(255,224,150),Enum.Material.Neon);cylinder(root,"Lantern base",x,.79,z,.42,1.5,wood,true)
end
local function lifeRing(root,x,y,z,scale)
 local r=scale or 1;for j=0,11 do local a=j*math.pi/6;orb(root,"Life ring",x+math.cos(a)*r,y+math.sin(a)*r,z,.60*r,.60*r,.40*r,j%3==0 and coral or cream)end
end
local function seat(root,x,z,col,angle)
 local s=Instance.new("Seat");s.Name="Harbor bench seat";s.Size=Vector3.new(4.2,.65,2.1);s.CFrame=CFrame.new(O+Vector3.new(x,1.85,z))*CFrame.Angles(0,angle or 0,0);s.Anchored=true;s.Color=col;s.Material=Enum.Material.WoodPlanks;s.Parent=root
 box(root,"Bench legs",x,1.1,z,3.6,1.0,1.6,wood,true)
end
local function planter(root,x,z,col)
 cylinder(root,"Terracotta planter",x,.94,z,1.1,2.65,C(188,122,93),true)
 orb(root,"Green leaves",x,2.12,z,2.45,2.3,2.45,mint)
 for i=1,4 do local a=i*math.pi/2;orb(root,"Flower",x+math.cos(a)*.72,2.83+(i%2)*.19,z+math.sin(a)*.72,.65,.57,.65,col)end
end
local function motion(p,kind,index)
 p:SetAttribute("HarborMotion",kind);p:SetAttribute("MotionIndex",index or 1);return p
end
function H.build(activate,board)
 local root=Instance.new("Model");root.Name="DeepTroubleHarbor";root.Parent=workspace;local self={model=root,bays={},boards={}}
 -- The ocean is visibly beyond the quay. Decorative props never obstruct paths.
 box(root,"Turquoise sea",0,-1.35,0,350,.65,300,C(55,162,187),false,Enum.Material.SmoothPlastic)
 box(root,"Shallow water",0,-.94,-17,136,.10,49,C(101,200,199),false)
 box(root,"Stone quay",0,-.55,18.5,124,2,67,C(113,155,153),true)
 box(root,"Boardwalk",0,.35,18.5,120,.45,67,sand,true,Enum.Material.WoodPlanks)
 for x=-59,59,4 do box(root,"Plank seam",x,.583,18.5,.065,.012,66,C(190,150,105),false)end
 for _,x in ipairs({-60,60})do
  local center,length,first=x==60 and 26 or 18.5,x==60 and 52 or 67,x==60 and 4 or -12
  box(root,"Side guardrail",x,2.45,center,.45,.7,length,cream,true);box(root,"Low side rail",x,1.45,center,.40,.35,length,wood,true)
  for z=first,49,8 do box(root,"Quay post",x,1.65,z,.9,2.3,.9,navy,true);orb(root,"Bollard cap",x,2.91,z,1.3,.48,1.3,cream)end
  box(root,"Safe edge",x+math.sign(x)*.7,11,center,.6,22,length,navy,true,nil,1)
 end
 box(root,"Mega pier foundation",77.5,-.55,-7.5,35,2,15,C(113,155,153),true);box(root,"Mega pier approach",77.5,.35,-7.5,35,.45,15,sand,true,Enum.Material.WoodPlanks)
 box(root,"Mega rear rail",77.5,2.4,0,35,.65,.5,cream,true);box(root,"Mega far rail",95,2.4,-7.5,.45,.65,15,cream,true)
 floorMark(root,"MEGA DIVE  →",51,-7,14,2.4,C(248,207,123));floorMark(root,"MEGA MARINER",79,-8,17,2.3,C(248,207,123))
 box(root,"Club annex quay",0,-.55,67.5,124,2,31,C(113,155,153),true);box(root,"Club annex deck",0,.35,67.5,120,.45,31,sand,true,nil,Enum.Material.WoodPlanks)
 for _,x in ipairs({-60,60})do box(root,"Annex side rail",x,2.45,67.5,.45,.7,31,cream,true);box(root,"Annex boundary",x+math.sign(x)*.7,11,67.5,.6,22,31,navy,true,nil,1)end
 box(root,"Back rail",0,2.35,83,120,.65,.48,cream,true);box(root,"Back boundary",0,11,83.7,122,22,.5,navy,true,nil,1)
 for _,span in ipairs({{-60,-53},{-27,-13},{13,27},{53,60}})do
  local x=(span[1]+span[2])/2;local w=span[2]-span[1]
  box(root,"Quay rail",x,2.4,-15,w,.7,.48,cream,true);box(root,"Quay rail lower",x,1.35,-15,w,.36,.44,navy,true)
 end
 -- Landmark lighthouse, rocky islands, buoy markers, and low-cost local motion.
 for _,v in ipairs({{-75,-9,10,5,13},{-68,17,8,4,10},{71,-5,9,5,13},{80,13,13,5,12},{-82,-70,25,12,17},{69,-84,29,14,21}})do
  orb(root,"Coastal rock",v[1],.4,v[2],v[3],v[4],v[5],C(114,162,151));orb(root,"Sea grass",v[1],v[4]*.45,v[2],v[3]*.81,1.6,v[5]*.8,C(131,192,147))
 end
 cylinder(root,"Lighthouse foundation",-72,2.1,-10,4.2,10,C(119,151,153),false)
 for i=0,5 do cylinder(root,"Lighthouse stripe",-72,4.5+i*2.4,-10,2.45,7.6-i*.32,i%2==0 and cream or coral,false)end
 cylinder(root,"Lighthouse balcony",-72,17.5,-10,.75,9.3,navy,false)
 cylinder(root,"Glass lantern",-72,19.1,-10,2.7,5.9,C(250,215,125),false,Enum.Material.Neon)
 orb(root,"Lighthouse roof",-72,21.1,-10,7.0,3.1,7.0,coral)
 orb(root,"Lighthouse finial",-72,22.9,-10,.85,1,.85,gold)
 for i=1,9 do local x=-82+(i-1)*20;local z=-48-math.sin(i)*9
  motion(orb(root,"Bobbing buoy",x,-.3,z,2.3,2.7,2.3,i%2==0 and coral or cream),"buoy",i)
  motion(orb(root,"Foam ripple",x+3,-.97,z+5,7,.045,1.25,C(173,226,220),nil,.25),"ripple",i)
 end
 for i=1,6 do local x=-66+i*19;local z=-52-(i%3)*9;local y=12+(i%2)*3
  local bird=orb(root,"Gull silhouette",x,y,z,3.7,.25,.72,cream);motion(bird,"gull",i)
 end
 local spawn=Instance.new("SpawnLocation");spawn.Name="HarborSpawn";spawn.Size=Vector3.new(12,.22,9);spawn.Position=O+Vector3.new(0,.70,38);spawn.Anchored=true;spawn.Neutral=true;spawn.Duration=0;spawn.Transparency=.68;spawn.Color=mint;spawn.Parent=root;self.spawn=spawn
 floorMark(root,"WELCOME ABOARD",0,44,19,3.0,cream)
 floorMark(root,"DEPARTURE DOCKS  ↑",0,9,24,3.2,C(237,213,161))
 floorMark(root,"← LOCKER & SCHOOL",-28,8,20,2.65,C(246,218,177));floorMark(root,"CREW & WORKSHOP →",28,8,20,2.65,C(246,218,177))
 -- Port arch and departure board: view all ships from the central promenade.
 for _,x in ipairs({-19,19})do cylinder(root,"Arch pillar",x,5.5,-1,10,1.8,navy,true);orb(root,"Arch finial",x,10.7,-1,2.5,2.5,2.5,gold)end
 sign(root,"DIVE CLUB HARBOR",0,11.6,-1,36,4.2,"SIX DIVES • ONE CREW • A LOT OF TROUBLE",navy)
 for i,key in ipairs(Layout.order)do local d=sign(root,({"KELP CRUISER","CORAL COMET","LITTLE DIPPER","MEGA MARINER"})[i],(i-2.5)*11.7,7.8,-.5,10.7,2.7,"READY",navy);self.boards[key]=d end
 -- Distinct stalls rather than identical menu booths. Warm wood frames and props.
 local function kiosk(key,name,desc,x,z,col,roof)
  box(root,name.." foundation",x,.84,z,16,.52,10.8,wood,true)
  box(root,name.." rear",x,4.85,z-4.8,13,7.4,.75,col,true)
  for _,dx in ipairs({-6.2,6.2})do box(root,"Wall end",x+dx,4.7,z-3.4,.65,7.0,3.2,col,true);box(root,"Rounded pillar",x+dx,4.9,z+1.2,.78,8.0,.78,cream,true)end
  box(root,"Serving counter",x,2.12,z-2.1,12,2.1,3.0,col,true);box(root,"Counter ledge",x,3.26,z-2.1,12.8,.32,3.65,cream,false)
  for i=-3,3 do local slab=box(root,"Fabric awning",x+i*1.93,8.83,z-.8,1.94,.48,6.7,i%2==0 and roof or cream,false,Enum.Material.Fabric);slab.CFrame*=CFrame.Angles(math.rad(-8),0,0)end
  sign(root,name,x,7.15,z-3.9,12.0,2.45,desc,navy)
  local pad=box(root,name.." entrance",x,1.16,z+3.2,8,.06,3.1,cream,false)
  local p=prompt(pad,name,"Visit",function(player)activate(player,key)end);p:SetAttribute("StationId",key)
  for _,dx in ipairs({-5,5})do orb(root,"Warm counter light",x+dx,4.05,z-1.4,.75,.82,.75,C(255,223,150),Enum.Material.Neon)end
  if key=="look" then
   for j=-1,1 do
    orb(root,"Display dive helmet",x+j*2.6,4.0,z-2.15,1.5,1.4,1.36,({gold,mint,coral})[j+2]);orb(root,"Helmet faceplate",x+j*2.6,4.05,z-1.43,1.06,.81,.22,C(132,212,218))
   end
  elseif key=="career" then
   for j=-1,1 do
    cylinder(root,"Trophy foot",x+j*2.3,3.55,z-2,.20,.9,navy,false)
    cylinder(root,"Trophy stem",x+j*2.3,3.9,z-2,.56,.33,gold,false);orb(root,"Trophy cup",x+j*2.3,4.46+math.abs(j)*-.2,z-2,1.40,1.35,1.2,gold)
   end
  elseif key=="crew" then
   box(root,"Radio base",x-2.2,3.9,z-2.1,2.8,1.15,1.55,navy,false);box(root,"Radio dial",x-2.2,3.95,z-1.28,1.86,.58,.16,mint,false)
   beam(root,"Radio antenna",Vector3.new(x-3,4.5,z-2),Vector3.new(x-3,5.75,z-2),.13,cream)
   lifeRing(root,x+3,4.24,z-1.9,.66)
  elseif key=="lesson" then
   for j=1,3 do box(root,"Practice books",x-2.7,3.35+j*.24,z-2.05,2.5-j*.16,.23,1.6,({coral,mint,gold})[j],false)end
   orb(root,"Training depth globe",x+2.5,4.17,z-2.1,2.0,1.7,1.65,C(97,172,195));cylinder(root,"Globe stand",x+2.5,3.54,z-2.1,.43,.65,navy,false)
  elseif key=="settings" then
   for j=-1,1 do cylinder(root,"Workshop dial",x+j*1.65,3.73,z-2,.45,.85,gold,false)end
   box(root,"Tool case",x+3.9,3.9,z-2.1,2.1,1.0,1.4,navy,false)
  elseif key=="social" then
   for j=-1,1 do cylinder(root,"Cocoa mug",x+j*1.8,3.7,z-1.9,.65,.65,({cream,coral,mint})[j+2],false);orb(root,"Cocoa foam",x+j*1.8,4.04,z-1.9,.6,.14,.6,cream)end
  end
 end
 kiosk("look","DIVER LOCKER","ANIMALS • SUITS • PODS",-39,18,C(188,100,117),coral)
 kiosk("career","CAPTAIN'S LOG","CAREER • RIVALS • AWARDS",0,18,C(64,136,157),C(85,156,186))
 kiosk("crew","CREW OFFICE","FRIENDS • PRIVATE PARTIES",39,18,C(74,155,131),mint)
 kiosk("lesson","DIVE SCHOOL","LEARN YOUR FIRST DIVE",-39,39,C(109,125,176),C(137,148,202))
 kiosk("settings","WORKSHOP","SOUND • MOTION • AVATARS",39,39,C(176,126,75),gold)
 -- A small cafe on the east-west promenade, with open seating and a photo spot.
 kiosk("social","BUBBLE CAFE","CHAT • WAVE • MEET THE CREW",0,38,C(183,116,97),C(232,157,118))
 -- Keep spawn in front of the central plaza rather than inside the cafe counter.
 spawn.Position=O+Vector3.new(0,.70,29.2)
 floorMark(root,"MEET THE CREW",0,27,17,2.0,cream)
 for _,x in ipairs({-20,20})do
  planter(root,x,16,coral);planter(root,x,45,gold);lantern(root,x,7.5,36,coral)
  seat(root,x,30,C(204,147,99),0);seat(root,x,33,C(204,147,99),math.pi)
  cylinder(root,"Cafe table",x,1.82,31.5,2.2,.7,navy,true);cylinder(root,"Cafe table top",x,3.0,31.5,.28,3.2,cream,true)
 end
 local photoX=22;box(root,"Postcard deck",photoX,.72,47,12,.24,7,C(227,182,134),true)
 for _,dx in ipairs({-5.4,5.4})do box(root,"Postcard pole",photoX+dx,4.15,50,.68,7.0,.68,navy,true);orb(root,"Photo float",photoX+dx,7.8,50,1.2,1.2,1.2,mint)end
 sign(root,"WISH YOU WERE HERE",photoX,7.0,50,10.1,1.9,"POSTCARD SPOT",teal)
 lifeRing(root,photoX,4.45,50,.9)
 for i=1,7 do local x=-45+(i-1)*15;local y=13+math.sin(i)*1.2
  local flag=box(root,"Pennant",x,y,6,2.0,1.5,.10,i%2==0 and coral or mint,false,Enum.Material.Fabric);motion(flag,"flag",i)
  if i<7 then beam(root,"Bunting rope",Vector3.new(x,y+.6,6),Vector3.new(x+15,13+math.sin(i+1)*1.2+.6,6),.085,wood)end
 end
 local ships={{key="kelp",name="KELP CRUISER",color=C(72,164,149),stripe=C(188,227,195),label="PUBLIC"},{key="coral",name="CORAL COMET",color=coral,stripe=C(248,188,138),label="PUBLIC"},{key="practice",name="LITTLE DIPPER",color=gold,stripe=C(253,224,150),label="SOLO PRACTICE"},{key="mega",name="MEGA MARINER",color=C(117,109,189),stripe=gold,label="WEEKEND 12+"}}
 for i,v in ipairs(ships)do
  local b=Layout.bays[v.key];local x,z=b.x,-35
  box(root,"Pier foundation",x,.43,-21,24,.68,20,navy,true)
  box(root,"Pier timber",x,.92,-21,24,.38,20,wood,true,Enum.Material.WoodPlanks)
  for _,dx in ipairs({-11.8,11.8})do
   for zz=-28,-12,5 do cylinder(root,"Pier post",x+dx,1.64,zz,2.45,.85,navy,true);orb(root,"Pier cap",x+dx,2.94,zz,1.3,.52,1.3,cream)end
   box(root,"Pier handrail",x+dx,2.24,-21,.42,.55,19,cream,true)
  end
  floorMark(root,"BERTH 0"..i,x,-8,13,2.3,v.stripe)
  local hull=Instance.new("Model");hull.Name="Submarine "..v.key;hull.Parent=root
  local pivot=box(hull,"Hull pivot",x,4.8,z,.1,.1,.1,navy,false,nil,1);hull.PrimaryPart=pivot
  orb(hull,"Sculpted hull",x,5.3,z,27,10.4,16.8,v.color)
  orb(hull,"Ivory belly",x,3.44,z,24.4,5.3,14.4,cream)
  orb(hull,"Keel shadow",x,2.25,z,22.5,2.5,12.4,navy)
  orb(hull,"Color stripe",x,5.9,z,25.7,1.0,16.92,v.stripe)
  orb(hull,"Rounded conning tower",x,10.2,z-.4,9.3,8.4,8.2,v.color)
  orb(hull,"Tower brim",x,13.28,z-.4,10.3,1.03,9.0,cream)
  cylinder(hull,"Periscope",x,15.2,z-.4,4,.80,navy,false)
  orb(hull,"Periscope head",x,17.15,z+.45,1.45,1.13,2.8,cream)
  orb(hull,"Periscope glass",x,17.15,z+1.88,.82,.79,.13,C(110,206,217))
  for dx=-8,8,8 do
   orb(hull,"Porthole gasket",x+dx,6.25,z+7.55,5.04,5.04,1.03,navy)
   orb(hull,"Porthole brass rim",x+dx,6.25,z+8.05,4.55,4.55,.73,cream)
   orb(hull,"Porthole glass",x+dx,6.25,z+8.48,3.64,3.64,.40,C(88,181,205),Enum.Material.Glass)
   orb(hull,"Glass reflection",x+dx-.60,7.10,z+8.74,1.04,1.46,.12,C(219,246,236))
   for j=0,7 do local a=j*math.pi/4;orb(hull,"Porthole rivet",x+dx+math.cos(a)*2.1,6.25+math.sin(a)*2.1,z+8.44,.24,.24,.14,gold)end
  end
  orb(hull,"Nose cap",x-13,5.2,z,4.7,7.4,12.0,v.color);orb(hull,"Tail hub",x+13.5,4.8,z,3.3,3.3,3.3,navy)
  for _,dy in ipairs({-1,1})do orb(hull,"Propeller fin",x+15,4.8+dy*2.5,z,.63,4.45,2.65,gold)end
  lifeRing(hull,x+10.7,4.4,z+7.65,.74)
  -- Only the decorative hull bobs; boarding deck, collisions and prompts are fixed.
  hull:SetAttribute("HarborMotion","sub");hull:SetAttribute("MotionIndex",i)
  box(root,"Hull stop",x,5,z-4,24,8,10,navy,true,nil,1)
  box(root,"Boarding ramp",x,1.36,-26,10,1.04,6.5,cream,true)
  local pad=box(root,"Boarding hatch",x,1.94,-25,8,.30,3.3,v.color,true)
  local strip=box(root,"Berth light",x,1.13,-17.4,18,.12,1.15,v.color,false,Enum.Material.Neon)
  local status=sign(root,v.name,x,15.6,z+6.2,27,3.85,"READY TO BOARD",navy)
  local p=prompt(pad,v.name,"Board submarine",function(player)board(player,v.key)end,11);p:SetAttribute("BayId",v.key)
  self.bays[v.key]={status=status,prompt=p,pad=pad,light=strip,label=v.label,color=v.color}
  for _,dx in ipairs({-8.4,8.4})do
   cylinder(root,"Safety bollard",x+dx,1.97,-16.2,2.2,1.0,navy,true);orb(root,"Pier lantern",x+dx,3.2,-16.2,1.5,.86,1.5,C(255,225,151),Enum.Material.Neon)
  end
 end
 sign(root,"SHELL HUNT",-51,4.8,2,7.2,2.05,"FIND FIVE LITTLE SHELLS",teal)
 for i,v in ipairs(Layout.shells)do
  local y=v.id=="pier" and 1.53 or 1.05
  local shell=orb(root,"Harbor shell "..v.id,v.x,y,v.z,1.12,.78,.75,({coral,cream,gold,C(166,144,203),mint})[i])
  for j=-1,1 do orb(root,"Shell ridge",v.x+j*.23,y+.22,v.z+.22,.18,.46,.45,cream)end
  local p=prompt(shell,"Little shell","Collect",function(player)activate(player,"shell:"..v.id)end,7);p:SetAttribute("ShellId",v.id)
 end
 -- Harbor club extension: distinct real station buildings and recreation.
 sign(root,"THE DIVE CLUB",0,11,54,32,3.6,"TROPHIES • JOURNAL • SHOWROOM • PLAY",navy)
 for _,x in ipairs({-17,17})do cylinder(root,"Club arch",x,5.5,54,10,1.2,navy,true);orb(root,"Club arch lamp",x,10.8,54,1.8,1.8,1.8,gold,Enum.Material.Neon)end
 -- The annex is approached through the gaps between original kiosks.
 kiosk("trophy","TROPHY HALL","YOUR AWARDS AND RECORDS",-42,70,C(183,133,64),gold)
 kiosk("journal","COLLECTOR'S JOURNAL","DAILY • WEEKLY • DISCOVERIES",-14,70,C(79,143,155),mint)
 kiosk("showroom","SUBMARINE SHOWROOM","SELECT YOUR PAINT",14,70,C(105,132,177),C(142,168,210))
 kiosk("boards","RECORD BOARD","DAILY & WEEKLY RANKINGS",42,70,C(67,146,130),mint)
 -- Two lightweight sign-and-prompt stations on the outer promenade.
 local function station(key,title,desc,x,z,col)
  local _,board=sign(root,title,x,5.45,z,12,2.65,desc,col);for _,dx in ipairs({-5.7,5.7})do cylinder(root,title.." support",x+dx,2.4,z,4.2,.45,wood,true)end
  local pad=box(root,title.." entrance",x,.63,z+2.0,9,.06,2.9,cream,false);local pr=prompt(pad,title,"Visit",function(player)activate(player,key)end,7);pr:SetAttribute("StationId",key)
 end
 station("events","WEEKEND DIVE CUP","FREE TO ENTER • GLOBAL RANKINGS",-24,7,teal)
 station("patron","HARBOR PATRON","OPTIONAL COSMETIC PAINT",52,44,C(105,92,146))
 for i,key in ipairs(ShipCatalog.order)do
  local m=ShipArt.create(root,ShipCatalog.catalog[key]);m.Name="Showroom miniature "..key;m:ScaleTo(.30);m:PivotTo(CFrame.new(O+Vector3.new(14+(i-2.5)*2.75,4.10,68.2)))
 end
 for i=1,4 do
  local x=-42+(i-2.5)*2.6;cylinder(root,"Trophy pedestal",x,3.52,68.1,.43,1.14,wood,false);orb(root,"Trophy display",x,4.35,68.1,1.26,1.3,1.05,gold)
  local lab=sign(root,({"WINS","DEPTH","SOLO","BEST"})[i],x,5.3,68.5,2.4,1.0,"YOUR RECORD",teal);lab:SetAttribute("PersonalTrophy",({"wins","deepest","solos","best"})[i])
 end
 -- Aquarium wall and little hand-built fish; feeding is a personal activity.
 local tankX,tankZ=-44,55.5
 box(root,"Aquarium base",tankX,1.15,tankZ,13,1.3,5.8,navy,true)
 box(root,"Aquarium glass",tankX,4.0,tankZ,12,4.6,5.2,C(122,211,214),false,Enum.Material.Glass,.53)
 box(root,"Aquarium top",tankX,6.35,tankZ,13,.50,5.8,cream,false)
 for i=1,6 do local x=tankX-4.7+i*1.55;local y=2.4+i%3*.85;local fish=orb(root,"Aquarium fish",x,y,tankZ,1.12,.60,.43,({coral,gold,mint})[i%3+1]);motion(fish,"tankfish",i);orb(root,"Aquarium coral",x,2.1,tankZ-.6,.65,1.1,.75,i%2==0 and coral or mint)end
 sign(root,"AQUARIUM",tankX,7.4,tankZ,10,1.5,"FEED THE FISH",teal)
 local ap=box(root,"Aquarium activity",tankX,.64,tankZ+3.7,6,.06,2,cream,false);prompt(ap,"Aquarium","Feed fish",function(p)activate(p,"activity:aquarium")end,7)
 -- Sand playcourt. A server-owned ball is bounded and returned after rolling away.
 local courtX,courtZ=44,55.5
 box(root,"Play court",courtX,.60,courtZ,18,.10,10,C(247,218,161),false)
 for _,dx in ipairs({-9,9})do box(root,"Court side",courtX+dx,1.65,courtZ,.45,2,10,cream,true)end
 for _,dz in ipairs({-5,5})do box(root,"Court end",courtX,1.65,courtZ+dz,18,2,.45,cream,true)end
 local ball=orb(root,"Beach ball",courtX,1.7,courtZ,2.1,2.1,2.1,coral);ball.Anchored=false;ball.CanCollide=true;ball.CanQuery=true;ball.CanTouch=true;pcall(function()ball:SetNetworkOwner(nil)end);self.ball=ball;self.ballOrigin=ball.Position
 prompt(ball,"Beach ball","Bounce",function(p)activate(p,"activity:ball")end,7)
 -- A short physical hop course with ordered personal checkpoints.
 local cx,cz=0,57.8;self.hops={}
 for i=1,4 do local x=cx+(i-2.5)*3.2;local y=.9+(i%2)*.75;local a=box(root,"Hop course "..i,x,y,cz,2.7,.65,3.1,({mint,coral,gold,C(153,163,208)})[i],true);self.hops[i]=a;prompt(a,"Hop checkpoint "..i,"Touch checkpoint",function(p)activate(p,"activity:hop:"..i)end,4)end
 sign(root,"HOP COURSE",0,5.3,61,10,1.8,"CHECKPOINTS 1 → 4",teal)
 -- A safe springboard into a shallow splash pad, never into the open sea.
 box(root,"Splash pool",24,.62,54,9,.12,7,C(85,191,205),false)
 box(root,"Springboard support",24,1.7,58,1.4,2.2,1.4,wood,true)
 box(root,"Springboard step",24,1.08,60,3.5,1.0,2.4,wood,true);box(root,"Springboard upper step",24,1.88,58.8,3.0,1.1,1.8,cream,true)
 local spring=box(root,"Springboard",24,2.9,56.7,2.4,.34,4.5,mint,true);self.spring=spring
 prompt(spring,"Splash board","Jump!",function(p)activate(p,"activity:splash")end,5)
 sign(root,"SPLASH!",24,5.4,59.2,7,1.6,"JUMP INTO THE POOL",teal)
 for _,x in ipairs({-29,29})do lantern(root,x,7.4,78,gold);planter(root,x,80,coral)end
 -- Personal frontage: roof vents, carved cornices, window displays and welcoming planters.
 for _,v in ipairs({{-39,18,coral},{0,18,teal},{39,18,mint},{-39,39,C(134,150,198)},{0,38,coral},{39,39,gold},{-42,70,gold},{-14,70,mint},{14,70,C(134,150,198)},{42,70,teal}})do
  local x,z,col=v[1],v[2],v[3]
  box(root,"Carved cornice",x,8.58,z-4.2,13.5,.55,.70,cream,false)
  box(root,"Roof ridge",x,9.31,z-3.7,13.1,.34,.55,col,false)
  for _,dx in ipairs({-5.0,5.0})do
   box(root,"Inset side window",x+dx,5.15,z-4.65,1.50,2.3,.16,navy,false)
   box(root,"Window glass",x+dx,5.15,z-4.52,1.20,1.98,.09,C(159,223,218),false)
   box(root,"Window muntin",x+dx,5.15,z-4.44,.10,2.0,.08,cream,false)
   orb(root,"Porch sconce",x+dx,6.55,z-3.9,.52,.72,.52,gold,Enum.Material.Neon)
  end
 end
 -- Front-facing welcome sign and a modest homecoming stage. The server only
 -- fills it from a returning player's verified saved first-place record.
 self.champion=sign(root,"HARBOR CHAMPION",24,8.15,6,16,2.4,"Awaiting the next crew",navy,gold)
 box(root,"Homecoming stage",24,.83,8.5,10,.55,4.8,wood,true)
 for _,dx in ipairs({-4.2,4.2})do cylinder(root,"Celebration post",24+dx,3.4,6.5,5.7,.5,navy,true);orb(root,"Celebration globe",24+dx,6.3,6.5,.95,.95,.95,gold,Enum.Material.Neon)end
 root:SetAttribute("ArtReady",true);return self
end
function H.update(self,summary,now)
 local ball=self.ball;if ball and ((ball.Position-self.ballOrigin).Magnitude>13 or ball.Position.Y<.35)then ball.AssemblyLinearVelocity=Vector3.zero;ball.AssemblyAngularVelocity=Vector3.zero;ball.Position=self.ballOrigin end
 for _,b in ipairs(summary)do local a=self.bays[b.id];if a then
  local status=b.open==false and (b.capacity<b.min and "12+ SERVER NEEDED" or "WEEKEND CUP ONLY") or b.launching and "DEPARTING..." or b.due and ("SAILS IN "..math.max(0,math.ceil(b.due-now)).."s") or b.mode=="practice" and "SOLO + 7 BOTS" or ("NEED "..math.max(0,b.min-b.count).." MORE")
  local text=b.count.."/"..b.capacity.."  •  "..status
  if a.status.Text~=a.label.." | "..text then a.status.Text=a.label.." | "..text end
  if self.boards[b.id].Text~=text then self.boards[b.id].Text=text end
  a.prompt.Enabled=not b.launching and b.open~=false and b.count<b.capacity or not b.launching and b.open~=false and b.count>0;local c=b.launching and gold or b.due and C(123,230,155) or a.color
  if a.light.Color~=c then a.light.Color=c end
 end end
end
return H
