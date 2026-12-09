-- Destination artwork can be built inside the cabin vista or its miniature exterior viewport.
-- All objects are decorative, anchored and non-queryable. No additional crew.
local RS=game:GetService("ReplicatedStorage")
local D=require(RS:WaitForChild("Shared"):WaitForChild("Destinations"))
local W={}
local Motion=require(game:GetService("ReplicatedStorage").Shared:WaitForChild("DiveMotion"))
local C=Color3.fromRGB
local function rgb(t)return C(t[1],t[2],t[3])end
local function part(m,n,size,pos,color,shape,alpha,rot,material)
 local p=Instance.new("Part");p.Name=n;p.Size=size;p.CFrame=CFrame.new(pos)*(rot or CFrame.new());p.Shape=shape or Enum.PartType.Ball;p.Color=color;p.Transparency=alpha or 0;p.Material=material or Enum.Material.SmoothPlastic;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Parent=m;return p
end
local function seg(m,n,a,b,w,color,alpha)
 local d=b-a;return part(m,n,Vector3.new(d.Magnitude,w,w),(a+b)/2,color,Enum.PartType.Cylinder,alpha,CFrame.lookAt(Vector3.zero,d)*CFrame.Angles(0,math.pi/2,0))
end
local function box(m,n,size,pos,color,rot)return part(m,n,size,pos,color,Enum.PartType.Block,nil,rot)end
local function model(parent,name,origin)
 local m=Instance.new("Model");m.Name=name;m.Parent=parent;m.PrimaryPart=part(m,"ArtPivot",Vector3.one*.05,origin,C(255,255,255),nil,1);return m
end
local function orb(m,n,x,y,z,sx,sy,sz,col,alpha,material)return part(m,n,Vector3.new(sx,sy,sz),Vector3.new(x,y,z),col,nil,alpha,nil,material)end
local function fish(m,x,y,z,scale,color)
 local q=model(m,"Reef swimmer",Vector3.zero)
 orb(q,"Body",0,0,0,3.2,1.4,.9,color);part(q,"Tail",Vector3.new(1.5,1.3,.28),Vector3.new(-1.9,0,0),color:Lerp(C(255,243,207),.2),Enum.PartType.Ball,nil,CFrame.Angles(0,0,.4));orb(q,"Eye",1,.25,.46,.27,.30,.12,C(34,69,91));orb(q,"Eye gleam",1.02,.30,.53,.08,.08,.05,C(253,249,223));q:ScaleTo(scale);q:PivotTo(CFrame.new(x,y,z));return q
end
local function jelly(m,x,y,z,scale,i)
 local q=model(m,"Lantern jelly",Vector3.zero);local col=({C(236,183,223),C(191,188,243),C(160,237,221),C(255,224,181)})[i%4+1]
 orb(q,"Glowing bell",0,0,0,3.4,1.85,2.2,col,.15,Enum.Material.SmoothPlastic);orb(q,"Luminous rim",0,-.44,0,3.25,.48,2.08,col:Lerp(C(255,255,238),.45),.12,Enum.Material.Neon)
 for j=-2,2 do local a=Vector3.new(j*.54,-.60,.35);local b=Vector3.new(j*.62+math.sin(j)*.17,-1.8,.15);seg(q,"Silky tentacle",a,b,.12,col,.13);seg(q,"Silky tip",b,b+Vector3.new(math.sin(j)*.23,-.8,.18),.095,col,.20)end
 for _,sign in ipairs({-1,1})do orb(q,"Friendly eye",sign*.42,.16,1.03,.16,.20,.08,C(71,73,111))end
 q:ScaleTo(scale);q:PivotTo(CFrame.new(x,y,z));return q
