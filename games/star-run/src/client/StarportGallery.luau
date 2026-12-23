-- One grid screen shared by the Hangar, ship paint, outfits and the Shop.
-- Presentation only: what each tile or button does is decided by the caller.
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Typography=require(shared:WaitForChild("Typography"))
local Fit=require(shared:WaitForChild("ScreenFit"))
local Layout=require(shared:WaitForChild("StarportLayout"))
local G={}
G.__index=G
local cyan=Color3.fromRGB(100,232,250)
local mint=Color3.fromRGB(111,238,184)
local white=Color3.fromRGB(235,245,255)
local muted=Color3.fromRGB(176,201,221)
local slate=Color3.fromRGB(31,49,69)
local ink=Color3.fromRGB(9,31,43)
local line=Color3.fromRGB(86,116,140)
local mintRgb,trackRgb={111,238,184},{16,30,46} -- the two parts of a progress bar
local function new(class,parent,props)
    local o=Instance.new(class);for k,v in pairs(props) do o[k]=v end;o.Parent=parent;return o
end
local function button(parent)
    local b=new("TextButton",parent,{Text="",TextColor3=white,Font=Enum.Font.SourceSansBold,TextWrapped=true,BackgroundColor3=slate,BorderSizePixel=0})
    new("UICorner",b,{CornerRadius=UDim.new(0,8)})
    local s=new("UIStroke",b,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=line,Transparency=.4,Thickness=1})
    return b,s
end
local function scroller(parent,direction)
    return new("ScrollingFrame",parent,{BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=direction==Enum.ScrollingDirection.X and 0 or 5,ScrollBarImageColor3=muted,CanvasSize=UDim2.new(),ScrollingDirection=direction,Visible=false})
end
function G.new(modal)
    local self=setmetatable({modal=modal,tabs={},tiles={}},G)
    self.tabBar=scroller(modal,Enum.ScrollingDirection.X);self.tabBar.Name="Tabs"
    self.grid=scroller(modal,Enum.ScrollingDirection.Y);self.grid.Name="Tiles"
    self.note=new("TextLabel",modal,{Name="Note",Text="",TextColor3=white,Font=Enum.Font.SourceSans,TextWrapped=true,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,Visible=false})
    Typography.set(self.note,17,13)
    self.action=button(modal);self.action.Name="Action";self.action.Visible=false;Typography.set(self.action,17,13)
    self.action.Activated:Connect(function() local a=self.spec and self.spec.action;if a and a[2] then a[2]() end end)
    Fit.changed(modal,function() if self.spec then self:place() end end)
    return self
end
function G:hide()
    self.spec=nil
    self.tabBar.Visible=false;self.grid.Visible=false;self.note.Visible=false;self.action.Visible=false
end
local function rgb(c) return Color3.fromRGB(table.unpack(c)) end
function G:tab(i)
    local t=self.tabs[i]
    if not t then
        local b,stroke=button(self.tabBar);t={button=b,stroke=stroke};self.tabs[i]=t
        Typography.set(b,16,13);b.TextWrapped=false
        b.Activated:Connect(function() if self.spec and t.id then self.spec.onTab(t.id) end end)
    end
    return t
end
function G:tile(i)
    local t=self.tiles[i]
    if not t then
        local b,stroke=button(self.grid);t={button=b,stroke=stroke,swatch={}};self.tiles[i]=t
        t.bar=new("Frame",b,{Position=UDim2.fromOffset(8,8),Size=UDim2.new(1,-16,0,18),BackgroundTransparency=1,ClipsDescendants=true})
        for n=1,3 do t.swatch[n]=new("Frame",t.bar,{BorderSizePixel=0,Visible=false}) end
        t.title=new("TextLabel",b,{TextColor3=white,Font=Enum.Font.SourceSansBold,TextWrapped=true,BackgroundTransparency=1,Text=""})
        t.status=new("TextLabel",b,{TextColor3=muted,Font=Enum.Font.SourceSans,TextWrapped=true,BackgroundTransparency=1,Text=""})
        b.Activated:Connect(function() if self.spec and t.id then self.spec.onTile(t.id) end end)
    end
    return t
