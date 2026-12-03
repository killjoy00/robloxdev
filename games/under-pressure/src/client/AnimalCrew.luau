-- Original compact animal models, no external assets; one rig per active player ID.
local A={}
local C=Color3.fromRGB
local ink=C(37,66,80)
local suits={C(242,174,98),C(97,189,175),C(231,127,136),C(163,148,212),C(113,182,221),C(236,161,185),C(146,191,125),C(243,212,123)}
local fur={otter=C(185,136,100),axolotl=C(244,180,196),cat=C(244,197,140),frog=C(147,201,137),penguin=C(82,109,135),rabbit=C(234,217,209),pufferfish=C(240,206,125),crab=C(237,139,129)}
local cream=C(255,241,207)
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
function A.create(root,id,name,kind,colorIndex,own)
 local m=Instance.new("Model");m.Name="Animal_"..id;m:SetAttribute("PlayerId",id);m:SetAttribute("Species",kind);m.Parent=root
 local f=fur[kind];local suit=suits[colorIndex]
 local anchor=part(m,"SeatPivot",Vector3.zero,Vector3.new(.1,.1,.1),ink);anchor.Transparency=1;m.PrimaryPart=anchor
 ball(m,"Vest",0,1.05,0,1.58,1.55,1.06,suit)
 part(m,"Vest pocket",Vector3.new(0,1.13,.54),Vector3.new(.61,.42,.09),cream)
 for _,sign in ipairs({-1,1}) do
  ball(m,"Paw",sign*.86,.95,.16,.45,.78,.47,f,CFrame.Angles(0,0,sign*.18))
  ball(m,"Boot",sign*.49,.30,.22,.66,.45,.8,ink)
 end
 ball(m,"Face",0,2.31,0,2.04,1.68,1.44,f)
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
 elseif kind=="otter" or kind=="rabbit" or kind=="cat" or kind=="pufferfish" or kind=="frog" then
  ball(m,"Muzzle",0,2.04,.58,1.05,.59,.39,cream)
 end
 local eyes={}
 if kind~="crab" then
  for _,sign in ipairs({-1,1}) do local y=kind=="frog" and 2.98 or 2.49;local x=kind=="frog" and sign*.58 or sign*.35;local z=kind=="frog" and .43 or .72;local eye=ball(m,"Eye",x,y,z,.18,.25,.13,ink);table.insert(eyes,{part=eye,size=eye.Size});ball(m,"Eye glint",x-.035,y+.04,z+.063,.055,.055,.045,C(255,255,239))end
 end
 if kind=="penguin" then tip(m,"Beak",0,2.04,.84,.44,.31,.41,C(237,170,97),math.pi) else
  ball(m,"Nose",0,2.15,.78,.22,.14,.17,ink)
 end
 if kind=="cat" then for _,sign in ipairs({-1,1}) do for j=0,1 do limb(m,"Whisker",Vector3.new(sign*.42,2.14-j*.12,.75),Vector3.new(sign*.85,2.19-j*.10,.75),.036,ink)end end end
 if kind~="frog" and kind~="crab" then
  for _,sign in ipairs({-1,1}) do ball(m,"Goggle",sign*.30,2.86,.60,.44,.30,.24,C(54,118,141));ball(m,"Lens",sign*.30,2.86,.72,.32,.21,.12,C(141,212,214))end
 end
 local tag=Instance.new("BillboardGui");tag.Name="PlayerName";tag.Size=UDim2.fromOffset(104,20);tag.StudsOffset=Vector3.new(0,4.1,0);tag.AlwaysOnTop=false;tag.MaxDistance=110;tag.Adornee=anchor;tag.Parent=anchor
 local l=Instance.new("TextLabel");l.Size=UDim2.fromScale(1,1);l.BackgroundColor3=own and C(251,224,155) or C(214,237,223);l.BackgroundTransparency=.12;l.Text=own and "YOU" or name;l.TextColor3=ink;l.TextSize=11;l.Font=Enum.Font.GothamBold;l.TextTruncate=Enum.TextTruncate.AtEnd;l.Parent=tag;local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,6);c.Parent=l
 return {model=m,tag=tag,eyes=eyes,own=own}
end
function A.pose(rig,seat,t,stress,reduced,count,emotion)
 local happy=emotion=="cheer" or emotion=="laugh" or emotion=="respect";local scared=stress>.68 or emotion=="panic"
 local phase=t*(happy and 9 or scared and 12 or 2)+seat.col*1.3+seat.row
 local bob=reduced and 0 or happy and math.abs(math.sin(phase))*.24 or math.sin(phase)*(scared and .12 or .06)
 local roll=reduced and 0 or math.sin(phase)*(happy and .075 or scared and .045 or .008)
 rig.model:PivotTo(CFrame.new(seat.x,seat.y+bob,seat.z)*CFrame.Angles(0,0,roll))
 rig.tag.Enabled=count<=12 or rig.own
 rig.tag.StudsOffset=Vector3.new(0,4.3*seat.scale,0)
 local blink=not reduced and ((t+seat.col*.41+seat.row*.19)%4.5)<.12
 for _,e in ipairs(rig.eyes) do
  local v=e.size*seat.scale
  e.part.Size=Vector3.new(v.X,v.Y*(blink and .22 or happy and .5 or scared and 1.3 or 1),v.Z)
 end
end
return A
