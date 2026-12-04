-- Animated cosmetic victory viewport; no game-state mutation.
local Layout=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CrewLayout"))
local Animal=require(script.Parent:WaitForChild("AnimalCrew"))
local V={}
local C=Color3.fromRGB
local backgrounds={confetti=C(28,119,115),bubble=C(32,126,175),salute=C(160,103,38),glow=C(36,60,125),spotlight=C(143,95,37),carnival=C(116,62,149),aurora=C(49,80,137)}
local poses={confetti="cheer",bubble="wave",salute="salute",glow="heart",spotlight="flex",carnival="dance",aurora="dance"}
function V.create(parent,q,style)
 style=backgrounds[style] and style or "confetti"
 local v=Instance.new("ViewportFrame");v.Name="VictoryAnimation";v.Size=UDim2.fromScale(1,1);v.BackgroundColor3=backgrounds[style];v.Ambient=C(72,101,133);v.LightColor=C(255,232,175);v.LightDirection=Vector3.new(-1,-1,-1);v.Parent=parent
 local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,10);corner.Parent=v
 local world=Instance.new("WorldModel");world.Parent=v
 local kind,color=Layout.kind(q.id,q.animal,q.suit);local rig=Animal.create(world,q.id,q.name,kind,color,false,q.accessory);rig.tag.Enabled=false
 local camera=Instance.new("Camera");camera.CFrame=CFrame.lookAt(Vector3.new(0,3.0,9.5),Vector3.new(0,2.15,0));camera.FieldOfView=48;camera.Parent=v;v.CurrentCamera=camera
 local base=Instance.new("Part");base.Shape=Enum.PartType.Cylinder;base.Anchored=true;base.CanCollide=false;base.Size=Vector3.new(.35,3.6,3.6);base.CFrame=CFrame.new(0,-.19,0)*CFrame.Angles(0,0,math.pi/2);base.Color=C(244,184,65);base.Parent=world
 local trim=Instance.new("Part");trim.Shape=Enum.PartType.Cylinder;trim.Anchored=true;trim.CanCollide=false;trim.Size=Vector3.new(.18,3.9,3.9);trim.CFrame=CFrame.new(0,-.43,0)*CFrame.Angles(0,0,math.pi/2);trim.Color=C(150,88,31);trim.Parent=world
 local props={}
 local function prop(name,size,position,color,shape)
  local p=Instance.new("Part");p.Name=name;p.Size=size;p.Position=position;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Color=color;p.Shape=shape or Enum.PartType.Ball;p.Parent=world;return p
 end
 -- Six visually distinct celebrations rather than recolored identical confetti.
 if style=="salute" then
  prop("Captain trophy",Vector3.new(.85,1.0,.55),Vector3.new(1.5,.95,.3),C(250,197,65))
  prop("Trophy plinth",Vector3.new(1,.25,.72),Vector3.new(1.5,.45,.3),C(146,83,36),Enum.PartType.Block)
 elseif style=="spotlight" or style=="glow" then
  for i=1,3 do local q=prop("Celebration halo",Vector3.new(.07,2.6+i*.6,2.6+i*.6),Vector3.new(0,.08+i*.10,0),style=="glow" and C(112,230,223) or C(255,218,102),Enum.PartType.Cylinder);q.CFrame=CFrame.new(q.Position)*CFrame.Angles(0,0,math.pi/2);q.Transparency=.62;q.Material=Enum.Material.Neon;table.insert(props,q)end
 elseif style=="aurora" then
  for i=1,7 do local a=(i-4)*.52;local q=prop("Aurora ribbon",Vector3.new(.42,3.1,.23),Vector3.new(a*1.7,2.65+math.cos(a)*.5,-1.0),i%2==0 and C(139,231,208) or C(180,158,232));q.Material=Enum.Material.Neon;q.Transparency=.25;table.insert(props,q)end
 elseif style=="carnival" then
  for _,side in ipairs({-1,1})do for j=0,2 do local q=prop("Carnival balloon",Vector3.new(.55,.72,.55),Vector3.new(side*(1.4+j*.37),2.1+j*.32,-.7),({C(243,120,147),C(115,220,177),C(255,206,95)})[j+1]);table.insert(props,q)end end
 end
 local particles={};for i=1,24 do local n=Instance.new("Part");n.Anchored=true;n.CanCollide=false;n.CastShadow=false;n.Shape=style=="bubble" and Enum.PartType.Ball or Enum.PartType.Block;n.Size=style=="bubble" and Vector3.one*(.12+i%4*.08) or Vector3.new(.15,.28,.09);n.Color=({C(242,201,117),C(151,224,207),C(238,162,175),C(192,172,228)})[i%4+1];n.Material=style=="glow" and Enum.Material.Neon or Enum.Material.SmoothPlastic;n.Transparency=style=="bubble" and .33 or 0;n.Parent=world;particles[i]=n end
 return {view=v,rig=rig,particles=particles,props=props,style=style,start=os.clock()}
end
function V.frame(a,reduced)
 if not a or not a.view.Parent then return end
 local t=reduced and 0 or os.clock()-a.start
 local bounce=reduced and 0 or (a.style=="salute" and .05 or a.style=="carnival" and .42 or .28)*math.abs(math.sin(t*(a.style=="carnival" and 5 or 3.2)));Animal.pose(a.rig,{x=0,y=bounce,z=0,row=0,col=0,scale=1},t,0,reduced,1,poses[a.style]);a.rig.tag.Enabled=false
 for i,p in ipairs(a.particles) do local angle=i*2.399+t*(a.style=="glow" and .38 or .8);local r=1.5+i%5*.28;local y=(i*.43+t*(a.style=="bubble" and 1.5 or a.style=="spotlight" and .35 or -.8))%4.8;p.CFrame=CFrame.new(math.cos(angle)*r,y,math.sin(angle)*r)*CFrame.Angles(t+i,0,t*.8)end
end
return V
