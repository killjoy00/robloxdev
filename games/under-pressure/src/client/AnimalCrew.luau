-- Original compact animal models, no external assets; one rig per active player ID.
local A={}
local C=Color3.fromRGB
local ink=C(37,66,80)
local suits={C(242,174,98),C(97,189,175),C(231,127,136),C(163,148,212),C(113,182,221),C(236,161,185),C(146,191,125),C(243,212,123),C(82,109,146),C(239,183,154),C(153,114,165),C(183,220,225),C(232,181,60),C(47,72,128),C(119,150,211)}
local fur={otter=C(185,136,100),axolotl=C(244,180,196),cat=C(244,197,140),frog=C(147,201,137),penguin=C(82,109,135),rabbit=C(234,217,209),pufferfish=C(240,206,125),crab=C(237,139,129),seal=C(154,175,183),shark=C(133,169,198),turtle=C(125,179,153),octopus=C(206,157,204)}
local cream=C(255,244,216)
-- Species-specific head proportions: distinguish the crew even at game-camera distance.
local heads={otter={2.12,1.66,1.52},axolotl={2.38,1.53,1.48},cat={2.00,1.85,1.48},frog={2.30,1.48,1.49},penguin={1.83,2.04,1.55},rabbit={1.85,1.96,1.46},pufferfish={2.39,2.05,1.67},crab={2.46,1.40,1.43},seal={2.17,1.89,1.63},shark={2.43,1.66,1.59},turtle={2.04,1.79,1.52},octopus={2.33,2.09,1.66}}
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
 elseif style=="pearl" then
  ball(m,"Pearl band",0,3.05,0,1.8,.26,1.3,C(137,195,201));for j=-2,2 do ball(m,"Pearl",j*.32,3.19+(2-math.abs(j))*.12,.55,.28,.28,.25,cream)end
 elseif style=="lantern" then
  ball(m,"Lantern clip",.95,2.95,.18,.20,.38,.24,ink);local lamp=ball(m,"Glowing dive lantern",.95,2.7,.5,.36,.45,.36,C(142,235,217));lamp.Material=Enum.Material.Neon
 elseif style=="star" then
  ball(m,"Star band",0,3.02,0,1.75,.26,1.25,C(130,156,206));for i=0,4 do local a=i*math.pi*2/5;tip(m,"Star crown point",math.sin(a)*.52,3.29+math.cos(a)*.27,.58,.32,.52,.22,C(255,219,107),a)end;ball(m,"Star center",0,3.25,.72,.48,.48,.18,C(255,231,157))
 elseif style=="headphones" then
  for j=0,7 do local a=j*math.pi/7;local b=(j+1)*math.pi/7;limb(m,"Headset band",Vector3.new(math.cos(a)*1.03,2.66+math.sin(a)*.84,0),Vector3.new(math.cos(b)*1.03,2.66+math.sin(b)*.84,0),.15,suit)end
  for _,sgn in ipairs({-1,1}) do ball(m,"Ear cushion",sgn*1.02,2.62,.02,.4,.62,.72,suit)end
 end
