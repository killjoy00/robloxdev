-- An original modular submarine environment. No external asset IDs or cross-game dependencies.
local Lighting=game:GetService("Lighting")
local Workspace=game:GetService("Workspace")
local I={}
local C=Color3.fromRGB
local colors={navy=C(21,43,57),steel=C(53,89,103),teal=C(38,113,128),trim=C(223,168,79),dark=C(12,29,43),light=C(127,226,222)}
local function part(parent,name,size,cf,color,material,collide,shape)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material or Enum.Material.SmoothPlastic;p.Anchored=true;p.CanCollide=collide==true;p.CanTouch=false;p.CanQuery=collide==true;p.CastShadow=true
 if shape then p.Shape=shape end
 p.Parent=parent;return p
end
local function box(parent,name,x,y,z,sx,sy,sz,color,mat,collide)
 return part(parent,name,Vector3.new(sx,sy,sz),CFrame.new(x,y,z),color,mat,collide)
end
local function beam(parent,name,a,b,r,color,mat)
 local d=b-a
 return part(parent,name,Vector3.new(d.Magnitude,r,r),CFrame.lookAt((a+b)/2,b)*CFrame.Angles(0,math.pi/2,0),color,mat,false,Enum.PartType.Cylinder)
end
local function ring(parent,name,center,radius,thickness,color,n)
 for j=1,n do
  local a=(j-1)*2*math.pi/n;local b=j*2*math.pi/n
  beam(parent,name,center+Vector3.new(math.cos(a)*radius,math.sin(a)*radius,0),center+Vector3.new(math.cos(b)*radius,math.sin(b)*radius,0),thickness,color,Enum.Material.Metal)
 end
end
local function light(parent,color,range,brightness)
 local l=Instance.new("PointLight");l.Color=color;l.Range=range;l.Brightness=brightness;l.Shadows=false;l.Parent=parent;return l
end
local function surface(parent,name,heading,sub)
 local g=Instance.new("SurfaceGui");g.Name=name;g.Face=Enum.NormalId.Back;g.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;g.PixelsPerStud=45;g.LightInfluence=0;g.Parent=parent
 local bg=Instance.new("Frame");bg.Size=UDim2.fromScale(1,1);bg.BackgroundColor3=C(7,26,39);bg.BorderSizePixel=0;bg.Parent=g
 local function label(text,y,h,col)
  local t=Instance.new("TextLabel");t.BackgroundTransparency=1;t.Position=UDim2.fromScale(.04,y);t.Size=UDim2.fromScale(.92,h);t.Text=text;t.Font=Enum.Font.GothamBold;t.TextScaled=true;t.TextColor3=col;t.TextWrapped=true;t.Parent=bg;return t
 end
 return label(heading,.04,.55,colors.light),label(sub,.61,.34,C(245,193,96))
