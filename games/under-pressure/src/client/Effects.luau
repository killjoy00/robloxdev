-- Client-only presentation driven by the public, already-resolved state.
local Lighting=game:GetService("Lighting")
local TweenService=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local Workspace=game:GetService("Workspace")
local PodArt=require(script.Parent:WaitForChild("PodArt"))
local HullDamage=require(script.Parent:WaitForChild("HullDamage"))
local F={}
local C=Color3.fromRGB
function F.new()
 local root=Workspace:WaitForChild("UnderPressureInterior")
 while not root:GetAttribute("ArtReady") do root:GetAttributeChangedSignal("ArtReady"):Wait() end
 local self={root=root,beacons={},leaks={},bubbles={},indicators={},stress=0,eventKey="",diveKey="",failureAt=-100,reduced=false}
 for _,d in ipairs(root:GetDescendants()) do
  if d.Name=="AlarmBeacon" and d:IsA("BasePart") then table.insert(self.beacons,d)
  elseif d.Name=="LeakFX" and d:IsA("ParticleEmitter") then table.insert(self.leaks,d)
  elseif d.Name=="CurrentBubble" and d:IsA("BasePart") then table.insert(self.bubbles,d)
  elseif d.Name=="PodIndicator" and d:IsA("BasePart") then table.insert(self.indicators,d) end
 end
 table.sort(self.indicators,function(a,b)return a:GetAttribute("PodIndex")<b:GetAttribute("PodIndex")end)
 self.grade=Lighting:WaitForChild("UnderPressureGrade");self.damage=HullDamage.new(root)
 return self
end
local function launch(self,index,q,count)
 local pod=PodArt.create(self.root,q);local cols=math.min(count,12);local scale=count>32 and .62 or count>12 and .83 or 1.1
 pod:ScaleTo(scale);local col=(index-1)%cols;local row=math.floor((index-1)/cols)
 local origin=Vector3.new((col-(cols-1)/2)*(48/cols),3+row*.36,-30-row*1.3)
 pod:PivotTo(CFrame.new(origin))
 local root=pod.PrimaryPart;local glow=Instance.new("PointLight");glow.Color=C(176,235,229);glow.Range=6;glow.Brightness=.8;glow.Parent=root
 local value=Instance.new("CFrameValue");value.Value=pod:GetPivot();value.Parent=pod
 local conn=value:GetPropertyChangedSignal("Value"):Connect(function()if pod.Parent then pod:PivotTo(value.Value)end end)
 local tween=TweenService:Create(value,TweenInfo.new(1.7,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Value=CFrame.new(origin+Vector3.new(index%2==0 and 2 or -2,29,-4))*CFrame.Angles(0,0,index%2==0 and -.13 or .13)})
 tween.Completed:Connect(function()conn:Disconnect();pod:Destroy()end);tween:Play()
 task.delay(2.1,function()if pod.Parent then conn:Disconnect();pod:Destroy()end end)
end
function F.setReduced(self,value)
 self.reduced=value
 for _,e in ipairs(self.leaks) do e.Enabled=not value and self.stress>.64 end
end
function F.update(self,s)
 local dive=tostring(s.match)..":"..tostring(s.round)
 if dive~=self.diveKey then
  self.diveKey=dive;self.failureAt=-100
  for _,lamp in ipairs(self.indicators) do lamp.Color=C(110,235,185) end
 end
 self.stress=s.phase=="dive" and math.clamp((s.depth-100)/600,0,1) or 0
 for _,e in ipairs(self.leaks) do e.Enabled=not self.reduced and self.stress>.64 end
 if not s.last then self.eventKey="";return end
 local key=dive..":"..s.last.depth..":"..tostring(s.last.imploded)
 if self.eventKey==key then return end
 self.eventKey=key
 local byId={};for _,q in ipairs(s.players) do byId[q.id]=q end
 for i,id in ipairs(s.last.escaped) do
  local lamp=self.indicators[i];if lamp then lamp.Color=C(255,170,65) end
  local q=byId[id];if q and not self.reduced then task.delay((i-1)*.018,function()if self.diveKey==dive then launch(self,i,q,#s.last.escaped) end end) end
 end
 if s.last.imploded then
  self.failureAt=os.clock()
  if not self.reduced then
   local shock=Instance.new("Part");shock.Name="ImplosionPressureWave";shock.Shape=Enum.PartType.Ball;shock.Size=Vector3.new(1,1,1);shock.Position=Vector3.new(0,10,-37);shock.Anchored=true;shock.CanCollide=false;shock.CanQuery=false;shock.CanTouch=false;shock.CastShadow=false;shock.Material=Enum.Material.Neon;shock.Color=C(162,229,226);shock.Transparency=.65;shock.Parent=self.root
   local tween=TweenService:Create(shock,TweenInfo.new(.9,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=Vector3.new(52,52,52),Transparency=1});tween.Completed:Connect(function()shock:Destroy()end);tween:Play()
   for i=1,12 do
    local a=i*2.399;local d=Vector3.new(math.cos(a),math.sin(a),math.sin(a*2)*.3)
    local shard=Instance.new("Part");shard.Name="PressureDebris";shard.Size=Vector3.new(.35,.55,.2);shard.Position=shock.Position;shard.Anchored=true;shard.CanCollide=false;shard.CanQuery=false;shard.CanTouch=false;shard.Color=i%2==0 and C(224,170,85) or C(82,142,156);shard.Material=Enum.Material.Metal;shard.Parent=self.root
    local burst=TweenService:Create(shard,TweenInfo.new(1.1,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Position=shock.Position+d*18,Orientation=Vector3.new(i*37,i*61,i*19),Transparency=1});burst.Completed:Connect(function()shard:Destroy()end);burst:Play()
   end
  end
 end
end
function F.frame(self,depth,active)
 HullDamage.frame(self.damage,depth or 100,self.reduced,active)
 local t=os.clock()
 local stress=active and math.clamp(((depth or 100)-100)/600,0,1) or self.stress
 local failure=math.clamp(1-(t-self.failureAt)/1.5,0,1)
 local pulse=self.reduced and .65 or .65+.35*math.sin(t*(4+stress*2))
 local alarm=math.max(stress>.4 and (stress-.35)*pulse or 0,failure*.8)
 for _,b in ipairs(self.beacons) do b.Transparency=1-math.clamp(alarm*1.5,0,.94);local l=b:FindFirstChildOfClass("PointLight");if l then l.Brightness=alarm*3 end end
 self.grade.TintColor=C(255,249,235):Lerp(C(255,200,181),math.max(stress*.24,failure*.35))
 self.grade.Contrast=.01+stress*.06;self.grade.Saturation=.13-stress*.05
 self.grade.Brightness=-stress*.045+failure*.06
 if not self.reduced then
  for _,bubble in ipairs(self.bubbles) do local pos=bubble.Position;local y=6+((bubble:GetAttribute("BaseY")+t*2.3+bubble:GetAttribute("Seed")*.2)%10);bubble.Position=Vector3.new(pos.X,y,pos.Z) end
 end
end
return F
