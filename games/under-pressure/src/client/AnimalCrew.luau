-- Original compact animal models, no external assets; one rig per active player ID.
local A={}
local C=Color3.fromRGB
local ink=C(37,66,80)
local suits={C(242,174,98),C(97,189,175),C(231,127,136),C(163,148,212),C(113,182,221),C(236,161,185),C(146,191,125),C(243,212,123),C(82,109,146),C(239,183,154),C(153,114,165),C(183,220,225)}
local fur={otter=C(185,136,100),axolotl=C(244,180,196),cat=C(244,197,140),frog=C(147,201,137),penguin=C(82,109,135),rabbit=C(234,217,209),pufferfish=C(240,206,125),crab=C(237,139,129),seal=C(154,175,183),shark=C(133,169,198),turtle=C(125,179,153),octopus=C(206,157,204)}
local cream=C(255,244,216)
local function part(root,name,pos,size,color,shape,rot)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=CFrame.new(pos)*(rot or CFrame.new());p.Color=color;p.Material=Enum.Material.SmoothPlastic;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Shape=shape or Enum.PartType.Block;p.Parent=root;return p
end
local function ball(root,name,x,y,z,sx,sy,sz,color,rot)
 return part(root,name,Vector3.new(x,y,z),Vector3.new(sx,sy,sz),color,Enum.PartType.Ball,rot)
end
local function limb(root,name,a,b,width,color)
 local d=b-a
 return part(root,name,(a+b)/2,Vector3.new(d.Magnitude,width,width),color,Enum.PartType.Cylinder,CFrame.lookAt(Vector3.zero,d)*CFrame.Angles(0,math.pi/2,0))
end
local function tip(root,name,x,y,z,sx,sy,sz,color,rotation)
 local w=Instance.new("WedgePart");w.Name=name;w.Size=Vector3.new(sx,sy,sz);w.CFrame=CFrame.new(x,y,z)*CFrame.Angles(0,0,rotation or 0);w.Color=color;w.Material=Enum.Material.SmoothPlastic;w.Anchored=true;w.CanCollide=false;w.CanTouch=false;w.CanQuery=false;w.CastShadow=false;w.Parent=root;return w
end
local function decorate(m,style,suit)
 if style=="captain" then
  ball(m,"Captain cap",0,3.12,.07,1.8,.52,1.34,cream)
  ball(m,"Captain brim",0,2.94,.48,1.9,.16,.94,ink)
  ball(m,"Cap badge",0,3.13,.75,.28,.28,.10,C(237,183,95))
 elseif style=="beanie" then
  ball(m,"Knit cap",0,3.2,0,1.8,.85,1.28,suit)
  ball(m,"Knit band",0,2.97,.02,1.93,.29,1.36,cream)
  ball(m,"Pom pom",0,3.67,0,.44,.44,.44,suit)
 elseif style=="bow" then
  for _,sgn in ipairs({-1,1}) do ball(m,"Bow wing",.78+sgn*.19,3.02,.57,.42,.32,.19,C(232,142,153),CFrame.Angles(0,0,sgn*.4))end
  ball(m,"Bow knot",.78,3.02,.68,.24,.25,.17,C(249,202,203))
 elseif style=="crown" then
  local gold=C(243,208,122);ball(m,"Crown base",0,3.13,0,1.43,.23,1.11,gold)
  for j=-1,1 do tip(m,"Crown point",j*.43,3.43,.30,.43,.65,.38,gold,0)end
  ball(m,"Crown gem",0,3.25,.58,.25,.25,.12,C(129,182,206))
 elseif style=="snorkel" then
  limb(m,"Snorkel lower",Vector3.new(.62,2.02,.72),Vector3.new(1.14,2.02,.72),.17,suit)
  limb(m,"Snorkel tube",Vector3.new(1.14,2.02,.72),Vector3.new(1.14,3.49,.72),.19,suit)
  ball(m,"Snorkel top",1.14,3.53,.72,.26,.20,.26,cream)
 elseif style=="flower" then
  for j=0,4 do local a=j*math.pi*2/5;ball(m,"Petal",.79+math.cos(a)*.19,3.01+math.sin(a)*.19,.61,.29,.29,.16,cream)end
  ball(m,"Flower center",.79,3.01,.72,.24,.24,.14,C(238,180,99))
 elseif style=="headphones" then
  for j=0,7 do local a=j*math.pi/7;local b=(j+1)*math.pi/7;limb(m,"Headset band",Vector3.new(math.cos(a)*1.03,2.66+math.sin(a)*.84,0),Vector3.new(math.cos(b)*1.03,2.66+math.sin(b)*.84,0),.15,suit)end
  for _,sgn in ipairs({-1,1}) do ball(m,"Ear cushion",sgn*1.02,2.62,.02,.4,.62,.72,suit)end
 end
