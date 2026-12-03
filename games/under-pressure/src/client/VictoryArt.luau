-- Animated cosmetic victory viewport; no game-state mutation.
local Layout=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CrewLayout"))
local Animal=require(script.Parent:WaitForChild("AnimalCrew"))
local V={}
local C=Color3.fromRGB
local backgrounds={confetti=C(149,206,178),bubble=C(129,200,216),salute=C(229,195,118),glow=C(68,99,151),spotlight=C(231,201,133),carnival=C(191,157,210)}
local poses={confetti="cheer",bubble="wave",salute="salute",glow="heart",spotlight="flex",carnival="dance"}
function V.create(parent,q,style)
 style=backgrounds[style] and style or "confetti"
 local v=Instance.new("ViewportFrame");v.Name="VictoryAnimation";v.Size=UDim2.fromScale(1,1);v.BackgroundColor3=backgrounds[style];v.Ambient=C(205,231,231);v.LightColor=C(255,239,199);v.LightDirection=Vector3.new(-1,-1,-1);v.Parent=parent
 local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,10);corner.Parent=v
 local world=Instance.new("WorldModel");world.Parent=v
 local kind,color=Layout.kind(q.id,q.animal,q.suit);local rig=Animal.create(world,q.id,q.name,kind,color,false,q.accessory);rig.tag.Enabled=false
 local camera=Instance.new("Camera");camera.CFrame=CFrame.lookAt(Vector3.new(0,3.0,9.5),Vector3.new(0,2.15,0));camera.FieldOfView=48;camera.Parent=v;v.CurrentCamera=camera
 local base=Instance.new("Part");base.Shape=Enum.PartType.Cylinder;base.Anchored=true;base.CanCollide=false;base.Size=Vector3.new(.35,3.6,3.6);base.CFrame=CFrame.new(0,-.19,0)*CFrame.Angles(0,0,math.pi/2);base.Color=C(246,226,177);base.Parent=world
 local particles={};for i=1,24 do local n=Instance.new("Part");n.Anchored=true;n.CanCollide=false;n.CastShadow=false;n.Shape=style=="bubble" and Enum.PartType.Ball or Enum.PartType.Block;n.Size=style=="bubble" and Vector3.one*(.12+i%4*.08) or Vector3.new(.15,.28,.09);n.Color=({C(242,201,117),C(151,224,207),C(238,162,175),C(192,172,228)})[i%4+1];n.Material=style=="glow" and Enum.Material.Neon or Enum.Material.SmoothPlastic;n.Transparency=style=="bubble" and .33 or 0;n.Parent=world;particles[i]=n end
 return {view=v,rig=rig,particles=particles,style=style,start=os.clock()}
end
function V.frame(a,reduced)
 if not a or not a.view.Parent then return end
 local t=reduced and 0 or os.clock()-a.start
 Animal.pose(a.rig,{x=0,y=0,z=0,row=0,col=0,scale=1},t,0,reduced,1,poses[a.style]);a.rig.tag.Enabled=false
 for i,p in ipairs(a.particles) do local angle=i*2.399+t*.8;local r=1.5+i%5*.28;local y=(i*.43+t*(a.style=="bubble" and 1.5 or -.8))%4.8;p.CFrame=CFrame.new(math.cos(angle)*r,y,math.sin(angle)*r)*CFrame.Angles(t+i,0,t*.8)end
end
return V
