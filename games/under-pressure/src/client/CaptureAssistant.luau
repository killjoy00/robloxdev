-- Opt-in recording on the device. No capture bytes, gallery permissions, upload,
-- purchases, live decisions, or profile writes are ever requested by this module.
local C={}
local Capture=game:GetService("CaptureService")
local Plan=require(game:GetService("ReplicatedStorage").Shared:WaitForChild("CapturePlan"))
local Layout=require(game:GetService("ReplicatedStorage").Shared:WaitForChild("HarborLayout"))
local Workspace=game:GetService("Workspace")
local Color=Color3.fromRGB
local function round(v,r)local u=Instance.new("UICorner");u.CornerRadius=UDim.new(0,r);u.Parent=v end
local function text(root,words,y,h,size)
 local a=Instance.new("TextLabel");a.Position=UDim2.new(.045,0,0,y);a.Size=UDim2.new(.91,0,0,h);a.Text=words;a.TextWrapped=true;a.BackgroundTransparency=1;a.Font=Enum.Font.GothamBold;a.TextSize=size;a.TextColor3=Color(255,238,205);a.ZIndex=21;a.Parent=root;return a
end
local function button(root,words,y,h,fn)
 local a=Instance.new("TextButton");a.Position=UDim2.new(.07,0,0,y);a.Size=UDim2.new(.86,0,0,h);a.Text=words;a.TextWrapped=true;a.BackgroundColor3=Color(63,143,141);a.Font=Enum.Font.GothamBold;a.TextSize=14;a.TextColor3=Color(255,239,207);a.ZIndex=21;a.Parent=root;round(a,8);a.Activated:Connect(fn);return a
end
function C.new(gui,hooks)
 local root=Instance.new("Frame");root.Name="GameplayCaptureAssistant";root.AnchorPoint=Vector2.new(.5,.5);root.Position=UDim2.fromScale(.5,.54);root.Size=UDim2.new(.92,0,0,244);root.BackgroundColor3=Color(25,76,95);root.ZIndex=20;root.Parent=gui;root.Visible=false;round(root,13)
 local limit=Instance.new("UISizeConstraint");limit.MaxSize=Vector2.new(520,244);limit.Parent=root
 local self={root=root,hooks=hooks,state="idle",generation=0}
 text(root,"RECORD A REAL GAMEPLAY PREVIEW",5,30,16)
 self.detail=text(root,"One short harbor tour, then the real guided practice dive with automated choices. No progress or purchases. Native captures stay on your device unless you choose to save or share.",38,80,12)
 self.record=button(root,"Record with Roblox (silent capture)",122,36,function()C.start(self,true)end)
 self.play=button(root,"Play preview for screen recording",163,36,function()C.start(self,false)end)
 self.close=button(root,"Close",204,32,function()if self.state=="idle"then root.Visible=false end end)
 return self
end
function C.resize(self,plan)
 self.root.Position=UDim2.fromScale(.5,.5)
 local scale=self.root:FindFirstChildOfClass("UIScale") or Instance.new("UIScale");scale.Scale=math.min(1,math.max(.76,(plan.h-10)/244));scale.Parent=self.root
end
function C.busy(self)return self.state~="idle"end
function C.open(self)
 if C.busy(self) then return end
 if not self.hooks.valid()then self.hooks.note("Leave any boarding queue before recording.");return end
 self.root.Visible=not self.root.Visible
 self.detail.Text="One short harbor tour, then the real guided practice dive with automated choices. No progress or purchases. Native captures stay on your device unless you choose to save or share."
end
local function finish(self,gen,message)
 if self.generation~=gen or self.state=="idle"then return false end
 self.state="idle";self.root.Visible=false;self.hooks.finish();self.hooks.note(message);return true
end
local function stop(self,discard)
 if self.state~="playing"then return end
 self.discard=discard==true
 if not self.native then finish(self,self.generation,self.discard and "Preview cancelled." or "Preview complete. Stop your device screen recording.");return end
 self.state="stopping";self.stopAt=os.clock()
 task.spawn(function()
  local ok=pcall(function()Capture:StopVideoCapture()end)
  if not ok then finish(self,self.generation,"Roblox could not finish the capture.")end
 end)
end
function C.start(self,native)
 if C.busy(self) or not self.hooks.valid()then return end
 self.generation+=1;local gen=self.generation;self.native=native;self.state="starting";self.discard=false;self.lessonRequested=false;self.lessonReady=false;self.finishedAt=nil;self.requestAt=os.clock()
 self.detail.Text="Starting preview..."
 local function begin()
  if self.generation~=gen or self.state~="starting"then return end
  self.root.Visible=false;self.state="playing";self.startedAt=os.clock()
  if not self.hooks.valid()then stop(self,true)end
 end
 if not native then begin();return end
 task.spawn(function()
  local ok,result=pcall(function()
   return Capture:StartVideoCaptureAsync(function(result,video)
    if self.generation~=gen or self.state=="idle"then return end
    local success=not self.discard and video and (result==Enum.VideoCaptureResult.Success or result==Enum.VideoCaptureResult.TimeLimitReached)
    if finish(self,gen,success and "Capture ready. Choose Save in the Roblox prompt." or "Capture ended without a usable clip.") and success then
     local saved=pcall(function()Capture:PromptSaveCapturesToGallery({video},function()self.hooks.note("Check Roblox Captures to save or share your clip.")end)end)
     if not saved then self.hooks.note("Could not show the save prompt. Try device screen recording.")end
    end
   end,{})
  end)
  if self.generation~=gen or self.state~="starting"then return end
  if not ok or result~=Enum.VideoCaptureStartedResult.Success then finish(self,gen,"Roblox video capture unavailable. Use Play preview with your device recorder.");return end
  begin()
 end)
end
function C.frame(self)
 if self.state=="idle"then return end
 local now=os.clock()
 if self.state=="starting"then
  if now-self.requestAt>12 then
   self.discard=true;local gen=self.generation;task.spawn(function()pcall(function()Capture:StopVideoCapture()end)end);finish(self,gen,"Capture did not start. Use device screen recording.")
  end
  return
 end
 if self.state=="stopping"then if now-self.stopAt>8 then finish(self,self.generation,"Capture did not return a video. Try device screen recording.")end;return end
 if not self.hooks.valid() or self.lessonReady and not self.hooks.inLesson()then stop(self,true);return end
 local age=now-self.startedAt
 if not self.lessonRequested and age>=Plan.intro then
  self.lessonRequested=true;local gen=self.generation
  task.spawn(function()
   if self.generation~=gen or self.state~="playing"then return end
   self.lessonReady=self.hooks.lesson()==true
   if not self.lessonReady then stop(self,true)end
  end)
 end
 if self.lessonReady and self.hooks.lessonFinished()then self.finishedAt=self.finishedAt or now end
 if age>=Plan.limit or self.finishedAt and now-self.finishedAt>=Plan.hold then stop(self,false)end
end
function C.camera(self,camera)
 if not camera or self.state~="playing" or self.lessonRequested then return false end
 local t=math.clamp((os.clock()-self.startedAt)/Plan.intro,0,1);t=t*t*(3-2*t)
 local origin=Vector3.new(0,0,Layout.originZ)
 -- Actual harbor geometry and currently present players, no added actors.
 local position=origin+Vector3.new(-33+66*t,21-4*t,28-6*t)
 local focus=origin+Vector3.new(-18+54*t,6,-28)
 camera.CameraType=Enum.CameraType.Scriptable;camera.FieldOfView=68;camera.CFrame=CFrame.lookAt(position,focus);camera.Focus=CFrame.new(focus);return true
end
return C
