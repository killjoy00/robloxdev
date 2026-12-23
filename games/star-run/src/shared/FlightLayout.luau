-- Shared pixel layout for flight HUD and modal controls. All measurements
-- describe safe-area-local pixels, not scaled fonts.
local L={}
local function rect(x,y,w,h) return {x=x,y=y,w=w,h=h} end
-- The part of space where ships fight, in studs. The pilot sits at z=12.
L.Field={w=28,h=47,z=-5}
local NoBleed={left=0,top=0,right=0,bottom=0}
-- Large monitors: keep messages compact instead of stretching a dark band.
function L.messages(s)
    local v=s.viewport
    if s.flight and v.w>520 then return v.x+math.floor((v.w-520)/2),520 end
    return v.x,v.w
end
-- In flight the battle covers the whole screen, including the strips outside the
-- safe area (`bleed`). Controls float over the parts where nothing fights.
local function flightScreen(s,bleed,convoy)
    local w,h=s.w,s.h
    local phone=h<440
    local m=phone and 8 or 12
    s.bleed=bleed or NoBleed;s.flight=true;s.compact=phone;s.narrow=true;s.margin=m;s.usable=w-m*2
    local function info(x,width)
        s.info=rect(x,4,width,78)
        s.header=rect(x+10,8,width-20,24);s.detail=rect(x+10,32,width-20,18)
        local worldW=math.floor((width-20)*.45)
        s.xp=rect(x+10,51,width-20-worldW-4,18);s.world=rect(x+width-10-worldW,51,worldW,18)
        s.rail=rect(x+10,72,width-20,4)
    end
    local fieldW=(h+s.bleed.top)*L.Field.w/L.Field.h
    local free=math.floor((w-fieldW)/2)-m-6
    if free>=150 then
        -- Wide screens leave both sides empty, so every control goes there.
        local col=math.min(free,phone and 200 or 264)
        local right=w-m-col
        s.side=true
        info(m,col)
        local audioH=phone and 44 or 34;local half=math.floor((col-6)/2)
        s.music=rect(m,88,half,audioH);s.effects=rect(m+half+6,88,col-half-6,audioH)
        local meter=phone and 18 or 22
        s.health=rect(m,h-m-meter*2-16,col,meter*2+16)
        s.hull=rect(m+6,s.health.y+6,col-12,meter);s.shield=rect(m+6,s.health.y+10+meter,col-12,meter)
        s.status=rect(m,s.health.y-26,col,22)
        local pauseW=convoy and 128 or 104
        s.pause=rect(w-m-pauseW,4,pauseW,44)
        local ah=62;s.abilityHeight=ah
        -- The first two slots sit nearest the thumb; three and four stack above.
        for i=1,4 do s.ability[i]=rect(right+((i-1)%2)*(half+6),h-m-ah-(i>2 and ah+6 or 0),half,ah) end
        s.viewport=rect(m+col+6,4,w-(m+col+6)*2,h-8)
        s.fit={top=-s.bleed.top,bottom=h}
        if convoy and phone and h>=292 then
            -- Convoy on a phone: the team sits under the pause button, news and the
            -- personal draft under the sound buttons. The middle is only the fight.
            local top=138;local bottom=s.status.y-4
            s.crew={
                roster=rect(right,54,col,math.min(112,s.ability[3].y-6-54)),
                notice=rect(m,top,col,math.min(44,bottom-44-4-top)),
                draft=rect(m,bottom-44,col,44),
            }
        end
        -- Boss messages use the empty middle of Roblox's top bar, clear of the boss.
        local x,width=L.messages(s)
        if s.bleed.top>=50 and x>=(s.bleed.freeLeft or 0)+4 and x+width<=(s.bleed.freeRight or w)-4 then s.lift=44 end
    else
        -- Tall windows stack slim rows above and below the fight instead.
        local pauseW=math.clamp(math.floor(s.usable*.3),88,128)
        info(m,s.usable-pauseW-6)
        s.pause=rect(w-m-pauseW,4,pauseW,44)
        s.music=rect(w-m-138,88,66,30);s.effects=rect(w-m-66,88,66,30)
        local ah=h<500 and 52 or 68;s.abilityHeight=ah
        local cell=math.floor((s.usable-12)/4)
        for i=1,4 do s.ability[i]=rect(m+(i-1)*(cell+4),h-6-ah,cell,ah) end
        local half=math.floor((s.usable-6)/2);local y=h-6-ah-26
        s.hull=rect(m,y,half,20);s.shield=rect(m+half+6,y,s.usable-half-6,20)
        s.health=rect(m-4,y-4,s.usable+8,28)
        s.status=rect(m,y-26,s.usable,20)
        s.viewport=rect(m,122,s.usable,s.status.y-126)
        s.fit={top=84,bottom=s.viewport.y+s.viewport.h+4}
    end
    -- Keep the pilot's ship above the cue line, and above the Convoy draft button.
    local rows=(convoy and not s.crew and 28 or 0)+30
    local gap=math.max(L.Field.h/(s.fit.bottom-s.fit.top),L.Field.w/s.viewport.w)
    s.fit.bottom-=math.max(0,(rows-3.8/gap)/.9)
    s.viewportTop=s.viewport.y;s.viewportBottom=s.viewport.y+s.viewport.h;s.viewportHeight=s.viewport.h
    return s