end
function A.create(root,id,name,kind,colorIndex,own,accessory)
 local m=Instance.new("Model");m.Name="Animal_"..id;m:SetAttribute("PlayerId",id);m:SetAttribute("Species",kind);m.Parent=root
 local variant=kind;kind=(kind=="golden_otter" or kind=="coral_otter") and "otter" or kind=="moon_axolotl" and "axolotl" or kind
 local f=variant=="coral_otter" and C(221,141,132) or variant=="golden_otter" and C(221,169,61) or variant=="moon_axolotl" and C(153,185,227) or fur[kind];local suit=suits[colorIndex]
 local paws={};local anchor=part(m,"SeatPivot",Vector3.zero,Vector3.new(.1,.1,.1),ink);anchor.Transparency=1;m.PrimaryPart=anchor
 if kind=="turtle" then ball(m,"Shell",0,1.05,-.42,2.15,1.83,1.13,C(97,139,111));for _,sgn in ipairs({-1,1}) do ball(m,"Shell rim",sgn*.79,1.04,-.29,.45,1.45,.72,C(151,187,132))end end
 local broad=({penguin=1.08,seal=1.18,pufferfish=1.20,crab=1.16,rabbit=.91,cat=.94,shark=1.04,turtle=1.12,octopus=1.12})[kind] or 1
 local vest=ball(m,"Vest",0,1.05,0,1.76*broad,1.66,1.19,suit:Lerp(cream,.07));vest.Material=Enum.Material.Fabric
 ball(m,"Vest piping",0,.69,.43,1.25*broad,.15,.38,suit:Lerp(ink,.17))
 ball(m,"Soft vest collar",0,1.72,.18,1.28,.27,.92,suit:Lerp(cream,.40))
 ball(m,"Vest pocket",0,1.13,.60,.72,.50,.17,cream);ball(m,"Submarine badge",0,1.13,.71,.31,.22,.065,C(84,164,182))
 for _,sgn in ipairs({-1,1})do ball(m,"Stitched vest button",sgn*.36,.72,.56,.13,.13,.08,suit:Lerp(cream,.6))end
 for _,sign in ipairs({-1,1}) do ball(m,"Padded strap",sign*.49,1.25,.49,.24,.95,.23,suit:Lerp(ink,.32));ball(m,"Strap clasp",sign*.49,1.36,.62,.19,.18,.07,C(248,215,148))end
 for _,sign in ipairs({-1,1}) do
  local paw=ball(m,"Paw",sign*.86,.95,.16,.45,.78,.47,f,CFrame.Angles(0,0,sign*.18));table.insert(paws,{part=paw,sign=sign,offset=anchor.CFrame:ToObjectSpace(paw.CFrame)})
  if kind~="octopus" then ball(m,"Boot",sign*.49,.30,.22,.66,.45,.8,(kind=="seal" or kind=="turtle") and f or ink)end
 end
 if kind=="octopus" then for i=0,7 do local a=i*math.pi/4;local x=math.cos(a);local z=math.sin(a);limb(m,"Tentacle",Vector3.new(x*.45,.58,z*.32),Vector3.new(x*.95,.22,z*.72),.25,f);ball(m,"Tentacle tip",x*1.04,.22,z*.78,.36,.26,.38,f)end end
 local h=heads[kind] or heads.otter;ball(m,"Sculpted head",0,kind=="octopus" and 2.42 or 2.31,0,h[1],h[2],h[3],f:Lerp(cream,.035))
 -- Soft rounded cheeks create a more toy-like silhouette without adding an extra character.
 if kind=="otter" or kind=="cat" or kind=="seal" then for _,side in ipairs({-1,1})do ball(m,"Soft cheek",side*.59,2.14,.28,.98,.89,.88,f:Lerp(cream,.08))end end
 if kind=="rabbit" then
  for _,sign in ipairs({-1,1}) do ball(m,"Long ear",sign*.48,3.35,0,.48,1.48,.42,f,CFrame.Angles(0,0,-sign*.15));ball(m,"Ear pink",sign*.48,3.36,.19,.23,1.05,.12,C(222,154,167),CFrame.Angles(0,0,-sign*.15))end
 elseif kind=="cat" then
  for _,sign in ipairs({-1,1}) do ball(m,"Soft triangular ear base",sign*.69,2.96,0,.68,.57,.58,f);tip(m,"Pointed ear",sign*.70,3.14,0,.65,.80,.62,f,sign*.12);ball(m,"Inner ear",sign*.70,3.12,.25,.34,.39,.15,C(224,157,166))end
 elseif kind=="otter" then
  for _,sign in ipairs({-1,1}) do ball(m,"Round ear",sign*.81,2.91,0,.57,.59,.46,f);ball(m,"Ear center",sign*.81,2.91,.22,.28,.29,.10,C(220,178,151))end
 elseif kind=="axolotl" then
  for _,sign in ipairs({-1,1}) do for j=0,2 do
   limb(m,"Gill",Vector3.new(sign*.83,2.7-j*.31,0),Vector3.new(sign*(1.42-j*.13),2.98-j*.29,0),.16,C(225,116,163))
   ball(m,"Gill tuft",sign*(1.47-j*.13),2.98-j*.29,0,.40,.32,.28,C(242,158,190));ball(m,"Gill tip",sign*(1.55-j*.13),3.08-j*.29,.03,.21,.19,.20,C(250,190,211))
  end end
 elseif kind=="frog" then
  for _,sign in ipairs({-1,1}) do ball(m,"Eye mound",sign*.68,2.95,.15,.83,.85,.75,f)end
 elseif kind=="pufferfish" then
  for j=0,8 do local a=math.pi-j*math.pi/8;local x=math.cos(a);local y=math.sin(a);limb(m,"Soft spine",Vector3.new(x*.98,2.3+y*.80,0),Vector3.new(x*1.29,2.3+y*1.15,0),.18,f);ball(m,"Rounded spine",x*1.30,2.3+y*1.16,0,.19,.19,.19,f:Lerp(cream,.20))end
 elseif kind=="shark" then
  tip(m,"Dorsal fin",0,3.24,-.1,.6,1.02,.86,f,-.2);for _,sgn in ipairs({-1,1}) do ball(m,"Pectoral fin",sgn*1.03,1.05,0,.95,.34,.48,f,CFrame.Angles(0,0,sgn*.35));for j=0,2 do limb(m,"Gill slit",Vector3.new(sgn*(.68+j*.09),2.25,.57-j*.03),Vector3.new(sgn*(.71+j*.09),2.04,.57-j*.03),.045,C(81,121,151))end end
 elseif kind=="seal" then
  for _,sgn in ipairs({-1,1}) do ball(m,"Flipper",sgn*.99,.91,.13,.75,.51,.5,f,CFrame.Angles(0,0,sgn*.42));ball(m,"Muzzle freckle",sgn*.3,2.04,.81,.08,.08,.07,C(84,115,129))end
 elseif kind=="turtle" then
  for _,sgn in ipairs({-1,1}) do ball(m,"Head spot",sgn*.68,2.65,.55,.31,.27,.13,C(78,130,110));ball(m,"Flipper",sgn*.99,.75,.13,.78,.42,.44,f,CFrame.Angles(0,0,sgn*.35))end
 elseif kind=="crab" then
  for _,sign in ipairs({-1,1}) do
   limb(m,"Eye stalk",Vector3.new(sign*.56,2.65,0),Vector3.new(sign*.75,3.02,0),.20,f)
   ball(m,"Stalk eye",sign*.82,3.14,.08,.57,.61,.50,f)
   ball(m,"Eye white",sign*.82,3.16,.33,.39,.44,.17,cream);ball(m,"Eye dot",sign*.82,3.16,.43,.24,.29,.13,ink);ball(m,"Eye gleam",sign*.82-.05,3.24,.51,.075,.075,.05,cream)
   ball(m,"Claw",sign*1.15,1.29,.1,.64,.59,.52,f);tip(m,"Pincer",sign*1.35,1.57,.1,.35,.52,.30,f,sign*.35)
  end
 end
 if kind=="penguin" then
  ball(m,"White face left",-.30,2.38,.53,.87,1.40,.53,cream);ball(m,"White face right",.30,2.38,.53,.87,1.40,.53,cream);ball(m,"White chin",0,1.99,.59,1.03,.57,.43,cream)
 elseif kind=="otter" or kind=="rabbit" or kind=="cat" or kind=="pufferfish" or kind=="frog" or kind=="seal" or kind=="shark" or kind=="turtle" then
  local w=kind=="shark" and 1.61 or kind=="frog" and 1.55 or kind=="seal" and 1.30 or 1.10;ball(m,"Muzzle",0,2.04,.61,w,.61,.44,cream)
  if kind=="otter" or kind=="cat" or kind=="rabbit" or kind=="seal" then for _,side in ipairs({-1,1})do ball(m,"Muzzle pad",side*.24,2.06,.83,.53,.38,.18,cream:Lerp(f,.04))end end
 end
 local eyes={}
 if kind~="crab" then
  for _,sign in ipairs({-1,1}) do local y=kind=="frog" and 3.04 or kind=="penguin" and 2.59 or 2.51;local x=sign*(kind=="frog" and .68 or kind=="shark" and .47 or kind=="axolotl" and .45 or kind=="penguin" and .29 or .37);local z=kind=="frog" and .50 or kind=="seal" and .79 or .76;local white=ball(m,"Eye white",x,y,z,kind=="frog" and .48 or .43,.49,.20,C(255,247,225));local eye=ball(m,"Eye",x,y+.01,z+.11,.27,.32,.14,ink);local glint=ball(m,"Eye glint",x-.06,y+.075,z+.17,.085,.085,.05,C(255,255,239));table.insert(eyes,{part=eye,size=eye.Size,white=white,whiteSize=white.Size,glint=glint,glintSize=glint.Size});ball(m,"Rosy cheek",x*1.55,y-.34,z-.03,.32,.17,.08,f:Lerp(C(240,150,151),.42))end
 end
 if kind=="penguin" then ball(m,"Rounded beak",0,2.05,.88,.46,.27,.37,C(237,170,97));ball(m,"Beak glint",0,2.10,1.03,.26,.09,.09,C(255,211,136)) elseif kind=="shark" then
  ball(m,"Shark grin",0,1.99,.79,.68,.28,.17,ink);for j=-1,1 do tip(m,"Little tooth",j*.17,2.06,.88,.15,.14,.11,cream,math.pi)end
 else
  ball(m,"Nose",0,2.15,.78,.22,.14,.17,ink)
  if kind~="crab" then for _,sgn in ipairs({-1,1})do limb(m,"Smile",Vector3.new(0,1.98,.79),Vector3.new(sgn*.16,1.94,.77),.047,ink);limb(m,"Smile corner",Vector3.new(sgn*.16,1.94,.77),Vector3.new(sgn*.26,2.00,.75),.047,ink)end end
 end
 if kind=="cat" or kind=="seal" or kind=="otter" then for _,sign in ipairs({-1,1}) do for j=0,1 do limb(m,"Whisker",Vector3.new(sign*.42,2.14-j*.12,.75),Vector3.new(sign*.85,2.19-j*.10,.75),.036,ink)end end end
 if kind~="frog" and kind~="crab" and accessory~="captain" and accessory~="beanie" and accessory~="crown" and accessory~="headphones" then
  for _,sign in ipairs({-1,1}) do ball(m,"Goggle",sign*.30,2.86,.60,.44,.30,.24,C(54,118,141));ball(m,"Lens",sign*.30,2.86,.72,.32,.21,.12,C(141,212,214))end
 end
 -- Distinctive facial markings, not interchangeable painted spheres.
 if kind=="cat" then for _,sgn in ipairs({-1,1})do for j=0,2 do ball(m,"Tabby stripe",sgn*(.63+j*.055),2.73-j*.14,.59-j*.015,.32,.09,.14,f:Lerp(ink,.23),CFrame.Angles(0,0,sgn*.27))end end
 elseif kind=="axolotl" or kind=="seal" then for _,sgn in ipairs({-1,1})do for j=0,2 do ball(m,"Face freckle",sgn*(.45+j*.13),2.17+(j%2)*.09,.80-j*.025,.07,.07,.06,f:Lerp(ink,.24))end end
 elseif kind=="octopus" then for j=0,5 do local a=j*math.pi/5;ball(m,"Pearl skin spot",math.cos(a)*.79,2.50+math.sin(a)*.65,.58,.16,.14,.11,f:Lerp(cream,.28))end
 elseif kind=="pufferfish" then for _,sgn in ipairs({-1,1})do for j=0,2 do ball(m,"Sunspot",sgn*(.69+j*.09),2.62-j*.18,.64-j*.025,.13,.12,.10,f:Lerp(ink,.18))end end
 end
 decorate(m,accessory,suit)
 local headParts={}
 for _,piece in ipairs(m:GetChildren())do
  if piece:IsA("BasePart") and piece.Position.Y>=1.84 then table.insert(headParts,{part=piece,offset=anchor.CFrame:ToObjectSpace(piece.CFrame)})end
 end
 local tag=Instance.new("BillboardGui");tag.Name="PlayerName";tag.Size=UDim2.fromOffset(104,20);tag.StudsOffset=Vector3.new(0,4.1,0);tag.AlwaysOnTop=false;tag.MaxDistance=110;tag.Adornee=anchor;tag.Parent=anchor
 local l=Instance.new("TextLabel");l.Size=UDim2.fromScale(1,1);l.BackgroundColor3=own and C(251,224,155) or C(214,237,223);l.BackgroundTransparency=.12;l.Text=own and "YOU" or name;l.TextColor3=ink;l.TextSize=11;l.Font=Enum.Font.GothamBold;l.TextTruncate=Enum.TextTruncate.AtEnd;l.Parent=tag;local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,6);c.Parent=l
 return {model=m,tag=tag,eyes=eyes,own=own,paws=paws,headParts=headParts,kind=kind}
