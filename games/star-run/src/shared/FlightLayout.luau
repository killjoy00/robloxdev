-- Shared pixel layout for flight HUD and modal controls. All measurements
-- describe safe-area-local pixels, not scaled fonts.
local L={}
local function rect(x,y,w,h) return {x=x,y=y,w=w,h=h} end
function L.screen(width,height)
    local w,h=math.max(240,math.floor(width)),math.max(240,math.floor(height))
    local compact=h<500;local narrow=w<480
    local margin=math.clamp(math.floor(w*.025),8,24)
    local usable=w-margin*2
    local gap=4
    local headerH=compact and 23 or 30
    local detailH=compact and 18 or 23
    local meterH=compact and 16 or 21
    local statusH=compact and 15 or 20
    local headerY=4
    local detailY=headerY+headerH+2
    local meterY=detailY+detailH+3
    local statusY=meterY+meterH+3
    local viewportTop=statusY+statusH+3
    local bottom=compact and 6 or 10
    local abilityHeight=compact and 52 or (narrow and 68 or 74)
    local abilityY=h-bottom-abilityHeight
    local textHeight=compact and 18 or 23
    local railHeight=4
    local footerHeight=textHeight*2+gap*2+railHeight
    local xpY=abilityY-footerHeight-5
    local railY=xpY+textHeight+gap
    local buildY=railY+railHeight+gap
    local viewportBottom=xpY-5
    local pauseW=math.clamp(math.floor(usable*.23),68,134)
    local infoW=usable-pauseW-8
    local abilityW=math.floor((usable-gap*3)/4)
    local meterW=math.floor((usable-gap)/2)
    local worldW=math.min(math.floor(infoW*.49),148)
    local audioW=narrow and 59 or 84
    local coreW=narrow and 96 or 136
    local navW=math.floor((usable-gap*4)/5)
    local s={
        w=w,h=h,compact=compact,narrow=narrow,margin=margin,usable=usable,
        header=rect(margin,headerY,usable-coreW-4,headerH),
        core=rect(w-margin-coreW,headerY,coreW,headerH),
        detail=rect(margin,detailY,usable-audioW*2-gap*2,detailH),
        music=rect(w-margin-audioW*2-gap,detailY,audioW,detailH),
        effects=rect(w-margin-audioW,detailY,audioW,detailH),
        hull=rect(margin,meterY,meterW,meterH),
        shield=rect(w-margin-meterW,meterY,meterW,meterH),
        status=rect(margin,statusY,usable,statusH),
        viewport=rect(margin,viewportTop,usable,math.max(1,viewportBottom-viewportTop)),
        xp=rect(margin,xpY,infoW-worldW-3,textHeight),
        world=rect(margin+infoW-worldW,xpY,worldW,textHeight),
        rail=rect(margin,railY,infoW,railHeight),
        loadout=rect(margin,buildY,infoW,textHeight),
        pause=rect(w-margin-pauseW,xpY,pauseW,footerHeight),
        ability={},nav={},
        viewportTop=viewportTop,viewportBottom=viewportBottom,viewportHeight=viewportBottom-viewportTop,
        xpY=xpY,textHeight=textHeight,railY=railY,railHeight=railHeight,buildY=buildY,
        footerHeight=footerHeight,abilityY=abilityY,abilityHeight=abilityHeight,
        cueY=viewportBottom-24,wingY=viewportBottom-30,wingCueY=viewportBottom-56,
    }
    for i=1,4 do s.ability[i]=rect(margin+(i-1)*(abilityW+gap),abilityY,abilityW,abilityHeight) end
    for i=1,5 do s.nav[i]=rect(margin+(i-1)*(navW+gap),meterY,navW,compact and 32 or 40) end
    return s
end
function L.footer(height) return L.screen(640,height) end
-- A large, clear primary Resume button and separate tabs. Hangar leaves the
-- navigation and station Back affordance accessible.
function L.modal(width,height,kind)
    local s=L.screen(width,height);local w,h=s.w,s.h
    local margin=s.narrow and 8 or 18
    local mw=math.min(w-margin*2,860)
    local top=kind=="hangar" and h>=340 and (s.nav[1].y+s.nav[1].h+6) or 8
    local bottom=kind=="hangar" and 64 or 8
    local mh=math.max(1,h-top-bottom)
    local x=math.floor((w-mw)/2)
    local inner=math.clamp(math.floor(mw*.035),8,20)
    local iw=mw-inner*2
    local tiny=mh<280
    local headingH=tiny and 28 or 36
    local contextH=tiny and 24 or 42
    local controlH=tiny and 34 or 44
    local y=6
    local out={panel=rect(x,top,mw,mh),title=rect(inner,y,iw,headingH),compact=tiny}
    y=y+headingH+3
    if kind=="hangar" then
        out.context=rect(inner,y,iw,1) -- hidden: category buttons give context.
        out.groups={}
        local bw=math.floor((iw-4*4)/5)
        for i=1,5 do out.groups[i]=rect(inner+(i-1)*(bw+4),y,bw,controlH) end
        y=y+controlH+5
    else
        out.context=rect(inner,y,iw,contextH);y=y+contextH+5
    end
    local endY=mh-6
    if kind=="pause" then
        local resumeH=tiny and 36 or 48
        local bw=math.floor((iw-8)/3)
        if tiny then
            out.resume=rect(inner+2*(bw+4),endY-resumeH,bw,resumeH)
            out.tools={rect(inner,endY-resumeH,bw,resumeH),rect(inner+bw+4,endY-resumeH,bw,resumeH)}
        else
            out.resume=rect(inner,endY-resumeH,iw,resumeH)
            local tw=math.floor((iw-6)/2)
            out.tools={rect(inner,endY-resumeH-controlH-6,tw,controlH),rect(inner+tw+6,endY-resumeH-controlH-6,iw-tw-6,controlH)}
        end
        local tabsY=y
        out.tabs={}
        for i=1,3 do out.tabs[i]=rect(inner+(i-1)*(bw+4),tabsY,bw,controlH) end
        y=tabsY+controlH+5
        out.list=rect(inner,y,iw,math.max(1,out.tools[1].y-y-6))
    else
        local bw=math.floor((iw-8)/3)
        out.tools={}
        for i=1,3 do out.tools[i]=rect(inner+(i-1)*(bw+4),endY-controlH,bw,controlH) end
        out.list=rect(inner,y,iw,math.max(1,endY-controlH-y-6))
    end
    return out
end
function L.overlaps(a,b)
    return a.x<b.x+b.w and b.x<a.x+a.w and a.y<b.y+b.h and b.y<a.y+a.h
end
return L