end
-- Studs shown top to bottom, and where the camera looks, so that the whole field
-- lands between s.fit.top and s.fit.bottom while the picture fills the screen.
function L.camera(s)
    local b=s.bleed;local W,H=s.w+b.left+b.right,s.h+b.top+b.bottom
    local top,bottom=s.fit.top+b.top,s.fit.bottom+b.top
    local unit=math.max(L.Field.h/(bottom-top),L.Field.w/s.viewport.w)
    return {unit=unit,span=unit*H,x=(W/2-b.left-s.w/2)*unit,z=L.Field.z+(H/2-(top+bottom)/2)*unit}
end
function L.screen(width,height,flight,bleed,convoy)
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
    -- Starport menus put Back where the title goes, clear of every menu button.
    local backW=narrow and 96 or 146
    s.back=rect(margin,headerY,backW,headerH+detailH-2)
    s.menuDetail=rect(margin+backW+10,detailY,s.detail.w-backW-10,detailH)
    if flight then return flightScreen(s,bleed,convoy) end
    return s
end
-- Boss, cue and Convoy overlays stay in the clear strip between the controls.
function L.arena(s,convoy)
    local v=s.viewport;local lift=s.lift or 0
    local x,w=L.messages(s);local y,h=v.y-lift,v.h+lift
    local crew=convoy and s.crew or nil
    if crew then convoy=false end
    local rosterH=convoy and math.min(45,math.floor(h*.24)) or 0
    local warningY=y+2+rosterH+(convoy and 3 or 0)
    return {
        grid=crew~=nil,
        convoy=crew and crew.roster or rect(x+3,y+2,w-6,math.max(1,rosterH)),
        warning=rect(x+4,warningY,w-8,24),
        charge=rect(x+12,warningY+25,w-24,4),
        boss=rect(x+12,warningY+31,w-24,5),
        notice=crew and crew.notice or rect(x+4,warningY+38,w-8,18),
        raid=rect(x+4,warningY+(crew and 38 or 58),w-8,18),
        wing=crew and crew.draft or rect(x+4,y+h-28,w-8,26),
        cue=rect(x+4,y+h-(convoy and 54 or 26),w-8,24),
        roomForNotice=warningY+56<=y+h-(convoy and 54 or 26)-2,roomForRaid=warningY+76<=y+h-(convoy and 54 or 26)-2,
    }
