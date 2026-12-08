local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local Workspace=game:GetService("Workspace")
local player=Players.LocalPlayer
local GuiService=game:GetService("GuiService")
local Mobile=require(RS:WaitForChild("Shared"):WaitForChild("MobileLayout"))
local layout=Mobile.plan(1024,768);local layoutKey="";local fullY,fullH=0,768
local remotes=RS:WaitForChild("UnderPressure")
local command=remotes:WaitForChild("Command")
local event=remotes:WaitForChild("State")
local gui=Instance.new("ScreenGui");gui.Name="UnderPressureHUD";gui.ResetOnSpawn=false;gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets;gui.Parent=player:WaitForChild("PlayerGui")
local panel=Instance.new("Frame");panel.Name="DiveConsole";panel.AnchorPoint=Vector2.new(.5,1);panel.Position=UDim2.fromScale(.5,.98);panel.Size=UDim2.new(.94,0,0,228);panel.BackgroundColor3=Color3.fromRGB(244,244,226);panel.BackgroundTransparency=.025;panel.Parent=gui
local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,22);corner.Parent=panel
local limit=Instance.new("UISizeConstraint");limit.MaxSize=Vector2.new(700,228);limit.Parent=panel
local panelStroke=Instance.new("UIStroke");panelStroke.Color=Color3.fromRGB(102,165,164);panelStroke.Thickness=2;panelStroke.Parent=panel
local function label(name,pos,size,textSize)
 local x=Instance.new("TextLabel");x.Name=name;x.Position=pos;x.Size=size;x.BackgroundTransparency=1;x.TextColor3=Color3.fromRGB(48,93,110);x.Font=Enum.Font.GothamBold;x.TextSize=textSize;x.TextWrapped=true;x.Parent=panel;return x
end
local title=label("Title",UDim2.fromScale(0,.01),UDim2.fromScale(1,.12),22);title.Text="Ready room";title.TextColor3=Color3.fromRGB(46,104,119)
local depth=label("Depth",UDim2.fromScale(0,.13),UDim2.fromScale(1,.17),30)
local info=label("Info",UDim2.fromScale(0,.31),UDim2.fromScale(1,.15),17)
local status=label("Status",UDim2.fromScale(0,.46),UDim2.fromScale(1,.16),16)
depth.TextColor3=Color3.fromRGB(41,87,104)
info.TextColor3=Color3.fromRGB(39,83,99)
local track=Instance.new("Frame");track.Position=UDim2.fromScale(.05,.63);track.Size=UDim2.fromScale(.9,.035);track.BackgroundColor3=Color3.fromRGB(190,216,203);track.BorderSizePixel=0;track.Parent=panel
local trackCorner=Instance.new("UICorner");trackCorner.CornerRadius=UDim.new(1,0);trackCorner.Parent=track
local bar=Instance.new("Frame");bar.Size=UDim2.fromScale(0,1);bar.BackgroundColor3=Color3.fromRGB(255,181,69);bar.BorderSizePixel=0;bar.Parent=track
local barCorner=Instance.new("UICorner");barCorner.CornerRadius=UDim.new(1,0);barCorner.Parent=bar
local function button(text,x,color)
 local b=Instance.new("TextButton");b.Text=text;b.Position=UDim2.fromScale(x,.72);b.Size=UDim2.fromScale(.44,.22);b.BackgroundColor3=color;b.TextColor3=Color3.fromRGB(41,75,82);b.Font=Enum.Font.GothamBlack;b.TextScaled=true;b.AutoButtonColor=true;b.Parent=panel;local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,18);c.Parent=b;local gradient=Instance.new("UIGradient");gradient.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(209,220,213));gradient.Rotation=90;gradient.Parent=b;local stroke=Instance.new("UIStroke");stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;stroke.Color=Color3.fromRGB(186,225,225);stroke.Transparency=.4;stroke.Thickness=1.5;stroke.Parent=b;local limit=Instance.new("UITextSizeConstraint");limit.MaxTextSize=23;limit.MinTextSize=11;limit.Parent=b;return b
end
local escape=button("ESCAPE",.05,Color3.fromRGB(44,170,116))
local stay=button("STAY",.51,Color3.fromRGB(239,149,146))
escape.Name="EscapeDecision";stay.Name="StayDecision";escape.NextSelectionRight=stay;stay.NextSelectionLeft=escape
local function choiceBorder(b,selectedNow)
 local stroke=b:FindFirstChildOfClass("UIStroke");if stroke then stroke.Color=selectedNow and Color3.fromRGB(34,69,84) or Color3.fromRGB(186,225,225);stroke.Thickness=selectedNow and 3 or 1.5;stroke.Transparency=selectedNow and 0 or .4 end
end
local Layout=require(RS:WaitForChild("Shared"):WaitForChild("CrewLayout"))
local Effects=require(script.Parent:WaitForChild("Effects"))
local fx=Effects.new()
local systemReduced=false;local playerReduced=false;local preferredTransparency=1
local function readPreferences()
 local ok,value=pcall(function()return GuiService.ReducedMotionEnabled end);systemReduced=ok and value==true
 local ok2,value2=pcall(function()return GuiService.PreferredTransparency end);preferredTransparency=ok2 and type(value2)=="number" and value2 or 1
 Effects.setReduced(fx,Mobile.reducedMotion(systemReduced,playerReduced))