end
function I.build()
 local old=Workspace:FindFirstChild("UnderPressureInterior");if old then old:Destroy() end
 local model=Instance.new("Model");model.Name="UnderPressureInterior";model.Parent=Workspace
 Lighting.ClockTime=0;Lighting.Brightness=2;Lighting.Ambient=C(70,101,121);Lighting.OutdoorAmbient=C(38,72,102);Lighting.FogColor=C(15,44,66);Lighting.FogStart=50;Lighting.FogEnd=180
 local grading=Instance.new("ColorCorrectionEffect");grading.Name="UnderPressureGrade";grading.Contrast=.08;grading.Saturation=.08;grading.TintColor=C(222,248,255);grading.Parent=Lighting
 local bloom=Instance.new("BloomEffect");bloom.Name="UnderPressureBloom";bloom.Intensity=.25;bloom.Size=18;bloom.Threshold=1.4;bloom.Parent=Lighting
 local metal=Enum.Material.Metal;local smooth=Enum.Material.SmoothPlastic;local neon=Enum.Material.Neon
 box(model,"Main deck",0,-.5,0,68,1,46,colors.steel,metal,true)
 box(model,"Ceiling",0,21,0,68,1,46,colors.navy,metal,true)
 -- Side bulkheads and front wall; segmented rear wall leaves actual window openings.
 for _,x in ipairs({-34,34}) do
  box(model,"Side bulkhead",x,10.5,0,1,21,46,colors.navy,metal,true)
  for z=-18,18,9 do
   box(model,"Wall panel",x*.976,6,z,.65,10,7,colors.steel,metal)
   box(model,"Panel accent",x*.96,11.5,z,.65,.28,7,colors.trim,metal)
  end
 end
 box(model,"Forward bulkhead",0,10.5,23,68,21,1,colors.navy,metal,true)
 box(model,"Window lower wall",0,3,-23,68,6,1.6,colors.steel,metal,true)
 box(model,"Window upper wall",0,18.5,-23,68,5,1.6,colors.steel,metal,true)
 for _,x in ipairs({-32,-12,12,32}) do box(model,"Structural mullion",x,11,-23,5,12,1.6,colors.steel,metal,true) end
 -- Three panoramic portholes, ring bolts, inset emissive rims and ocean beyond.
 local exterior=Instance.new("Model");exterior.Name="OceanVista";exterior.Parent=model
 box(exterior,"Distant sea",0,15,-65,115,65,1,C(10,68,96),neon)
 box(exterior,"Seabed",0,-5,-43,118,2,43,C(11,40,56),smooth)
 for i=1,18 do
  local x=-49+(i*17)%99;local z=-37-(i*7)%23
  local rock=box(exterior,"Rock silhouette",x,-1.5,z,3+i%6,3+i%8,4+i%3,C(13+i%3*5,52+i%4*4,69+i%3*5),Enum.Material.Slate)
  rock.CFrame*=CFrame.Angles(0,i*.7,i*.12)
 end
 for _,x in ipairs({-22,0,22}) do
  local center=Vector3.new(x,11,-22)
  ring(model,"Brass porthole rim",center,5.25,.95,colors.trim,24)
  ring(model,"Inner gasket",center+Vector3.new(0,0,.25),4.65,.42,colors.dark,24)
  local glass=part(model,"PressureGlass",Vector3.new(.4,10,10),CFrame.new(center)*CFrame.Angles(0,math.pi/2,0),C(79,190,216),Enum.Material.Glass,false,Enum.PartType.Cylinder);glass.Transparency=.66;glass.Reflectance=.13;glass.CastShadow=false
  box(model,"Window safety barrier",x,11,-22.5,14,12,.2,colors.dark,smooth,true).Transparency=1
  for j=0,11 do local a=j*math.pi/6;part(model,"Rim bolt",Vector3.new(.38,.38,.38),CFrame.new(center+Vector3.new(math.cos(a)*5.25,math.sin(a)*5.25,.58)),C(247,207,126),metal,false,Enum.PartType.Ball) end
  for j=1,12 do
   local bubble=part(exterior,"CurrentBubble",Vector3.new(.17+j%4*.12,.17+j%4*.12,.17+j%4*.12),CFrame.new(x-5+j%5*2,6+j%6*1.8,-29-j%4*2),C(135,225,236),neon,false,Enum.PartType.Ball);bubble.Transparency=.65;bubble.CastShadow=false
   bubble:SetAttribute("BaseY",bubble.Position.Y);bubble:SetAttribute("Seed",j+x+30)
  end
 end
 -- Arched ribs follow the walls and ceiling, creating a real pressure vessel silhouette.
 for z=-18,18,9 do
  local points={Vector3.new(-32,1,z),Vector3.new(-32,13,z),Vector3.new(-25,19,z),Vector3.new(-12,20,z),Vector3.new(12,20,z),Vector3.new(25,19,z),Vector3.new(32,13,z),Vector3.new(32,1,z)}
  for j=1,#points-1 do
   beam(model,"Pressure rib",points[j],points[j+1],1.15,colors.teal,metal)
   beam(model,"Rib trim",points[j]+Vector3.new(0,-.4,.4),points[j+1]+Vector3.new(0,-.4,.4),.22,colors.trim,metal)
  end
 end
 -- Deck grating, recessed walkways, hazard stripes and floor lights.
 for x=-26,26,4 do for z=-15,15,5 do
  box(model,"Deck tile",x,.035,z,3.8,.07,4.8,C(46+((x+26)%8)*2,76,88),metal)
 end end
 for _,x in ipairs({-15,15}) do
  box(model,"Walkway edge",x,.085,0,.22,.09,34,colors.light,neon)
  for z=-16,16,2 do
   local stripe=box(model,"Hazard stripe",x+(x<0 and -1 or 1),.09,z,1.1,.08,.65,colors.trim,metal);stripe.CFrame*=CFrame.Angles(0,.5,0)
  end
 end
 -- Visible consoles and a giant bridge depth display.
 box(model,"Bridge console base",0,2.1,15,13,4.2,4,colors.navy,metal,true)
 local console=box(model,"Bridge console top",0,4.4,14.8,14,.65,4.6,colors.steel,metal);console.CFrame*=CFrame.Angles(math.rad(7),0,0)
 for i=-5,5 do
  box(model,"Console key",i,4.83,14.5,.65,.19,.62,i%3==0 and colors.trim or colors.light,neon)
 end
 local screen=box(model,"Main status screen",0,11.8,22.1,17,6,.7,colors.dark,metal)
 -- Screen faces into room (towards negative Z): rotate the sign's back face inward.
 screen.CFrame*=CFrame.Angles(0,math.pi,0)
 local heading,sub=surface(screen,"BridgeDisplay","READY ROOM","UNDER PRESSURE")
 box(model,"Screen top trim",0,15.1,21.6,18,.35,.65,colors.trim,metal)
 for _,x in ipairs({-22,22}) do
  box(model,"Side console",x,2.1,16,7,4.2,3.4,colors.teal,metal,true)
  local monitor=box(model,"Telemetry screen",x,5,16.4,5,2,.5,colors.dark,metal);monitor.CFrame*=CFrame.Angles(0,math.pi,0)
  surface(monitor,"Telemetry","HULL / O₂","EXPEDITION 01")
  for i=-2,2 do box(model,"Switch",x+i*.8,4.35,15.1,.4,.22,.6,i%2==0 and colors.light or colors.trim,neon) end
 end
 -- Pipe network, wheel valves, overhead utility lamps, red emergency beacons.
 for _,x in ipairs({-30,30}) do
  beam(model,"Main coolant pipe",Vector3.new(x,16,-20),Vector3.new(x,16,20),1.25,colors.teal,metal)
  beam(model,"Aux pipe",Vector3.new(x*.94,18,-20),Vector3.new(x*.94,18,20),.55,colors.trim,metal)
  for z=-15,15,10 do
   box(model,"Pipe bracket",x,16,z,1.5,1.6,.5,colors.steel,metal)
  end
 end
 for _,x in ipairs({-25,25}) do
  local center=Vector3.new(x,8,20.8)
  ring(model,"Valve wheel",center,1.35,.27,C(218,105,68),12)
  beam(model,"Valve spoke",center+Vector3.new(-1.35,0,0),center+Vector3.new(1.35,0,0),.22,colors.trim,metal)
  beam(model,"Valve spoke",center+Vector3.new(0,-1.35,0),center+Vector3.new(0,1.35,0),.22,colors.trim,metal)
 end
 for z=-14,14,7 do
  for _,x in ipairs({-13,13}) do
   local mount=box(model,"Overhead lamp mount",x,19.4,z,7,.65,1.5,colors.dark,metal)
   local bulb=box(model,"Overhead lamp",x,18.95,z,6.6,.35,1.1,colors.light,neon);light(bulb,colors.light,21,1.3)
  end
 end
 for _,x in ipairs({-27,27}) do
  for _,z in ipairs({-18,18}) do
   local beacon=part(model,"AlarmBeacon",Vector3.new(1,1.8,1),CFrame.new(x,15,z),C(255,100,64),neon,false);light(beacon,C(255,75,50),23,0);beacon.Transparency=.8
   box(model,"Alarm mount",x,14,z,1.5,.45,1.5,colors.dark,metal)
  end
 end
 -- Eight distinct escape bays along the side walls; nonblocking decorative hatches.
 for i=1,8 do
  local side=i<=4 and -1 or 1;local z=-13+((i-1)%4)*8.5;local x=side*31.8
  box(model,"Pod housing",x,5,z,2.4,9.4,5.7,colors.dark,metal)
  box(model,"Pod shell",x-side*.75,5,z,1.4,8.7,4.9,C(231,169,72),metal)
  local glass=part(model,"Pod window",Vector3.new(.35,2.8,2.8),CFrame.new(x-side*1.65,6,z),C(83,173,192),Enum.Material.Glass,false,Enum.PartType.Cylinder);glass.Transparency=.18
  box(model,"Pod handle",x-side*1.65,3.8,z, .35,.45,1.7,colors.dark,metal)
  local lamp=box(model,"PodIndicator",x-side*1.75,8.7,z,.35,.55,.8,C(110,235,185),neon);lamp:SetAttribute("PodIndex",i)
 end
 -- Additional layered art kit: engine manifolds, brass instruments, benches and hatch numbers.
 for _,side in ipairs({-1,1}) do
  local x=side*28
  local manifold=box(model,"Coolant manifold",x,3,-19,5.6,5.6,4.2,colors.teal,metal,true)
  box(model,"Manifold cap",x,6.05,-19,6,.55,4.4,colors.trim,metal)
  for j=1,3 do
   local xx=x-2+j
   beam(model,"Copper coolant return",Vector3.new(xx,6,-19),Vector3.new(xx,12,-19),.63,C(198,124,72),metal)
   beam(model,"Coolant elbow",Vector3.new(xx,12,-19),Vector3.new(xx+side*3,12,-19),.63,C(198,124,72),metal)
   for yy=7,11,2 do box(model,"Flange",xx,yy,-19,1.1,.24,1.1,colors.steel,metal) end
  end
  local bench=box(model,"Crew bench seat",side*20,1.7,10,6,.65,2.5,C(117,159,155),smooth,true)
  box(model,"Crew bench backing",side*20,3.15,11.05,6,2.5,.45,colors.teal,smooth,true)
  for xx=-2,2,4 do box(model,"Bench foot",side*20+xx,.75,10,.65,1.5,2,colors.dark,metal,true) end
 end
 for i=1,8 do
  local side=i<=4 and -1 or 1;local z=-13+((i-1)%4)*8.5;local x=side*29.5
  local sign=box(model,"Bay ID",x,10.6,z,.3,.85,2.6,colors.dark,smooth);sign.CFrame*=CFrame.Angles(0,side*math.pi/2,0)
  surface(sign,"BayNumber",string.format("%02d",i),"LIFEPOD")
  for yy=2,8,3 do box(model,"Pod hinge",x+side*.35,yy,z+2.1,.6,.75,.42,colors.steel,metal) end
 end
 -- Floor hatches with concentric brass rings, bolts, and nonsolid trim.
 for _,z in ipairs({-10,6}) do
  local hatch=part(model,"Service hatch",Vector3.new(.12,4.8,4.8),CFrame.new(0,.12,z)*CFrame.Angles(0,0,math.pi/2),colors.dark,metal,false,Enum.PartType.Cylinder)
  local lip=part(model,"Hatch brass trim",Vector3.new(.08,4.35,4.35),hatch.CFrame+CFrame.new(0,.09,0).Position,colors.trim,metal,false,Enum.PartType.Cylinder)
  local inset=part(model,"Hatch inset",Vector3.new(.08,3.94,3.94),hatch.CFrame+Vector3.new(0,.15,0),colors.steel,metal,false,Enum.PartType.Cylinder)
  for j=0,7 do local a=j*math.pi/4;box(model,"Hatch bolt",math.cos(a)*2.05,.23,z+math.sin(a)*2.05,.24,.13,.24,colors.dark,metal) end
 end
 -- Large analog pressure gauge on the bridge.
 local gaugeCenter=Vector3.new(-10.8,10.6,21.45)
 ring(model,"Pressure gauge rim",gaugeCenter,2.5,.42,colors.trim,24)
 local face=part(model,"Pressure gauge dial",Vector3.new(.15,4.8,4.8),CFrame.new(gaugeCenter)*CFrame.Angles(0,math.pi/2,0),C(19,42,53),smooth,false,Enum.PartType.Cylinder)
 local needle=beam(model,"PressureNeedle",gaugeCenter+Vector3.new(0,0,-.2),gaugeCenter+Vector3.new(0,1.65,-.2),.16,C(247,194,91),neon)
 needle:SetAttribute("DialCenter",gaugeCenter+Vector3.new(0,0,-.25))
 for j=0,10 do local a=math.rad(210-j*24);local d=Vector3.new(math.cos(a),math.sin(a),0);beam(model,"Dial marking",gaugeCenter+d*1.8+Vector3.new(0,0,-.19),gaugeCenter+d*2.12+Vector3.new(0,0,-.19),.13,j>7 and C(240,126,73) or C(191,226,216),neon) end
 box(model,"Gauge caption",gaugeCenter.X,7.25,21.7,4,.7,.25,colors.dark,smooth)
 local caption=model:FindFirstChild("Gauge caption");caption.CFrame*=CFrame.Angles(0,math.pi,0);surface(caption,"PressureCaption","HULL LOAD","")
 -- Leak emitters are cosmetic, enabled by public depth on clients.
 for _,x in ipairs({-29,29}) do
  local nozzle=box(model,"Leak nozzle",x,15,-11,.5,.5,.5,colors.steel,metal)
  local emitter=Instance.new("ParticleEmitter");emitter.Name="LeakFX";emitter.Enabled=false;emitter.Rate=27;emitter.Lifetime=NumberRange.new(.35,.8);emitter.Speed=NumberRange.new(8,15);emitter.Acceleration=Vector3.new(0,-23,0);emitter.SpreadAngle=Vector2.new(24,20);emitter.EmissionDirection=Enum.NormalId.Bottom;emitter.Color=ColorSequence.new(C(170,233,255));emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.14),NumberSequenceKeypoint.new(1,.04)});emitter.Transparency=NumberSequence.new(.2,.85);emitter.Parent=nozzle
 end
 local spawn=Instance.new("SpawnLocation");spawn.Name="CrewSpawn";spawn.Anchored=true;spawn.Size=Vector3.new(16,1,12);spawn.Position=Vector3.new(0,.5,-4);spawn.Transparency=1;spawn.CanCollide=false;spawn.Neutral=true;spawn.Duration=0;spawn.Parent=model
 model:SetAttribute("ArtReady",true)
 return {model=model,heading=heading,sub=sub}
end
function I.refresh(interior,s)
 local aboard=0
 for _,p in pairs(s.players) do if p.status=="aboard" or s.phase=="lobby" and p.status=="ready" then aboard+=1 end end
 interior.heading.Text=s.phase=="dive" and tostring(s.turn*100).." M  /  DIVE "..s.round.."/6" or s.phase=="lobby" and "READY ROOM" or s.last and s.last.imploded and "HULL FAILURE" or s.phase=="finished" and "EXPEDITION COMPLETE" or "DIVE COMPLETE"
 interior.sub.Text=tostring(aboard).." CREW  •  "..(s.phase=="dive" and (s.turn>=6 and "CRITICAL PRESSURE" or "DESCENDING") or "STANDBY")
end
return I