end
function L.footer(height) return L.screen(640,height) end
-- A large, clear primary Resume button and separate tabs. Hangar leaves the
-- navigation and station Back affordance accessible.
-- `count` is how many tool buttons a card list needs, or how many buttons sit
-- under the results.
function L.modal(width,height,kind,count)
    local s=L.screen(width,height);local w,h=s.w,s.h
    local margin=s.narrow and 8 or 18
    local mw=math.min(w-margin*2,860)
    local top=kind=="hangar" and h>=340 and (s.nav[1].y+s.nav[1].h+6) or 8
    local mh=math.max(1,h-top-8)
    if kind=="draft" then
        -- Cards rarely need a whole monitor. Keep them together in the middle.
        local cap=mw>=820 and (count==0 and 282 or 332) or mw>=560 and 420 or 660
        if mh>cap then top+=math.floor((mh-cap)/2);mh=cap end
    end
    local x=math.floor((w-mw)/2)
    local inner=math.clamp(math.floor(mw*.035),8,20)
    local iw=mw-inner*2
    local tiny=mh<280
    local headingH=tiny and 28 or 36
    local contextH=(tiny or kind=="draft") and 24 or 42
    local controlH=tiny and 34 or 44
    local y=6
    -- `covers`: too short to show the port buttons above the panel.
    local out={panel=rect(x,top,mw,mh),title=rect(inner,y,iw,headingH),compact=tiny,covers=kind=="hangar" and top==8}
    if out.covers then
        -- Short screens: "Back to port" takes the corner, so the title moves over.
        local from=s.back.x+s.back.w+10-x
        out.title=rect(from,y,mw-inner-from,headingH)
    end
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
        if count==2 then
            local half=math.floor((iw-6)/2)
            out.leave=rect(inner,endY-resumeH,half,resumeH)
            out.resume=rect(inner+half+6,endY-resumeH,iw-half-6,resumeH)
        end
        out.list=rect(inner,y,iw,math.max(1,out.resume.y-y-6))
    elseif kind=="pause" then
        local resumeH=tiny and 36 or 48
        local bw=math.floor((iw-8)/3)
        -- Tools: speed, suspend, music, sound effects.
        out.tools={}
        if mh<360 then
            -- Phones: one row of controls leaves the height to the build list.
            local tw=math.floor((iw-16)/5)
            for i=1,4 do out.tools[i]=rect(inner+(i-1)*(tw+4),endY-resumeH,tw,resumeH) end
            out.resume=rect(inner+4*(tw+4),endY-resumeH,iw-4*(tw+4),resumeH)
        else
            out.resume=rect(inner,endY-resumeH,iw,resumeH)
            local tw=math.floor((iw-12)/4)
            for i=1,4 do out.tools[i]=rect(inner+(i-1)*(tw+4),endY-resumeH-controlH-6,tw,controlH) end
        end
        local tabsY=y
        out.tabs={}
        for i=1,3 do out.tabs[i]=rect(inner+(i-1)*(bw+4),tabsY,bw,controlH) end
        y=tabsY+controlH+5
        out.list=rect(inner,y,iw,math.max(1,out.tools[1].y-y-6))
    else
        local tools=count or 3
        local bw=math.floor((iw-4*(tools-1))/math.max(1,tools))
        out.tools={}
        for i=1,tools do out.tools[i]=rect(inner+(i-1)*(bw+4),endY-controlH,bw,controlH) end
        out.list=rect(inner,y,iw,math.max(1,endY-(tools>0 and controlH+6 or 0)-y))
    end
    return out
end
-- Choices shown as upgrade cards: level-ups, evolutions and the picks after a boss.
function L.cards(r)
    if r.phase=="draft" or r.phase=="evolution" then return true end
    if r.phase~="intermission" then return false end
    return #r.prototypeOffers>0 or #r.mutationOffers>0 or (r.expeditions and not r.pendingDestination)==true
end
-- How many cards fit side by side, and how wide each one is. `oneRow` cards are
-- compared with each other, so they share one row or stack; others wrap.
L.CardGap=8
function L.columns(width,count,minimum,oneRow)
    local usable=width-12 -- the scroll bar and the card outlines
    local fit=math.max(1,math.floor((usable+L.CardGap)/(minimum+L.CardGap)))
    local columns=oneRow and (fit>=count and math.max(1,count) or 1) or fit
    return columns,math.floor((usable-L.CardGap*(columns-1))/columns)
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
