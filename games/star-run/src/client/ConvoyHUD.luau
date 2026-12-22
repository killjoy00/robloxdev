-- Compact, responsive team roster and controls. Never predicts rewards or health.
local H={}
local Typography=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Typography"))
local CModel=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Convoy"))
local function corner(o,r) local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r or 6);c.Parent=o end
function H.new(root,action,C)
    local panel=Instance.new("Frame");panel.Name="ConvoyStatus";panel.BackgroundColor3=C.bg;panel.BackgroundTransparency=.15;panel.BorderSizePixel=0;panel.Position=UDim2.fromScale(.055,.216);panel.Size=UDim2.fromScale(.89,.09);panel.Visible=false;panel.ZIndex=3;panel.Parent=root;corner(panel)
    local self={root=panel,action=action,rows={},perks={},C=C}
    local function label(parent,name,pos,size,color,max)
        local o=Instance.new("TextLabel");o.Name=name;o.Position=pos;o.Size=size;o.BackgroundTransparency=1;o.TextColor3=color;o.TextScaled=false;o.TextSize=max or 14;o.TextTruncate=Enum.TextTruncate.AtEnd;o.TextWrapped=false;o.Font=Enum.Font.SourceSansBold;o.ZIndex=4;o.Parent=parent
        return Typography.set(o,max or 14,math.min(max or 14,11))
    end
    local function button(parent,name,pos,size,color,fn)
        local o=Instance.new("TextButton");o.Name=name;o.Position=pos;o.Size=size;o.BackgroundColor3=C.panel;o.BackgroundTransparency=.04;o.TextColor3=color;o.TextScaled=false;o.TextSize=13;o.TextWrapped=true;o.Font=Enum.Font.SourceSansBold;o.BorderSizePixel=0;o.ZIndex=5;o.Parent=parent;corner(o)
        o.Activated:Connect(fn);return Typography.set(o,14,12)
    end
    for i=1,4 do
        local cell=Instance.new("Frame");cell.BackgroundTransparency=1;cell.Size=UDim2.fromScale(.238,.94);cell.Position=UDim2.fromScale((i-1)*.25+.006,.03);cell.ZIndex=4;cell.Parent=panel
        local name=label(cell,"Role",UDim2.fromScale(0,0),UDim2.fromScale(1,.39),C.white,12)
        local bar=Instance.new("Frame");bar.BackgroundColor3=C.line;bar.Position=UDim2.fromScale(.02,.43);bar.Size=UDim2.fromScale(.96,.09);bar.BorderSizePixel=0;bar.ZIndex=4;bar.Parent=cell
        local fill=Instance.new("Frame");fill.BackgroundColor3=C.green;fill.Size=UDim2.fromScale(1,1);fill.BorderSizePixel=0;fill.ZIndex=5;fill.Parent=bar
        local shield=Instance.new("Frame");shield.BackgroundColor3=C.cyan;shield.Position=UDim2.fromScale(.02,.55);shield.Size=UDim2.fromScale(.96,.055);shield.BorderSizePixel=0;shield.ZIndex=5;shield.Parent=cell
        local status=label(cell,"Status",UDim2.fromScale(0,.61),UDim2.fromScale(1,.37),C.muted,11)
        local rescue=button(cell,"Rescue",UDim2.fromScale(.03,.43),UDim2.fromScale(.94,.54),C.amber,function()
            local row=self.rows[i];if row.target then action("coopRescue",row.target) end
        end)
        self.rows[i]={cell=cell,name=name,fill=fill,shield=shield,status=status,rescue=rescue}
    end
    local controls=Instance.new("Frame");controls.Name="WingTraining";controls.Position=UDim2.fromScale(.055,.713);controls.Size=UDim2.fromScale(.89,.069);controls.BackgroundColor3=C.bg;controls.BackgroundTransparency=.12;controls.BorderSizePixel=0;controls.Visible=false;controls.ZIndex=4;controls.Parent=root;corner(controls)
    self.controls=controls
    self.openDraft=button(controls,"PersonalDraft",UDim2.fromScale(.015,.06),UDim2.fromScale(.97,.88),C.cyan,function()
        self.dialog.Visible=not self.dialog.Visible
        if self.dialog.Visible then game:GetService("GuiService").SelectedObject=self.draftButtons[1] end
    end)
    self.notice=label(root,"ConvoyNotice",UDim2.fromScale(.06,.402),UDim2.fromScale(.88,.036),C.amber,13);self.notice.ZIndex=5;self.notice.Visible=false
    self.raid=label(root,"RaidMechanic",UDim2.fromScale(.06,.445),UDim2.fromScale(.88,.044),C.amber,14);self.raid.ZIndex=5;self.raid.Visible=false
    local dialog=Instance.new("Frame");dialog.Name="PersonalDraftDialog";dialog.AnchorPoint=Vector2.new(.5,.5);dialog.Position=UDim2.fromScale(.5,.49);dialog.Size=UDim2.fromScale(.88,.76);dialog.BackgroundColor3=C.bg;dialog.BorderSizePixel=0;dialog.ZIndex=20;dialog.Visible=false;dialog.Parent=root;corner(dialog,12)
    local size=Instance.new("UISizeConstraint");size.MaxSize=Vector2.new(620,570);size.Parent=dialog
    local stroke=Instance.new("UIStroke");stroke.Color=C.cyan;stroke.Thickness=1.5;stroke.Parent=dialog
    self.dialog=dialog;self.draftButtons={}
    local title=label(dialog,"Title",UDim2.fromOffset(14,8),UDim2.new(1,-90,0,32),C.white,19);title.TextXAlignment=Enum.TextXAlignment.Left;title.ZIndex=21
    self.draftTitle=title
    local close=button(dialog,"Close",UDim2.new(1,-74,0,8),UDim2.fromOffset(64,32),C.white,function() dialog.Visible=false end);close.ZIndex=22;close.Text="CLOSE";self.close=close
    local note=label(dialog,"Note",UDim2.fromOffset(14,44),UDim2.new(1,-28,0,30),C.muted,13);note.Text="The fight keeps going while you pick.";note.TextWrapped=true;note.TextTruncate=Enum.TextTruncate.None;note.ZIndex=21
    local scroll=Instance.new("ScrollingFrame");scroll.Position=UDim2.fromOffset(12,80);scroll.Size=UDim2.new(1,-24,1,-92);scroll.BackgroundTransparency=1;scroll.BorderSizePixel=0;scroll.ScrollBarThickness=5;scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y;scroll.CanvasSize=UDim2.new();scroll.ZIndex=21;scroll.Parent=dialog
    local list=Instance.new("UIListLayout");list.SortOrder=Enum.SortOrder.LayoutOrder;list.Padding=UDim.new(0,6);list.Parent=scroll
    for i,id in ipairs(CModel.DraftOrder) do
        local b=button(scroll,id,UDim2.new(),UDim2.new(1,-9,0,44),C.white,function() action("coopDraft",id);dialog.Visible=false end)
        b.LayoutOrder=i;b.ZIndex=22;Typography.set(b,16);self.draftButtons[i]=b
    end
    return self
