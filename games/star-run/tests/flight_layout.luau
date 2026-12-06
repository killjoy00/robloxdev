local L=require("../src/shared/FlightLayout")
for _,h in ipairs({240,280,320,360,390,480,500,568,720,900,1080,1440}) do
    local f=L.footer(h)
    assert(f.viewportHeight>0 and f.viewportBottom<f.xpY)
    assert(f.xpY+f.textHeight<f.railY,"XP text overlaps rail")
    assert(f.railY+f.railHeight<f.buildY,"rail overlaps build text")
    assert(f.buildY+f.textHeight<f.abilityY,"build text overlaps abilities")
    assert(f.xpY+f.footerHeight<f.abilityY,"pause overlaps abilities")
    assert(f.abilityY+f.abilityHeight<h)
    assert(f.cueY+24<=f.viewportBottom)
    assert(f.wingCueY+24<=f.wingY and f.wingY+26<=f.viewportBottom)
end
print("Flight layout: 12 viewport heights, disjoint XP, progress, loadout, pause and ability bands passed")
return true
