-- Cosmetic walking animals driven by the actual Roblox characters, never
-- substitute players or server-side physics. Bound nearby render count.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local UserInput=game:GetService("UserInputService")
local RS=game:GetService("ReplicatedStorage")
local Layout=require(RS:WaitForChild("Shared"):WaitForChild("CrewLayout"))
local Animal=require(script.Parent:WaitForChild("AnimalCrew"))
local H={}
local ME=Players.LocalPlayer
local CAP=UserInput.TouchEnabled and 8 or 12
local SCALE=1.17
local function live(p)
 local char=p and p.Character;local root=char and char:FindFirstChild("HumanoidRootPart");local hum=char and char:FindFirstChildOfClass("Humanoid")
 if char and root and hum and hum.Health>0 then return char,root,hum end
 return nil
end
local function restore(v)
 if v.rig then v.rig.model:Destroy()end
 for part,old in pairs(v.hidden)do if part.Parent then part.LocalTransparencyModifier=old end end
 if v.humanoid and v.humanoid.Parent then v.humanoid.DisplayDistanceType=v.display end
end
local function hide(v)
 for _,p in ipairs(v.character:GetDescendants())do if p:IsA("BasePart")then
  if v.hidden[p]==nil then v.hidden[p]=p.LocalTransparencyModifier end
  p.LocalTransparencyModifier=1
 end end
 v.humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
end
local function groundOffset(hum,root,char)
 local h=root.Size.Y*.5+hum.HipHeight
 if hum.RigType==Enum.HumanoidRigType.R6 then local leg=char:FindFirstChild("Left Leg");h+=leg and leg.Size.Y or 2 end
 return h
end
function H.new()
 local self={active=false,enabled=true,reduced=false,state=nil,rigs={},lastSelect=-100,lastOther=-100,folder=nil,revision=-1}
 Run:BindToRenderStep("DeepTroubleHarborAnimalCrew",Enum.RenderPriority.Camera.Value+1,function(dt)H.frame(self,dt)end)
 return self
end
function H.clear(self)
 for id,v in pairs(self.rigs)do restore(v);self.rigs[id]=nil end
 if self.folder then self.folder:Destroy();self.folder=nil end
end
function H.setActive(self,active)
 if self.active==active then return end;self.active=active;self.lastSelect=-100
 if not active then H.clear(self);if self.zoomMin then ME.CameraMinZoomDistance=self.zoomMin;ME.CameraMaxZoomDistance=self.zoomMax;self.zoomMin=nil end
 else self.zoomMin=ME.CameraMinZoomDistance;self.zoomMax=ME.CameraMaxZoomDistance;ME.CameraMaxZoomDistance=math.max(42,self.zoomMin);ME.CameraMinZoomDistance=math.min(8,ME.CameraMaxZoomDistance)end
end
function H.setEnabled(self,on)
 self.enabled=on==true;self.lastSelect=-100;if not self.enabled then H.clear(self)end
end
function H.update(self,s)
 self.state=s
 if self.revision~=s.revision then self.revision=s.revision;self.lastSelect=-100 end
end
local function tag(v,info,bay)
 local label=v.label;if not label then return end
 local title=info.id==tostring(ME.UserId) and "YOU • "..info.name or info.name
 if bay then title=title.."\n"..bay.name elseif info.welcomeRank==1 and (info.welcomeUntil or 0)>workspace:GetServerTimeNow()then title=title.."\n★ HARBOR CHAMPION" end
 if label.Text~=title then label.Text=title end
 label.BackgroundColor3=(bay or info.welcomeRank==1 and (info.welcomeUntil or 0)>workspace:GetServerTimeNow()) and Color3.fromRGB(246,218,152) or Color3.fromRGB(221,239,222)
end
local function make(self,q,p,char,root,hum,key,kind,color)
 if not self.folder then self.folder=Instance.new("Folder");self.folder.Name="LocalHarborAnimalCrew";self.folder.Parent=workspace end
 local rig=Animal.create(self.folder,q.id,q.name,kind,color,p==ME,q.accessory);rig.model:ScaleTo(SCALE)
 local v={rig=rig,key=key,character=char,humanoid=hum,display=hum.DisplayDistanceType,hidden={},limbs={},offset=groundOffset(hum,root,char),lastPosition=root.Position}
 for _,piece in ipairs(rig.model:GetChildren())do if piece:IsA("BasePart") and (piece.Name=="Boot" or piece.Name=="Paw" or piece.Name=="Tentacle tip")then
  local cf=rig.model:GetPivot():ToObjectSpace(piece.CFrame);table.insert(v.limbs,{part=piece,offset=cf,sign=cf.X>=0 and 1 or -1})
 end end
 rig.tag.Size=UDim2.fromOffset(144,32);rig.tag.StudsOffset=Vector3.new(0,4.7*SCALE,0);rig.tag.MaxDistance=60
 local label=rig.tag:FindFirstChildOfClass("TextLabel");if label then label.TextSize=11;label.TextWrapped=true;v.label=label end
 rig.model:PivotTo(CFrame.new(root.Position-Vector3.new(0,v.offset,0)))
 hide(v);return v
