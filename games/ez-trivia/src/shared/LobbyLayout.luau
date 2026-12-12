-- Separate, permanent studio lobby outside every arena/theme footprint.
local L={}
L.Bounds={minX=-39,maxX=39,minZ=88,maxZ=148}
L.Spawn={x=0,z=133}
L.Gate={x=0,z=94}
-- Shared geometry contract for readable signs viewed from the central aisle.
L.Signage={stationY=10.7,stationHeight=2.8,stationDepth=1.25,stationTilt=9,showY=20.5,showHeight=9,showWidth=24,showZOffset=2.1,showTilt=12}
L.Stations={
    {id="practice",name="PRACTICE ARCADE",sub="3 questions • earn a chime",x=-25,z=101,color={94,231,196}},
    {id="daily",name="DAILY SHOW",sub="One official attempt",x=-25,z=117,color={101,169,255}},
    {id="club",name="CONTESTANT CLUB",sub="Missions • trophies • season",x=-25,z=133,color={174,132,255}},
    {id="prizes",name="PRIZE GALLERY",sub="Collect • unlock • equip",x=25,z=101,color={255,210,104}},
    {id="career",name="DRESSING ROOM",sub="Outfits • pets • effects",x=25,z=117,color={255,132,183}},
    {id="friends",name="FRIENDS LOUNGE",sub="Host a private show",x=25,z=133,color={110,218,243}},
}
L.Arcades={{id="lightning",name="LIGHTNING QUIZ",x=-16,z=96,color={255,161,85}},{id="flags",name="FLAG QUEST",x=-16,z=109,color={101,169,255}}}
L.Secrets={
    backstage={door={x=-32,z=143},center={x=-23,z=168},reward={x=-23,z=176},exit={x=-23,z=159},returnTo={x=-30,z=140}},
    vault={door={x=34,z=143},center={x=23,z=168},reward={x=23,z=176},exit={x=23,z=159},returnTo={x=31,z=140}},
}
L.Stars={studio={x=-34,z=94},spotlight={x=12,z=91},podium={x=33,z=110},seats={x=-34,z=140},host={x=7,z=144}}
-- Bottom-anchored ballot clear of the dock; no upper-left clickable controls.
function L.voteGeometry(w,h,dockHeight)
    local width=math.min(600,math.max(180,w-20))
    local cols=(width>=455 or (h<380 and width>=360)) and 4 or 2
    local gap=6
    local rowH=46
    local canvas=72+(4/cols)*rowH
    local header=52
    local hideDock=w<600 or h<420 or h-dockHeight-54<header+44
    local bottom=hideDock and 8 or dockHeight+48
    local available=h-bottom-6
    local height=math.min(available,header+canvas+4)
    local scrollHeight=math.max(0,height-header-4)
    local rects={}
    local function rect(name,x,y,rw,rh) rects[name]={x=x,y=y,w=rw,h=rh} end
    rect("title",8,3,width-84,44)
    rect("close",width-68,3,60,44)
    local bodyWidth=width-20
    local themeW=math.floor((bodyWidth-2*gap)/3)
    for i=1,3 do rect("theme"..i,8+(i-1)*(themeW+gap),0,themeW,44) end
    rect("modeTitle",8,49,bodyWidth,19)
    local modeW=math.floor((bodyWidth-(cols-1)*gap)/cols)
    for i=1,4 do rect("mode"..i,8+(i-1)%cols*(modeW+gap),72+math.floor((i-1)/cols)*rowH,modeW,44) end
    return {width=width,height=height,bottom=bottom,rects=rects,hideDock=hideDock,scroll={x=0,y=header,w=width,h=scrollHeight},canvas=canvas,overflow=canvas>scrollHeight}
end
function L.quickGeometry(w,h,count,touch,live)
    local target=touch and 48 or 35
    local available=live and touch and math.max(160,math.floor(w*.55)) or w-16
    local minW=touch and 52 or 66
    local cols=math.max(1,math.min(count,math.floor(available/minW)))
    if w<560 and not live then cols=math.min(cols,h<380 and 6 or 4) end
    local rows=math.max(1,math.ceil(count/cols))
    return {cols=cols,rows=rows,width=math.min(available,cols*(touch and 86 or 72)),height=rows*target,rowHeight=target}
end
-- In side-by-side play, keep the dock in the separate arena column,
-- above movement controls. Return geometry in screen-GUI coordinates.
function L.arenaDock(w,h,panelWidth,count)
    local available=math.max(52,w-panelWidth-22)
    local cols=math.max(1,math.min(count,math.floor(available/52)))
    local width=math.min(available,cols*86)
    local rows=math.max(1,math.ceil(count/cols))
    local height=rows*48
    return {cols=cols,rows=rows,width=width,height=height,rowHeight=48,x=8,y=3,scoreY=height+9}
end
function L.contains(x,z)
    local b=L.Bounds;if x>=b.minX and x<=b.maxX and z>=b.minZ and z<=b.maxZ then return true end
    for _,room in pairs(L.Secrets) do if math.abs(x-room.center.x)<=11 and math.abs(z-room.center.z)<=11 then return true end end
    return false
end
function L.canQueue(phase,participant)
    return not participant or phase=="waiting" or phase=="lobby" or phase=="results"
end
-- Auto is a continuing preference; one-time entry is consumed by admission,
-- and a skip expires at the next start boundary. Neither changes auto.
function L.queued(auto,once,skip)
    return once==true or (auto==true and skip~=true)
end
function L.enrollment(auto,once,skip,kind,value)
    if kind=="queue" then
        once=value==true;skip=value~=true
    elseif kind=="autoJoin" then
        auto=value==true
    end
    return auto==true,once==true,skip==true
end
function L.advance(once,skip,admitted)
    return once==true and not admitted,false
end
function L.eligible(auto,once,skip,departing,holding,daily,practice,private)
    return (private==true or L.queued(auto,once,skip)) and not departing and not holding and not daily and not practice
end
function L.spawn(index)
    return ((math.max(1,index)-1)%5-2)*3,L.Spawn.z+math.floor((math.max(1,index)-1)/5)%3*2
end
return L
