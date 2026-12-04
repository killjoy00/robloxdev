local H={}
local C=Color3.fromRGB
local function rounded(v,r)local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r);c.Parent=v end
local function label(root,text,pos,size,px)local l=Instance.new("TextLabel");l.BackgroundTransparency=1;l.Text=text;l.Position=pos;l.Size=size;l.TextColor3=C(255,239,199);l.Font=Enum.Font.GothamBold;l.TextSize=px;l.TextWrapped=true;l.Parent=root;return l end
local function button(root,text,pos,size,cb)local b=Instance.new("TextButton");b.Text=text;b.Font=Enum.Font.GothamBold;b.TextSize=13;b.TextColor3=C(255,239,199);b.BackgroundColor3=C(51,126,141);b.Position=pos;b.Size=size;b.Parent=root;rounded(b,8);b.Activated:Connect(cb);return b end
function H.new(gui,leave,settings,help)
 local root=Instance.new("Frame");root.Name="HarborHUD";root.AnchorPoint=Vector2.new(.5,0);root.Position=UDim2.new(.5,0,0,8);root.Size=UDim2.new(.90,0,0,78);root.BackgroundColor3=C(24,75,95);root.Parent=gui;root.Visible=false;rounded(root,13)
 local limit=Instance.new("UISizeConstraint");limit.MaxSize=Vector2.new(520,78);limit.Parent=root
 label(root,"DIVE CLUB HARBOR",UDim2.new(.03,0,0,3),UDim2.new(.94,0,0,22),17)
 local status=label(root,"Explore the harbor. Board a submarine to sail.",UDim2.new(.03,0,0,27),UDim2.new(.94,0,0,45),13)
 local leaveButton=button(root,"Leave sub",UDim2.new(.72,0,0,36),UDim2.new(.26,-6,0,32),leave);leaveButton.Visible=false
 local options=Instance.new("Frame");options.Name="HarborWorkshop";options.AnchorPoint=Vector2.new(.5,0);options.Position=UDim2.new(.5,0,0,93);options.Size=UDim2.new(.9,0,0,150);options.BackgroundColor3=C(24,75,95);options.Parent=gui;options.Visible=false;rounded(options,12);local l=Instance.new("UISizeConstraint");l.MaxSize=Vector2.new(380,150);l.Parent=options
 label(options,"WORKSHOP",UDim2.new(.05,0,0,5),UDim2.new(.9,0,0,24),17)
 local sound=button(options,"Sound on",UDim2.new(.05,0,0,40),UDim2.new(.44,0,0,38),function()settings("sound")end)
 local motion=button(options,"Motion full",UDim2.new(.51,0,0,40),UDim2.new(.44,0,0,38),function()settings("motion")end)
 button(options,"How to play",UDim2.new(.05,0,0,90),UDim2.new(.59,0,0,36),function()options.Visible=false;help()end)
 button(options,"Close",UDim2.new(.68,0,0,90),UDim2.new(.27,0,0,36),function()options.Visible=false end)
 return {root=root,status=status,leave=leaveButton,options=options,sound=sound,motion=motion,note="",noteAt=0}
end
function H.note(self,msg)self.note=msg;self.noteAt=os.clock()end
function H.frame(self,s,id,now)
 local own=nil;for _,b in ipairs(s.bays or {})do if table.find(b.members,id)then own=b;break end end
 self.leave.Visible=own~=nil and not own.launching;self.status.Size=self.leave.Visible and UDim2.new(.67,0,0,45) or UDim2.new(.94,0,0,45)
 if os.clock()-self.noteAt<5 and self.note~="" then self.status.Text=self.note
 elseif own then self.status.Text=own.name.." • "..own.count.."/"..own.capacity.." • "..(own.launching and "Departing..." or own.due and ("Sails in "..math.max(0,math.ceil(own.due-now)).."s") or ("Need "..math.max(0,own.min-own.count).." more divers"))
 else self.status.Text="Explore the harbor. Board a submarine to sail."end
end
return H