end
function A.create(root,id,name,kind,colorIndex,own,accessory)
 local m=Instance.new("Model");m.Name="Animal_"..id;m:SetAttribute("PlayerId",id);m:SetAttribute("Species",kind);m.Parent=root
 local f=fur[kind];local suit=suits[colorIndex]
 local paws={};local anchor=part(m,"SeatPivot",Vector3.zero,Vector3.new(.1,.1,.1),ink);anchor.Transparency=1;m.PrimaryPart=anchor
 if kind=="turtle" then ball(m,"Shell",0,1.05,-.42,2.15,1.83,1.13,C(97,139,111));for _,sgn in ipairs({-1,1}) do ball(m,"Shell rim",sgn*.79,1.04,-.29,.45,1.45,.72,C(151,187,132))end end
 ball(m,"Vest",0,1.05,0,1.76,1.66,1.19,suit:Lerp(cream,.07))
 ball(m,"Soft vest collar",0,1.72,.18,1.28,.27,.92,suit:Lerp(cream,.40))
 ball(m,"Vest pocket",0,1.13,.60,.68,.48,.15,cream);ball(m,"Submarine badge",0,1.13,.69,.29,.2,.06,C(84,164,182))
 for _,sign in ipairs({-1,1}) do ball(m,"Padded strap",sign*.49,1.25,.49,.24,.95,.23,suit:Lerp(ink,.32));ball(m,"Strap clasp",sign*.49,1.36,.62,.19,.18,.07,C(248,215,148))end
 for _,sign in ipairs({-1,1}) do
  local paw=ball(m,"Paw",sign*.86,.95,.16,.45,.78,.47,f,CFrame.Angles(0,0,sign*.18));table.insert(paws,{part=paw,sign=sign,offset=anchor.CFrame:ToObjectSpace(paw.CFrame)})
  if kind~="octopus" then ball(m,"Boot",sign*.49,.30,.22,.66,.45,.8,(kind=="seal" or kind=="turtle") and f or ink)end
 end
 if kind=="octopus" then for i=0,7 do local a=i*math.pi/4;local x=math.cos(a);local z=math.sin(a);limb(m,"Tentacle",Vector3.new(x*.45,.58,z*.32),Vector3.new(x*.95,.22,z*.72),.25,f);ball(m,"Tentacle tip",x*1.04,.22,z*.78,.36,.26,.38,f)end end
 ball(m,"Face",0,kind=="octopus" and 2.42 or 2.31,0,kind=="octopus" and 2.25 or 2.11,kind=="octopus" and 1.95 or 1.72,1.48,f:Lerp(cream,.035))
 if kind=="rabbit" then
  for _,sign in ipairs({-1,1}) do ball(m,"Long ear",sign*.48,3.35,0,.48,1.48,.42,f,CFrame.Angles(0,0,-sign*.15));ball(m,"Ear pink",sign*.48,3.36,.19,.23,1.05,.12,C(222,154,167),CFrame.Angles(0,0,-sign*.15))end
 elseif kind=="cat" then
  for _,sign in ipairs({-1,1}) do tip(m,"Pointed ear",sign*.68,3.02,0,.64,.83,.68,f,sign*.12);tip(m,"Inner ear",sign*.68,3.08,.24,.36,.45,.18,C(222,154,167),sign*.12)end
 elseif kind=="otter" then
  for _,sign in ipairs({-1,1}) do ball(m,"Round ear",sign*.81,2.91,0,.57,.59,.46,f);ball(m,"Ear center",sign*.81,2.91,.22,.28,.29,.10,C(220,178,151))end
 elseif kind=="axolotl" then
  for _,sign in ipairs({-1,1}) do for j=0,2 do
   limb(m,"Gill",Vector3.new(sign*.83,2.7-j*.31,0),Vector3.new(sign*(1.42-j*.13),2.98-j*.29,0),.16,C(225,116,163))
   ball(m,"Gill tuft",sign*(1.42-j*.13),2.98-j*.29,0,.30,.26,.23,C(240,144,183))
  end end
 elseif kind=="frog" then
  for _,sign in ipairs({-1,1}) do ball(m,"Eye mound",sign*.58,2.93,.12,.70,.75,.62,f)end
 elseif kind=="pufferfish" then
  for j=0,8 do local a=math.pi-j*math.pi/8;local x=math.cos(a);local y=math.sin(a);limb(m,"Soft spine",Vector3.new(x*.88,2.3+y*.74,0),Vector3.new(x*1.22,2.3+y*1.07,0),.16,f)end
 elseif kind=="shark" then
  tip(m,"Dorsal fin",0,3.24,-.1,.6,1.02,.86,f,-.2);for _,sgn in ipairs({-1,1}) do ball(m,"Pectoral fin",sgn*1.03,1.05,0,.95,.34,.48,f,CFrame.Angles(0,0,sgn*.35));for j=0,2 do limb(m,"Gill slit",Vector3.new(sgn*(.68+j*.09),2.25,.57-j*.03),Vector3.new(sgn*(.71+j*.09),2.04,.57-j*.03),.045,C(81,121,151))end end
 elseif kind=="seal" then
  for _,sgn in ipairs({-1,1}) do ball(m,"Flipper",sgn*.99,.91,.13,.75,.51,.5,f,CFrame.Angles(0,0,sgn*.42));ball(m,"Muzzle freckle",sgn*.3,2.04,.81,.08,.08,.07,C(84,115,129))end
 elseif kind=="turtle" then
  for _,sgn in ipairs({-1,1}) do ball(m,"Head spot",sgn*.68,2.65,.55,.31,.27,.13,C(78,130,110));ball(m,"Flipper",sgn*.99,.75,.13,.78,.42,.44,f,CFrame.Angles(0,0,sgn*.35))end
 elseif kind=="crab" then
  for _,sign in ipairs({-1,1}) do
   limb(m,"Eye stalk",Vector3.new(sign*.56,2.65,0),Vector3.new(sign*.75,3.02,0),.20,f)
   ball(m,"Stalk eye",sign*.75,3.09,.05,.44,.49,.44,f)
   ball(m,"Eye dot",sign*.75,3.10,.27,.20,.25,.13,ink)
   ball(m,"Claw",sign*1.15,1.29,.1,.64,.59,.52,f);tip(m,"Pincer",sign*1.35,1.57,.1,.35,.52,.30,f,sign*.35)
  end
 end
 if kind=="penguin" then
  ball(m,"White face left",-.34,2.33,.52,.92,1.12,.45,cream);ball(m,"White face right",.34,2.33,.52,.92,1.12,.45,cream)
 elseif kind=="otter" or kind=="rabbit" or kind=="cat" or kind=="pufferfish" or kind=="frog" or kind=="seal" or kind=="shark" or kind=="turtle" then
  ball(m,"Muzzle",0,2.04,.58,1.05,.59,.39,cream)
 end
 local eyes={}
 if kind~="crab" then
  for _,sign in ipairs({-1,1}) do local y=kind=="frog" and 2.98 or 2.49;local x=kind=="frog" and sign*.58 or sign*.35;local z=kind=="frog" and .43 or .72;local white=ball(m,"Eye white",x,y,z,.40,.44,.19,C(255,247,225));local eye=ball(m,"Eye",x,y+.01,z+.10,.24,.29,.13,ink);local glint=ball(m,"Eye glint",x-.06,y+.075,z+.17,.085,.085,.05,C(255,255,239));table.insert(eyes,{part=eye,size=eye.Size,white=white,whiteSize=white.Size,glint=glint,glintSize=glint.Size});ball(m,"Rosy cheek",x*1.55,y-.34,z-.03,.32,.17,.08,f:Lerp(C(240,150,151),.42))end
 end
 if kind=="penguin" then tip(m,"Beak",0,2.04,.84,.44,.31,.41,C(237,170,97),math.pi) elseif kind=="shark" then
  ball(m,"Shark grin",0,1.99,.79,.68,.28,.17,ink);for j=-1,1 do tip(m,"Little tooth",j*.17,2.06,.88,.15,.14,.11,cream,math.pi)end
 else
  ball(m,"Nose",0,2.15,.78,.22,.14,.17,ink)
  if kind~="crab" then for _,sgn in ipairs({-1,1})do limb(m,"Smile",Vector3.new(0,1.98,.79),Vector3.new(sgn*.16,1.94,.77),.047,ink);limb(m,"Smile corner",Vector3.new(sgn*.16,1.94,.77),Vector3.new(sgn*.26,2.00,.75),.047,ink)end end
 end
 if kind=="cat" or kind=="seal" then for _,sign in ipairs({-1,1}) do for j=0,1 do limb(m,"Whisker",Vector3.new(sign*.42,2.14-j*.12,.75),Vector3.new(sign*.85,2.19-j*.10,.75),.036,ink)end end end
 if kind~="frog" and kind~="crab" and accessory~="captain" and accessory~="beanie" and accessory~="crown" and accessory~="headphones" then
  for _,sign in ipairs({-1,1}) do ball(m,"Goggle",sign*.30,2.86,.60,.44,.30,.24,C(54,118,141));ball(m,"Lens",sign*.30,2.86,.72,.32,.21,.12,C(141,212,214))end
 end
 decorate(m,accessory,suit)
 local tag=Instance.new("BillboardGui");tag.Name="PlayerName";tag.Size=UDim2.fromOffset(104,20);tag.StudsOffset=Vector3.new(0,4.1,0);tag.AlwaysOnTop=false;tag.MaxDistance=110;tag.Adornee=anchor;tag.Parent=anchor
 local l=Instance.new("TextLabel");l.Size=UDim2.fromScale(1,1);l.BackgroundColor3=own and C(251,224,155) or C(214,237,223);l.BackgroundTransparency=.12;l.Text=own and "YOU" or name;l.TextColor3=ink;l.TextSize=11;l.Font=Enum.Font.GothamBold;l.TextTruncate=Enum.TextTruncate.AtEnd;l.Parent=tag;local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,6);c.Parent=l
 return {model=m,tag=tag,eyes=eyes,own=own,paws=paws}
