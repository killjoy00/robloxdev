-- Matte enamel cabin, brass window casings, and warm practical lamps.
local Lighting=game:GetService("Lighting")
local Workspace=game:GetService("Workspace")
local I={}
local Themes=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CabinThemes"))
local C=Color3.fromRGB
local rim=C(25,46,62)
local mint=C(34,80,85)
local brass=C(157,113,73)
local cream=C(194,164,120)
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
 for j=1,#points do local a=points[j];local b=points[j%#points+1];segment(root,"Warm window casing",a,b,1.56,brass);segment(root,"Painted window trim",a+Vector3.new(0,0,.33),b+Vector3.new(0,0,.33),1.12,rim);segment(root,"Window highlight",a+Vector3.new(0,.1,.74),b+Vector3.new(0,.1,.74),.18,C(110,156,150))end
 box(root,"Window glass",x,y,z-.12,w-.9,h-.9,.15,C(61,112,132),Enum.Material.Glass,.91)
end
local function light(parent,color,brightness,range)
 local lamp=Instance.new("PointLight")
 lamp.Color=color;lamp.Range=range;lamp.Brightness=brightness;lamp.Parent=parent
 return lamp
end
local function lamp(root,name,x,y,z,color,brightness,range)
 part(root,"Rounded lamp housing",Vector3.new(4.2,.72,1.55),CFrame.new(x,y+.11,z),brass,nil,Enum.PartType.Ball)
 local lens=part(root,name,Vector3.new(2.9,.38,1.05),CFrame.new(x,y-.12,z),color,nil,Enum.PartType.Ball)
 light(lens,color,brightness,range)
 return lens
