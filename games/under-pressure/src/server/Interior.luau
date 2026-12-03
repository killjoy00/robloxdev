-- Matte pastel cabin, designed as a tiered seated stage with panoramic views.
local Lighting=game:GetService("Lighting")
local Workspace=game:GetService("Workspace")
local I={}
local C=Color3.fromRGB
local rim=C(45,113,132)
local mint=C(170,215,206)
local cream=C(236,229,201)
local function part(root,name,size,cf,color,mat,shape,alpha)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=mat or Enum.Material.SmoothPlastic;p.Shape=shape or Enum.PartType.Block;p.Transparency=alpha or 0;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Parent=root;return p
end
local function box(root,name,x,y,z,sx,sy,sz,color,mat,alpha)
 return part(root,name,Vector3.new(sx,sy,sz),CFrame.new(x,y,z),color,mat,nil,alpha)
end
local function segment(root,name,a,b,r,color)
 return part(root,name,Vector3.new((a-b).Magnitude,r,r),CFrame.lookAt((a+b)/2,b)*CFrame.Angles(0,math.pi/2,0),color,Enum.Material.SmoothPlastic,Enum.PartType.Cylinder)
end
local function roundedWindow(root,x,y,z,w,h,r)
 local points={}
 for _,corner in ipairs({{x+w/2-r,y+h/2-r,0},{x-w/2+r,y+h/2-r,90},{x-w/2+r,y-h/2+r,180},{x+w/2-r,y-h/2+r,270}}) do
  for j=0,5 do local a=math.rad(corner[3]+j*18);table.insert(points,Vector3.new(corner[1]+math.cos(a)*r,corner[2]+math.sin(a)*r,z))end
 end
 for j=1,#points do segment(root,"Soft window frame",points[j],points[j%#points+1],.85,rim)end
 box(root,"Window glass",x,y,z-.12,w-.9,h-.9,.15,C(116,201,220),Enum.Material.Glass,.78)
end
local function lamp(root,name,x,y,z,color,brightness)
 local b=box(root,name,x,y,z,4.3,.55,1.3,color,Enum.Material.Neon)
 local l=Instance.new("PointLight");l.Color=color;l.Range=24;l.Brightness=brightness;l.Shadows=false;l.Parent=b;return b
end
local function display(root)
 local screen=box(root,"Cabin display",0,19,-20,18,3.7,.45,rim)
 local surface=Instance.new("SurfaceGui");surface.Face=Enum.NormalId.Back;surface.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;surface.PixelsPerStud=40;surface.LightInfluence=0;surface.Parent=screen
 local frame=Instance.new("Frame");frame.Size=UDim2.fromScale(1,1);frame.BackgroundColor3=rim;frame.BorderSizePixel=0;frame.Parent=surface
 local function label(y,h,color)
  local t=Instance.new("TextLabel");t.BackgroundTransparency=1;t.Position=UDim2.fromScale(.03,y);t.Size=UDim2.fromScale(.94,h);t.TextColor3=color;t.TextScaled=true;t.Font=Enum.Font.GothamBold;t.Parent=frame;return t
 end
 return label(.05,.54,C(244,247,226)),label(.61,.32,C(189,232,218))