end
function A.pose(rig,seat,t,stress,reduced,count,emotion)
 local happy=emotion=="cheer" or emotion=="laugh" or emotion=="respect" or emotion=="dance" or emotion=="wave" or emotion=="heart";local scared=stress>.68 or emotion=="panic" or emotion=="cry"
 local variant=rig.kind or (seat.player and seat.player.animal) or "";local tempo=({otter=2.4,axolotl=1.7,cat=2.9,frog=3.2,penguin=1.8,rabbit=3.7,pufferfish=2.2,crab=2.7,seal=1.9,shark=2.1,turtle=1.2,octopus=2.5})[variant] or 2
 local phase=t*(happy and 9 or scared and 12 or tempo)+seat.col*1.3+seat.row
 local bob=reduced and 0 or happy and math.abs(math.sin(phase))*.24 or math.sin(phase)*(scared and .12 or .06)
 if not reduced and not emotion and not scared then bob+=variant=="rabbit" and math.max(0,math.sin(phase*.7))*.09 or variant=="frog" and math.max(0,math.sin(phase*.5))*.12 or 0 end
 local roll=reduced and 0 or emotion=="dance" and math.sin(t*8)*.22 or emotion=="facepalm" and -.16 or emotion=="salute" and .06 or math.sin(phase)*(happy and .075 or scared and .045 or .008)
 rig.model:PivotTo(CFrame.new(seat.x,seat.y+bob,seat.z)*CFrame.Angles(0,0,roll))
 -- Acting beats: curious head turns, worried recoil and happy nods. Only the
 -- closest actors use the articulated pose; crowd rigs keep their silhouettes.
 local detailed=count<=12
 if detailed or rig.headArticulated then
  local yaw=not reduced and detailed and (scared and math.sin(phase*.52)*.14 or happy and math.sin(phase*.34)*.12 or math.sin(t*.8+seat.col)*.18) or 0
  local pitch=not reduced and detailed and (scared and -.09 or happy and math.sin(phase*.55)*.10 or math.sin(phase*.33)*.025) or 0
  local pivot=rig.model:GetPivot()*CFrame.new(0,2.12*seat.scale,0)*CFrame.Angles(pitch,yaw,0)*CFrame.new(0,-2.12*seat.scale,0)
  for _,part in ipairs(rig.headParts)do part.part.CFrame=pivot*CFrame.new(part.offset.Position*seat.scale)*part.offset.Rotation end
  rig.headArticulated=detailed
 end
 if rig.tag.Parent then rig.tag.Enabled=count<=12 or rig.own
 rig.tag.StudsOffset=Vector3.new(0,4.65*seat.scale,0) end
 for _,paw in ipairs(rig.paws) do local arm=0;if emotion=="wave" and paw.sign==1 then arm=-2.2+(reduced and 0 or math.sin(t*14)*.3) elseif emotion=="salute" and paw.sign==1 then arm=-2.4 elseif emotion=="facepalm" and paw.sign==1 then arm=-2.65 elseif emotion=="flex" then arm=-1.55 elseif happy then arm=-.9 elseif not reduced and scared then arm=-.25-math.abs(math.sin(phase+paw.sign))*.32 elseif not reduced and variant=="crab" then arm=-.15-math.abs(math.sin(phase+paw.sign))*.25 end;local offset=paw.offset.Position*seat.scale;paw.part.CFrame=rig.model:GetPivot()*CFrame.new(offset+Vector3.new(0,math.abs(arm)*.18*seat.scale,0))*CFrame.Angles(0,0,paw.sign*arm) end
 local blink=not reduced and ((t+seat.col*.41+seat.row*.19)%4.5)<.12
 for _,e in ipairs(rig.eyes) do
  local v=e.size*seat.scale
  local lid=(blink or emotion=="cry" or emotion=="yawn" or emotion=="facepalm") and .22 or happy and .58 or scared and 1.16 or 1
  e.part.Size=Vector3.new(v.X,v.Y*lid,v.Z);if e.white then local w=e.whiteSize*seat.scale;e.white.Size=Vector3.new(w.X,w.Y*lid,w.Z);e.glint.Transparency=lid<.3 and 1 or 0 end
 end
end
return A
