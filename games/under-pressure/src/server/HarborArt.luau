-- A sunny, original storybook harbor, physically separate from the dive cabin.
local H={}
local C=Color3.fromRGB;local O=Vector3.new(0,0,460)
local ink=C(28,70,91);local cream=C(255,230,176);local mint=C(101,199,174);local coral=C(231,115,106)
local function part(root,name,x,y,z,a,b,c,col,solid,shape,mat,alpha)
 local p=Instance.new("Part");p.Name=name;p.Size=Vector3.new(a,b,c);p.Position=O+Vector3.new(x,y,z);p.Anchored=true;p.Shape=shape or Enum.PartType.Block;p.Material=mat or Enum.Material.SmoothPlastic;p.Color=col;p.CanCollide=solid==true;p.CanTouch=solid==true;p.CanQuery=solid==true;p.CastShadow=solid==true;p.Transparency=alpha or 0;p.Parent=root;return p
end
local function orb(root,name,x,y,z,a,b,c,col,mat)return part(root,name,x,y,z,a,b,c,col,false,Enum.PartType.Ball,mat)end
local function sign(root,name,x,y,z,w,h,sub)
 local p=part(root,name.." sign",x,y,z,w,h,.45,ink,false);local surf=Instance.new("SurfaceGui");surf.Face=Enum.NormalId.Back;surf.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;surf.PixelsPerStud=36;surf.LightInfluence=0;surf.Parent=p
 local title=Instance.new("TextLabel");title.Size=UDim2.fromScale(1,.56);title.BackgroundTransparency=1;title.Font=Enum.Font.GothamBlack;title.TextScaled=true;title.TextColor3=cream;title.Text=name;title.Parent=surf
 local d=Instance.new("TextLabel");d.Position=UDim2.fromScale(.03,.56);d.Size=UDim2.fromScale(.94,.40);d.BackgroundTransparency=1;d.Font=Enum.Font.GothamBold;d.TextScaled=true;d.TextColor3=C(212,241,222);d.Text=sub;d.Parent=surf;return d
end
local function prompt(parent,label,action,cb)
 local p=Instance.new("ProximityPrompt");p.Name="HarborPrompt";p.ActionText=action;p.ObjectText=label;p.MaxActivationDistance=12;p.HoldDuration=.15;p.RequiresLineOfSight=false;p.Exclusivity=Enum.ProximityPromptExclusivity.OnePerButton;p.Parent=parent
 p.Triggered:Connect(function(player)local r=player.Character and player.Character:FindFirstChild("HumanoidRootPart");if r and (r.Position-parent.Position).Magnitude<=15 then cb(player)end end);return p