end
function I.build()
 local model=Instance.new("Model");model.Name="UnderPressureInterior";model.Parent=Workspace
 Lighting.ClockTime=12;Lighting.Brightness=2;Lighting.Ambient=C(144,178,181);Lighting.OutdoorAmbient=C(102,155,181);Lighting.FogColor=C(39,85,117);Lighting.FogStart=180;Lighting.FogEnd=280
 local grade=Instance.new("ColorCorrectionEffect");grade.Name="UnderPressureGrade";grade.Contrast=.02;grade.Saturation=.05;grade.TintColor=C(240,251,240);grade.Parent=Lighting
 box(model,"Cabin deck",0,-.55,0,68,1,48,C(128,185,181))
 box(model,"Ceiling",0,25,0,68,1,48,mint)
 box(model,"Window lower wall",0,2.4,-23,68,4.8,1.1,mint)
 box(model,"Window upper wall",0,22,-23,68,5,1.1,mint)
 for _,x in ipairs({-33,-12,12,33}) do box(model,"Window column",x,13,-23,3,18,1.2,cream)end
 for _,x in ipairs({-22,0,22}) do roundedWindow(model,x,12,-22.5,20,15.1,3.6)end
 for _,x in ipairs({-34,34}) do
  box(model,"Side shell",x,12.5,0,1,25,48,mint)
  for z=-16,16,8 do box(model,"Side trim",x*.97,10,z,.45,13,5.5,C(119,188,187)) end
 end
 -- Cutaway front: the camera must see the whole cabin without looking through a wall.
 box(model,"Front lip",0,-.15,23.9,68,.55,1,mint)
 for _,x in ipairs({-23,0,23}) do lamp(model,"Overhead lamp",x,23,-2,C(255,237,183),.8)end
 for _,x in ipairs({-28,28}) do
  for _,z in ipairs({-16,15}) do local alarm=lamp(model,"AlarmBeacon",x,20,z,C(247,131,120),0);alarm.Transparency=.9 end
 end
 local heading,sub=display(model)
 -- Minimal rounded pod doors on either side, replacing industrial brass bays.
 for i=1,8 do
  local side=i<=4 and -1 or 1;local x=side*32.6;local z=-13+((i-1)%4)*8.2
  box(model,"Pod frame",x,4.7,z,1.2,9,5.2,rim)
  box(model,"Pod door",x-side*.45,4.7,z,.6,8.1,4.5,C(135,199,190))
  part(model,"Pod porthole",Vector3.new(.35,2.8,2.8),CFrame.new(x-side*.85,6,z),C(116,180,205),Enum.Material.Glass,Enum.PartType.Cylinder,.2)
  local indicator=box(model,"PodIndicator",x-side*.9,8.6,z,.4,.45,.85,C(131,216,166),Enum.Material.Neon);indicator:SetAttribute("PodIndex",i)
 end
 -- Ocean models remain outside the three windows.
 local exterior=Instance.new("Model");exterior.Name="OceanVista";exterior.Parent=model
 box(exterior,"Distant sea",0,15,-65,118,65,1,C(69,151,179),Enum.Material.Neon)
 box(exterior,"Seabed",0,-5,-44,118,2,44,C(68,123,142))
 for i=1,22 do
  local x=-48+(i*17)%97;local z=-31-(i*7)%25
  local rock=part(exterior,"Rounded reef",Vector3.new(3+i%6,3+i%7,4+i%3),CFrame.new(x,-1.8,z),C(61+i%3*14,115+i%4*9,143+i%3*10),nil,Enum.PartType.Ball)
  if i%2==0 then
   for j=-1,1 do segment(exterior,"Coral branch",Vector3.new(x,0,z),Vector3.new(x+j*1.4,2.5+math.abs(j),z),.48,C(235,144,154))end
  end
 end
 for i=1,36 do
  local bubble=part(exterior,"CurrentBubble",Vector3.one*(.18+i%4*.12),CFrame.new(-30+i%12*5,6+i%6*1.8,-29-i%4*3),C(201,238,231),Enum.Material.Neon,Enum.PartType.Ball,.7)
  bubble:SetAttribute("BaseY",bubble.Position.Y);bubble:SetAttribute("Seed",i)
 end
 for _,x in ipairs({-30,30}) do
  local nozzle=box(model,"Leak nozzle",x,17,-14,.5,.5,.5,rim)
  local emitter=Instance.new("ParticleEmitter");emitter.Name="LeakFX";emitter.Enabled=false;emitter.Rate=16;emitter.Lifetime=NumberRange.new(.35,.75);emitter.Speed=NumberRange.new(5,11);emitter.Acceleration=Vector3.new(0,-20,0);emitter.SpreadAngle=Vector2.new(18,16);emitter.EmissionDirection=Enum.NormalId.Bottom;emitter.Color=ColorSequence.new(C(194,245,243));emitter.Size=NumberSequence.new(.14,.04);emitter.Transparency=NumberSequence.new(.3,.9);emitter.Parent=nozzle
 end
 model:SetAttribute("ArtReady",true)
 return {model=model,heading=heading,sub=sub}
end
function I.refresh(interior,s)
 local aboard=0
 for _,p in pairs(s.players) do if p.status=="aboard" or s.phase=="lobby" and p.status=="ready" then aboard+=1 end end
 interior.heading.Text=s.phase=="dive" and tostring(s.turn*100).." m" or s.phase=="lobby" and "under pressure." or s.last and s.last.imploded and "Hull failure" or "Dive complete"
 interior.sub.Text=tostring(aboard).." aboard  •  Dive "..s.round.."/6"
end
return I
