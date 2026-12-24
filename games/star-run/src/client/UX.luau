-- Client-only presentation state, no game or save mutations.
local UX={}
local Typography=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Typography"))
local Layout=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("FlightLayout"))
function UX.new(root,C,button,box,text,outline,onGoal,onGuide)
    local u={queue={},clock=0,untilTime=0}
    u.goal=button(root,UDim2.fromScale(.065,.216),UDim2.fromScale(.65,.075),"NEXT FLIGHT",onGoal,C.green)
    u.goal.ZIndex=4;u.goal.TextXAlignment=Enum.TextXAlignment.Left
    local pad=Instance.new("UIPadding");pad.PaddingLeft=UDim.new(0,8);pad.PaddingRight=UDim.new(0,8);pad.Parent=u.goal
    Typography.set(u.goal,14,12)
    u.goalRail=box(u.goal,UDim2.fromScale(0,.92),UDim2.fromScale(1,.055),C.line);u.goalRail.ZIndex=5
    u.goalFill=box(u.goalRail,UDim2.fromScale(0,0),UDim2.fromScale(0,1),C.green);u.goalFill.ZIndex=6
    u.guide=button(root,UDim2.fromScale(.73,.216),UDim2.fromScale(.205,.075),"GUIDE",onGuide,C.cyan)
    u.guide.ZIndex=4;Typography.fixed(u.guide,13);u.guide.TextWrapped=false;u.guide.TextTruncate=Enum.TextTruncate.AtEnd
    u.toast=box(root,UDim2.fromScale(.08,.08),UDim2.fromScale(.84,.068),C.panel);u.toast.ZIndex=12;outline(u.toast,C.green)
    u.toastText=text(u.toast,UDim2.fromScale(.04,.04),UDim2.fromScale(.92,.92),"",17,C.green);u.toastText.ZIndex=13;u.toastText.TextXAlignment=Enum.TextXAlignment.Center
    u.toast.Visible=false;u.goal.Visible=false;u.guide.Visible=false
    u.charge=box(root,UDim2.fromScale(.18,.268),UDim2.fromScale(.64,.006),C.line);u.charge.ZIndex=5
    u.chargeFill=box(u.charge,UDim2.fromScale(0,0),UDim2.fromScale(0,1),C.red);u.chargeFill.ZIndex=6;u.charge.Visible=false
    u.xp=box(root,UDim2.fromScale(.045,.792),UDim2.fromScale(.91,.004),C.line);u.xp.ZIndex=3
    u.xpFill=box(u.xp,UDim2.fromScale(0,0),UDim2.fromScale(0,1),C.amber);u.xpFill.ZIndex=4;u.xp.Visible=false
    return u
end
function UX.goal(u,goal,visible,seen)
    u.goal.Visible=visible;u.guide.Visible=visible
    u.goal.Text=goal.title.."\n"..goal.description
    u.goalFill.Size=UDim2.fromScale(goal.progress or 0,1)
    u.guide.Text=seen and "Replay intro" or "Skip intro"
end
function UX.combat(u,r)
    u.xp.Visible=r~=nil and r.phase~="ended"
    u.xpFill.Size=UDim2.fromScale(r and math.clamp(r.firstFlight and ((r.guideStage or 0)/7) or (r.xp/math.max(1,r.need)),0,1) or 0,1)
    local charge=r and (r.beam or 0) or 0
    u.charge.Visible=r~=nil and r.phase=="combat" and charge>0
    if charge>0 then
        if not u.charging then u.chargeMax=charge end
        u.chargeMax=math.max(u.chargeMax or charge,charge);u.chargeFill.Size=UDim2.fromScale(1-math.clamp(charge/u.chargeMax,0,1),1)
    end
    u.charging=charge>0
end
function UX.queueUnlocks(u,unlocks)
    for _,entry in ipairs(unlocks) do
        if #u.queue<8 then table.insert(u.queue,(entry.kind=="HANGAR" and "Upgraded: " or entry.kind=="RECOVERY" and "" or "Unlocked: ")..entry.name) end
    end
end
function UX.tick(u,dt,blocked)
    u.clock+=dt
    -- Upgrade/unlock feedback must not obscure a modal or reappear after
    -- departure. The existing profile, station and results UI still shows
    -- the authoritative purchase/progression; audio feedback is retained.
    if blocked then
        u.toast.Visible=false;table.clear(u.queue);u.untilTime=u.clock
        return
    end
    if u.clock>=u.untilTime then
        if #u.queue>0 then
            u.toastText.Text=table.remove(u.queue,1);u.toast.Visible=true;u.untilTime=u.clock+3.2
        else u.toast.Visible=false end
    end
end
function UX.tabs(buttons,tab,C)
    local keys={"fleet","pilots","upgrades","rivals","artifacts"}
    for i,b in ipairs(buttons) do
        local selected=keys[i]==tab
        b.BackgroundColor3=selected and C.panel:Lerp(C.cyan,.15) or C.panel
        b:FindFirstChildOfClass("UIStroke").Color=selected and C.cyan or C.line
    end
