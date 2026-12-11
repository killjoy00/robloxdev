-- The harbor HUD is a compact status strip. Configuration remains in the world.
local H={}
local Players=game:GetService("Players");local Workspace=game:GetService("Workspace")
local Layout=require(game:GetService("ReplicatedStorage").Shared:WaitForChild("HarborLayout"))
local C=Color3.fromRGB
local function rounded(v,r)local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r);c.Parent=v end
local function label(root,text,pos,size,px)local l=Instance.new("TextLabel");l.BackgroundTransparency=1;l.Text=text;l.Position=pos;l.Size=size;l.TextColor3=C(255,239,199);l.Font=Enum.Font.GothamBold;l.TextSize=px;l.TextWrapped=true;l.Parent=root;return l end
local function button(root,text,pos,size,cb)local b=Instance.new("TextButton");b.Text=text;b.Font=Enum.Font.GothamBold;b.TextSize=13;b.TextColor3=C(255,239,199);b.BackgroundColor3=C(51,126,141);b.Position=pos;b.Size=size;b.Parent=root;rounded(b,8);b.Activated:Connect(cb);return b end
function H.new(gui,leave,settings,help,board,crew,capture,utility)
 local root=Instance.new("Frame");root.Name="HarborHUD";root.AnchorPoint=Vector2.new(.5,0);root.Position=UDim2.new(.5,0,0,7);root.Size=UDim2.new(.93,0,0,146);root.BackgroundColor3=C(24,75,95);root.Parent=gui;root.Visible=false;rounded(root,13)
 local limit=Instance.new("UISizeConstraint");limit.MaxSize=Vector2.new(620,146);limit.Parent=root
 local stroke=Instance.new("UIStroke");stroke.Color=C(128,194,182);stroke.Thickness=1.25;stroke.Parent=root
 local heading=label(root,"DIVE CLUB HARBOR",UDim2.new(.025,0,0,2),UDim2.new(.61,0,0,22),14)
 local record=button(root,"Record clip",UDim2.new(.66,0,0,3),UDim2.new(.31,0,0,22),capture);record.TextSize=13
 local status=label(root,"Choose a submarine.",UDim2.new(.035,0,0,26),UDim2.new(.93,0,0,32),12)
 local leaveButton=button(root,"Leave sub",UDim2.new(.74,0,0,26),UDim2.new(.24,-4,0,30),leave);leaveButton.Visible=false
 local chips={};local self
 for i,key in ipairs({"kelp","coral","practice","mega"})do
  local chip=button(root,"",UDim2.new((i-1)*.25+.012,0,0,60),UDim2.new(.226,0,0,38),function()
   if self then if self.target==key then self.target=nil else self.target=key end;self.lastFrame=-100 end
  end);chip.TextSize=11;chips[key]=chip
 end
 local dive=button(root,"Dive",UDim2.new(.02,0,0,4),UDim2.new(.48,0,0,44),function()if self then self.choosing=not self.choosing;self.target=nil;self.lastFrame=-100 end end);dive.TextSize=21;dive.BackgroundColor3=C(236,193,113);dive.TextColor3=C(26,60,76)
 local shortcuts={};for i,entry in ipairs({{"Crew","crew"},{"Locker","look"},{"Logbook","career"},{"Settings","settings"}})do shortcuts[i]=button(root,entry[1],UDim2.new(),UDim2.new(),function()if utility then utility(entry[2])elseif entry[2]=="crew" then crew()end end);shortcuts[i].TextSize=12 end
 local routeText=label(root,"Choose a submarine.",UDim2.new(.025,0,0,101),UDim2.new(.70,0,0,40),12)
 local routeButton=button(root,"Crews",UDim2.new(.745,0,0,102),UDim2.new(.23,0,0,38),function()
  if not self or self.boardBusy then return end
  if self.canBoard and self.target then
   local key=self.target;local before=self.noteAt;self.boardBusy=true;task.spawn(function()local ok,result=pcall(board,key);self.boardBusy=false;if (not ok or result~=true) and self.noteAt==before then H.note(self,"Could not board. Try again.",4)end end)
  elseif self.target then self.target=nil;self.lastFrame=-100
  else self.choosing=false;self.lastFrame=-100 end
 end)
 -- One client-only wayfinding beacon. It is never a new world collision or server marker.
 local beacon=Instance.new("Part");beacon.Name="LocalBerthGuide";beacon.Size=Vector3.one*.2;beacon.Transparency=1;beacon.Anchored=true;beacon.CanCollide=false;beacon.CanTouch=false;beacon.CanQuery=false;beacon.Parent=Workspace
 local pin=Instance.new("BillboardGui");pin.Name="BerthWaypoint";pin.Size=UDim2.fromOffset(170,64);pin.AlwaysOnTop=true;pin.MaxDistance=240;pin.Adornee=beacon;pin.Enabled=false;pin.Parent=beacon
 local badge=label(pin,"",UDim2.fromScale(0,0),UDim2.fromScale(1,.72),14);badge.BackgroundTransparency=.06;badge.BackgroundColor3=C(25,85,105);rounded(badge,10)
 local pointer=label(pin,"▼",UDim2.fromScale(.3,.70),UDim2.fromScale(.4,.30),18);pointer.TextColor3=C(255,209,109)
 local options=Instance.new("Frame");options.Name="HarborWorkshop";options.AnchorPoint=Vector2.new(.5,0);options.Position=UDim2.new(.5,0,0,158);options.Size=UDim2.new(.9,0,0,202);options.BackgroundColor3=C(24,75,95);options.Parent=gui;options.Visible=false;rounded(options,12);local l=Instance.new("UISizeConstraint");l.MaxSize=Vector2.new(380,202);l.Parent=options
 label(options,"Settings",UDim2.new(.05,0,0,5),UDim2.new(.9,0,0,24),17);record.Parent=options
 local sound=button(options,"Sound on",UDim2.new(.05,0,0,38),UDim2.new(.44,0,0,38),function()settings("sound")end)
 local motion=button(options,"Motion full",UDim2.new(.51,0,0,38),UDim2.new(.44,0,0,38),function()settings("motion")end)
 local avatars=button(options,"Animal avatars on",UDim2.new(.05,0,0,84),UDim2.new(.9,0,0,36),function()settings("avatars")end)
 local helpButton=button(options,"How to play",UDim2.new(.05,0,0,128),UDim2.new(.58,0,0,34),function()options.Visible=false;help()end)
 local closeButton=button(options,"Close",UDim2.new(.66,0,0,128),UDim2.new(.29,0,0,34),function()options.Visible=false end)
 local optionsNote=label(options,"",UDim2.new(),UDim2.new(),11);optionsNote.Visible=false
 self={root=root,dive=dive,shortcuts=shortcuts,choosing=false,heading=heading,record=record,limit=limit,status=status,leave=leaveButton,options=options,optionsLimit=l,optionsNote=optionsNote,helpButton=helpButton,closeButton=closeButton,sound=sound,motion=motion,avatars=avatars,chips=chips,note="",noteAt=-100,noteDuration=5,found={},shellCount=0,lastFrame=-100,routeText=routeText,routeButton=routeButton,beacon=beacon,pin=pin,badge=badge,target=nil,canBoard=false};return self