end
function I.build()
 local model=Instance.new("Model");model.Name="UnderPressureInterior";model.Parent=Workspace
 Lighting.ClockTime=14;Lighting.Brightness=1.12;Lighting.GlobalShadows=true;Lighting.ShadowSoftness=.55;Lighting.Ambient=C(70,75,85);Lighting.OutdoorAmbient=C(64,79,96);Lighting.EnvironmentDiffuseScale=.24;Lighting.EnvironmentSpecularScale=.05;Lighting.ExposureCompensation=-.35;Lighting.FogColor=C(21,57,77);Lighting.FogStart=180;Lighting.FogEnd=290
 local grade=Instance.new("ColorCorrectionEffect");grade.Name="UnderPressureGrade";grade.Contrast=.06;grade.Saturation=-.12;grade.TintColor=C(255,255,255);grade.Parent=Lighting
 local floor=box(model,"Deep teal rubber deck",0,-.55,0,68,1,48,C(29,52,63));floor.CastShadow=true
 box(model,"Cream central aisle",0,.005,0,5.2,.04,44,brass)
 for _,side in ipairs({-1,1})do
  box(model,"Coral aisle piping",side*2.8,.04,0,.28,.08,44,C(215,118,104))
  for z=-18,18,6 do box(model,"Aisle stepping stripe",side*1.35,.045,z,1.6,.04,.35,C(249,221,160))end
 end
 for z=-20,20,5 do box(model,"Deck seam",0,-.035,z,64,.035,.07,C(53,81,91))end
 local roof=box(model,"Ceiling",0,25,0,68,1,48,mint);roof.CastShadow=true
 for _,z in ipairs({-18,-5,8,21}) do segment(model,"Rounded overhead rib",Vector3.new(-32,23.7,z),Vector3.new(32,23.7,z),.72,C(87,124,126))end
 box(model,"Window lower wall",0,2.4,-23,68,4.8,1.1,C(62,149,174))
 segment(model,"Window sill",Vector3.new(-32,4.9,-22.2),Vector3.new(32,4.9,-22.2),.72,brass)
 local topWall=box(model,"Window upper wall",0,22,-23,68,5,1.1,rim);topWall.CastShadow=true
 -- Soft enamel panels and painted signage establish the toy-submarine silhouette.
 for _,side in ipairs({-1,1})do
  local x=side*31.9
  for _,z in ipairs({-13,0,13})do
   local bolster=part(model,"Padded side-wall inset",Vector3.new(1.8,9.5,8.8),CFrame.new(x,13.5,z),C(25,94,113),nil,Enum.PartType.Ball);bolster.CastShadow=true
   part(model,"Rounded seafoam panel",Vector3.new(1.55,8.6,7.8),CFrame.new(x-side*.36,13.5,z),C(76,172,160),nil,Enum.PartType.Ball)
   part(model,"Warm panel inset",Vector3.new(.32,5.5,4.2),CFrame.new(x-side*1.05,13.5,z),C(119,110,86),nil,Enum.PartType.Ball)
  end
 end
 for _,x in ipairs({-17,17})do
  local plaque=box(model,"Expedition enamel sign",x,21.7,-21.95,8.6,2.0,.48,C(27,85,105))
  local surface=Instance.new("SurfaceGui");surface.Face=Enum.NormalId.Back;surface.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;surface.PixelsPerStud=45;surface.LightInfluence=0;surface.Parent=plaque
  local title=Instance.new("TextLabel");title.Size=UDim2.fromScale(1,1);title.BackgroundTransparency=1;title.Font=Enum.Font.GothamBold;title.TextScaled=true;title.TextColor3=C(255,225,161);title.Text=x<0 and "DIVE CLUB" or "ALL ABOARD";title.Parent=surface
 end
 -- Recessed navy panels and copper trim give the cabin architectural contrast.
 for _,x in ipairs({-29,-15,15,29})do box(model,"Recessed instrument panel",x,2.45,-21.8,8.1,3.4,.45,C(20,65,94));box(model,"Panel inset",x,2.45,-21.53,7.3,2.6,.16,C(41,108,127));for j=1,5 do part(model,"Panel rivet",Vector3.one*.26,CFrame.new(x-3+j,1.15,-21.38),C(239,174,80),Enum.Material.Metal,Enum.PartType.Ball)end end
 for _,z in ipairs({-18,-8,2,12,22})do box(model,"Golden deck edge",-31,.04,z,1.1,.10,7,C(223,148,54));box(model,"Golden deck edge",31,.04,z,1.1,.10,7,C(223,148,54))end
 for _,x in ipairs({-29,29})do part(model,"Rounded corner bolster",Vector3.new(3.2,19.3,1.8),CFrame.new(x,13,-21.9),C(76,109,108),nil,Enum.PartType.Ball)end
 for _,x in ipairs({-33,-12,12,33}) do box(model,"Window column",x,13,-23,3,18,1.2,rim)end
 for _,x in ipairs({-22,0,22}) do roundedWindow(model,x,12.6,-22.5,20,15.9,4.3)end
 for _,x in ipairs({-34,34}) do
  box(model,"Side shell",x,12.5,0,1,25,48,mint)
  for z=-16,16,8 do box(model,"Side trim",x*.97,10,z,.45,13,5.5,C(119,188,187)) end
 end
 -- Cutaway front: the camera must see the whole cabin without looking through a wall.
 box(model,"Front lip",0,-.15,23.9,68,.55,1,mint)
 for _,x in ipairs({-21,0,21}) do
  lamp(model,"Overhead lamp",x,23,5,C(228,197,156),.60,24)
  local fill=box(model,"Crew fill",x,11,19,.1,.1,.1,rim,nil,1)
  light(fill,C(220,219,212),.32,21)
 end
 for _,x in ipairs({-13,13})do
  segment(model,"Ceiling rope",Vector3.new(x,24,-18),Vector3.new(x,24,16),.22,C(27,98,115))
  for j=0,5 do part(model,"Warm ceiling globe",Vector3.new(.62,.62,.62),CFrame.new(x,23.65,-17+j*6),j%2==0 and C(255,211,151) or C(164,220,202),nil,Enum.PartType.Ball)end
 end
 -- Small plant pots, circular speaker grilles and warm reading lights are objects, never extra crew.
 for _,side in ipairs({-1,1})do local x=side*29;local z=12
  part(model,"Clay plant pot",Vector3.new(3.0,2.4,3.0),CFrame.new(x,1.2,z),C(239,184,137),nil,Enum.PartType.Ball)
  part(model,"Pot rim",Vector3.new(.36,3.05,3.05),CFrame.new(x,2.1,z)*CFrame.Angles(0,0,math.pi/2),C(250,211,164),nil,Enum.PartType.Cylinder)
  for i=0,5 do local angle=i*math.pi/3;local a=Vector3.new(x,2.2,z);local tip=Vector3.new(x+math.cos(angle)*1.25,4.7+i%2*.6,z+math.sin(angle)*1.25);segment(model,"Plant stem",a,tip,.18,C(83,151,111));part(model,"Soft leaf",Vector3.new(.72,1.9,.65),CFrame.new(tip)*CFrame.Angles(math.sin(angle)*.55,angle,math.cos(angle)*.55),i%2==0 and C(129,194,139) or C(170,216,145),nil,Enum.PartType.Ball)end
  lamp(model,"Reading light",x,10,-17,C(213,166,115),.30,13)
 end
 for _,x in ipairs({-28,28}) do
  for _,z in ipairs({-16,15}) do local alarm=lamp(model,"AlarmBeacon",x,20,z,C(194,88,70),0,14);alarm.Transparency=1 end
 end
 -- Minimal rounded pod doors on either side, replacing industrial brass bays.
 for i=1,8 do
  local side=i<=4 and -1 or 1;local x=side*32.6;local z=-13+((i-1)%4)*8.2
  part(model,"Pod frame",Vector3.new(1.2,9.1,5.4),CFrame.new(x,4.7,z),rim,nil,Enum.PartType.Ball)
  part(model,"Pod door",Vector3.new(.85,8.2,4.7),CFrame.new(x-side*.45,4.7,z),C(151,214,202),nil,Enum.PartType.Ball)
  part(model,"Cream pod seal",Vector3.new(.22,5.7,3.7),CFrame.new(x-side*.76,4.7,z),cream,nil,Enum.PartType.Ball)
  part(model,"Pod porthole",Vector3.new(.35,2.8,2.8),CFrame.new(x-side*.85,6,z),C(116,180,205),Enum.Material.Glass,Enum.PartType.Cylinder,.2)
  local indicator=box(model,"PodIndicator",x-side*.9,8.6,z,.4,.45,.85,C(131,216,166),Enum.Material.Neon);indicator:SetAttribute("PodIndex",i)
 end
 -- Ocean models remain outside the three windows.
 local exterior=Instance.new("Model");exterior.Name="OceanVista";exterior.Parent=model
 box(exterior,"Distant sea",0,15,-65,118,65,1,C(43,100,118))
 for i=1,8 do local x=-55+i*13;part(exterior,"Distant reef haze",Vector3.new(19+i%3*4,8+i%4*3,5),CFrame.new(x,2,-60+i%3),C(37,76,94),nil,Enum.PartType.Ball,.28)end
 box(exterior,"Seabed",0,-5,-44,118,2,44,C(38,72,92))
 -- Foreground landmarks and reef life are now built per destination by the client.
 for i=1,10 do
  local x=-48+(i*17)%97;local z=-31-(i*7)%25
  local rock=part(exterior,"Rounded reef",Vector3.new(3+i%6,3+i%7,4+i%3),CFrame.new(x,-1.8,z),C(61+i%3*14,115+i%4*9,143+i%3*10),nil,Enum.PartType.Ball)
  if i%3==0 then
   for j=-1,1 do local hue=({C(237,137,159),C(249,197,111),C(139,202,177),C(180,151,224)})[i%4+1];local tip=Vector3.new(x+j*1.4,2.5+math.abs(j),z);segment(exterior,"Coral branch",Vector3.new(x,0,z),tip,.55,hue);part(exterior,"Coral bud",Vector3.one*.85,CFrame.new(tip),hue,nil,Enum.PartType.Ball)end
  end
 end
 for i=1,36 do
  local bubble=part(exterior,"CurrentBubble",Vector3.one*(.18+i%4*.10),CFrame.new(-30+i%12*5,6+i%6*1.8,-29-i%4*3),C(138,179,181),nil,Enum.PartType.Ball,.68)
  bubble:SetAttribute("BaseY",bubble.Position.Y);bubble:SetAttribute("Seed",i)
 end
 for _,x in ipairs({-30,30}) do
  local nozzle=box(model,"Leak nozzle",x,17,-14,.5,.5,.5,rim)
  local emitter=Instance.new("ParticleEmitter");emitter.Name="LeakFX";emitter.Enabled=false;emitter.Rate=16;emitter.Lifetime=NumberRange.new(.35,.75);emitter.Speed=NumberRange.new(5,11);emitter.Acceleration=Vector3.new(0,-20,0);emitter.SpreadAngle=Vector2.new(18,16);emitter.EmissionDirection=Enum.NormalId.Bottom;emitter.Color=ColorSequence.new(C(194,245,243));emitter.Size=NumberSequence.new(.14,.04);emitter.Transparency=NumberSequence.new(.3,.9);emitter.Parent=nozzle
 end
 model:SetAttribute("ArtReady",true)
 return {model=model}
end
function I.refresh(interior,s)
 local theme=Themes.at(s.round)
 if interior.theme~=theme then
  interior.theme=theme
  local wall=C(table.unpack(theme.wall)):Lerp(rim,.36)
  local trim=C(table.unpack(theme.trim)):Lerp(rim,.48)
  local accent=C(table.unpack(theme.accent)):Lerp(brass,.56)
  for _,p in ipairs(interior.model:GetDescendants())do if p:IsA("BasePart") then
   if p.Name=="Side shell" or p.Name=="Rounded seafoam panel" or p.Name=="Ceiling" or p.Name=="Window lower wall" then p.Color=wall
   elseif p.Name=="Painted window trim" or p.Name=="Recessed instrument panel" then p.Color=wall:Lerp(C(18,55,83),.68)
   elseif p.Name=="Side trim" or p.Name=="Window highlight" or p.Name=="Rounded overhead rib" then p.Color=trim
   elseif p.Name=="Cream central aisle" or p.Name=="Golden deck edge" then p.Color=accent end
  end end
 end
end
return I
