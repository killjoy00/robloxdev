-- Makes menus and flight controls larger on big screens. Layout code works in
-- "design" pixels; a UIScale on one canvas per ScreenGui turns them into real ones.
-- Phones and small windows always use 1, so their layout is untouched.
local F={}
F.Max=3
-- Sizes were designed for a 1280 x 720 window, or 720 x 1280 upright.
function F.factor(width,height)
    local k=math.min(math.min(width,height)/720,math.max(width,height)/1280)
    return math.clamp(math.floor(k*20+1e-6)/20,1,F.Max)
end
-- Returns the frame that everything in this ScreenGui goes in.
function F.attach(gui)
    local canvas=Instance.new("Frame")
    canvas.Name="Canvas";canvas.BackgroundTransparency=1;canvas.BorderSizePixel=0;canvas.Size=UDim2.fromScale(1,1)
    local scale=Instance.new("UIScale");scale.Parent=canvas
    local function update()
        local size=gui.AbsoluteSize
        if size.X<1 or size.Y<1 then return end
        local k=F.factor(size.X,size.Y)
        if gui:GetAttribute("ScreenFit")==k then return end
        scale.Scale=k;canvas.Size=UDim2.fromScale(1/k,1/k)
        gui:SetAttribute("ScreenFit",k)
    end
    update();canvas.Parent=gui
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
    return canvas
end
-- The same for a label floating in the world. It takes its scale from `like`.
function F.sign(gui,like)
    local k=F.of(like)
    gui:SetAttribute("ScreenFit",k)
    gui.Size=UDim2.fromOffset(gui.Size.X.Offset*k,gui.Size.Y.Offset*k)
    local canvas=Instance.new("Frame")
    canvas.Name="Canvas";canvas.BackgroundTransparency=1;canvas.BorderSizePixel=0;canvas.Size=UDim2.fromScale(1/k,1/k)
    local scale=Instance.new("UIScale");scale.Scale=k;scale.Parent=canvas
    canvas.Parent=gui
    return canvas
end
-- Real pixels per design pixel for anything inside a ScreenGui.
function F.of(o)
    local layer=o:IsA("LayerCollector") and o or o:FindFirstAncestorWhichIsA("LayerCollector")
    return layer and layer:GetAttribute("ScreenFit") or 1
end
-- An object's size in design pixels.
function F.width(o) return o.AbsoluteSize.X/F.of(o) end
function F.height(o) return o.AbsoluteSize.Y/F.of(o) end
-- Runs when the object changes size or the scale changes.
function F.changed(o,fn)
    o:GetPropertyChangedSignal("AbsoluteSize"):Connect(fn)
    local layer=o:FindFirstAncestorWhichIsA("LayerCollector")
    if layer then layer:GetAttributeChangedSignal("ScreenFit"):Connect(fn) end
end
-- Text size in design pixels. Roblox draws scaled text at a whole font size, which
-- wraps differently from the design size, so measure what will be drawn.
function F.measure(service,value,size,font,width,k)
    if k==1 then return service:GetTextSize(value,size,font,Vector2.new(width,100000)) end
    local drawn=math.floor(size*k+1e-4)
    local shrink=math.min(1,100/drawn) -- the measuring call stops at size 100
    local room=math.max(1,math.floor(width*k*shrink)-1)
    return service:GetTextSize(value,math.floor(drawn*shrink),font,Vector2.new(room,100000))/(k*shrink)
end
return F