end
-- spec: title, view (resets scrolling when it changes), tabs {id,label}, tab, onTab,
-- tiles {id,title,status,colors,progress,done,dim}, selected, onTile, note, action {label,fn}.
function G:show(spec)
    local fresh=not self.spec or self.spec.view~=spec.view or self.spec.tab~=spec.tab
    self.spec=spec
    for i,entry in ipairs(spec.tabs or {}) do
        local t=self:tab(i);local on=entry[1]==spec.tab
        t.id=entry[1];t.button.Text=entry[2];t.button.Visible=true
        t.button.BackgroundColor3=on and cyan or slate;t.button.TextColor3=on and ink or white
    end
    for i=#(spec.tabs or {})+1,#self.tabs do self.tabs[i].id=nil;self.tabs[i].button.Visible=false end
    for i,entry in ipairs(spec.tiles) do
        local t=self:tile(i);local on=entry.id==spec.selected
        t.id=entry.id;t.button.Visible=true
        t.title.Text=entry.title;t.title.TextColor3=entry.dim and muted or white
        t.status.Text=entry.status or "";t.status.TextColor3=entry.done and mint or muted
        t.stroke.Color=on and cyan or line;t.stroke.Thickness=on and 2 or 1;t.stroke.Transparency=on and 0 or .4
        local fill=entry.progress and math.clamp(entry.progress,.001,.999)
        local colors=fill and {mintRgb,trackRgb} or entry.colors or {};t.bar.Visible=#colors>0
        local x=0
        for n,f in ipairs(t.swatch) do
            f.Visible=colors[n]~=nil
            if colors[n] then
                local w=#colors==1 and 1 or fill and (n==1 and fill or 1-fill) or n==1 and .6 or .4/(#colors-1)
                f.Position=UDim2.fromScale(x,0);f.Size=UDim2.fromScale(w,1);f.BackgroundColor3=rgb(colors[n]);x+=w
            end
        end
    end
    for i=#spec.tiles+1,#self.tiles do self.tiles[i].id=nil;self.tiles[i].button.Visible=false end
    self.note.Text=spec.note or ""
    local a,b=spec.action,self.action
    if a then
        local live=a[2]~=nil
        b.Text=a[1];b.Active=live;b.AutoButtonColor=live;b.Selectable=live
        b.BackgroundColor3=live and cyan or slate;b.TextColor3=live and ink or muted
    end
    if fresh then self.grid.CanvasPosition=Vector2.zero end
    self:place(fresh)
end
function G:place(fresh)
    local spec=self.spec
    local w,h=Fit.width(self.modal),Fit.height(self.modal)
    if w<1 or h<1 then return end
    local m=Layout.gallery(w,h,#(spec.tabs or {}),self.note.Text~="",spec.action~=nil,#spec.tiles)
    local function put(o,r)
        o.Visible=r~=nil
        if r then o.Position=UDim2.fromOffset(r.x,r.y);o.Size=UDim2.fromOffset(r.w,r.h) end
    end
    put(self.tabBar,m.tabs);put(self.grid,m.grid);put(self.note,m.note);put(self.action,m.action)
    local x=0
    for _,t in ipairs(self.tabs) do
        if t.id then
            local width=math.max(m.tabMin,#t.button.Text*8+24)
            t.button.Position=UDim2.fromOffset(x+1,1);t.button.Size=UDim2.fromOffset(width,m.tabH-2)
            if fresh and t.id==spec.tab then
                local room=m.tabs.w
                self.tabBar.CanvasPosition=Vector2.new(math.max(0,x+width-room*.75)*Fit.of(self.modal),0)
            end
            x+=width+6
        end
    end
    self.tabBar.CanvasSize=UDim2.fromOffset(x,0)
    for i,t in ipairs(self.tiles) do
        if t.id then
            local r=m.tile(i)
            t.button.Position=UDim2.fromOffset(r.x,r.y);t.button.Size=UDim2.fromOffset(r.w,r.h)
            local tall=r.h>=150
            local bar=tall and math.floor(r.h*.2) or 18
            t.bar.Size=UDim2.new(1,-16,0,bar)
            Typography.set(t.title,tall and 22 or 16,13);Typography.set(t.status,tall and 18 or 15,12)
            local top=t.bar.Visible and bar+10 or 8
            local status=t.status.Text~="" and (tall and 40 or 20) or 0
            t.title.Position=UDim2.fromOffset(4,top);t.title.Size=UDim2.new(1,-8,1,-top-status-5)
            t.status.Position=UDim2.new(0,4,1,-status-5);t.status.Size=UDim2.new(1,-8,0,status)
        end
    end
    self.grid.CanvasSize=UDim2.fromOffset(0,m.canvas)
end
function G:first()
    for _,t in ipairs(self.tiles) do if t.id and t.id==(self.spec and self.spec.selected) then return t.button end end
    return self.tiles[1] and self.tiles[1].button
end
return G
