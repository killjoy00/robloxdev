-- Client-only presentation driven by the public, already-resolved state.
local Lighting=game:GetService("Lighting")
local TweenService=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local Workspace=game:GetService("Workspace")
local PodArt=require(script.Parent:WaitForChild("PodArt"))
local HullDamage=require(script.Parent:WaitForChild("HullDamage"))
local F={}
local C=Color3.fromRGB
local D=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Destinations"))
local Players=game:GetService("Players")
function F.new()
 local root=Workspace:WaitForChild("UnderPressureInterior")
 while not root:GetAttribute("ArtReady") do root:GetAttributeChangedSignal("ArtReady"):Wait() end
 local self={root=root,beacons={},leaks={},bubbles={},indicators={},stress=0,eventKey="",diveKey="",failureAt=-100,reduced=false,launches={},collapseBubbles={},id=tostring(Players.LocalPlayer.UserId)}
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
local function prop(parent,name,size,color,alpha)
 local q=Instance.new("Part");q.Name=name;q.Size=size;q.Shape=Enum.PartType.Ball;q.Anchored=true;q.CanCollide=false;q.CanQuery=false;q.CanTouch=false;q.CastShadow=false;q.Material=Enum.Material.SmoothPlastic;q.Color=color;q.Transparency=alpha or 0;q.Parent=parent;return q
end
local function clear(self)
 for _,entry in ipairs(self.launches)do entry.pod:Destroy()end;self.launches={}
 for _,q in ipairs(self.collapseBubbles)do q:Destroy()end;self.collapseBubbles={}
end
local function launch(self,index,q,count)
 local pod=PodArt.create(self.root,q);local cols=math.min(count,12);local scale=count>32 and .56 or count>12 and .78 or 1.15
 pod:ScaleTo(scale);local col=(index-1)%cols;local row=math.floor((index-1)/cols);local origin=Vector3.new((col-(cols-1)/2)*(48/cols),3+row*.36,-30-row*1.3)
 pod:PivotTo(CFrame.new(0,-100,0));local bubbles={}
 -- Limit decorative wake particles in mega rooms; still animate every actual escape pod.
 local n=count>32 and 1 or count>12 and 3 or 6
 for i=1,n do local v=prop(pod,"Wake bubble",Vector3.one*(.13+i*.06)*scale,C(200,241,230),1);bubbles[i]=v end
 local light=Instance.new("PointLight");light.Color=q.id==self.id and C(255,230,157) or C(176,235,229);light.Range=q.id==self.id and 11 or 5;light.Brightness=q.id==self.id and 1.6 or .55;light.Parent=pod.PrimaryPart
 table.insert(self.launches,{pod=pod,origin=origin,index=index,start=os.clock()+col*.045,bubbles=bubbles,scale=scale})
end
function F.setReduced(self,value)
 self.reduced=value
 for _,e in ipairs(self.leaks) do e.Enabled=not value and self.stress>.64 end
end
function F.update(self,s)
 local dive=tostring(s.match)..":"..tostring(s.round)
 if dive~=self.diveKey then
  self.diveKey=dive;self.failureAt=-100;self.eventKey="";clear(self)
  for _,lamp in ipairs(self.indicators) do lamp.Color=C(110,235,185) end
 end
 self.stress=s.phase=="dive" and math.clamp((s.depth-100)/600,0,1) or 0
 for _,e in ipairs(self.leaks) do e.Enabled=not self.reduced and self.stress>.64 end
 if not s.last then self.eventKey="";return end
 local key=dive..":"..s.last.depth..":"..tostring(s.last.imploded)
 if self.eventKey==key then return end
 self.eventKey=key
 local byId={};for _,q in ipairs(s.players) do byId[q.id]=q end
 clear(self);local escaped=table.clone(s.last.escaped);table.sort(escaped,function(a,b)if a==self.id then return b~=self.id elseif b==self.id then return false end;return a<b end)
 for i,id in ipairs(escaped) do
  local lamp=self.indicators[i];if lamp then lamp.Color=C(255,170,65) end
  local q=byId[id];if q then launch(self,i,q,#escaped)end
 end
 if s.last.imploded then
  self.failureAt=os.clock()
  if not self.reduced then
   for i=1,24 do local q=prop(self.root,"Soft implosion bubble",Vector3.one*.25,C(177,233,223),1);self.collapseBubbles[i]=q end
  end
 end
end
function F.frame(self,depth,active)
 HullDamage.frame(self.damage,depth or 100,self.reduced,active)
 local t=os.clock()
 local stress=active and math.clamp(((depth or 100)-100)/600,0,1) or self.stress
 local collapse=D.collapse(t-self.failureAt,self.reduced);local failure=self.failureAt>0 and (1-collapse.a) or 0
 for _,entry in ipairs(self.launches)do local pose=D.launch(t-entry.start,entry.index,self.reduced);if pose.visible then local o=entry.origin+Vector3.new(math.sin(pose.rise*math.pi)*(entry.index%2==0 and 3 or -3),pose.rise*29-pose.kick*.8,-pose.rise*3);entry.pod:PivotTo(CFrame.new(o)*CFrame.Angles(0,0,pose.tilt));for i,q in ipairs(entry.bubbles)do local u=(i*.18+pose.a*1.2)%1;q.Position=o+Vector3.new(math.sin(u*5+i)*.8,-1.5-u*4,0)*entry.scale;q.Transparency=self.reduced and 1 or .35+u*.5 end else entry.pod:PivotTo(CFrame.new(0,-100,0));for _,q in ipairs(entry.bubbles)do q.Transparency=1 end end end
 for i,q in ipairs(self.collapseBubbles)do if not self.reduced and collapse.burst>0 and collapse.a<1 then local a=i*2.399;local r=collapse.burst^.55*(.38+i%5*.14);q.Position=Vector3.new(math.cos(a)*26*r,10+math.sin(a)*13*r+collapse.burst*5,-36);q.Size=Vector3.one*(.5+i%6*.25)*(1+collapse.burst*.7);q.Transparency=.22+collapse.burst*.78 else q.Transparency=1 end end
 local pulse=self.reduced and .65 or .65+.35*math.sin(t*(4+stress*2))
 local alarm=math.max(stress>.4 and (stress-.35)*pulse or 0,failure*.8)
 for _,b in ipairs(self.beacons) do b.Transparency=1-math.clamp(alarm*1.5,0,.94);local l=b:FindFirstChildOfClass("PointLight");if l then l.Brightness=alarm*3 end end
 self.grade.TintColor=C(255,249,235):Lerp(C(255,200,181),math.max(stress*.24,failure*.35))
 self.grade.Contrast=.01+stress*.06;self.grade.Saturation=.13-stress*.05
 self.grade.Brightness=-stress*.045-failure*.055
 if not self.reduced then
  for _,bubble in ipairs(self.bubbles) do local pos=bubble.Position;local y=6+((bubble:GetAttribute("BaseY")+t*2.3+bubble:GetAttribute("Seed")*.2)%10);bubble.Position=Vector3.new(pos.X,y,pos.Z) end
 end
end
return F
