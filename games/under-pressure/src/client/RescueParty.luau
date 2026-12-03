-- Animated safe-crew pod party. The six visible seats are a paged view of real escaped divers.
local RS=game:GetService("ReplicatedStorage")
local Layout=require(RS:WaitForChild("Shared"):WaitForChild("CrewLayout"))
local Animal=require(script.Parent:WaitForChild("AnimalCrew"))
local PodArt=require(script.Parent:WaitForChild("PodArt"))
local Workspace=game:GetService("Workspace")
local P={}
local C=Color3.fromRGB
local function rounded(x,r)local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r or 9);c.Parent=x end
local function button(parent,txt,pos,size,fn)
 local b=Instance.new("TextButton");b.Position=pos;b.Size=size;b.BackgroundColor3=C(236,208,151);b.TextColor3=C(60,83,85);b.Font=Enum.Font.GothamBold;b.TextSize=10;b.Text=txt;b.Parent=parent;rounded(b,7);b.Activated:Connect(fn);return b
end
function P.new(parent,id,react)
 local root=Instance.new("Frame");root.Name="RescuePodParty";root.Size=UDim2.new(1,-8,0,143);root.LayoutOrder=-100;root.BackgroundColor3=C(57,130,141);root.Parent=parent;root.Visible=false;rounded(root,10)
 local caption=Instance.new("TextLabel");caption.Position=UDim2.fromOffset(5,1);caption.Size=UDim2.new(1,-78,0,20);caption.Font=Enum.Font.GothamBold;caption.TextColor3=C(255,244,213);caption.BackgroundTransparency=1;caption.TextSize=11;caption.TextXAlignment=Enum.TextXAlignment.Left;caption.Text="RESCUE POD PARTY";caption.Parent=root
 local view=Instance.new("ViewportFrame");view.Position=UDim2.new(0,4,0,22);view.Size=UDim2.new(1,-8,0,91);view.BackgroundColor3=C(133,213,209);view.Ambient=C(220,237,227);view.LightColor=C(255,240,203);view.LightDirection=Vector3.new(-1,-1,-1);view.Parent=root;rounded(view,8)
 local world=Instance.new("WorldModel");world.Parent=view
 local cam=Instance.new("Camera");cam.CFrame=CFrame.lookAt(Vector3.new(0,4,16),Vector3.new(0,1,0));cam.FieldOfView=37;cam.Parent=view;view.CurrentCamera=cam
 local self={root=root,caption=caption,view=view,world=world,id=id,roster={},page=1,key="",rigs={},last=0,emotion={},msgs={}}
 self.next=button(root,"Next ›",UDim2.new(1,-71,0,2),UDim2.fromOffset(67,18),function()self.page=self.page%math.max(1,math.ceil(#self.roster/6))+1;P.build(self)end)
 for i,entry in ipairs({{"Dance","dance"},{"Love","heart"},{"Cheer","cheer"},{"Respect","respect"}})do button(root,entry[1],UDim2.new((i-1)*.25,3,0,116),UDim2.new(.25,-6,0,23),function()react(entry[2])end)end
 return self
end
function P.build(self)
 self.world:ClearAllChildren();self.rigs={}
 local first=(self.page-1)*6+1;local count=math.min(6,#self.roster-first+1)
 if count<=0 then return end
 local scale=count<=3 and .94 or .71
 for i=1,count do
  local q=self.roster[first+i-1];local kind,color=Layout.kind(q.id,q.animal,q.suit)
  local pod=PodArt.create(self.world,q);pod:ScaleTo(scale*.72)
  local rig=Animal.create(self.world,q.id,q.name,kind,color,q.id==self.id,q.accessory);rig.model:ScaleTo(scale*.78);if rig.tag.Parent then rig.tag.Enabled=false end
  table.insert(self.rigs,{q=q,pod=pod,rig=rig,x=(i-(count+1)/2)*3.6,scale=scale*.78,i=i})
 end
 self.next.Visible=#self.roster>6;self.next.Text=tostring(self.page).."/"..math.ceil(#self.roster/6).." ›"
end
function P.update(self,s,watching)
 local roster={};local aboard=0;local me=nil
 for _,q in ipairs(s.players)do if q.id==self.id then me=q end;if q.status=="escaped" then table.insert(roster,q)elseif q.status=="aboard" then aboard+=1 end end
 self.root.Visible=watching and #roster>0
 if not self.root.Visible then return end
 table.sort(roster,function(a,b)if a.id==self.id then return b.id~=self.id elseif b.id==self.id then return false end;return a.id<b.id end)
 local keys={};for _,q in ipairs(roster)do table.insert(keys,q.id)end
 local k=s.match..":"..s.round..":"..table.concat(keys,",");self.roster=roster
 if k~=self.key then self.key=k;self.page=1;P.build(self)end
 self.caption.Text=tostring(#roster).." rescued • "..aboard.." aboard"
 self.emotion={};for _,m in ipairs(s.messages or {})do if Workspace:GetServerTimeNow()-m.at<5 then self.emotion[m.player]=m.code end end
 -- Lost/late spectators can watch the party; only escaped crew get its dedicated action row.
 for _,b in ipairs(self.root:GetChildren())do if b:IsA("TextButton") and b~=self.next then b.Visible=me~=nil and me.status=="escaped" end end
end
function P.frame(self,reduced)
 if not self.root.Visible then return end
 local t=os.clock();if t-self.last<.045 then return end;self.last=t
 for _,a in ipairs(self.rigs)do
  local bob=reduced and 0 or math.sin(t*2+a.i)*.11
  a.pod:PivotTo(CFrame.new(a.x,-.7+bob,0)*CFrame.Angles(0,0,reduced and 0 or math.sin(t*1.7+a.i)*.06))
  Animal.pose(a.rig,{x=a.x,y=.6+bob,z=.13,scale=a.scale,col=a.i,row=0},t,0,reduced,#self.rigs,self.emotion[a.q.id] or (a.q.id==self.id and "wave" or "cheer"))
  if a.rig.tag.Parent then a.rig.tag.Enabled=false end
 end
end
return P
