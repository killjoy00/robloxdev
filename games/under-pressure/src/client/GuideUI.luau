-- Optional first-visit harbor welcome, not a gate to playing.
local G={};local C=Color3.fromRGB
local function round(p,n)local r=Instance.new("UICorner");r.CornerRadius=UDim.new(0,n);r.Parent=p end
function G.new(gui,start,skip)
 local p=Instance.new("Frame");p.Name="FirstHarborVisit";p.AnchorPoint=Vector2.new(.5,1);p.Position=UDim2.fromScale(.5,.965);p.Size=UDim2.new(.92,0,0,150);p.BackgroundColor3=C(27,77,94);p.ZIndex=7;p.Visible=false;p.Parent=gui;round(p,14);local cap=Instance.new("UISizeConstraint");cap.MaxSize=Vector2.new(600,150);cap.Parent=p
 local function txt(text,y,h,size)local a=Instance.new("TextLabel");a.Size=UDim2.new(.94,0,0,h);a.Position=UDim2.new(.03,0,0,y);a.BackgroundTransparency=1;a.TextColor3=C(255,238,199);a.Text=text;a.TextWrapped=true;a.Font=Enum.Font.GothamBold;a.TextSize=size;a.ZIndex=8;a.Parent=p;return a end
 local heading=txt("WELCOME TO DIVE CLUB!",4,32,19)
 local detail=txt("Stay aboard to earn more points, or escape before the sub bursts. Try a guided dive or explore the harbor.",37,53,13)
 local function btn(text,x,fn)local b=Instance.new("TextButton");b.Position=UDim2.new(x,0,0,100);b.Size=UDim2.new(.45,0,0,40);b.BackgroundColor3=C(74,159,141);b.TextColor3=C(255,247,221);b.TextWrapped=true;b.Text=text;b.Font=Enum.Font.GothamBold;b.TextSize=14;b.ZIndex=9;b.Parent=p;round(b,9);b.Activated:Connect(fn);return b end
 local self={root=p,heading=heading,detail=detail,seen=false,dismissed=false,complete=false}
 self.start=btn("Try guided dive",.035,function()self.seen=true;self.root.Visible=false;start()end)
 self.skip=btn("Explore harbor",.515,function()self.dismissed=true;self.root.Visible=false;skip()end);return self
end
function G.update(self,s,blocked)
 if not s or not s.harbor or blocked then self.root.Visible=false;return end
 if self.dismissed or not s.logbook or not s.logbookSaved or (s.logbook.matches or 0)>0 then self.root.Visible=false;return end
 if self.complete then self.heading.Text="READY FOR YOUR FIRST EXPEDITION";self.detail.Text="Walk toward the three submarines. Little Dipper is solo practice; Kelp Cruiser and Coral Comet need three divers.";self.start.Visible=false;self.skip.Position=UDim2.new(.275,0,0,100);self.skip.Text="Explore & board" end
 self.root.Visible=not self.seen or self.complete
end
return G
