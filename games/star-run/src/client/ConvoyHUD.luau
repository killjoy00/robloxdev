-- Compact, responsive team roster and controls. Never predicts rewards or health.
local H={}
local function corner(o,r) local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r or 6);c.Parent=o end
function H.new(root,action,C)
    local panel=Instance.new("Frame");panel.Name="ConvoyStatus";panel.BackgroundColor3=C.bg;panel.BackgroundTransparency=.15;panel.BorderSizePixel=0;panel.Position=UDim2.fromScale(.055,.216);panel.Size=UDim2.fromScale(.89,.082);panel.Visible=false;panel.ZIndex=3;panel.Parent=root;corner(panel)
    local self={root=panel,action=action,rows={},perks={},C=C}
    local function label(parent,name,pos,size,color,max)
        local o=Instance.new("TextLabel");o.Name=name;o.Position=pos;o.Size=size;o.BackgroundTransparency=1;o.TextColor3=color;o.TextScaled=true;o.TextWrapped=true;o.Font=Enum.Font.GothamBold;o.ZIndex=4;o.Parent=parent
        local constraint=Instance.new("UITextSizeConstraint");constraint.MinTextSize=8;constraint.MaxTextSize=max or 14;constraint.Parent=o;return o
    end
    local function button(parent,name,pos,size,color,fn)
        local o=Instance.new("TextButton");o.Name=name;o.Position=pos;o.Size=size;o.BackgroundColor3=C.panel;o.BackgroundTransparency=.04;o.TextColor3=color;o.TextScaled=true;o.TextWrapped=true;o.Font=Enum.Font.GothamBold;o.BorderSizePixel=0;o.ZIndex=5;o.Parent=parent;corner(o)
        local t=Instance.new("UITextSizeConstraint");t.MinTextSize=8;t.MaxTextSize=13;t.Parent=o;o.Activated:Connect(fn);return o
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
    for i,key in ipairs({"weapons","shield","support"}) do
        self.perks[i]=button(controls,key,UDim2.fromScale((i-1)/3+.006,.06),UDim2.fromScale(.32,.88),C.green,function() action("coopUpgrade",key) end)
    end
    self.notice=label(root,"ConvoyNotice",UDim2.fromScale(.08,.379),UDim2.fromScale(.84,.036),C.amber,13);self.notice.ZIndex=5;self.notice.Visible=false
    return self
end
function H.draw(self,r,blocked)
    local live=r and r.coop and r.phase=="combat" and not blocked
    self.root.Visible=live==true
    self.controls.Visible=false;self.notice.Visible=false
    if not live then return end
    local me
    for _,m in ipairs(r.convoy or {}) do if m.id==r.coopMember then me=m;break end end
    if not me then return end
    for i,row in ipairs(self.rows) do
        local m=r.convoy[i];row.cell.Visible=m~=nil and m.active
        if m then
            row.target=m.id
            row.name.Text=(m.id==me.id and "YOU / " or "")..string.upper(m.role)
            row.name.TextColor3=m.downed and self.C.red or m.id==me.id and self.C.cyan or self.C.white
            row.fill.Size=UDim2.fromScale(math.clamp(m.hull/math.max(1,m.maxHull),0,1),1)
            row.shield.Size=UDim2.fromScale(.96*math.clamp(m.shield/math.max(1,m.maxShield),0,1),.055)
            row.status.Text=m.downed and "DISABLED" or m.name
            row.rescue.Visible=m.downed and m.active and not me.downed and me.rescues>0 and me.id~=m.id
            row.rescue.Text="RESCUE PILOT"
        end
    end
    self.notice.Text=me.downed and "SHIP DISABLED / AWAIT RESCUE — NO ATTACKS" or ("RESCUES "..me.rescues.."  •  "..(r.coopMessage or ""))
    self.notice.Visible=true
    if not me.downed and not me.captain and me.points>0 then
        self.controls.Visible=true
        for i,key in ipairs({"weapons","shield","support"}) do
            local rank=me.perks[key]
            self.perks[i].Text=string.upper(key).." R"..rank.."  /  "..(rank>=4 and "MAX" or "+"..me.points.." PT")
            self.perks[i].Active=rank<4
        end
    end
end
function H.focus(self)
    local gui=game:GetService("GuiService")
    local buttons={}
    if self.root.Visible then
        for _,row in ipairs(self.rows) do if row.cell.Visible and row.rescue.Visible then table.insert(buttons,row.rescue) end end
    end
    if self.controls.Visible then
        for _,b in ipairs(self.perks) do if b.Active then table.insert(buttons,b) end end
    end
    if #buttons==0 then gui.SelectedObject=nil;return end
    local i=table.find(buttons,gui.SelectedObject) or 0
    gui.SelectedObject=buttons[i%#buttons+1]
end
return H