end
readPreferences()
local Cinematics=require(script.Parent:WaitForChild("Cinematics"))
local cinematic=Cinematics.new(fx.root)
local Exterior=require(script.Parent:WaitForChild("ExteriorCamera"));local outside=Exterior.new(gui)
local Outcome=require(script.Parent:WaitForChild("OutcomeScreen"));local outcome=Outcome.new(gui,function(code)task.spawn(function()pcall(function()command:InvokeServer("react",code)end)end)end)
local s=nil
local seq=0
local selected=nil
local confirmed=false
local authoritativeChoice=nil;local choiceUncertain=false;local choiceRejected=false;local choiceFlight=nil;local choiceQueue=nil
local confirmLeaveKey=nil;local returnBusy=false
local key=""
local reduced=Instance.new("TextButton");reduced.Name="MotionToggle";reduced.AnchorPoint=Vector2.new(1,0);reduced.Position=UDim2.new(1,-12,0,12);reduced.Size=UDim2.fromOffset(76,32);reduced.BackgroundColor3=Color3.fromRGB(18,48,64);reduced.TextColor3=Color3.fromRGB(220,246,247);reduced.Text="Full motion";reduced.Font=Enum.Font.GothamBold;reduced.TextSize=13;reduced.Parent=gui;local rc=Instance.new("UICorner");rc.Parent=reduced
local function motionLabel()return systemReduced and "Reduced motion (system)" or fx.reduced and "Reduced motion" or "Full motion" end
local function toggleMotion()if not systemReduced then playerReduced=not playerReduced end;Effects.setReduced(fx,Mobile.reducedMotion(systemReduced,playerReduced));reduced.Text=motionLabel();reduced.Active=not systemReduced;reduced.AutoButtonColor=not systemReduced end
reduced.Text=motionLabel();reduced.Active=not systemReduced;reduced.AutoButtonColor=not systemReduced;reduced.Activated:Connect(toggleMotion)
local banner=Instance.new("TextLabel");banner.Name="ResolutionBanner";banner.AnchorPoint=Vector2.new(.5,0);banner.Position=UDim2.new(.5,0,0,176);banner.Size=UDim2.new(.88,0,0,37);banner.BackgroundTransparency=1;banner.TextColor3=Color3.fromRGB(255,243,205);banner.TextStrokeTransparency=.48;banner.Font=Enum.Font.GothamBlack;banner.TextScaled=true;banner.Visible=false;banner.Parent=gui;local bc=Instance.new("UITextSizeConstraint");bc.MaxTextSize=26;bc.Parent=banner
local bannerKey="";local bannerUntil=0;local mobileEvent=""
local zone=Instance.new("TextLabel");zone.Name="OceanZone";zone.Position=UDim2.fromOffset(12,12);zone.Size=UDim2.fromOffset(126,32);zone.BackgroundColor3=Color3.fromRGB(12,37,53);zone.BackgroundTransparency=.1;zone.TextColor3=Color3.fromRGB(155,235,220);zone.Font=Enum.Font.GothamBold;zone.TextSize=11;zone.Text="SUNLIT WATERS";zone.Parent=gui;local zc=Instance.new("UICorner");zc.CornerRadius=UDim.new(0,8);zc.Parent=zone
local hullReadout=Instance.new("TextLabel");hullReadout.Name="HullCondition";hullReadout.AnchorPoint=Vector2.new(.5,0);hullReadout.Position=UDim2.new(.5,0,0,148);hullReadout.Size=UDim2.fromOffset(190,24);hullReadout.BackgroundColor3=Color3.fromRGB(39,86,100);hullReadout.BackgroundTransparency=.1;hullReadout.TextColor3=Color3.fromRGB(240,243,219);hullReadout.Font=Enum.Font.GothamBold;hullReadout.TextSize=12;hullReadout.Parent=gui;local hc=Instance.new("UICorner");hc.CornerRadius=UDim.new(0,8);hc.Parent=hullReadout
local summary=label("RoundResult",UDim2.fromScale(.05,.695),UDim2.fromScale(.9,.265),18);summary.TextColor3=Color3.fromRGB(48,119,94);summary.BackgroundColor3=Color3.fromRGB(225,240,206);summary.BackgroundTransparency=.04;summary.TextScaled=true;summary.Visible=false;local sr=Instance.new("UICorner");sr.CornerRadius=UDim.new(0,13);sr.Parent=summary;local sl=Instance.new("UITextSizeConstraint");sl.MaxTextSize=20;sl.MinTextSize=12;sl.Parent=summary;local ss=Instance.new("UIStroke");ss.Thickness=1.5;ss.Color=Color3.fromRGB(157,196,156);ss.Parent=summary
local receiptKey="";local cameraPose=nil;local cameraDive=""
local id=tostring(player.UserId)
local Destinations=require(RS:WaitForChild("Shared"):WaitForChild("Destinations"));local Rules=require(RS:WaitForChild("Shared"):WaitForChild("Rules"));local Tutorial=require(RS:WaitForChild("Shared"):WaitForChild("Tutorial"))
local training=nil;local liveState=nil;local guide=nil;local captureDemo=false;local capture=nil;local CaptureAssistant=require(script.Parent:WaitForChild("CaptureAssistant"));local CapturePlan=require(RS.Shared:WaitForChild("CapturePlan"));local lessonReported=false;local lessonId=0;local trainingRevision=-1;local completedLesson=false
-- Every social action during a lesson is local. No profile writes or server reactions.
local socialCommand={};function socialCommand:InvokeServer(action,...)
 if training then if action=="react" then return Tutorial.react(training,(...),Workspace:GetServerTimeNow()) end;return false end
 return command:InvokeServer(action,...)
end
local Social=require(script.Parent:WaitForChild("SocialUI"));local social=Social.new(gui,socialCommand,id)
local Audio=require(script.Parent:WaitForChild("DiveAudio"));local audio=Audio.new()
local soundToggle=Instance.new("TextButton");soundToggle.Name="SoundToggle";soundToggle.Position=UDim2.new(1,-171,0,12);soundToggle.Size=UDim2.fromOffset(76,32);soundToggle.BackgroundColor3=Color3.fromRGB(18,48,64);soundToggle.TextColor3=Color3.fromRGB(220,246,247);soundToggle.Font=Enum.Font.GothamBold;soundToggle.TextSize=12;soundToggle.Text="Sound on";soundToggle.Parent=gui;local sc=Instance.new("UICorner");sc.Parent=soundToggle;soundToggle.Activated:Connect(function()Audio.mute(audio,not audio.muted);soundToggle.Text=audio.muted and "Sound off" or "Sound on" end)
local lessonButton=Instance.new("TextButton");lessonButton.Name="GuidedFirstDive";lessonButton.Position=UDim2.fromScale(.72,.015);lessonButton.Size=UDim2.fromScale(.25,.12);lessonButton.Text="First dive";lessonButton.TextColor3=Color3.fromRGB(78,104,79);lessonButton.BackgroundColor3=Color3.fromRGB(246,224,167);lessonButton.Font=Enum.Font.GothamBold;lessonButton.TextScaled=true;lessonButton.Visible=false;lessonButton.Parent=panel;local lc=Instance.new("UICorner");lc.CornerRadius=UDim.new(0,8);lc.Parent=lessonButton;local lt=Instance.new("UITextSizeConstraint");lt.MinTextSize=10;lt.MaxTextSize=14;lt.Parent=lessonButton
local HarborUI=require(script.Parent:WaitForChild("HarborUI"))
local Passage=require(script.Parent:WaitForChild("Passage"));local passage=Passage.new(gui)
local HarborView=require(script.Parent:WaitForChild("HarborView"));local harborView=HarborView.new()
local HarborCrew=require(script.Parent:WaitForChild("HarborCrew"));local harborCrew=HarborCrew.new()
local PromptService=game:GetService("ProximityPromptService")
local inHarbor=false
local port;port=HarborUI.new(gui,function()task.spawn(function()pcall(function()command:InvokeServer("leaveBay")end)end)end,function(kind)
 if kind=="sound" then Audio.mute(audio,not audio.muted)elseif kind=="avatars" then HarborCrew.setEnabled(harborCrew,not harborCrew.enabled)else toggleMotion()end
 soundToggle.Text=audio.muted and "Sound off" or "Sound on";reduced.Text=motionLabel()
end,function()social:station("help")end,function(key)return command:InvokeServer("boardBay",key)end,function()social:station("crew")end,function()if capture then social.panel.Visible=false;port.options.Visible=false;CaptureAssistant.open(capture)end end,function(key)if key=="settings" then port.options.Visible=true else social:station(key)end end)
local function applyPreferences()
 readPreferences();reduced.Text=motionLabel();reduced.Active=not systemReduced;reduced.AutoButtonColor=not systemReduced
 port.motion.Text=systemReduced and "Reduced motion (system)" or fx.reduced and "Reduced motion" or "Full motion";port.motion.Active=not systemReduced;port.motion.AutoButtonColor=not systemReduced
 panel.BackgroundTransparency=Mobile.backgroundTransparency(layout.compact and .10 or .025,preferredTransparency)
 summary.BackgroundTransparency=Mobile.backgroundTransparency(.04,preferredTransparency)
 social.panel.BackgroundTransparency=Mobile.backgroundTransparency(.05,preferredTransparency)
 social.liveFeed.BackgroundTransparency=Mobile.backgroundTransparency(.15,preferredTransparency)
 zone.BackgroundTransparency=Mobile.backgroundTransparency(.10,preferredTransparency);hullReadout.BackgroundTransparency=zone.BackgroundTransparency
