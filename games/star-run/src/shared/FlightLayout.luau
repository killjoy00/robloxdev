-- Pixel-based combat footer. Every text row, progress rail and control has a
-- disjoint vertical band, independent of device aspect ratio.
local L={}
function L.footer(height)
    local h=math.max(240,math.floor(height))
    local compact=h<500
    local abilityHeight=math.clamp(math.floor(h*.115),50,86)
    local abilityY=h-math.max(8,math.floor(h*.025))-abilityHeight
    local textHeight=compact and 17 or 21
    local gap=3
    local railHeight=4
    local footerHeight=textHeight*2+gap*2+railHeight
    local xpY=abilityY-footerHeight-5
    local railY=xpY+textHeight+gap
    local buildY=railY+railHeight+gap
    local viewportTop=math.floor(h*.211)
    local viewportBottom=xpY-5
    return {
        viewportTop=viewportTop,viewportBottom=viewportBottom,
        viewportHeight=viewportBottom-viewportTop,
        xpY=xpY,textHeight=textHeight,railY=railY,railHeight=railHeight,
        buildY=buildY,footerHeight=footerHeight,abilityY=abilityY,abilityHeight=abilityHeight,
        cueY=viewportBottom-24,wingY=viewportBottom-30,wingCueY=viewportBottom-56,
    }
end
return L
