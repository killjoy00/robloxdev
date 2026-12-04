-- Local-only presentation: decorative motion and brighter daylight in the harbor.
-- No network updates for buoy, gull, flag or submarine animation.
local Lighting=game:GetService("Lighting")
local H={}
local function capture()
 return {ClockTime=Lighting.ClockTime,Brightness=Lighting.Brightness,Ambient=Lighting.Ambient,OutdoorAmbient=Lighting.OutdoorAmbient,FogColor=Lighting.FogColor,FogStart=Lighting.FogStart,FogEnd=Lighting.FogEnd,ExposureCompensation=Lighting.ExposureCompensation}
end
function H.new()return {active=false,root=nil,items={},lastFrame=-100,lighting=nil}end
function H.enter(self)
 if self.active then return end;self.active=true;self.lighting=capture()
 Lighting.ClockTime=13.8;Lighting.Brightness=2.6;Lighting.Ambient=Color3.fromRGB(112,130,138);Lighting.OutdoorAmbient=Color3.fromRGB(152,174,179);Lighting.FogColor=Color3.fromRGB(177,220,226);Lighting.FogStart=160;Lighting.FogEnd=650;Lighting.ExposureCompensation=.12
end
function H.leave(self)
 if not self.active then return end;self.active=false
 for _,v in ipairs(self.items)do if v.obj.Parent then if v.obj:IsA("Model")then v.obj:PivotTo(v.base)else v.obj.CFrame=v.base end end end
 if self.lighting then for key,value in pairs(self.lighting)do Lighting[key]=value end end;self.lighting=nil
end
local function discover(self)
 local root=workspace:FindFirstChild("DeepTroubleHarbor")
 if not root or not root:GetAttribute("ArtReady")then return end
 if self.root==root then return end;self.root=root;self.items={}
 for _,obj in ipairs(root:GetDescendants())do
  local kind=obj:GetAttribute("HarborMotion")
  if kind and (obj:IsA("Model") or obj:IsA("BasePart"))then table.insert(self.items,{obj=obj,kind=kind,index=obj:GetAttribute("MotionIndex") or 1,base=obj:IsA("Model") and obj:GetPivot() or obj.CFrame})end
 end
end
function H.feed(self)self.feedAt=os.clock()end
function H.frame(self,reduced)
 if not self.active then return end;discover(self)
 local now=os.clock();if now-self.lastFrame<.05 then return end;self.lastFrame=now
 local t=reduced and 0 or now
 for _,v in ipairs(self.items)do
  if not v.obj.Parent then continue end
  local phase=t*.65+v.index*.92;local cf=v.base
  if not reduced then
   if v.kind=="sub" then cf=v.base*CFrame.new(0,math.sin(phase)*.18,0)*CFrame.Angles(0,0,math.sin(phase)*.012)
   elseif v.kind=="buoy" then cf=v.base*CFrame.new(0,math.sin(phase*1.6)*.32,0)*CFrame.Angles(0,0,math.sin(phase)*.12)
   elseif v.kind=="ripple" then cf=v.base*CFrame.new(math.sin(phase*.7)*2,0,math.cos(phase*.6)*1.1)
   elseif v.kind=="gull" then cf=v.base*CFrame.new(math.sin(phase*.45)*12,math.sin(phase*.91)*1.2,math.cos(phase*.45)*5)*CFrame.Angles(0,math.sin(phase*.45)*.4,0)
   elseif v.kind=="tankfish" then local feed=self.feedAt and math.max(0,1-(now-self.feedAt)/3) or 0;cf=v.base*CFrame.new(math.sin(phase*1.2)*.55,math.sin(phase*.8)*.26+feed*1.05,feed*.45)
   elseif v.kind=="flag" then cf=v.base*CFrame.Angles(0,math.sin(phase*3)*.25,math.sin(phase*2)*.07)end
  end
  if v.obj:IsA("Model")then v.obj:PivotTo(cf)else v.obj.CFrame=cf end
 end
end
return H