end
function H.build(activate,board)
 local root=Instance.new("Model");root.Name="DeepTroubleHarbor";root.Parent=workspace;local self={model=root,bays={}}
 part(root,"Ocean",0,-1.6,0,220,1,200,C(36,132,176),false,nil,Enum.Material.Glass)
 part(root,"Island platform",0,-.9,3,124,2.2,100,C(37,105,116),true)
 part(root,"Boardwalk",0,.35,3,120,.45,96,C(219,180,124),true,nil,Enum.Material.WoodPlanks)
 for x=-58,58,8 do part(root,"Deck seam",x,.60,3,.10,.025,94,C(190,146,102),false)end
 part(root,"Promenade",0,.64,4,114,.07,14,C(246,214,157),false)
 for _,x in ipairs({-60,60})do
  part(root,"Rail",x,2.5,3,.65,1.1,98,cream,true)
  for z=-42,48,9 do part(root,"Bollard",x,1.65,z,1.2,2.4,1.2,ink,true);orb(root,"Bollard cap",x,2.92,z,1.55,.62,1.55,mint)end
  part(root,"Boundary",x+math.sign(x)*.8,15,3,.6,30,103,ink,true,nil,nil,1)
 end
 for _,z in ipairs({-46,52})do part(root,"End rail",0,2.5,z,121,1.1,.6,cream,true);part(root,"Boundary",0,15,z+math.sign(z)*.8,122,30,.6,ink,true,nil,nil,1)end
 local spawn=Instance.new("SpawnLocation");spawn.Name="HarborSpawn";spawn.Size=Vector3.new(12,.25,9);spawn.Position=O+Vector3.new(0,.76,37);spawn.Anchored=true;spawn.Neutral=true;spawn.Duration=0;spawn.Transparency=.55;spawn.Color=mint;spawn.Parent=root;self.spawn=spawn
 sign(root,"DIVE CLUB HARBOR",0,11,-2,36,4.4,"DRESS UP • MEET YOUR CREW • BOARD A SUB")
 for _,x in ipairs({-19,19})do part(root,"Arch pillar",x,5.5,-2,1.8,10,1.8,ink,true);orb(root,"Lighthouse globe",x,11,-2,2.2,2.2,2.2,C(255,221,117),Enum.Material.Neon)end
 local function kiosk(key,name,desc,x,z,col)
  part(root,name.." base",x,.85,z,16,.6,12,ink,true)
  part(root,name.." counter",x,2.1,z-3,12,2.1,3.8,col,true);part(root,"Counter top",x,3.25,z-3,12.8,.3,4.4,cream,false)
  part(root,"Backboard",x,5,z-5.6,13,8,.7,col,true)
  for _,dx in ipairs({-6,6})do part(root,"Awning post",x+dx,5.1,z-1,1,8.8,1,cream,true)end
  for i=-3,3 do part(root,"Striped awning",x+i*1.92,9.2,z-2,1.92,.65,8,i%2==0 and col or cream,false)end
  sign(root,name,x,7.2,z-4.9,11.8,2.65,desc)
  local pad=part(root,"Station pad",x,.68,z+3,8,.08,5,mint,false);prompt(pad,name,"Open",function(p)activate(p,key)end)
  for _,dx in ipairs({-5.5,5.5})do orb(root,"Counter lantern",x+dx,4.1,z-2.5,.8,1.0,.8,C(255,227,145),Enum.Material.Neon)end
 end
 kiosk("look","DIVER LOCKER","Animals • suits • pods",-39,18,C(192,93,109))
 kiosk("career","CAPTAIN'S LOG","Achievements • rivals",0,18,C(56,129,149))
 kiosk("crew","CREW OFFICE","Friends • private parties",39,18,C(55,155,132))
 kiosk("lesson","DIVE SCHOOL","First dive • learn to play",-39,38,C(111,128,183))
 kiosk("settings","WORKSHOP","Sound • motion • help",39,38,C(192,139,76))
 local ships={{key="kelp",name="KELP CRUISER",x=-40,color=C(75,170,151),label="PUBLIC EXPEDITION"},{key="coral",name="CORAL COMET",x=0,color=coral,label="PUBLIC EXPEDITION"},{key="practice",name="LITTLE DIPPER",x=40,color=C(237,184,86),label="SOLO BOT PRACTICE"}}
 for _,v in ipairs(ships)do
  local x,z=v.x,-30
  part(root,"Pier",x,.88,z+11,24,.62,18,ink,true,nil,Enum.Material.WoodPlanks)
  part(root,"Boarding stripe",x,1.21,z+16,23,.08,1.4,cream,false)
  orb(root,"Submarine hull",x,5.4,z,28,10,16,v.color);part(root,"Hull collision",x,5,z-1,23,8,11,ink,true,nil,nil,1);orb(root,"Keel",x,3.45,z,24,5.3,14,ink);orb(root,"Conning tower",x,11,z-1,9,8,8,v.color)
  part(root,"Periscope",x,15,z-1,.85,4,.85,cream,false);orb(root,"Periscope head",x,17.1,z-.4,1.2,1.1,2.6,ink)
  for dx=-8,8,8 do orb(root,"Porthole rim",x+dx,6,z+7,4.9,4.9,1.2,cream);orb(root,"Porthole glass",x+dx,6,z+7.65,3.8,3.8,.6,C(93,180,204),Enum.Material.Glass);orb(root,"Porthole shine",x+dx-.6,6.8,z+8,1.1,1.5,.18,C(219,246,236))end
  orb(root,"Bow",x-13,5,z,5,7.5,13,v.color);orb(root,"Propeller hub",x+14,5,z,3,3,3,cream)
  for _,dy in ipairs({-1,1})do orb(root,"Propeller blade",x+15,5+dy*2.6,z,.6,4.4,2.6,cream)end
  part(root,"Walkway",x,1.1,z+8.5,10,1,7,cream,true)
  local pad=part(root,"Boarding hatch",x,1.75,z+6.1,8,.5,4,v.color,true)
  local status=sign(root,v.name,x,15.5,z+4,26,4.2,v.label)
  local p=prompt(pad,v.name,"Board / leave",function(player)board(player,v.key)end);self.bays[v.key]={status=status,prompt=p,label=v.label}
  for _,dx in ipairs({-10,10})do part(root,"Boarding bollard",x+dx,2,z+12,1.2,2.4,1.2,cream,true);orb(root,"Bollard light",x+dx,3.4,z+12,1.6,.8,1.6,C(255,223,141),Enum.Material.Neon)end
 end
 for _,x in ipairs({-22,22})do
  orb(root,"Shell seat",x,1.8,30,8,2.7,4.6,C(203,119,117));part(root,"Bench base",x,1,30,6,1.1,3.5,ink,true)
  part(root,"Lantern mast",x,5,36,.7,9,.7,ink,true);orb(root,"Round lantern",x,9.5,36,2.5,2.5,2.5,C(255,225,151),Enum.Material.Neon)
  for i=1,5 do orb(root,"Flowering coral",x+(i-3)*1.3,1.1+i*.15,45,.7,1.8+i*.18,.8,i%2==0 and coral or mint)end
 end
 for i=1,7 do orb(root,"Bunting float",-45+(i-1)*15,13+math.sin(i)*1.2,5,1.35,1.35,1.35,i%2==0 and coral or mint,Enum.Material.Neon)end
 root:SetAttribute("ArtReady",true);return self
end
function H.update(self,summary,now)
 for _,b in ipairs(summary)do local a=self.bays[b.id];if a then
  local status=b.launching and "DEPARTING..." or b.due and ("SAILS IN "..math.max(0,math.ceil(b.due-now)).."s") or b.mode=="practice" and "SOLO + 7 BOTS" or ("NEED "..math.max(0,b.min-b.count).." MORE")
  local text=a.label.." | "..b.count.."/"..b.capacity.." | "..status;if a.status.Text~=text then a.status.Text=text end;a.prompt.Enabled=not b.launching
 end end
end
return H
