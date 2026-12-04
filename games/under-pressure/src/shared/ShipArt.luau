-- A matching miniature hull for showroom and passage cinematics.
local C=Color3.fromRGB
local S={}
function S.create(parent,skin)
 local ink=C(35,70,90);local hull=C(table.unpack(skin.color));local trim=C(table.unpack(skin.trim));local m=Instance.new("Model");m.Name="ExpeditionSubmarine";m.Parent=parent
 local function p(n,x,y,z,a,b,c,col,shape)
  local v=Instance.new("Part");v.Name=n;v.Size=Vector3.new(a,b,c);v.Position=Vector3.new(x,y,z);v.Color=col;v.Anchored=true;v.CanCollide=false;v.CanQuery=false;v.CanTouch=false;v.CastShadow=false;v.Shape=shape or Enum.PartType.Ball;v.Parent=m;return v
 end
 m.PrimaryPart=p("Pivot",0,0,0,.05,.05,.05,ink);m.PrimaryPart.Transparency=1
 p("Hull",0,0,0,8.8,3.3,3.4,hull);p("Belly",0,-.83,0,7.6,1.45,3.05,trim);p("Stripe",0,.34,0,8.3,.40,3.42,trim)
 p("Tower",-.6,1.65,0,2.65,2.45,2.10,hull);p("Brim",-.6,2.52,0,2.95,.32,2.27,trim);p("Scope",-.6,3.10,0,.24,1.15,.24,ink,Enum.PartType.Block);p("Scope head",-.6,3.62,.26,.45,.38,.86,trim)
 for i=-1,1 do local x=i*2.35;p("Porthole",x,.32,1.53,1.42,1.42,.35,ink);p("Window",x,.32,1.70,1.14,1.14,.20,C(105,201,221));p("Window shine",x-.16,.60,1.82,.27,.35,.05,C(225,248,241))end
 p("Bow",-4.1,0,0,1.8,2.8,2.75,hull);p("Propeller",4.35,0,0,.7,.7,.7,ink)
 for _,y in ipairs({-1,1})do p("Propeller fin",4.7,y*.68,0,.18,1.22,.70,trim)end
 return m
end
return S
