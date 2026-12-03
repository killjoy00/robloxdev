-- Client-only presentation driven by the public, already-resolved state.
local Lighting=game:GetService("Lighting")
local TweenService=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local Workspace=game:GetService("Workspace")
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
 self.grade=Lighting:WaitForChild("UnderPressureGrade")
 return self
end
local function launch(self,index)
 local pod=Instance.new("Part");pod.Name="EscapePodFX";pod.Shape=Enum.PartType.Ball;pod.Size=Vector3.new(2.2,3.8,2.2);pod.Anchored=true;pod.CanCollide=false;pod.CanTouch=false;pod.CanQuery=false;pod.Material=Enum.Material.Metal;pod.Color=C(246,186,81);pod.CFrame=CFrame.new(-22+(index-1)%5*11,4,-30-(index%3)*2);pod.Parent=self.root
 local glow=Instance.new("PointLight");glow.Color=C(255,217,118);glow.Range=9;glow.Brightness=2;glow.Parent=pod
 local trail=Instance.new("ParticleEmitter");trail.Rate=42;trail.Lifetime=NumberRange.new(.2,.45);trail.Speed=NumberRange.new(1,3);trail.EmissionDirection=Enum.NormalId.Bottom;trail.Color=ColorSequence.new(C(176,245,255));trail.Size=NumberSequence.new(.22,0);trail.Parent=pod
 local tween=TweenService:Create(pod,TweenInfo.new(1.5,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Position=pod.Position+Vector3.new((index%2==0 and 1 or -1)*4,29,-3),Transparency=.25})
 tween.Completed:Connect(function()pod:Destroy()end);tween:Play();task.delay(2.2,function()if pod.Parent then pod:Destroy()end end)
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
 for i=1,math.min(#s.last.escaped,8) do
  local lamp=self.indicators[i];if lamp then lamp.Color=C(255,170,65) end
  if not self.reduced then task.delay((i-1)*.06,function()if self.diveKey==dive then launch(self,i) end end) end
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
function F.frame(self)
 local t=os.clock()
 local stress=self.stress
 local failure=math.clamp(1-(t-self.failureAt)/1.5,0,1)
 local pulse=self.reduced and .65 or .65+.35*math.sin(t*4)
 local alarm=math.max(stress>.4 and (stress-.35)*pulse or 0,failure*.8)
 for _,b in ipairs(self.beacons) do b.Transparency=1-math.clamp(alarm*1.5,0,.94);local l=b:FindFirstChildOfClass("PointLight");if l then l.Brightness=alarm*3 end end
 self.grade.TintColor=C(240,251,240):Lerp(C(255,191,173),math.max(stress*.30,failure*.35))
 self.grade.Contrast=.02+stress*.08
 self.grade.Brightness=-stress*.08+failure*.08
 if not self.reduced then
  for _,bubble in ipairs(self.bubbles) do local pos=bubble.Position;local y=6+((bubble:GetAttribute("BaseY")+t*2.3+bubble:GetAttribute("Seed")*.2)%10);bubble.Position=Vector3.new(pos.X,y,pos.Z) end
 end
end
return F