end
function H.resize(self,plan)
 self.compact=plan.compact;self.short=plan.short
 self.root.Size=UDim2.new(.95,0,0,plan.harbor);self.limit.MaxSize=Vector2.new(plan.compact and 780 or 620,plan.harbor)
 local function set(obj,x,y,w,h) obj.Position=UDim2.new(x,0,0,y);obj.Size=UDim2.new(w,0,0,h)end
 local short,compact=plan.short,plan.compact
 self.heading.Visible=false
 -- Harbor has one compact berth row and one contextual boarding row.
 for i,key in ipairs({"kelp","coral","practice","mega"})do set(self.chips[key],.012+(i-1)*.25,4,.226,44)end
 set(self.dive,.02,4,.96,44)
 for i,b in ipairs(self.shortcuts)do set(b,.012+(i-1)*.25,50,.226,44)end
 set(self.status,.02,50,.70,44);set(self.routeText,.02,50,.70,44);set(self.routeButton,.75,50,.235,44);set(self.leave,.75,50,.235,44)
 for _,obj in ipairs({self.status,self.routeText,self.routeButton,self.leave})do
  local cap=obj:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint");cap.MinTextSize=11;cap.MaxTextSize=14;cap.Parent=obj;obj.TextScaled=compact;obj.TextWrapped=true
 end
 self.options.AnchorPoint=Vector2.new(.5,.5);self.options.Position=UDim2.fromScale(.5,.5)
 local sc=self.options:FindFirstChildOfClass("UIScale");if sc then sc:Destroy()end
 self.options.Size=UDim2.new(.92,0,0,184);self.optionsLimit.MaxSize=Vector2.new(380,184)
 set(self.sound,.05,32,.44,44);set(self.motion,.51,32,.44,44)
 set(self.avatars,.05,80,.44,44);set(self.record,.51,80,.44,44)
 set(self.helpButton,.05,128,.58,44);set(self.closeButton,.66,128,.29,44)
 self.record.TextWrapped=true
 self.lastFrame=-100
end
function H.note(self,msg,duration)self.note=msg;self.noteAt=os.clock();self.noteDuration=duration or 5 end
function H.collect(self,payload)
 if type(payload)~="table" or type(payload.id)~="string" or type(payload.count)~="number" or type(payload.total)~="number" then return end
 self.found[payload.id]=true;self.shellCount=payload.count
 H.note(self,payload.count>=payload.total and "All five shells found." or ("Shells: "..payload.count.."/"..payload.total),6)