end
local function whale(m)
 local q=model(m,"Friendly abyss whale",Vector3.zero);local blue=C(80,137,183);orb(q,"Whale body",0,0,0,25,9.6,8.1,blue);orb(q,"Pale belly",2,-2.35,.6,20,5.6,7.5,C(171,208,214));orb(q,"Round head",6,.35,0,14,9.4,8.4,blue);orb(q,"Smiling cheek",9,-1.2,3.65,5,3.5,1.6,blue:Lerp(C(249,204,188),.20));orb(q,"Tail stem",-12,0,0,6,3.8,3,blue)
 for _,side in ipairs({-1,1})do part(q,"Tail fluke",Vector3.new(6,3,1.7),Vector3.new(-15,side*2,0),blue,Enum.PartType.Ball,nil,CFrame.Angles(0,0,side*.5))end
 part(q,"Pectoral flipper",Vector3.new(8,2.4,2.2),Vector3.new(0,-3,3.8),blue,Enum.PartType.Ball,nil,CFrame.Angles(0,0,-.4))
 orb(q,"Eye white",8.4,1.1,3.85,.95,1.05,.4,C(242,249,225));orb(q,"Eye",8.6,1.1,4.06,.55,.65,.24,C(35,65,91));orb(q,"Eye sparkle",8.48,1.30,4.21,.17,.17,.11,C(255,255,248))
 for j=0,5 do local x=6.3+j*.8;seg(q,"Smile",Vector3.new(x,-1.7+((j-3)^2)*.045,4.1),Vector3.new(x+.8,-1.7+((j-2)^2)*.045,4.1),.13,C(53,95,125))end
 return q
end
function W.new(parent,mini)
 local self={root=Instance.new("Folder"),round=0,items={},mini=mini};self.root.Name="DestinationVista";self.root.Parent=parent;return self