end
-- Phones show the team as a two-by-two grid of cards beside the fight. A disabled
-- ally's whole card becomes the Rescue button. Other screens use one row on top.
-- Call after the panel is placed: it shrinks to fit the pilots who are flying.
function H.arrange(self,grid,height)
    if grid then
        local cellH=math.floor(height/2)
        self.root.Size=UDim2.fromOffset(self.root.Size.X.Offset,cellH*math.ceil((self.count or 4)/2))
        for i,row in ipairs(self.rows) do
            row.cell.Position=UDim2.new((i-1)%2*.5,4,0,math.floor((i-1)/2)*cellH+3)
            row.cell.Size=UDim2.new(.5,-8,0,cellH-6)
        end
    end
    if self.grid==grid then return end
    self.grid=grid
    for i,row in ipairs(self.rows) do
        if grid then
            row.rescue.Position=UDim2.fromScale(0,0);row.rescue.Size=UDim2.fromScale(1,1)
        else
            row.cell.Position=UDim2.fromScale((i-1)*.25+.006,.03);row.cell.Size=UDim2.fromScale(.238,.94)
            row.rescue.Position=UDim2.fromScale(.03,.43);row.rescue.Size=UDim2.fromScale(.94,.54)
        end
    end
    self.notice.TextWrapped=grid;self.notice.BackgroundColor3=self.C.bg;self.notice.BackgroundTransparency=grid and .32 or 1