end
function H.frame(self,s,id,now,blocked)
 if not s.harbor or not self.root.Visible then self.pin.Enabled=false;return end
 if blocked then self.pin.Enabled=false end
 if os.clock()-self.lastFrame<.10 then return end;self.lastFrame=os.clock()
 local route=s.routeTarget;if type(route)=="table" and route.token~=self.routeToken and Layout.bays[route.bay] then self.routeToken=route.token;self.target=route.bay;self.choosing=true end
 local own=nil;local selected=nil
 for _,b in ipairs(s.bays or {})do
  local aboard=table.find(b.members,id)~=nil;if aboard then own=b end;if self.target==b.id then selected=b end
  local chip=self.chips[b.id];if chip then
   local name=b.id=="kelp" and "PUBLIC KELP" or b.id=="coral" and "PUBLIC CORAL" or b.id=="mega" and "MEGA" or "PRACTICE"
   local next=b.open==false and "CLOSED" or b.launching and "GO" or b.due and (math.max(0,math.ceil(b.due-now)).."s") or b.id=="practice" and "Solo + bots" or (b.count.."/"..b.min)
   chip.Text=name.."\n"..next;chip.BackgroundColor3=aboard and C(161,133,65) or self.target==b.id and C(58,156,153) or b.open==false and C(64,91,107) or b.due and C(50,143,105) or C(54,116,126)
  end
 end
 self.leave.Visible=own~=nil and not own.launching
 local hasNote=os.clock()-self.noteAt<self.noteDuration and self.note~=""
 if hasNote then self.status.Text=self.note
 elseif own then self.status.Text=own.name.." • "..own.count.."/"..own.capacity.." • "..(own.launching and "Departing..." or own.due and ("Sails in "..math.max(0,math.ceil(own.due-now)).."s") or ("Need "..math.max(0,own.min-own.count).." more"))
 else self.status.Text="Choose public crew or solo practice."..(self.shellCount>0 and (" • Shells "..self.shellCount.."/5") or "")end
 self.canBoard=false;self.pin.Enabled=false
 if own then self.target=nil;selected=nil;self.choosing=true end
 local layout=selected and Layout.bays[selected.id];local char=Players.LocalPlayer.Character;local pos=char and char:FindFirstChild("HumanoidRootPart")
 if own then self.routeText.Text="Stay on the pier.";self.routeButton.Text="Crews"
 elseif selected and layout then
  local target=Vector3.new(layout.x,6,Layout.originZ+layout.z);self.beacon.Position=target;local distance=pos and math.floor((Vector3.new(pos.Position.X,6,pos.Position.Z)-target).Magnitude+.5) or nil
  local atBay=pos and pos.Position.Y>=-.7 and pos.Position.Y<=14 and Layout.inBay(selected.id,pos.Position.X,pos.Position.Z-Layout.originZ)
  self.canBoard=not blocked and atBay and selected.open~=false and not selected.launching and selected.count<selected.capacity and s.logbook~=nil
  local unavailable=selected.open==false and "Event closed" or selected.launching and "Departing" or selected.count>=selected.capacity and "Full" or nil
  local direction="follow arrow";local cam=Workspace.CurrentCamera;if cam and distance and not atBay then local _,visible=cam:WorldToViewportPoint(target);if not visible then local rel=cam.CFrame:PointToObjectSpace(target);direction=rel.X<0 and "turn left" or "turn right" end end
  self.routeText.Text=selected.name.." • "..(unavailable or (self.boardBusy and "Boarding…" or atBay and (self.canBoard and "Ready to board" or "Loading crew profile…") or (distance and (distance.." studs • "..direction) or "Follow arrow")))
  self.badge.Text=selected.name.."\n"..(distance and distance.." studs" or "Board here");self.pin.Enabled=not blocked and not unavailable and not atBay
  self.routeButton.Text=self.canBoard and (self.boardBusy and "Boarding…" or "Board") or "Clear"
 else self.routeText.Text="Choose public crew or solo practice.";self.routeButton.Text="Back" end
 -- Never show the boarding instruction and ordinary harbor status over one another.
 self.status.Visible=own~=nil or hasNote or selected==nil
 self.routeText.Visible=selected~=nil and own==nil and not hasNote
 self.routeButton.Visible=own==nil
 local choosing=self.choosing or own~=nil or selected~=nil
 self.dive.Visible=not choosing;for _,b in pairs(self.chips)do b.Visible=choosing end
 for _,b in ipairs(self.shortcuts)do b.Visible=not choosing end
 if not choosing then self.status.Visible=false;self.routeText.Visible=false;self.routeButton.Visible=false;self.leave.Visible=false end
 -- Preserve actual errors instead of hiding them behind the home shortcut row.
 if hasNote and not choosing then self.choosing=true;self.lastFrame=-100 end
 self.routeButton.BackgroundColor3=self.canBoard and C(62,150,112) or C(51,126,141)
end
function H.hide(self)self.pin.Enabled=false;self.target=nil;self.canBoard=false;self.choosing=false end
return H
