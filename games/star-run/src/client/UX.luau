-- Client-only presentation state, no game or save mutations.
local UX={}
local Typography=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Typography"))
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
    u.goal.Text="NEXT OBJECTIVE  /  "..goal.title.."\n"..goal.description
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
        if #u.queue<8 then table.insert(u.queue,(entry.kind=="HANGAR" and "UPGRADE INSTALLED" or entry.kind.." UNLOCKED").."  •  "..entry.name) end
    end
end
function UX.tick(u,dt)
    u.clock+=dt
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
    label.ZIndex=10;label.TextXAlignment=Enum.TextXAlignment.Center;label.Font=Enum.Font.GothamBold
    return {panel=panel,label=label,left=0}
end
function UX.beginWarp(u,name)
    u.warp.left=1.7;u.warp.panel.Visible=true;u.warp.label.Text="HYPERSPACE EXIT / "..string.upper(name)
end
function UX.tickWarp(u,dt)
    if not u.warp or u.warp.left<=0 then return end
    u.warp.left=math.max(0,u.warp.left-dt)
    u.warp.panel.BackgroundTransparency=1-math.min(1,u.warp.left*3)
    u.warp.label.TextTransparency=1-math.min(1,u.warp.left*3)
    u.warp.panel.Visible=u.warp.left>0
end
function UX.card(b,label)
    local pad=b:FindFirstChildOfClass("UIPadding")
    if not pad then pad=Instance.new("UIPadding");pad.Parent=b end
    local multiline=label and string.find(label,"\n",1,true)~=nil
    b.TextXAlignment=multiline and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
    b.Font=multiline and Enum.Font.GothamMedium or Enum.Font.GothamBold
    Typography.set(b,multiline and 15 or 17,12)
    pad.PaddingLeft=UDim.new(0,multiline and 10 or 4);pad.PaddingRight=UDim.new(0,multiline and 10 or 4)
    pad.PaddingTop=UDim.new(0,3);pad.PaddingBottom=UDim.new(0,3)
end
return UX
