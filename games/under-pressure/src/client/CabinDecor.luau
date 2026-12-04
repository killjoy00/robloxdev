-- Small hand-staged window-top motifs for the six destinations. No gameplay state.
local T=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CabinThemes"))
local M={}
local C=Color3.fromRGB
local function p(root,name,at,size,color,shape,rot)
 local q=Instance.new("Part");q.Name=name;q.Anchored=true;q.CanCollide=false;q.CanTouch=false;q.CanQuery=false;q.CastShadow=false;q.Material=Enum.Material.SmoothPlastic;q.Shape=shape or Enum.PartType.Ball;q.Size=size;q.CFrame=CFrame.new(at)*CFrame.Angles(0,0,rot or 0);q.Color=color;q.Parent=root;return q
end
function M.set(self,root,round)
 local theme=T.at(round);if self.theme==theme then return end;self.theme=theme
 if self.model then self.model:Destroy()end
 local m=Instance.new("Model");m.Name="ExpeditionCabinArt";m.Parent=root;self.model=m;self.swingItems={};self.trimItems={}
 local accent=C(table.unpack(theme.accent));local trim=C(table.unpack(theme.trim))
 for _,x in ipairs({-25,-18,18,25})do local lamp=p(m,"Animated cabin lantern",Vector3.new(x,20.3,-19.7),Vector3.new(.80,1.35,.80),accent);lamp.Material=Enum.Material.Neon;local base=lamp.CFrame;table.insert(self.swingItems,{part=lamp,base=base,phase=x});local bracket=p(m,"Lantern bracket",Vector3.new(x,21.1,-19.7),Vector3.new(1.02,.26,1.02),trim);table.insert(self.trimItems,bracket)end
 for _,side in ipairs({-1,1})do
  local x=side*11
  local function shape(name,dx,dy,sx,sy,sz,color,rot,kind)return p(m,name,Vector3.new(x+dx,21.3+dy,-20.95),Vector3.new(sx,sy,sz),color,kind,rot)end
  if theme.motif=="kelp" then
   for j=-1,1 do shape("Painted kelp frond",j*.82,0,1.02,3,.3,trim,j*.28);shape("Golden kelp bud",j*.82,1.35,.57,.55,.4,accent)end
  elseif theme.motif=="coral" then
   for j=-2,2 do shape("Coral flower",j*.62,.12,1.05,1.5,.35,j%2==0 and accent or trim,j*.22)end
  elseif theme.motif=="diner" then
   shape("Teacup plaque",0,-.10,3,1.6,.6,accent);shape("Teacup handle",1.52,.15,.85,.85,.4,trim);shape("Saucer",0,-.88,3.4,.33,.42,trim)
   for j=-1,1 do shape("Steam flourish",j*.55,1.0,.18,.68,.24,trim,j*.20)end
  elseif theme.motif=="jelly" then
   shape("Jelly lantern",0,.58,2.5,1.55,.5,accent)
   for j=-2,2 do shape("Ribbon tentacle",j*.39,-.50,.16,1.4,.3,trim,j*.15)end
  elseif theme.motif=="crystal" then
   for j=-1,1 do shape("Crystal facet",j*.90,0,.80,2.3+(.6-math.abs(j)*.5),.44,j==0 and accent or trim,j*.23,Enum.PartType.Block)end
  else
   shape("Friendly whale emblem",0,.10,3.0,1.72,.5,trim);shape("Whale tail",1.52,.56,1.24,.5,.38,trim,.65);shape("Whale belly",-.30,-.36,1.9,.65,.35,accent);shape("Whale eye",-.83,.32,.18,.18,.60,C(23,77,110))
  end
 end
end
function M.frame(self,depth,reduced,t,paint)
 if not self.swingItems then return end;local stress=math.clamp(((depth or 100)-100)/650,0,1)
 for _,v in ipairs(self.swingItems)do v.part.CFrame=v.base*CFrame.Angles(0,0,reduced and 0 or math.sin(t*2+v.phase)*(.025+stress*.15));v.part.Transparency=reduced and .04 or .05+stress*.13*(1+math.sin(t*5+v.phase)) end
 local key=tostring(paint);if self.trimKey~=key..tostring(self.theme)then self.trimKey=key..tostring(self.theme);local catalog=require(game:GetService("ReplicatedStorage").Shared:WaitForChild("ShipCatalog"));local skin=catalog.catalog[key] or catalog.catalog.classic;for _,v in ipairs(self.trimItems)do v.Color=C(table.unpack(skin.trim))end end
end
return M
