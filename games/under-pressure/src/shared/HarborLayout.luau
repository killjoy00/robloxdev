-- World layout and boarding geometry, shared by the art and server policy.
local L={}
L.originZ=460
L.bays={kelp={x=-40,z=-25},coral={x=0,z=-25},practice={x=40,z=-25},mega={x=80,z=-25}}
L.order={"kelp","coral","practice","mega"}
L.shells={{id="lighthouse",x=-54,z=4},{id="school",x=-49,z=43},{id="postcard",x=21,z=41},{id="workshop",x=53,z=31},{id="pier",x=-30,z=-22}}
function L.inBay(key,x,z)
 local b=L.bays[key];return b~=nil and math.abs(x-b.x)<=15 and z>=-32 and z<=-7
end
function L.onDock(x,z)
 if math.abs(x)<=60 and z>=-15 and z<=83 then return true end
 if x>=60 and x<=95 and z>=-15 and z<=0 then return true end
 for _,b in pairs(L.bays)do if math.abs(x-b.x)<=13 and z>=-31 and z<=-12 then return true end end
 return false
end
return L
