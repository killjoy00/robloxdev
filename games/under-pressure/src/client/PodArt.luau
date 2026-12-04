-- The same pod models are used in the locker and resolved escape animations.
local Layout=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CrewLayout"))
local P={}
local C=Color3.fromRGB
local colors={C(242,174,98),C(97,189,175),C(231,127,136),C(163,148,212),C(113,182,221),C(236,161,185),C(146,191,125),C(243,212,123),C(82,109,146),C(239,183,154),C(153,114,165),C(183,220,225),C(232,181,60),C(47,72,128),C(119,150,211)}
local ink=C(40,80,96)
function P.create(parent,q)
 local _,index=Layout.kind(q.id,q.animal,q.suit);local color=colors[index];local style=q.pod or "classic"
 local model=Instance.new("Model");model.Name="EscapePod_"..q.id;model:SetAttribute("DiverId",q.id);model:SetAttribute("PodStyle",style);model.Parent=parent
 local function piece(name,size,position,col,shape,alpha)
  local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=CFrame.new(position);p.Color=col;p.Shape=shape or Enum.PartType.Ball;p.Material=Enum.Material.SmoothPlastic;p.Transparency=alpha or 0;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Parent=model;return p
 end
 local base=piece("PodPivot",Vector3.one*.15,Vector3.zero,ink,nil,1);model.PrimaryPart=base
 if style=="bubble" then
  piece("Bubble shell",Vector3.new(2.65,3,2.65),Vector3.new(0,.1,0),C(152,221,224),nil,.3)
  piece("Bubble base",Vector3.new(2.1,.65,2.1),Vector3.new(0,-1.15,0),color)
 elseif style=="rocket" then
  piece("Rocket body",Vector3.new(1.75,3.6,1.75),Vector3.zero,color)
  piece("Rocket nose",Vector3.new(1.05,1.3,1.05),Vector3.new(0,1.47,0),C(240,166,130))
  for _,sgn in ipairs({-1,1}) do local fin=piece("Rocket fin",Vector3.new(.68,1.25,.43),Vector3.new(sgn*.89,-1.2,0),C(240,166,130),Enum.PartType.Block);fin.CFrame*=CFrame.Angles(0,0,sgn*.28)end
 elseif style=="shell" then
  piece("Pearl shell",Vector3.new(3.1,2.8,2.4),Vector3.zero,C(242,191,161));for i=-2,2 do piece("Shell ridge",Vector3.new(.35,2.5,.45),Vector3.new(i*.45,0,1),color)end
 elseif style=="jelly" then
  piece("Jelly canopy",Vector3.new(2.8,1.75,2.65),Vector3.new(0,.65,0),C(184,159,228),nil,.15);piece("Jelly cabin",Vector3.new(1.9,2.05,1.9),Vector3.new(0,-.18,0),color);for i=0,5 do local angle=i*math.pi/3;piece("Jelly tassel",Vector3.new(.24,.9,.24),Vector3.new(math.cos(angle),-1.25,math.sin(angle)),C(175,214,231))end
 elseif style=="lantern" then
  piece("Lantern capsule",Vector3.new(2.4,3.05,2.4),Vector3.zero,C(121,202,190),nil,.20);piece("Lantern base",Vector3.new(2.55,.58,2.55),Vector3.new(0,-1.35,0),color);piece("Lantern cap",Vector3.new(2.4,.62,2.4),Vector3.new(0,1.28,0),C(245,209,127));for i=0,5 do local a=i*math.pi/3;piece("Lantern rib",Vector3.new(.20,2.7,.20),Vector3.new(math.cos(a)*1.08,0,math.sin(a)*1.08),ink,Enum.PartType.Block)end
 elseif style=="teacup" then
  piece("Cup",Vector3.new(2.75,1.75,2.4),Vector3.new(0,-.4,0),color)
  piece("Saucer",Vector3.new(3.1,.27,2.7),Vector3.new(0,-1.28,0),C(245,226,184))
  for j=0,7 do local a=j*math.pi/7;piece("Handle",Vector3.one*.3,Vector3.new(1.19+math.sin(a)*.85,-.35+math.cos(a)*.55,0),color)end
  piece("Cup dome",Vector3.new(1.8,1.75,1.8),Vector3.new(0,.53,0),C(163,224,224),nil,.35)
 else
  piece("Capsule",Vector3.new(2.2,3.45,2.2),Vector3.zero,color)
  piece("Bottom band",Vector3.new(2.15,.5,2.15),Vector3.new(0,-1.12,0),ink)
 end
 local windowY=style=="teacup" and .55 or .43
 piece("Porthole rim",Vector3.new(1.13,1.13,.26),Vector3.new(0,windowY,1.0),ink)
 piece("Porthole",Vector3.new(.93,.93,.32),Vector3.new(0,windowY,1.13),C(182,229,224))
 return model
end
return P