end
function A.pose(rig,seat,t,stress,reduced,count,emotion)
 local happy=emotion=="cheer" or emotion=="laugh" or emotion=="respect" or emotion=="dance" or emotion=="wave" or emotion=="heart";local scared=stress>.68 or emotion=="panic" or emotion=="cry"
 local phase=t*(happy and 9 or scared and 12 or 2)+seat.col*1.3+seat.row
 local bob=reduced and 0 or happy and math.abs(math.sin(phase))*.24 or math.sin(phase)*(scared and .12 or .06)
 local roll=reduced and 0 or emotion=="dance" and math.sin(t*8)*.22 or emotion=="facepalm" and -.16 or emotion=="salute" and .06 or math.sin(phase)*(happy and .075 or scared and .045 or .008)
 rig.model:PivotTo(CFrame.new(seat.x,seat.y+bob,seat.z)*CFrame.Angles(0,0,roll))
 if rig.tag.Parent then rig.tag.Enabled=count<=12 or rig.own
 rig.tag.StudsOffset=Vector3.new(0,4.65*seat.scale,0) end
 for _,paw in ipairs(rig.paws) do local arm=0;if emotion=="wave" and paw.sign==1 then arm=-2.2+(reduced and 0 or math.sin(t*14)*.3) elseif emotion=="salute" and paw.sign==1 then arm=-2.4 elseif emotion=="facepalm" and paw.sign==1 then arm=-2.65 elseif emotion=="flex" then arm=-1.55 elseif happy then arm=-.9 end;local offset=paw.offset.Position*seat.scale;paw.part.CFrame=rig.model:GetPivot()*CFrame.new(offset+Vector3.new(0,math.abs(arm)*.18*seat.scale,0))*CFrame.Angles(0,0,paw.sign*arm) end
 local blink=not reduced and ((t+seat.col*.41+seat.row*.19)%4.5)<.12
 for _,e in ipairs(rig.eyes) do
  local v=e.size*seat.scale
  local lid=(blink or emotion=="cry" or emotion=="yawn" or emotion=="facepalm") and .22 or happy and .58 or scared and 1.16 or 1
  e.part.Size=Vector3.new(v.X,v.Y*lid,v.Z);if e.white then local w=e.whiteSize*seat.scale;e.white.Size=Vector3.new(w.X,w.Y*lid,w.Z);e.glint.Transparency=lid<.3 and 1 or 0 end
 end
end
return A
