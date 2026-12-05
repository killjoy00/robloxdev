-- The harbor HUD is a compact status strip. Configuration remains in the world.
local H={}
local C=Color3.fromRGB
local function rounded(v,r)local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r);c.Parent=v end
local function label(root,text,pos,size,px)local l=Instance.new("TextLabel");l.BackgroundTransparency=1;l.Text=text;l.Position=pos;l.Size=size;l.TextColor3=C(255,239,199);l.Font=Enum.Font.GothamBold;l.TextSize=px;l.TextWrapped=true;l.Parent=root;return l end
local function button(root,text,pos,size,cb)local b=Instance.new("TextButton");b.Text=text;b.Font=Enum.Font.GothamBold;b.TextSize=13;b.TextColor3=C(255,239,199);b.BackgroundColor3=C(51,126,141);b.Position=pos;b.Size=size;b.Parent=root;rounded(b,8);b.Activated:Connect(cb);return b end
function H.new(gui,leave,settings,help)
 local root=Instance.new("Frame");root.Name="HarborHUD";root.AnchorPoint=Vector2.new(.5,0);root.Position=UDim2.new(.5,0,0,7);root.Size=UDim2.new(.93,0,0,96);root.BackgroundColor3=C(24,75,95);root.Parent=gui;root.Visible=false;rounded(root,13)
 local limit=Instance.new("UISizeConstraint");limit.MaxSize=Vector2.new(560,96);limit.Parent=root
 local stroke=Instance.new("UIStroke");stroke.Color=C(128,194,182);stroke.Thickness=1.25;stroke.Parent=root
 label(root,"DIVE CLUB HARBOR",UDim2.new(.025,0,0,2),UDim2.new(.95,0,0,22),16)
 local status=label(root,"Visit the shops or board a submarine.",UDim2.new(.035,0,0,26),UDim2.new(.93,0,0,32),12)
 local leaveButton=button(root,"Leave sub",UDim2.new(.74,0,0,26),UDim2.new(.24,-4,0,30),leave);leaveButton.Visible=false
 local chips={}
 for i,key in ipairs({"kelp","coral","practice","mega"})do
  local chip=label(root,"",UDim2.new((i-1)*.25+.012,0,0,63),UDim2.new(.226,0,0,25),10)
  chip.BackgroundTransparency=0;chip.BackgroundColor3=C(54,116,126);rounded(chip,6);chips[key]=chip
 end
 local options=Instance.new("Frame");options.Name="HarborWorkshop";options.AnchorPoint=Vector2.new(.5,0);options.Position=UDim2.new(.5,0,0,111);options.Size=UDim2.new(.9,0,0,202);options.BackgroundColor3=C(24,75,95);options.Parent=gui;options.Visible=false;rounded(options,12);local l=Instance.new("UISizeConstraint");l.MaxSize=Vector2.new(380,202);l.Parent=options
 label(options,"WORKSHOP",UDim2.new(.05,0,0,5),UDim2.new(.9,0,0,24),17)
 local sound=button(options,"Sound on",UDim2.new(.05,0,0,38),UDim2.new(.44,0,0,38),function()settings("sound")end)
 local motion=button(options,"Motion full",UDim2.new(.51,0,0,38),UDim2.new(.44,0,0,38),function()settings("motion")end)
 local avatars=button(options,"Animal avatars on",UDim2.new(.05,0,0,84),UDim2.new(.9,0,0,36),function()settings("avatars")end)
 button(options,"How to play",UDim2.new(.05,0,0,128),UDim2.new(.58,0,0,34),function()options.Visible=false;help()end)
 button(options,"Close",UDim2.new(.66,0,0,128),UDim2.new(.29,0,0,34),function()options.Visible=false end)
 label(options,"Your diver look is cosmetic. Roblox controls stay the same.",UDim2.new(.04,0,0,168),UDim2.new(.92,0,0,26),11)
 return {root=root,status=status,leave=leaveButton,options=options,sound=sound,motion=motion,avatars=avatars,chips=chips,note="",noteAt=-100,noteDuration=5,found={},shellCount=0,lastFrame=-100}
end
function H.note(self,msg,duration)self.note=msg;self.noteAt=os.clock();self.noteDuration=duration or 5 end
function H.collect(self,payload)
 if type(payload)~="table" or type(payload.id)~="string" or type(payload.count)~="number" or type(payload.total)~="number" then return end
 self.found[payload.id]=true;self.shellCount=payload.count
 H.note(self,payload.count>=payload.total and "Shell collector! You found all five this visit." or ("Little shell found • "..payload.count.."/"..payload.total),6)
end
function H.frame(self,s,id,now)
 if os.clock()-self.lastFrame<.10 then return end;self.lastFrame=os.clock()
 local own=nil
 for _,b in ipairs(s.bays or {})do
  local aboard=table.find(b.members,id)~=nil;if aboard then own=b end
  local chip=self.chips[b.id];if chip then
   local name=b.id=="kelp" and "KELP" or b.id=="coral" and "CORAL" or b.id=="mega" and "MEGA" or "SOLO"
   local next=b.open==false and "CLOSED" or b.launching and "GO" or b.due and (math.max(0,math.ceil(b.due-now)).."s") or (b.count.."/"..b.min)
   chip.Text=name.."  "..next;chip.BackgroundColor3=aboard and C(161,133,65) or b.due and C(50,143,105) or C(54,116,126)
  end
 end
 self.leave.Visible=own~=nil and not own.launching;self.status.Size=self.leave.Visible and UDim2.new(.69,0,0,32) or UDim2.new(.93,0,0,32)
 if os.clock()-self.noteAt<self.noteDuration and self.note~="" then self.status.Text=self.note
 elseif own then self.status.Text=own.name.." • "..own.count.."/"..own.capacity.." • "..(own.launching and "Departing..." or own.due and ("Sails in "..math.max(0,math.ceil(own.due-now)).."s") or ("Need "..math.max(0,own.min-own.count).." more"))
 else self.status.Text="Visit the shops or board a sub."..(self.shellCount>0 and (" • Shells "..self.shellCount.."/5") or "")end
end
return H