end
function UX.warpBanner(root,C,box,text,outline)
    local panel=box(root,UDim2.fromScale(.10,.39),UDim2.fromScale(.80,.15),C.bg)
    panel.ZIndex=9;outline(panel,C.cyan);panel.Visible=false
    local label=text(panel,UDim2.fromScale(.05,.09),UDim2.fromScale(.90,.82),"",24,C.cyan)
    label.ZIndex=10;label.TextXAlignment=Enum.TextXAlignment.Center;label.Font=Enum.Font.SourceSansBold
    return {panel=panel,label=label,left=0}
end
function UX.beginWarp(u,name)
    u.warp.left=1.7;u.warp.panel.Visible=true;u.warp.label.Text=string.upper(name)
end
function UX.tickWarp(u,dt)
    if not u.warp or u.warp.left<=0 then return end
    u.warp.left=math.max(0,u.warp.left-dt)
    u.warp.panel.BackgroundTransparency=1-math.min(1,u.warp.left*3)
    u.warp.label.TextTransparency=1-math.min(1,u.warp.left*3)
    u.warp.panel.Visible=u.warp.left>0
end
-- Upgrade cards: an icon, a name, a rank line, what it does and a footer. Text
-- is measured and the card grows to fit it, so nothing is cut or squeezed.
local TextService=game:GetService("TextService")
local Fit=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ScreenFit"))
local Icons=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("UpgradeIcons"))
local cards=setmetatable({},{__mode="k"})
local white=Color3.fromRGB(245,249,255)
local amber=Color3.fromRGB(255,210,123)
local faded=Color3.fromRGB(150,168,190)
local function cardLabel(b,font,color,name)
    local l=Instance.new("TextLabel")
    l.Name=name;l.BackgroundTransparency=1;l.Font=font;l.TextScaled=false;l.TextColor3=color
    l.TextStrokeTransparency=1;l.TextWrapped=true;l.TextXAlignment=Enum.TextXAlignment.Left
    l.TextYAlignment=Enum.TextYAlignment.Top;l.ZIndex=b.ZIndex+1;l.Visible=false;l.Parent=b
    return l
end
-- Redraws only when the picture or its color changes.
local function drawIcon(c,strokes,color)
    c.plate.BackgroundColor3=color
    if c.strokes~=strokes then
        c.strokes=strokes
        c.art:ClearAllChildren()
        for _,s in ipairs(strokes or {}) do
            if s.dot then
                local d=Instance.new("Frame")
                d.BorderSizePixel=0;d.AnchorPoint=Vector2.new(.5,.5);d.ZIndex=c.art.ZIndex
                d.Position=UDim2.fromScale(s.x/24,s.y/24);d.Size=UDim2.fromScale(s.r/12,s.r/12)
                local round=Instance.new("UICorner");round.CornerRadius=UDim.new(1,0);round.Parent=d
                d.Parent=c.art
            else
                local path=Instance.new("Path2D")
                path.Thickness=2;path.Closed=s.closed==true;path.ZIndex=c.art.ZIndex;path.Parent=c.art
                local points={}
                for i=1,#s.points,2 do table.insert(points,Path2DControlPoint.new(UDim2.fromScale(s.points[i]/24,s.points[i+1]/24))) end
                path:SetControlPoints(points)
            end
        end
    end
    for _,o in ipairs(c.art:GetChildren()) do
        if o:IsA("Path2D") then o.Color3=color else o.BackgroundColor3=color end
    end
end
-- One upgrade icon on its own, for the run card.
function UX.icon(parent,r,id,color,z)
    local art=Instance.new("Frame");art.BackgroundTransparency=1;art.ZIndex=z
    art.Position=UDim2.fromOffset(r.x,r.y);art.Size=UDim2.fromOffset(r.w,r.h);art.Parent=parent
    drawIcon({plate=art,art=art},Icons.get(id),color)
    return art
end
-- Lays out one card at this width and returns the height it needs.
local function fitCard(b,c,width,tall)
    local d=c.data
    local slim=width<230
    local k=Fit.of(b)
    local signature=table.concat({width,k,tostring(tall),d.title,d.meta,d.body,d.hint},"\n")
    if c.rendered==signature then return c.height end
    c.rendered=signature
    local pad=slim and 9 or 12
    local plate=slim and 36 or 44
    c.plate.Position=UDim2.fromOffset(pad,pad);c.plate.Size=UDim2.fromOffset(plate,plate)
    local left=pad+plate+10
    local y=pad-1
    local function put(l,value,size,x)
        l.Text=value;l.Visible=value~=""
        if not l.Visible then return end
        l.TextSize=size
        local w=width-x-pad
        local h=math.ceil(Fit.measure(TextService,value,size,l.Font,w,k).Y)+2
        l.Position=UDim2.fromOffset(x,y);l.Size=UDim2.fromOffset(w,h);y+=h+2
    end
    if tall and width<170 then
        -- Four across on a phone: only the rank fits beside the icon.
        put(c.meta,d.meta,14,left);y=math.max(y,pad+plate+5)
        put(c.heading,d.title,17,pad)
    else
        put(c.heading,d.title,slim and 17 or 20,left)
        put(c.meta,d.meta,slim and 14 or 16,left)
    end
    -- Side-by-side cards start the description under the icon to use the full width.
    if tall then y=math.max(y,pad+plate+6) end
    put(c.body,d.body,slim and 15 or 17,tall and pad or left)
    put(c.hint,d.hint,slim and 14 or 16,tall and pad or left)
    c.height=math.max(pad*2+plate,y+pad-3)
    return c.height
