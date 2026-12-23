-- Native text rendering, with bounded integer font sizes. No TextScaled. Sizes are
-- design pixels: ScreenFit enlarges the whole canvas on big screens.
-- Pure sizing policy is also executable by the Luau CLI.
local T={}
function T.choose(preferred,minimum,width,height,measure)
    local hi=math.clamp(math.floor(preferred),1,100)
    local lo=math.clamp(math.floor(minimum),1,hi)
    if width<=0 or height<=0 then return hi end
    for size=hi,lo,-1 do
        local w,h=measure(size,width)
        if w<=width and h<=height then return size end
    end
    return lo
end
local service=if script then game:GetService("TextService") else nil
local Fit=if script then require(script.Parent:WaitForChild("ScreenFit")) else nil
local records=setmetatable({},{__mode="k"})
local function schedule(o,r)
    if r.pending then return end
    r.pending=true
    task.defer(function()
        r.pending=false
        if not o.Parent or r.dead then return end
        local k=Fit.of(o)
        local sz=o.AbsoluteSize/k
        if sz.X<1 or sz.Y<1 then return end
        if o.Text=="" or r.minimum==r.preferred then
            r.lastText=nil
            o.TextSize=r.preferred;return
        end
        local pad=o:FindFirstChildOfClass("UIPadding")
        local function px(d,base) return d.Offset+d.Scale*base end
        local w=math.floor(sz.X-4-(pad and (px(pad.PaddingLeft,sz.X)+px(pad.PaddingRight,sz.X)) or 0))
        local h=math.floor(sz.Y-2-(pad and (px(pad.PaddingTop,sz.Y)+px(pad.PaddingBottom,sz.Y)) or 0))
        local wrapped=o.TextWrapped
        if o.AutomaticSize==Enum.AutomaticSize.Y or o.AutomaticSize==Enum.AutomaticSize.XY then h=100000 end
        if w<=0 or h<=0 then return end
        local value=o.Text
        local font=o.Font
        if r.lastText==value and r.lastScale==k and r.lastWidth==w and r.lastHeight==h and r.lastFont==font and r.lastWrapped==wrapped and r.lastPreferred==r.preferred and r.lastMinimum==r.minimum then return end
        r.lastText=value;r.lastScale=k;r.lastWidth=w;r.lastHeight=h;r.lastFont=font;r.lastWrapped=wrapped;r.lastPreferred=r.preferred;r.lastMinimum=r.minimum
        o.TextSize=T.choose(r.preferred,r.minimum,w,h,function(size,width)
            local bounds=Fit.measure(service,value,size,font,wrapped and width or 100000,k)
            return bounds.X,bounds.Y
        end)
    end)
end
-- A stable preferred size per role; measurement can reduce it only to the readable floor.
function T.set(o,preferred,minimum)
    preferred=math.clamp(math.floor(preferred),1,100)
    minimum=math.clamp(math.floor(minimum or math.min(preferred,12)),1,preferred)
    local r=records[o]
    if not r then
        r={preferred=preferred,minimum=minimum};records[o]=r
        o.TextScaled=false;o.TextStrokeTransparency=1;o.TextSize=preferred
        for _,property in ipairs({"Text","AbsoluteSize","Font","TextWrapped","AutomaticSize"}) do
            o:GetPropertyChangedSignal(property):Connect(function() schedule(o,r) end)
        end
        o.Destroying:Connect(function() r.dead=true;records[o]=nil end)
    else
        if r.preferred~=preferred or r.minimum~=minimum then r.lastText=nil end
        r.preferred=preferred;r.minimum=minimum
    end
    schedule(o,r)
    return o
end
-- A deliberately fixed role size, useful for numerical HUD values and scrolling prose.
function T.fixed(o,size)
    T.set(o,size,size)
    o.TextSize=math.floor(size)
    return o
end
return T
