-- The source flag is represented as coalesced rectangles, not an uploaded
-- asset or an identifier that reveals the answer. Render only the current flag.
local V={}
function V.draw(container,visual)
    for _,p in ipairs(container:GetChildren()) do if p.Name=="FlagPixel" then p:Destroy() end end
    if not visual then container.Visible=false;return end
    container.Visible=true
    for _,r in ipairs(visual.rects) do
        local p=Instance.new("Frame");p.Name="FlagPixel";p.BorderSizePixel=0
        p.Position=UDim2.fromScale(r[1]/visual.w,r[2]/visual.h)
        p.Size=UDim2.fromScale(r[3]/visual.w,r[4]/visual.h)
        p.BackgroundColor3=Color3.fromRGB(r[5],r[6],r[7]);p.Parent=container
    end
end
return V