end
-- Places the visible cards in the list: side by side where they fit, else stacked.
-- Returns where each card starts so the list can scroll to one of them.
function UX.arrange(scroll,buttons,width,height,minimum,oneRow)
    local shown={}
    for _,b in ipairs(buttons) do if b.Visible and cards[b] and cards[b].data then table.insert(shown,b) end end
    local count,columnWidth=Layout.columns(width,#shown,minimum,oneRow)
    local tall=count>1
    local starts={}
    local y=2
    for first=1,#shown,count do
        local last=math.min(#shown,first+count-1)
        local rowHeight=0
        for i=first,last do rowHeight=math.max(rowHeight,fitCard(shown[i],cards[shown[i]],columnWidth,tall)) end
        if oneRow and tall then rowHeight=math.max(rowHeight,math.min(height-4,184)) end
        for i=first,last do
            local b=shown[i]
            b.Position=UDim2.fromOffset(2+(i-first)*(columnWidth+Layout.CardGap),y)
            b.Size=UDim2.fromOffset(columnWidth,rowHeight)
            starts[b]=y
        end
        y+=rowHeight+Layout.CardGap
    end
    scroll.CanvasSize=UDim2.fromOffset(0,y-Layout.CardGap+2)
    return starts
end
function UX.card(b,label,large,info)
    local pad=b:FindFirstChildOfClass("UIPadding")
    if not pad then pad=Instance.new("UIPadding");pad.Parent=b end
    local c=cards[b]
    if large then
        if not c then
            local plate=Instance.new("Frame")
            plate.Name="UpgradeIcon";plate.BorderSizePixel=0;plate.BackgroundTransparency=.84;plate.ZIndex=b.ZIndex+1
            local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,8);corner.Parent=plate
            local art=Instance.new("Frame")
            art.BackgroundTransparency=1;art.Position=UDim2.fromScale(.14,.14);art.Size=UDim2.fromScale(.72,.72);art.ZIndex=b.ZIndex+2;art.Parent=plate
            plate.Parent=b
            c={plate=plate,art=art,heading=cardLabel(b,Enum.Font.SourceSansBold,white,"UpgradeTitle"),meta=cardLabel(b,Enum.Font.SourceSansBold,white,"UpgradeMeta"),body=cardLabel(b,Enum.Font.SourceSans,white,"UpgradeDescription"),hint=cardLabel(b,Enum.Font.SourceSansBold,amber,"UpgradeHint")}
            cards[b]=c
        end
        c.large=true;c.data=label and info or nil
        c.plate.Visible=c.data~=nil
        for _,l in ipairs({c.heading,c.meta,c.body,c.hint}) do l.Visible=false end
        if c.data then
            local d=c.data
            d.meta=d.meta or "";d.body=d.body or "";d.hint=d.hint or ""
            for l,value in pairs({[c.heading]=d.title,[c.meta]=d.meta,[c.body]=d.body,[c.hint]=d.hint}) do l.Visible=value~="" end
            local color=d.locked and faded or d.color
            drawIcon(c,d.icon,color)
            c.heading.TextColor3=d.locked and faded or white;c.body.TextColor3=d.locked and faded or white
            c.meta.TextColor3=color;c.hint.TextColor3=d.locked and faded or amber
        end
        b.TextTransparency=1;b.TextWrapped=false;Typography.fixed(b,17)
        pad.PaddingLeft=UDim.new();pad.PaddingRight=UDim.new();pad.PaddingTop=UDim.new();pad.PaddingBottom=UDim.new()
        return
    end
    if c then c.large=false;c.data=nil;c.plate.Visible=false;for _,l in ipairs({c.heading,c.meta,c.body,c.hint}) do l.Visible=false end end
    b.TextTransparency=0
    local multiline=label and string.find(label,"\n",1,true)~=nil
    b.TextWrapped=multiline==true
    b.TextXAlignment=multiline and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
    b.Font=multiline and Enum.Font.SourceSans or Enum.Font.SourceSansBold
    Typography.set(b,multiline and 16 or 18,14)
    pad.PaddingLeft=UDim.new(0,multiline and 10 or 4);pad.PaddingRight=UDim.new(0,multiline and 10 or 4)
    pad.PaddingTop=UDim.new(0,3);pad.PaddingBottom=UDim.new(0,3)
end
return UX