end
local function selectCrew(self,now)
 local state=self.state;local _,mine=live(ME);if not state or not mine then H.clear(self);return end
 local roster={};local byBay={};for _,bay in ipairs(state.bays or {})do for _,id in ipairs(bay.members)do byBay[id]=bay end end
 for _,q in ipairs(state.players or {})do
  if q.connected==false or q.bot then continue end
  local p=Players:GetPlayerByUserId(tonumber(q.id));local char,root,hum=live(p)
  if char then local distance=(root.Position-mine.Position).Magnitude
   if p==ME or distance<=55 then table.insert(roster,{q=q,p=p,char=char,root=root,hum=hum,distance=p==ME and -1 or distance})end
  end
 end
 table.sort(roster,function(a,b)if a.distance==b.distance then return a.q.id<b.q.id end;return a.distance<b.distance end)
 local selected={}
 for i=1,math.min(CAP,#roster)do
  local a=roster[i];local q=a.q;selected[q.id]=true
  local kind,color=Layout.kind(q.id,q.animal,q.suit);local key=kind..":"..color..":"..tostring(q.accessory)
  local v=self.rigs[q.id]
  if v and (v.key~=key or v.character~=a.char)then restore(v);self.rigs[q.id]=nil;v=nil end
  if not v then v=make(self,q,a.p,a.char,a.root,a.hum,key,kind,color);self.rigs[q.id]=v else hide(v)end
  v.player=a.p;tag(v,q,byBay[q.id])
 end
 for id,v in pairs(self.rigs)do if not selected[id] then restore(v);self.rigs[id]=nil end end
 local latest={}
 for _,m in ipairs(state.messages or {})do if workspace:GetServerTimeNow()-(m.at or 0)<=3 then latest[m.player]=m.code end end
 self.emotions=latest
end
function H.frame(self,dt)
 if not self.active or not self.enabled then return end
 local now=os.clock();if now-self.lastSelect>=.50 then self.lastSelect=now;selectCrew(self,now)end
 local others=now-self.lastOther>=.05;if others then self.lastOther=now end
 for id,v in pairs(self.rigs)do
  local char,root,hum=live(v.player)
  if not char or char~=v.character then restore(v);self.rigs[id]=nil;continue end
  local own=v.player==ME;if not own and not others then continue end
  -- Camera occlusion can alter local transparency; enforce it after camera update.
  if own then for p in pairs(v.hidden)do if p.Parent then p.LocalTransparencyModifier=1 end end end
  local direction=root.CFrame.LookVector;local flat=Vector3.new(direction.X,0,direction.Z);if flat.Magnitude<.01 then flat=Vector3.new(0,0,-1)end
  local velocity=root.AssemblyLinearVelocity;local moving=Vector3.new(velocity.X,0,velocity.Z).Magnitude>1.0 and not hum.Sit
  local emotion=self.emotions and self.emotions[id];local t=self.reduced and 0 or now
  local grounded=hum.FloorMaterial~=Enum.Material.Air
  local speed=Vector3.new(velocity.X,0,velocity.Z).Magnitude;local tempo=math.clamp(speed*.56,5,13);local phase=t*tempo;local bob=(not self.reduced and moving and grounded) and math.abs(math.sin(phase))*.20 or (not self.reduced and emotion=="dance" and math.abs(math.sin(t*7))*.30 or (not self.reduced and grounded and math.sin(t*2)*.035 or 0))
  local y=root.Position.Y-groundOffset(hum,root,char)+bob
  if hum.Sit then y=root.Position.Y-1.35 end
  local pos=Vector3.new(root.Position.X,y,root.Position.Z)
  local pitch=not self.reduced and (not grounded and math.clamp(-velocity.Y*.012,-.22,.22) or moving and -.08 or hum.Sit and .10 or 0) or 0;local roll=not self.reduced and (emotion=="dance" and math.sin(t*6)*.20 or moving and math.sin(phase)*.055 or 0) or 0
  local pivot=CFrame.lookAt(pos,pos+flat)*CFrame.Angles(pitch,math.pi,roll)
  v.rig.model:PivotTo(pivot)
  for _,limb in ipairs(v.limbs)do
   local swing=not self.reduced and (hum.Sit and -.65 or not grounded and -.30 or moving and math.sin(phase)*limb.sign*.52 or 0) or 0
   if limb.part.Name=="Paw" and emotion=="wave" and limb.sign==1 then swing=0;limb.part.CFrame=pivot*limb.offset*CFrame.Angles(0,0,-1.8+(self.reduced and 0 or math.sin(t*10)*.24))
   elseif limb.part.Name=="Paw" and (emotion=="salute" or emotion=="heart" or emotion=="cheer" or emotion=="dance")then limb.part.CFrame=pivot*limb.offset*CFrame.Angles(swing,0,limb.sign*(emotion=="salute" and -2.2 or -1.3+(self.reduced and 0 or math.sin(t*8)*.26)))
   else local stride=limb.part.Name=="Boot" and moving and grounded and not self.reduced and math.max(0,math.sin(phase)*limb.sign)*.19 or 0;limb.part.CFrame=pivot*CFrame.new(0,stride,0)*limb.offset*CFrame.Angles(swing,0,0)end
  end
 end
end
return H