end
function H.draw(self,r,blocked)
    local live=r and r.coop and r.phase=="combat" and not blocked
    self.root.Visible=live==true
    self.controls.Visible=false;self.notice.Visible=false;self.raid.Visible=false
    if not live then self.dialog.Visible=false;return end
    local me
    for _,m in ipairs(r.convoy or {}) do if m.id==r.coopMember then me=m;break end end
    if not me then return end
    self.count=#r.convoy
    for i,row in ipairs(self.rows) do
        local m=r.convoy[i];row.cell.Visible=m~=nil and m.active
        if m then
            row.target=m.id
            row.name.Text=m.id==me.id and "YOU" or string.upper(m.role)
            row.name.TextColor3=m.downed and self.C.red or m.id==me.id and self.C.cyan or self.C.white
            row.fill.Size=UDim2.fromScale(math.clamp(m.hull/math.max(1,m.maxHull),0,1),1)
            row.shield.Size=UDim2.fromScale(.96*math.clamp(m.shield/math.max(1,m.maxShield),0,1),.055)
            row.status.Text=m.downed and "DOWN" or m.id==me.id and string.upper(m.role) or m.name
            row.rescue.Visible=m.downed and m.active and not me.downed and me.rescues>0 and me.id~=m.id
            row.rescue.Text=self.grid and "RESCUE\n"..m.name or "Rescue"
        end
    end
    self.notice.Text=me.downed and "You're down. A teammate can rescue you." or (((r.coopMessage or "")~="" and r.coopMessage.." · " or "").."Rescues left: "..me.rescues)
    self.notice.Visible=true
    if r.raid and (r.raid.state=="counter" or r.raid.state=="exposed") then
        self.raid.Text=r.raid.state=="counter" and (r.raid.hint.." · "..math.ceil(r.raid.remaining).."s") or ("Core exposed · "..math.ceil(r.raid.remaining).."s")
        self.raid.TextColor3=r.raid.state=="counter" and self.C.amber or self.C.green
        self.raid.Visible=true
    end
    if not me.downed and not me.captain and me.points>0 then
        self.controls.Visible=true
        self.openDraft.Text=me.points==1 and "PICK AN UPGRADE" or "PICK "..me.points.." UPGRADES"
        self.draftTitle.Text=self.openDraft.Text
        for i,key in ipairs(CModel.DraftOrder) do
            local rank,cap=CModel.draftRank(me,key)
            local b=self.draftButtons[i]
            b.Text=CModel.DraftNames[key].." · "..(rank>=cap and "MAX" or ("Rank "..rank.." → "..(rank+1)))
            b.Active=rank<cap;b.AutoButtonColor=b.Active;b.TextColor3=b.Active and self.C.white or self.C.muted
        end
    else self.dialog.Visible=false end
end
function H.focus(self)
    local gui=game:GetService("GuiService")
    local buttons={}
    if self.root.Visible then
        for _,row in ipairs(self.rows) do if row.cell.Visible and row.rescue.Visible then table.insert(buttons,row.rescue) end end
    end
    if self.dialog.Visible then
        table.clear(buttons);table.insert(buttons,self.close)
        for _,b in ipairs(self.draftButtons) do if b.Active then table.insert(buttons,b) end end
    elseif self.controls.Visible then table.insert(buttons,self.openDraft) end
    if #buttons==0 then gui.SelectedObject=nil;return end
    local i=table.find(buttons,gui.SelectedObject) or 0
    gui.SelectedObject=buttons[i%#buttons+1]
end
return H
