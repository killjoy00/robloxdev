-- Shared pixel layout for flight HUD and modal controls. All measurements
-- describe safe-area-local pixels, not scaled fonts.
local L={}
local function rect(x,y,w,h) return {x=x,y=y,w=w,h=h} end
function L.screen(width,height,flight)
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
    -- A phone in landscape has too little height for stacked HUD bands.
    -- Use side columns only in flight; preserve the hangar navigation layout.
    if flight and h<440 and w>=560 then
        local m=8;local left=math.clamp(math.floor(w*.23),126,174);local right=math.clamp(math.floor(w*.23),126,180)
        local rightX=w-m-right;local infoX=m
        local viewX=m+left+6
        s.side=true;s.compact=true;s.narrow=true
        s.header=rect(infoX,4,left,24);s.core=rect(infoX,30,left,20)
        s.detail=rect(infoX,52,left,20)
        local aw=math.floor((left-4)/2)
        -- Side layout has vertical room: give audio controls real touch targets.
        s.music=rect(infoX,75,aw,44);s.effects=rect(infoX+aw+4,75,left-aw-4,44)
        s.hull=rect(infoX,122,left,18);s.shield=rect(infoX,143,left,18)
        s.status=rect(infoX,164,left,17)
        local ww=math.floor(left*.48)
        s.xp=rect(infoX,185,left-ww-3,20);s.world=rect(infoX+left-ww,185,ww,20)
        s.rail=rect(infoX,208,left,4);s.loadout=rect(infoX,216,left,21)
        s.viewport=rect(viewX,4,rightX-viewX-6,h-8)
        local ah=math.floor((h-8-40-4*4)/4)
        s.abilityHeight=ah
        for i=1,4 do s.ability[i]=rect(rightX,4+(i-1)*(ah+4),right,ah) end
        s.pause=rect(rightX,h-44,right,40)
        s.viewportTop=s.viewport.y;s.viewportBottom=s.viewport.y+s.viewport.h;s.viewportHeight=s.viewport.h
        s.cueY=s.viewportBottom-24;s.wingY=s.viewportBottom-30;s.wingCueY=s.viewportBottom-56
    end
    return s
end
-- Internal flight overlays stay within the arena rather than covering header controls.
function L.arena(s,convoy)
    local v=s.viewport;local x,y,w,h=v.x,v.y,v.w,v.h
    local rosterH=convoy and math.min(45,math.floor(h*.24)) or 0
    local warningY=y+2+rosterH+(convoy and 3 or 0)
    return {
        convoy=rect(x+3,y+2,w-6,math.max(1,rosterH)),
        warning=rect(x+4,warningY,w-8,24),
        charge=rect(x+12,warningY+25,w-24,4),
        boss=rect(x+12,warningY+31,w-24,5),
        notice=rect(x+4,warningY+38,w-8,18),
        raid=rect(x+4,warningY+58,w-8,18),
        wing=rect(x+4,y+h-28,w-8,26),
        cue=rect(x+4,y+h-(convoy and 54 or 26),w-8,24),
        roomForNotice=warningY+56<=y+h-(convoy and 54 or 26)-2,roomForRaid=warningY+76<=y+h-(convoy and 54 or 26)-2,
    }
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
    if kind=="results" then
        local resumeH=tiny and 36 or 48
        local bw=math.floor((iw-12)/4)
        out.tabs={}
        for i=1,4 do out.tabs[i]=rect(inner+(i-1)*(bw+4),y,bw,controlH) end
        y=y+controlH+5
        out.resume=rect(inner,endY-resumeH,iw,resumeH)
        out.list=rect(inner,y,iw,math.max(1,out.resume.y-y-6))
    elseif kind=="pause" then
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
-- First Flight is the highest-value touch path. A compact dialog with
-- fixed-height actions is safer than proportional buttons in landscape.
function L.guide(width,height,defense)
    local w,h=math.max(240,math.floor(width)),math.max(240,math.floor(height))
    local mw=math.min(w-16,720)
    local mh=math.min(h-16,defense and 310 or 270)
    local inner=12;local iw=mw-inner*2
    local buttonH=44;local gap=6
    local side=defense and mw>=520
    local rows=defense and not side and 3 or 2
    local last=mh-10-buttonH
    local first=last-(rows-1)*(buttonH+gap)
    local controls={rect(inner,first,iw,buttonH)}
    if defense then
        if side then
            local half=math.floor((iw-gap)/2)
            controls[1]=rect(inner,first,half,buttonH)
            controls[2]=rect(inner+half+gap,first,iw-half-gap,buttonH)
        else
            controls[2]=rect(inner,first+buttonH+gap,iw,buttonH)
        end
    end
    return {
        panel=rect(math.floor((w-mw)/2),math.floor((h-mh)/2),mw,mh),
        title=rect(inner,8,iw,30),context=rect(inner,42,iw,math.max(1,first-48)),
        choices=controls,skip=rect(inner,last,iw,buttonH),
    }
end
function L.overlaps(a,b)
    return a.x<b.x+b.w and b.x<a.x+a.w and a.y<b.y+b.h and b.y<a.y+a.h
end
return L