end
function W.set(self,round)
 round=math.clamp(math.floor(tonumber(round) or 1),1,6);if self.round==round then return end;self.round=round;self.root:ClearAllChildren();self.items={};self.flow={}
 local function place(q,x,y,z,kind,i)
  local scale=self.mini and .22 or 1;local pos=self.mini and Vector3.new(x*.22,(y-9)*.22,z*.10) or Vector3.new(x,y,z-37)
  if self.mini then q:ScaleTo(q:GetScale()*scale)end
  q:PivotTo(CFrame.new(pos));table.insert(self.items,{q=q,pos=pos,kind=kind or "static",i=i or 1})
 end
 -- A persistent field of silhouettes and motes at multiple depths. Every
 -- feature has a deterministic world-space origin; upward movement is
 -- relative to the boat. No per-frame instance allocation.
 local sc=self.mini and .22 or 1
 for layer=0,2 do
  for i=1,8 do
   local side=i%2==0 and -1 or 1
   local x=side*(21+layer*4+(i%3)*3)*sc
   local z=self.mini and (-7-layer*2) or (-54-layer*7)
   local size=Vector3.new(10+layer*4,17+i%3*4,4+layer)*sc
   local col=C(39+layer*12,77+layer*11,96+layer*12)
   local q=part(self.root,"Passing trench wall",size,Vector3.new(x,0,z),col,Enum.PartType.Ball,.15+layer*.15,CFrame.Angles(0,0,side*.23))
   table.insert(self.flow,{q=q,x=x,y=(i*13-48)*sc,z=z,layer=layer,span=104*sc,rock=true,color=col,angle=side*.23})
  end
 end
 for i=1,36 do
  local layer=i%3;local x=((i*17.31)%70-35)*sc
  local z=self.mini and (-3-layer*2) or (-43-layer*5)
  local q=part(self.root,"Water particulate",Vector3.new(.13+layer*.05,.45+layer*.13,.13+layer*.05)*sc,Vector3.new(x,0,z),C(184,227,221),Enum.PartType.Ball,.46+layer*.10)
  table.insert(self.flow,{q=q,x=x,y=((i*19.7)%90-45)*sc,z=z,layer=layer,span=100*sc,rock=false})
 end
 local palette={C(234,150,172),C(255,197,132),C(185,163,223),C(120,204,188),C(243,167,127)}
 if round==1 then
  for i=1,10 do local q=model(self.root,"Towering kelp",Vector3.zero);local col=({C(49,140,131),C(78,169,154),C(123,198,158)})[i%3+1];local h=11+i%4*2
   for j=1,5 do local a=Vector3.new(math.sin(j+i)*.9,(j-1)*h/5,0);local b=Vector3.new(math.sin(j+1+i)*.9,j*h/5,0);seg(q,"Kelp stalk",a,b,.23,col);local side=(i+j)%2==0 and 1 or -1;part(q,"Broad leaf",Vector3.new(4.2,1.15,.4),b+Vector3.new(side*1.7,0,0),col:Lerp(C(199,239,190),.23),Enum.PartType.Ball,nil,CFrame.Angles(0,0,side*.40))end
   place(q,-31+i*6,-1,-4-i%3*4,"kelp",i)
  end
  local ray=model(self.root,"Ribbon ray",Vector3.zero);orb(ray,"Ray body",0,0,0,5.8,1.15,4,C(116,192,195));for _,side in ipairs({-1,1})do part(ray,"Ray wing",Vector3.new(7,1.1,3.2),Vector3.new(side*4,0,0),C(128,201,200),Enum.PartType.Ball,nil,CFrame.Angles(0,0,side*.19));orb(ray,"Eye",side*1.2,.18,1.9,.25,.25,.12,C(44,96,119))end;seg(ray,"Ribbon tail",Vector3.new(0,-.2,-1),Vector3.new(-1,-2,-6),.14,C(118,189,195));place(ray,3,13,-8,"swim",1)
 elseif round==2 then
  for i=1,8 do local q=model(self.root,"Candy coral garden",Vector3.zero);local col=palette[i%5+1];orb(q,"Coral cushion",0,0,0,5.5,2.1,4.2,col:Lerp(C(113,153,174),.30))
   for j=-2,2 do local h=4+(i+j+9)%4*1.2;local a=Vector3.new(j*.48,0,0);local b=Vector3.new(j*1.3,h*.56,0);local tip=Vector3.new(j*1.9,h,0);seg(q,"Coral branch",a,b,.63,col);seg(q,"Coral twig",b,tip,.55,col);orb(q,"Rounded coral tip",tip.X,tip.Y,0,.80,.92,.80,col:Lerp(C(255,245,222),.19))end
   for j=0,6 do local a=j*math.pi*2/7;orb(q,"Anemone petal",math.cos(a)*1.4,1.4,1+math.sin(a)*1.1,.65,1.3,.65,C(250,216,148))end;place(q,-34+i*7.7,1,-4-i%3*3,"static",i)
  end
 elseif round==3 then
  local q=model(self.root,"The sunken snack bar",Vector3.zero);box(q,"Diner shell",Vector3.new(27,10,5),Vector3.zero,C(139,199,197));orb(q,"Rounded roof",0,5,0,29,2.5,6,C(247,221,173))
  for j=-5,5 do box(q,"Striped awning",Vector3.new(2.4,.65,3.2),Vector3.new(j*2.4,4,3),j%2==0 and C(234,159,160) or C(251,227,183),CFrame.Angles(.18,0,0))end
  for _,x in ipairs({-10,-5,5,10})do box(q,"Porthole frame",Vector3.new(3.8,4,.6),Vector3.new(x,.2,2.65),C(85,130,151));orb(q,"Diner glass",x,.2,3.03,3.05,3.2,.4,C(185,229,219))end
  box(q,"Diner door",Vector3.new(3.4,6,.6),Vector3.new(0,-1.6,2.7),C(225,181,126));orb(q,"Door handle",1,-1.4,3.12,.34,.34,.2,C(255,237,185));local sign=box(q,"Painted diner sign",Vector3.new(16,3,.7),Vector3.new(0,7.3,1.9),C(237,210,154))
  local surface=Instance.new("SurfaceGui");surface.Face=Enum.NormalId.Back;surface.CanvasSize=Vector2.new(640,120);surface.Parent=sign;local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.Text="THE SNACK BAR";label.Font=Enum.Font.GothamBlack;label.TextScaled=true;label.TextColor3=C(60,104,124);label.BackgroundTransparency=1;label.Parent=surface
  place(q,0,7,-10,"static",1)
  local cup=model(self.root,"Oversized teacup",Vector3.zero);orb(cup,"Cup",0,0,0,7,5.3,5,C(217,172,203));orb(cup,"Cup rim",0,2.1,0,7.3,1.4,5.3,C(251,225,192));orb(cup,"Saucer",0,-2.5,0,9,.65,7,C(239,205,161));for j=0,8 do local a=j*math.pi/8;orb(cup,"Handle",3+math.sin(a)*2.2,math.cos(a)*1.6,0,.72,.72,.72,C(217,172,203))end;place(cup,-23,5,-4,"static",2)
 elseif round==4 then
  for i=1,9 do place(jelly(self.root,0,0,0,1+i%3*.29,i),-33+i*7.4,7+i%3*4,-5-i%3*3,"jelly",i)end
 elseif round==5 then
  local arch=model(self.root,"Midnight stone arch",Vector3.zero);local col=C(82,121,152)
  for _,side in ipairs({-1,1})do orb(arch,"Arch pillar",side*9,3,0,6.3,13,6.3,col);orb(arch,"Pillar stone",side*8,7,0,6,7,6,col:Lerp(C(158,185,187),.13))end
  for j=0,9 do local a=math.pi*j/9;orb(arch,"Arch crown",math.cos(a)*9,7+math.sin(a)*7,0,5.4,4.6,5.4,col)end;place(arch,0,2,-13,"static",1)
  for i=1,9 do local q=model(self.root,"Glowing crystal cluster",Vector3.zero);local col=({C(137,231,208),C(171,200,244),C(211,183,233)})[i%3+1];orb(q,"Stone base",0,0,0,5.7,2.5,4.9,C(61,91,131))
   for j=-1,1 do local h=2.5+(i+j+7)%4*.8;part(q,"Crystal",Vector3.new(.95,h,.95),Vector3.new(j*1.05,h*.5,0),col,Enum.PartType.Block,.08,CFrame.Angles(0,math.pi/4,j*.21),Enum.Material.Neon);part(q,"Crystal cap",Vector3.one*.93,Vector3.new(j*1.05,h*.93,0),col,Enum.PartType.Block,.08,CFrame.Angles(.65,math.pi/4,.65),Enum.Material.Neon)end;place(q,-35+i*7,1,-5-i%3*3,"static",i)
  end
 else
  place(whale(self.root),1,10,-14,"giant",1)
  for i=1,15 do local q=model(self.root,"Abyss light",Vector3.zero);orb(q,"Glow",0,0,0,.38+i%4*.12,.38+i%4*.12,.38+i%4*.12,C(182,248,219),.16,Enum.Material.Neon);place(q,-33+i*4.4,5+i%5*3,-5-i%4*4,"mote",i)end
 end
 -- One signature moving feature in each scene; additional layered detail is
 -- bounded in the full cabin and omitted/reduced in the miniature viewpoint.
 if round==1 then
  for i=1,4 do local q=model(self.root,"Sea turtle",Vector3.zero);orb(q,"Shell",0,0,0,2.2,.9,2.8,C(95,165,130));orb(q,"Head",1.55,.02,0,.80,.68,.67,C(155,202,143));for _,side in ipairs({-1,1})do orb(q,"Flipper",.25,-.1,side*1.4,1.5,.18,1.30,C(146,196,140))end;place(q,-28+i*12,9+i%2*3,-11-i%2*4,"swim",i+3)end
 elseif round==2 then
  for i=1,5 do local q=model(self.root,"Sea fan garden",Vector3.zero);local col=palette[i%5+1];for j=-3,3 do local a=Vector3.new(0,0,0);local b=Vector3.new(j*.74,3.8-math.abs(j)*.42,0);seg(q,"Fan branch",a,b,.18,col);for k=1,3 do orb(q,"Fan bead",b.X*k/3,b.Y*k/3,0,.32,.32,.25,col)end end;place(q,-31+i*10,3,-15,"kelp",i)end
 elseif round==3 then
  local q=model(self.root,"Sunken delivery bicycle",Vector3.zero)
  for _,x in ipairs({-2.2,2.2})do for i=0,11 do local a=i*math.pi/6;orb(q,"Wheel rim",x+math.cos(a)*1.4,math.sin(a)*1.4,0,.33,.33,.27,C(172,215,207))end end
  seg(q,"Bicycle frame",Vector3.new(-2.2,0,0),Vector3.new(.1,2.4,0),.24,C(229,148,124));seg(q,"Bicycle frame",Vector3.new(.1,2.4,0),Vector3.new(2.2,0,0),.24,C(229,148,124));box(q,"Delivery basket",Vector3.new(1.4,.85,.78),Vector3.new(1.5,2.4,0),C(236,201,140));place(q,21,4,-5,"static",1)
 elseif round==4 then
  for i=1,3 do local q=model(self.root,"Jelly bloom arch",Vector3.zero);for j=0,7 do local a=j*math.pi/4;orb(q,"Glowing flower",math.cos(a)*1.5,math.sin(a)*1.4,0,.63,.63,.43,C(223,162,230),.15,Enum.Material.Neon)end;place(q,-27+i*13,10+i%2*4,-13,"jelly",i+9)end
 elseif round==5 then
  for i=1,4 do local q=model(self.root,"Glowing canyon lantern",Vector3.zero);orb(q,"Deep anemone",0,0,0,2.1,.8,2,C(78,124,157));for j=0,5 do local a=j*math.pi/3;seg(q,"Glowing frond",Vector3.new(math.cos(a)*.45,.25,math.sin(a)*.45),Vector3.new(math.cos(a)*1.05,2.5,math.sin(a)*1.05),.21,C(155,241,206));orb(q,"Glow bud",math.cos(a)*1.05,2.5,math.sin(a)*1.05,.48,.48,.48,C(170,245,225),.12,Enum.Material.Neon)end;place(q,-34+i*13,2,-13,"kelp",i)end
 else
  local q=whale(self.root);q:ScaleTo(.38);place(q,-21,6,-12,"giantCalf",2)
 end
 if round==1 or round==2 or round==3 or round==5 then for i=1,7 do local q=fish(self.root,0,0,0,.6+i%3*.12,palette[i%5+1]);place(q,-32+i*9,6+i%3*3,-3-i%3*3,"fish",i)end end
