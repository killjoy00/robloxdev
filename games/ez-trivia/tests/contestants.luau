local S=require("../src/shared/ContestantStyle")
local used={}
for id=0,5 do
    local p=S.palette(id)
    assert(p==S.palette(id+6))
    assert(not used[p.name]);used[p.name]=true
    for _,rgb in ipairs({p.base,p.accent}) do
        assert(#rgb==3)
        for _,v in ipairs(rgb) do assert(v>=0 and v<=255) end
    end
end
assert(S.palette(-1)==S.palette(1))
local text,tone=S.badge("idle");assert(text=="CONTESTANT" and tone=="accent")
text,tone=S.badge("idle",{streak=4});assert(text=="4 ANSWER STREAK" and tone=="accent")
text,tone=S.badge("correct",{streak=5},200);assert(text=="+200 PTS  /  5 STREAK" and tone=="green")
text,tone=S.badge("miss",{streak=0});assert(text=="NEXT QUESTION" and tone=="muted")
text,tone=S.badge("champion");assert(text=="SHOWDOWN CHAMPION" and tone=="gold")
print("Contestant presentation: six stable palettes, bounded RGB, and phase-specific badges passed")