end
for _,property in ipairs({"ReducedMotionEnabled","PreferredTransparency"})do pcall(function()GuiService:GetPropertyChangedSignal(property):Connect(applyPreferences)end)end
applyPreferences()
local function me()
 if s then for _,p in ipairs(s.players) do if p.id==id then return p end end end
end
local function active() local p=me();return s and s.phase=="dive" and p and p.status=="aboard" and Workspace:GetServerTimeNow()<s.deadline end
local function update(new)
 s=new
 local hub=s.harbor==true and not training
 if hub then
  if not inHarbor then HarborView.enter(harborView);HarborCrew.setActive(harborCrew,true);social.panel.Visible=false;port.options.Visible=false;cameraPose=nil;fx.grade.TintColor=Color3.fromRGB(255,250,236);fx.grade.Contrast=.16;fx.grade.Saturation=.22 end
  inHarbor=true;if s.routeTarget and s.routeTarget.token~=port.routeToken and social.panel.Visible and social.page=="lounge" then social.panel.Visible=false end;HarborCrew.update(harborCrew,s);if s.homecoming then Passage.play(passage,"homecoming",s.homecoming)end;PromptService.Enabled=not social.panel.Visible and not port.options.Visible and not passage.root.Visible;panel.Visible=false;zone.Visible=false;hullReadout.Visible=false;banner.Visible=false;summary.Visible=false;Exterior.show(outside,false);soundToggle.Visible=false;reduced.Visible=false;port.root.Visible=true
  social:update(s);social.strip.Visible=false;social.info.Visible=false;social.liveFeed.Visible=false;HarborUI.frame(port,s,id,Workspace:GetServerTimeNow(),social.panel.Visible or port.options.Visible or passage.root.Visible);local root=Workspace:FindFirstChild("DeepTroubleHarbor");if root and s.logbook and port.trophyVersion~=s.privateVersion then port.trophyVersion=s.privateVersion;for _,v in ipairs(root:GetDescendants())do local k=v:GetAttribute("PersonalTrophy");if k and v:IsA("TextLabel")then v.Text=tostring(s.logbook[k] or 0)..(k=="deepest" and "m" or "")end end end;return
 end
 if inHarbor then Passage.hide(passage);HarborView.leave(harborView);HarborCrew.setActive(harborCrew,false);inHarbor=false;port.root.Visible=false;HarborUI.hide(port);port.options.Visible=false;social.panel.Visible=false;cameraPose=nil;panel.Visible=true;zone.Visible=true;social.info.Visible=true;soundToggle.Visible=true;reduced.Visible=true end
 PromptService.Enabled=false;social.strip.Visible=true
 Effects.update(fx,s)
 if guide then guide.root.Visible=false end;if s.phase=="dive" or training then Passage.hide(passage)end;social:update(s);cinematic:configure(layout.compact,layout.w/layout.h,social.watching and social.focus or nil);cinematic:update(s);Exterior.update(outside,s);Audio.update(audio,s,id);Outcome.update(outcome,s)
 -- SocialUI closes the drawer on phase transitions, not repeated snapshots.
 if s.tutorial then social.lookButton.Visible=false;if s.phase=="finished"then social.panel.Visible=false end end
 local k=tostring(s.match)..":"..tostring(s.round)..":"..tostring(s.turn)..":"..s.phase
 if k~=key then
  if Mobile.closeForDecision(layout.compact,key,k,active()==true) then social.panel.Visible=false;Exterior.resize(outside,layout) end
  key=k;seq=s.ownChoice and s.ownChoice.seq or 0;selected=s.ownChoice and s.ownChoice.choice or nil;confirmed=selected~=nil;authoritativeChoice=selected;choiceUncertain=false;choiceRejected=false;choiceFlight=nil;choiceQueue=nil;confirmLeaveKey=nil;returnBusy=false
 end
 local p=me()
 zone.Text=s.phase=="lobby" and "READY ROOM" or Destinations.at(s.round).name
 local resolved=p and (p.status=="escaped" or p.status=="lost") and (s.phase=="break" or s.phase=="dive")
 summary.Visible=resolved==true
 if resolved then
  local lost=p.status=="lost";local diveRecord=nil;for _,d in ipairs(p.dives or {})do if d.round==s.round then diveRecord=d;break end end
  local solo=(p.soloLaunchBonus or 0)>0;local close=(p.closeCallBonus or 0)>0
  local heading=lost and "Hull collapsed · 0 pts" or (close and "Close call" or solo and "Solo launch" or "Escaped").."  •  +"..p.earned.." pts"
  local detail=lost and "Banked points are safe" or tostring(p.basePoints or p.earned).." base"..(solo and " +1 solo" or "")..(close and " +2 close call" or "").."  •  "..tostring(diveRecord and diveRecord.depth or s.depth).." m"
  summary.Text=heading.."\n"..detail;summary.TextColor3=lost and Color3.fromRGB(114,54,55) or Color3.fromRGB(33,91,68);summary.BackgroundColor3=lost and Color3.fromRGB(246,221,206) or Color3.fromRGB(230,244,211);ss.Color=lost and Color3.fromRGB(213,164,148) or Color3.fromRGB(157,196,156)
  local rk=s.match..":"..s.round..":"..p.status..":"..p.earned;if rk~=receiptKey then receiptKey=rk;summary.BackgroundTransparency=Mobile.backgroundTransparency(.04,preferredTransparency)end
 else receiptKey=""end
 local aboard=0
 local ready=#s.players
 local eventKey=tostring(s.match)..":"..tostring(s.round)..":"..tostring(s.last and s.last.depth or 0)..":"..tostring(s.last and s.last.imploded or false)
 if eventKey~=bannerKey then
  bannerKey=eventKey;banner.Visible=false;bannerUntil=0;mobileEvent=""
  if s.last and (s.last.imploded or #s.last.escaped>0) then
   local byId={};for _,q in ipairs(s.players)do byId[q.id]=q end;local names={};for i,qid in ipairs(s.last.escaped)do if i<=2 then table.insert(names,byId[qid] and byId[qid].name or "Diver")end end
   local launch=#names>0 and table.concat(names,", ")..(#s.last.escaped>#names and " +"..(#s.last.escaped-#names) or "").." escaped at "..s.last.depth.."m" or ""
   banner.Text=s.last.imploded and (#s.last.lost.." aboard lost this dive"..(#names>0 and " • "..#s.last.escaped.." escaped" or "")) or launch;banner.TextTransparency=0;bannerUntil=os.clock()+1.8;banner.Visible=not layout.compact
   mobileEvent=s.last.imploded and (#s.last.lost.." lost") or (#s.last.escaped.." escaped • "..s.last.depth.."m")
  end
 end
 for _,other in ipairs(s.players) do if other.status=="aboard" then aboard+=1 end end
 info.Text="DIVE "..s.round.."/6   |   "..(s.phase=="lobby" and ready or aboard).." crew   |   "..(p and p.total or 0).." pts"
 if s.phase=="lobby" or s.phase=="finished" then
  stay.Visible=s.phase=="finished";escape.Visible=not s.tutorial
  title.Text=s.phase=="finished" and "Match complete" or "Ready room"
  local voted=s.rematch and table.find(s.rematch.opted or {},id)~=nil
  stay.Text=s.phase=="finished" and (voted and "Cancel ready" or "Ready for rematch") or "Start dive"
  escape.Text="Return to harbor"
  if s.phase=="finished" then
   local winners={}
   for _,other in ipairs(s.players) do if other.rank==1 then table.insert(winners,other.name) end end
   local v=s.rematch;status.Text=v and ("Rematch ready "..v.votes.."/"..v.humans..(v.humans<v.minimum and " • Need "..v.minimum.." humans" or v.votes==v.humans and v.rematchReady<v.humans and " • Saving career" or "")) or ("Winners: "..table.concat(winners,", "))
  else local v=s.arrival;status.Text=v and (v.shortfall and "Not enough crew arrived. Return to regroup." or "Crew ready "..v.ready.."/"..math.max(v.minimum,v.expected or v.humans)) or "Waiting for crew";stay.Visible=false end
  if not training and (s.pendingSaves or 0)>0 then
   if s.saveFailed and confirmLeaveKey==key then escape.Text="Leave without saved results";status.Text="Unsaved results may be lost. Tap again to leave."
   elseif s.saveFailed then status.Text="Save unavailable. Return for options."
   else status.Text="Saving results…";confirmLeaveKey=nil end
  else confirmLeaveKey=nil end
 elseif s.phase=="break" then title.Text="Dive complete";stay.Visible=false;escape.Visible=false;status.Text=s.last and s.last.imploded and "Hull collapsed" or "All escaped"
 else
  title.Text="Hull"
  stay.Visible=p and p.status=="aboard" or false;escape.Visible=stay.Visible
  stay.Text="STAY\nNext: "..s.nextPoints.." pts · Risk "..s.points
  escape.Text="ESCAPE\nBank "..s.points.." pts"
  status.Text=p and p.status=="aboard" and (aboard==1 and "YOU ARE THE LAST ABOARD" or "Risk the next depth?") or (p and p.status=="escaped" and "Escaped" or "Spectating")
 end
end
local function lessonLabels()
 if not s then return end
 lessonButton.Visible=not inHarbor and (training~=nil or s.phase=="lobby" or s.phase=="finished")
 lessonButton.Text=training and "Exit lesson" or completedLesson and "Replay lesson" or "First dive"
 
 if not training then return end
 local p=me();local aboard=0;for _,q in ipairs(s.players)do if q.status=="aboard" then aboard+=1 end end
 info.Text="GUIDED DIVE  •  "..aboard.." aboard  •  "..(p and p.total or 0).." pts"
 if s.phase=="lobby" then
  title.Text="Training • meet the crew";status.Text="One practice dive. No records."
  stay.Visible=true;escape.Visible=true;stay.Text="Start lesson";escape.Text="Back to crew"
 elseif s.phase=="finished" then
  if not captureDemo then completedLesson=true;if guide then guide.complete=true end;if not lessonReported then lessonReported=true;task.spawn(function()pcall(function()command:InvokeServer("lessonCompleted")end)end)end end;title.Text="Training complete"
  status.Text=p and p.status=="escaped" and ("You banked "..p.earned.." training points! Real matches have six dives.") or "Hull collapsed. Escape to bank points."
  stay.Visible=true;escape.Visible=true;stay.Text="Try again";escape.Text="Ready room"
 elseif p and p.status=="escaped" then
  title.Text="Safe in your pod";status.Text="Your points are safe."
 elseif s.turn==1 then
  title.Text="Step 1 / 3 • Try STAY";status.Text=selected and "Change your choice before time runs out." or "Stay: 1 → 3 pts. First crossing is safe."
 elseif s.turn==2 then
  title.Text="Step 2 / 3 • Try STAY";status.Text=selected and "Change your choice before time runs out." or "Risk 3 to reach 6."
 else
  title.Text="Step 3 / 3 • Try ESCAPE";status.Text=selected and "Change your choice before time runs out." or "Bank 6. Solo +1; close call +2."
 end
end
local lessonControls=nil
local function endTraining()
 if lessonControls then lessonControls:Enable();lessonControls=nil end
 training=nil;captureDemo=false;trainingRevision=-1;social.panel.Visible=false;social.wasWatching=false;social.focus=nil
 if liveState then update(liveState) end
 lessonLabels()
end
local function beginTraining(recording)
 if not liveState or (liveState.phase~="lobby" and liveState.phase~="finished") then return end
 if recording==true and not CapturePlan.safeHarbor(liveState,id) then return end;captureDemo=recording==true
 local look=nil;for _,q in ipairs(liveState.players)do if q.id==id then look=q;break end end
 if liveState.harbor then local ok,controls=pcall(function()return require(player.PlayerScripts:WaitForChild("PlayerModule",5)):GetControls()end);if ok and controls then lessonControls=controls;controls:Disable()end end
 if guide then guide.seen=true;guide.root.Visible=false end;if liveState.harbor and not captureDemo then task.spawn(function()pcall(function()command:InvokeServer("lessonStarted")end)end)end
 lessonId-=1;training=Tutorial.new(Rules,id,player.DisplayName,look,lessonId);trainingRevision=training.state.revision
 social.panel.Visible=false;social.wasWatching=false;social.focus=nil
 update(Tutorial.snapshot(training));lessonLabels();return true
end
local Guide=require(script.Parent:WaitForChild("GuideUI"));guide=Guide.new(gui,beginTraining,function()task.spawn(function()pcall(function()command:InvokeServer("lessonSkipped")end)end)end)
lessonButton.Activated:Connect(function()if training then endTraining()else beginTraining()end end)
local function choose(choice)
 if not active() then return end
 seq+=1
 local n=seq;local k=key;local m,r,t=s.match,s.round,s.turn
 selected=choice;confirmed=false;choiceUncertain=false;choiceRejected=false;Audio.cue(audio,choice=="escape" and "escapeChoice" or "stayChoice")
 if training then confirmed=Tutorial.choose(training,m,r,t,choice,n,Workspace:GetServerTimeNow());if not confirmed then selected=authoritativeChoice else authoritativeChoice=choice end;return end
 -- Serialize requests within each checkpoint. Rapid taps replace only the
 -- queued intent. The response includes the server's last accepted choice,
 -- including when a replacement is rejected by the rate/deadline gate.
 choiceQueue={choice=choice,seq=n}
 if choiceFlight then return end
 local flight={};choiceFlight=flight
 task.spawn(function()
  while choiceFlight==flight and key==k and choiceQueue do
   local request=choiceQueue;choiceQueue=nil
   if not active()then selected=authoritativeChoice;confirmed=selected~=nil and not choiceUncertain;break end
   local ok,receipt=pcall(function()return command:InvokeServer("choose",m,r,t,request.choice,request.seq)end)
   if choiceFlight~=flight or key~=k then return end
   if ok and type(receipt)=="table" and receipt.match==m and receipt.round==r and receipt.turn==t and receipt.phase=="dive" then
    authoritativeChoice=receipt.choice;seq=math.max(seq,receipt.seq or 0);choiceUncertain=false;choiceRejected=receipt.accepted~=true
   else choiceUncertain=true end
   if not choiceQueue then
    selected=authoritativeChoice;if choiceUncertain then selected=nil end;confirmed=selected~=nil
   else task.wait(.07)end
  end
  if choiceFlight==flight then choiceFlight=nil end
 end)
end
stay.Activated:Connect(function()
 if not s or captureDemo then return end
 if training then if s.phase=="lobby" then Tutorial.start(training,Workspace:GetServerTimeNow());update(Tutorial.snapshot(training));lessonLabels() elseif s.phase=="finished" then beginTraining()else choose("stay")end;return end
 if s.phase=="finished" then local m=s.match;task.spawn(function()local ok,result=pcall(function()return command:InvokeServer("start",m)end);if not ok or not result then status.Text="Rematch request unavailable. Try again."end end) elseif s.phase~="lobby" then choose("stay") end
end)
escape.Activated:Connect(function()
 if captureDemo then return end
 if training then if s.phase=="lobby" or s.phase=="finished"then endTraining()else choose("escape")end;return end
 if s and (s.phase=="lobby" or s.phase=="finished") then
  if returnBusy then return end
  local action="returnHarbor"
  if (s.pendingSaves or 0)>0 then
   if not s.saveFailed then status.Text="Saving results…";return end
   if confirmLeaveKey~=key then confirmLeaveKey=key;status.Text="Unsaved results may be lost. Tap again to leave.";escape.Text="Leave without saved results";return end
   action="returnHarborUnsaved"
  end
  returnBusy=true;local k=key
  task.spawn(function()local ok,result=pcall(function()return command:InvokeServer(action)end);if key==k then returnBusy=false;if not ok or not result then confirmLeaveKey=nil;status.Text="Could not return. Try again."end end end)
 else choose("escape") end
end)
capture=CaptureAssistant.new(gui,{
 valid=function()return CapturePlan.safeHarbor(liveState,id) and not passage.root.Visible and (not training or captureDemo)end,
 note=function(message)HarborUI.note(port,message,8)end,
 lesson=function()
  if not CapturePlan.safeHarbor(liveState,id) or training then return false end
  if not beginTraining(true) then return false end
  if not Tutorial.start(training,Workspace:GetServerTimeNow())then endTraining();return false end
  trainingRevision=training.state.revision;update(Tutorial.snapshot(training));lessonLabels();return true
 end,
 inLesson=function()return captureDemo and training~=nil end,
 lessonFinished=function()return captureDemo and training and training.state.phase=="finished"end,
 finish=function()if captureDemo and training then endTraining()end end
})
-- Layout is applied on safe-area changes (including rotation), not from physical pixels.
local function responsive()
 local dims=gui.AbsoluteSize
 if dims.X<1 or dims.Y<1 then return end
 local key=math.floor(dims.X)..":"..math.floor(dims.Y)
 if key==layoutKey then return end
 layoutKey=key;layout=Mobile.plan(dims.X,dims.Y);cameraPose=nil
 local ok,rect,safe=pcall(function()return GuiService:GetInsetArea(Enum.ScreenInsets.None),GuiService:GetInsetArea(Enum.ScreenInsets.CoreUISafeInsets)end)
 fullY=ok and math.max(0,safe.Min.Y-rect.Min.Y) or 0;fullH=ok and (rect.Max.Y-rect.Min.Y) or layout.h
 if fullH<=0 then fullH=layout.h end
 local compact,short=layout.compact,layout.short
 panel.Position=UDim2.new(.5,0,1,-4);panel.Size=UDim2.new(compact and .97 or .94,0,0,layout.console);limit.MaxSize=Vector2.new(compact and 850 or 700,layout.console)
 panel.BackgroundTransparency=Mobile.backgroundTransparency(compact and .10 or .025,preferredTransparency);corner.CornerRadius=UDim.new(0,compact and 11 or 22)
 local function place(obj,x,y,w,h,px)
  obj.Position=UDim2.fromScale(x,y);obj.Size=UDim2.fromScale(w,h)
  if px then obj.TextSize=px end
 end
 for _,obj in ipairs({title,depth,info,status})do
  local cap=obj:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint");cap.Parent=obj
  cap.MinTextSize=10;cap.MaxTextSize=obj==depth and (short and 18 or compact and 23 or 30) or obj==title and (short and 13 or compact and 16 or 22) or (short and 12 or compact and 13 or obj==info and 17 or 16)
  obj.TextScaled=compact;obj.TextWrapped=true
 end
 if short then
  place(title,.018,.02,.40,.22,13);place(depth,.018,.25,.40,.27,18);place(info,.018,.52,.40,.19,12);place(status,.018,.71,.40,.27,12)
  place(track,.445,.10,.29,.07);place(lessonButton,.75,.015,.23,.27)
  place(escape,.435,.32,.26,.65);place(stay,.71,.32,.27,.65);place(summary,.435,.32,.545,.65)
 elseif compact then
  place(title,0,.015,1,.14,16);place(depth,0,.15,1,.20,23);place(info,0,.35,1,.13,13);place(status,.025,.48,.95,.17,12)
  place(track,.05,.65,.90,.035);place(lessonButton,.72,.015,.25,.14)
  place(escape,.035,.68,.45,.31);place(stay,.515,.68,.45,.31);place(summary,.035,.68,.93,.31)
 else
  place(title,0,.01,1,.12,22);place(depth,0,.13,1,.17,30);place(info,0,.31,1,.15,17);place(status,0,.46,1,.16,16)
  place(track,.05,.63,.90,.035);place(lessonButton,.72,.015,.25,.12)
  place(escape,.05,.70,.44,.27);place(stay,.51,.70,.44,.27);place(summary,.05,.70,.90,.27)
 end
 for _,obj in ipairs({escape,stay})do local lim=obj:FindFirstChildOfClass("UITextSizeConstraint");lim.MinTextSize=11;lim.MaxTextSize=compact and 16 or 23 end
 banner.Position=UDim2.new(.5,0,0,compact and 42 or 176);banner.Size=UDim2.new(compact and .84 or .88,0,0,compact and 24 or 37);bc.MaxTextSize=compact and 14 or 26
 -- Options are moved into the on-demand Help drawer rather than consuming the world view.
 soundToggle.Parent=social.pages.help;reduced.Parent=social.pages.help;lessonButton.Parent=social.pages.help
 soundToggle.AnchorPoint=Vector2.zero;reduced.AnchorPoint=Vector2.zero
 soundToggle.Position=UDim2.new(.04,0,0,4);soundToggle.Size=UDim2.new(.44,0,0,44)
 reduced.Position=UDim2.new(.52,0,0,4);reduced.Size=UDim2.new(.44,0,0,44)
 lessonButton.Position=UDim2.new(.04,0,0,52);lessonButton.Size=UDim2.new(.92,0,0,44)
 HarborUI.resize(port,layout);Guide.resize(guide,layout);Passage.resize(passage,layout);Exterior.resize(outside,layout);CaptureAssistant.resize(capture,layout)
 social:resize(layout,inHarbor,active()==true)
 if s then lessonLabels()end
end
responsive()
local publicState=nil;local privateState=nil;local latestReactions=nil
local function receiveLive(new)
 liveState=new
 if training then
  if new.phase=="dive" or new.phase=="break"then endTraining()end
 else update(new);lessonLabels()end
end
local function compose(ownChoice)
 if not publicState then return end
 local combined=table.clone(publicState)
 if latestReactions and latestReactions.revision>combined.revision then combined.messages=latestReactions.messages end
 if privateState then
  combined.logbook=privateState.logbook;combined.career=privateState.career;combined.logbookSaved=privateState.logbookSaved;combined.unlockedVictories=privateState.unlockedVictories;combined.careerTitle=privateState.careerTitle;combined.progress=privateState.progress;combined.personalShip=privateState.ship;combined.privateVersion=privateState.version;combined.homecoming=privateState.homecoming;combined.routeTarget=privateState.routeTarget;combined.recentRecap=privateState.recentRecap;combined.patron=privateState.patron;combined.patronConfigured=privateState.patronConfigured;combined.pendingSaves=privateState.pendingSaves;combined.saveFailed=privateState.saveFailed
 end
 combined.ownChoice=ownChoice
 receiveLive(combined)
end
local function acceptPublic(new)
 if not publicState or new.revision>=publicState.revision then publicState=new;return true end
 return false
end
local function acceptPrivate(new)
 if not privateState or new.version>=privateState.version then privateState=new;return true end
 return false
end
event.OnClientEvent:Connect(function(kind,payload)
 if kind=="activity" then if inHarbor and payload=="aquarium" then HarborView.feed(harborView)end;return end
 if kind=="passage" then if inHarbor then Passage.play(passage,"departure",payload)end;return end
 if kind=="champion" then if inHarbor and type(payload)=="table" then HarborUI.note(port,"★ "..tostring(payload.name).." returned in first place • "..tostring(payload.total).." pts!",6)end;return end
 if kind=="travel" then if inHarbor and passage.mode=="departure" and (string.find(string.lower(payload),"failed",1,true) or string.find(string.lower(payload),"unavailable",1,true) or string.find(string.lower(payload),"crew changed",1,true) or string.find(string.lower(payload),"left the boarding",1,true) or string.find(string.lower(payload),"timed out",1,true) or string.find(string.lower(payload),"not enough ready",1,true) or string.find(string.lower(payload),"crew ticket invalid",1,true))then Passage.hide(passage)end;social.lounge.travelBusy=false;social.lounge.inviteNote=payload;social.lounge.status.Text=payload;HarborUI.note(port,payload,string.find(payload,"Preparing your submarine",1,true) and 30 or 5);if not inHarbor and s and (s.phase=="lobby" or s.phase=="finished")then status.Text=payload end;return end
 if kind=="shell" then HarborUI.collect(port,payload);local root=Workspace:FindFirstChild("DeepTroubleHarbor");if root then for _,v in ipairs(root:GetDescendants())do if v:IsA("ProximityPrompt") and v:GetAttribute("ShellId")==payload.id then v.Enabled=false end end end;return end
 if kind=="station" and inHarbor then
  port.options.Visible=false;social.panel.Visible=false
  if payload=="lesson" then beginTraining()elseif payload=="settings" then port.options.Visible=true;port.sound.Text=audio.muted and "Sound off" or "Sound on";port.motion.Text=systemReduced and "Reduced motion (system)" or fx.reduced and "Reduced motion" or "Full motion";port.avatars.Text=harborCrew.enabled and "Animal avatars on" or "Animal avatars off"else social:station(payload)end;return
 end
 if kind=="shared" and acceptPublic(payload) then compose()
 elseif kind=="private" and acceptPrivate(payload) then compose()
 elseif kind=="reactions" and (not latestReactions or payload.revision>latestReactions.revision) and (not publicState or payload.revision>publicState.revision) then
  latestReactions=payload;compose()
 end
end)
local initialOK,initial=pcall(function()return command:InvokeServer("state")end)
if initialOK and initial then
 local accepted=acceptPublic(initial.public);acceptPrivate(initial.private)
 compose(accepted and initial.ownChoice or nil)
 if accepted and initial.ownChoice and not training and seq==0 then seq=initial.ownChoice.seq;selected=initial.ownChoice.choice;authoritativeChoice=selected;confirmed=true end
end
local LobbyUI=require(script.Parent:WaitForChild("LobbyUI"))
PromptService.PromptShown:Connect(function(prompt)
 if not inHarbor then return end;local key=prompt:GetAttribute("BayId");local shell=prompt:GetAttribute("ShellId")
 if shell and port.found[shell] then prompt.Enabled=false;return end
 if key and s then for _,b in ipairs(s.bays or {})do if b.id==key then prompt.ActionText=table.find(b.members,id) and "Leave submarine" or "Board submarine";break end end end
end)
local clientReadyMatch=nil;local readyRequestAt=-100;local readyInFlight=false;local lastStatePoll=-100
RunService.RenderStepped:Connect(function(dt)
 responsive()
 if not s and os.clock()-lastStatePoll>2 then lastStatePoll=os.clock();task.spawn(function()local ok,packet=pcall(function()return command:InvokeServer("state")end);if ok and packet then acceptPublic(packet.public);acceptPrivate(packet.private);compose(packet.ownChoice)end end)end
 if social.lounge then LobbyUI.frame(social.lounge)end
 if capture then CaptureAssistant.frame(capture)end
 if training then Tutorial.advance(training,Workspace:GetServerTimeNow());if trainingRevision~=training.state.revision then trainingRevision=training.state.revision;update(Tutorial.snapshot(training))end end
 if not s then return end
 social:resize(layout,inHarbor,active()==true)
 if captureDemo and training and active() and not selected then local action=CapturePlan.choice(s.turn,Workspace:GetServerTimeNow()-s.started);if action then choose(action)end end
 if inHarbor then
  if guide then local boarded=false;for _,bay in ipairs(s.bays or {})do if table.find(bay.members,id)then boarded=true;guide.dismissed=true;break end end;Guide.update(guide,s,boarded or social.panel.Visible or port.options.Visible or passage.root.Visible or capture.root.Visible or CaptureAssistant.busy(capture))end
  Passage.frame(passage,fx.reduced);local modal=social.panel.Visible or port.options.Visible or passage.root.Visible or capture.root.Visible or CaptureAssistant.busy(capture);port.root.Visible=not modal;HarborUI.frame(port,s,id,Workspace:GetServerTimeNow(),modal);port.sound.Text=audio.muted and "Sound off" or "Sound on";port.motion.Text=systemReduced and "Reduced motion (system)" or fx.reduced and "Reduced motion" or "Full motion";port.avatars.Text=harborCrew.enabled and "Animal avatars on" or "Animal avatars off";social:frame(fx.reduced)
  harborCrew.reduced=fx.reduced;HarborView.frame(harborView,fx.reduced);PromptService.Enabled=not social.panel.Visible and not port.options.Visible and not passage.root.Visible and not capture.root.Visible and not CaptureAssistant.busy(capture)
  local camera=Workspace.CurrentCamera;local char=player.Character;local hum=char and char:FindFirstChildOfClass("Humanoid");if camera and hum and not CaptureAssistant.camera(capture,camera) then camera.CameraSubject=hum;camera.CameraType=Enum.CameraType.Custom;camera.FieldOfView=70 end
  return
 end
 local remain=math.max(0,s.deadline-Workspace:GetServerTimeNow())
 local fraction=s.deadline>s.started and math.clamp(1-remain/(s.deadline-s.started),0,1) or 0
 local liveDepth=s.phase=="dive" and s.depth+fraction*100 or s.last and s.last.imploded and s.depth+100 or s.depth
 Effects.frame(fx,liveDepth,s.phase=="dive" or s.phase=="break" and s.last and s.last.imploded)
 local stage=Layout.hullStage(liveDepth);local names={"Stable","Strained","Leaking","Severe","Critical"};hullReadout.Text=s.last and s.last.imploded and s.phase~="dive" and "Collapsed" or names[stage+1];hullReadout.BackgroundColor3=Color3.fromRGB(39,86,100):Lerp(Color3.fromRGB(174,105,85),stage/4);hullReadout.Visible=false
 zone.Visible=false;social.info.Visible=false
 social.liveFeed.Visible=false
 Outcome.resize(outcome,layout,s.phase=="finished")
 local showOutcome,showConsole=Mobile.presentation(layout.compact,s.phase,active()==true,social.panel.Visible,Outcome.pending(outcome))
 outcome.frame.Visible=showOutcome;panel.Visible=showConsole
 if cinematic:configure(layout.compact,layout.w/layout.h,social.watching and social.focus or nil) then cinematic:update(s);cameraPose=nil end
 Exterior.setEmpty(outside,#cinematic.seats==0);Exterior.show(outside,not showOutcome and not social.panel.Visible and (s.phase=="dive" or s.phase=="break" or (s.phase=="finished" and s.last and s.last.imploded==true)))
 if not outside.frame.Visible then cinematic:frame(fx.reduced,liveDepth)end;Exterior.frame(outside,s,liveDepth,fx.reduced);Audio.frame(audio,s,remain,id);social:frame(fx.reduced);Outcome.frame(outcome,fx.reduced)
 local camera=Workspace.CurrentCamera;if camera then
  local t=fx.reduced and 0 or os.clock();local viewport=camera.ViewportSize
  local aspect=math.max(.35,viewport.X/math.max(1,viewport.Y))
  local distance=math.max(48,37/(math.tan(math.rad(34))*aspect)+10)
  local aim=Vector3.new(0,aspect<.85 and 5 or 8,-8)
  if aspect<.85 and #cinematic.seats>4 then local span=0;local meanZ=0;for _,seat in ipairs(cinematic.seats)do span=math.max(span,math.abs(seat.x)+seat.scale*1.8);meanZ+=seat.z end;distance=math.max(35,(span+3)/(math.tan(math.rad(34))*aspect)+8);aim=Vector3.new(0,3.6,meanZ/#cinematic.seats);end
  local solo=s.phase=="dive" and #cinematic.seats==1
  local few=s.phase=="dive" and #cinematic.seats>=2 and #cinematic.seats<=4
  if few then aim=Vector3.new(0,4.3,9);local span=0;for _,seat in ipairs(cinematic.seats)do span=math.max(span,math.abs(seat.x)+seat.scale*2)end;distance=math.max(18,(span+2)/(math.tan(math.rad(34))*aspect)+3)end
  local focusSeat=solo and cinematic.seats[1] or nil
  -- Public final-four portraits: a brief angled group shot, never hide a decision.
  local finalAngle=0;if few and not fx.reduced then finalAngle=math.sin(math.max(0,Workspace:GetServerTimeNow()-s.started)*.42)*2.1 end
  if not focusSeat and social.watching and social.focus then for _,seat in ipairs(cinematic.seats) do if seat.player.id==social.focus then focusSeat=seat;break end end end
  if focusSeat then local seat=focusSeat;aim=Vector3.new(seat.x,seat.y+2*seat.scale,seat.z);distance=math.max(13,6*seat.scale/(math.tan(math.rad(34))*aspect)+3) end
  camera.CameraType=Enum.CameraType.Scriptable;camera.FieldOfView=68
  local pos=focusSeat and (aim+Vector3.new(0,2.3,distance)) or few and (aim+Vector3.new(finalAngle,3.8,distance)) or Vector3.new(0,14.5,aim.Z+distance)
  if layout.compact then
   local _,clear=Mobile.cameraBand(layout,fullY,fullH)
    local fit=Mobile.fit(cinematic.seats,aspect,clear)
   if fit then aim=Vector3.new(fit.x,fit.y,fit.z);distance=fit.distance;pos=aim+Vector3.new(0,math.min(6,distance*.10),distance)end
  end
  local divePitch=not fx.reduced and s.phase=="dive" and math.sin(math.pi*math.clamp(fraction/.30,0,1)) or 0
  local desired=CFrame.lookAt(pos+Vector3.new(math.sin(t*.35)*.15,math.sin(t*.6)*.10-divePitch*.24,0),aim)*CFrame.Angles(0,0,divePitch*.011)
  if layout.compact then
   -- Aim the actual crew into the unobstructed band above the decision console.
   local y=Mobile.cameraBand(layout,fullY,fullH)
   local pitch=math.clamp(math.atan((.5-y)*2*math.tan(math.rad(34))),-.24,.24)
   desired=desired*CFrame.Angles(-pitch,0,0)
  end
  local dk=tostring(s.match)..":"..tostring(s.round)..(layout.compact and ":"..tostring(#cinematic.seats)..":"..tostring(cinematic.stageFocus) or "");if fx.reduced or not cameraPose or cameraDive~=dk then cameraPose=desired;cameraDive=dk else cameraPose=cameraPose:Lerp(desired,1-math.exp(-math.min(dt,.1)*8))end;camera.CFrame=cameraPose;camera.Focus=CFrame.new(aim)
 end
 local launchDue=s.phase=="lobby" and s.arrival and s.arrival.due or s.phase=="finished" and s.rematch and s.rematch.due
 depth.Text=s.phase=="dive" and string.format("%dm  /  %.1fs",math.floor(s.depth+fraction*100),remain) or s.phase=="break" and string.format("Next dive %.1fs",remain) or launchDue and string.format("Diving in %ds",math.max(0,math.ceil(launchDue-Workspace:GetServerTimeNow()))) or s.phase=="finished" and ((me() and Rules.completed(me())) and "Six dives complete" or "Match ended") or "Ready room"
 bar.Size=UDim2.fromScale(fraction,1)
 bar.BackgroundColor3=remain<1.7 and s.phase=="dive" and Color3.fromRGB(250,117,79) or Color3.fromRGB(255,190,75)
 if s.phase=="dive" then local allowed=active()==true;stay.Active=allowed;escape.Active=allowed;stay.Selectable=allowed;escape.Selectable=allowed else stay.Active=true;escape.Active=true;stay.Selectable=stay.Visible;escape.Selectable=escape.Visible end
 choiceBorder(stay,s.phase=="dive" and selected=="stay");choiceBorder(escape,s.phase=="dive" and selected=="escape")
 if s.phase=="dive" then
  stay.BackgroundColor3=selected=="stay" and Color3.fromRGB(249,180,175) or Color3.fromRGB(244,151,148)
  escape.BackgroundColor3=selected=="escape" and Color3.fromRGB(154,230,186) or Color3.fromRGB(97,189,151)
  panel.BackgroundColor3=Color3.fromRGB(244,244,226):Lerp(Color3.fromRGB(250,225,205),math.clamp((s.depth-300)/400,0,1))
  panelStroke.Color=s.depth>=500 and Color3.fromRGB(223,146,116) or Color3.fromRGB(102,165,164)
  if active() then status.Text=choiceUncertain and not choiceFlight and "Choice not confirmed. Tap to retry." or choiceRejected and not choiceFlight and (selected and ("Still selected: "..(selected=="stay" and "Stay" or "Escape").." · change rejected") or "Choice rejected. Tap to retry.") or selected and ((confirmed and "Selected: " or "Sending: ")..(selected=="stay" and "Stay" or "Escape").." · change before timer ends") or (cinematic.total==1 and "Last aboard" or cinematic.total<=4 and ("Last "..cinematic.total.." aboard") or "No choice = automatic escape") end
 else stay.BackgroundColor3=Color3.fromRGB(114,194,174);escape.BackgroundColor3=Color3.fromRGB(204,227,219);panel.BackgroundColor3=Color3.fromRGB(244,244,226);panelStroke.Color=Color3.fromRGB(102,165,164)
 end
 if s.phase=="dive" then
  title.Text="Hull: "..names[stage+1]..(outside.collapsed and layout.compact and cinematic.total>#cinematic.seats and (" · Cabin "..#cinematic.seats.."/"..cinematic.total) or "")
 end
 banner.Visible=false
 if training then if s.phase=="finished" then depth.Text="One guided dive complete" elseif s.phase=="lobby" then depth.Text="Practice only · no career progress"end;lessonLabels()end
 -- Acknowledge only after the cabin, HUD and camera have rendered a frame.
 if not training and not s.harbor and s.expedition and (s.phase=="lobby" or s.phase=="finished") and clientReadyMatch~=s.match and not readyInFlight and os.clock()-readyRequestAt>2 then
  local m=s.match;readyInFlight=true;readyRequestAt=os.clock();task.spawn(function()local ok,result=pcall(function()return command:InvokeServer("clientReady",m)end);readyInFlight=false;if ok and result then clientReadyMatch=m end end)
 end
end)