end
function W.color(round,depth)
 local destination=D.at(round)
 local descent=math.clamp((depth-100)/650,0,1)
 local shallow=rgb(destination.water):Lerp(C(17,55,76),.65)
 local deep=rgb(destination.deep):Lerp(C(7,18,34),.82)
 return shallow:Lerp(deep,descent)
end
function W.frame(self,depth,reduced,t)
 t=reduced and 0 or t;local sc=self.mini and .22 or 1;local motion=Motion.pose(depth,0,false,reduced)
 for _,o in ipairs(self.flow or {})do
  local drift=o.rock and 0 or t*(.35+o.layer*.18)*sc
  local y=Motion.bandY(o.y,motion.travel*sc+drift,o.layer,o.span)
  o.q.CFrame=CFrame.new(o.x,y,o.z)*CFrame.Angles(0,0,o.angle or 0)
  if o.rock then o.q.Color=o.color:Lerp(C(8,21,39),motion.dark*.80)end
 end
 for _,o in ipairs(self.items)do local p=o.pos;local angle=0;local k=o.kind
  if k=="kelp" then angle=math.sin(t*.75+o.i)*.065
  elseif k=="fish" or k=="swim" then local bound=34*sc;local x=((p.X+bound+t*(k=="swim" and 3 or 5)*sc)%(bound*2))-bound;p=Vector3.new(x,p.Y+math.sin(t*.8+o.i)*.55*sc,p.Z);angle=math.sin(t+o.i)*.045
  elseif k=="giantCalf" then p+=Vector3.new(math.sin(t*.21+.6)*13*sc,math.sin(t*.65+.6)*1.6*sc,0);angle=math.sin(t*.7)*.05
  elseif k=="giant" then p+=Vector3.new(math.sin(t*.21)*18*sc,math.sin(t*.65)*1.8*sc,0);angle=math.sin(t*.6)*.035
  elseif k=="jelly" then p+=Vector3.new(math.sin(t*.40+o.i)*1.7*sc,math.sin(t*.7+o.i)*1.4*sc,0)
  elseif k=="mote" then p+=Vector3.new(math.sin(t*.25+o.i)*1.2*sc,math.sin(t*.45+o.i)*1.1*sc,0)end
  p+=Vector3.new(0,motion.travel*sc*(k=="fish" and .65 or .90),0);o.q:PivotTo(CFrame.new(p)*CFrame.Angles(0,0,angle))
 end
end
return W
