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
for _,size in ipairs({{320,568},{375,667},{390,844},{667,317},{667,375},{844,390},{858,565},{810,1080},{1920,1022}}) do
    local f=L.screen(size[1],size[2],false)
    assert(f.menuDetail.w>=60 and not L.overlaps(f.back,f.menuDetail),"Back overlaps the menu status text")
    for _,r in ipairs({f.core,f.music,f.effects,f.viewport,f.nav[1],f.nav[2]}) do assert(not L.overlaps(f.back,r),"Back overlaps a menu control") end
end
print("Flight layout: 12 viewport heights, disjoint XP, progress, loadout, pause and ability bands passed")
return true
