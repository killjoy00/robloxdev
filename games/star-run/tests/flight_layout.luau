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
-- Big screens enlarge the canvas. Phones, small tablets and laptops do not change.
local F=require("../src/shared/ScreenFit")
for _,size in ipairs({{320,568},{375,667},{667,375},{740,320},{932,430},{430,932},{768,900},{810,1080},{1180,820},{1280,720},{1366,710}}) do
    assert(F.factor(size[1],size[2])==1,"Small screen was scaled: "..size[1].."x"..size[2])
end
for _,size in ipairs({{1920,1022,1.4},{2560,1382,1.9},{1440,2500,1.95},{3840,2102,2.9},{3440,1382,1.9},{7680,4260,3}}) do
    local k=F.factor(size[1],size[2])
    assert(math.abs(k-size[3])<1e-6,"Unexpected scale "..k.." for "..size[1].."x"..size[2])
    local w,h=size[1]/k,size[2]/k
    for _,count in ipairs({0,1,3}) do
        local m=L.modal(w,h,"draft",count)
        assert(m.panel.x>=0 and m.panel.y>=0 and m.panel.x+m.panel.w<=w and m.panel.y+m.panel.h<=h,"Upgrade panel leaves a big screen")
        assert(m.panel.w/math.min(w,860)>=.75,"Upgrade panel stays small on a big screen")
    end
    local s=L.screen(w,h,true)
    for i=1,4 do assert(s.ability[i].x+s.ability[i].w<=w and s.ability[i].y+s.ability[i].h<=h,"Ability leaves a big screen") end
end
print("Flight layout: 12 viewport heights, disjoint XP, progress, loadout, pause and ability bands passed")
return true
