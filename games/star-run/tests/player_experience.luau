local L=require("../src/shared/FlightLayout")
local S=require("../src/shared/StationCinematics")
local P=require("../src/shared/StarportLayout")
local F=require("../src/shared/VisualFixtures")
local function inside(r,w,h)
    assert(r.w>0 and r.h>0 and r.x>=0 and r.y>=0 and r.x+r.w<=w+.001 and r.y+r.h<=h+.001,"out of bounds rectangle")
end
local function disjoint(list)
    for i,a in ipairs(list) do for j=i+1,#list do assert(not L.overlaps(a,list[j]),"overlap "..i.."/"..j) end end
end
local cases={{320,568},{360,740},{390,844},{430,932},{600,360},{740,320},{844,390},{960,240},{768,900},{1024,768},{1280,720},{1920,1080},{2560,1440}}
for _,size in ipairs(cases) do
    local w,h=size[1],size[2]
    local f=L.screen(w,h,true)
    local bands={f.header,f.core,f.detail,f.music,f.effects,f.hull,f.shield,f.status,f.viewport,f.xp,f.world,f.rail,f.loadout,f.pause}
    for _,a in ipairs(f.ability) do table.insert(bands,a);assert(a.h>=40 and a.w>=48) end
    for _,r in ipairs(bands) do inside(r,w,h) end
    disjoint(bands)
    if h<440 and w>=560 then
        assert(f.side and f.viewport.h>=h-10,"landscape playfield lost")
        assert(f.music.h>=44 and f.effects.h>=44,"audio touch target too short")
    end
    for _,defense in ipairs({false,true}) do
        local guide=L.guide(w,h,defense)
        inside(guide.panel,w,h)
        local parts={guide.title,guide.context,guide.skip}
        assert(guide.skip.h>=44 and #guide.choices==(defense and 2 or 1))
        for _,button in ipairs(guide.choices) do
            assert(button.h>=44 and button.w>=44,"training touch target too small")
            table.insert(parts,button)
        end
        for _,part in ipairs(parts) do inside(part,guide.panel.w,guide.panel.h) end
        disjoint(parts)
        assert(guide.context.h>=20,"training description unreadable")
    end
    local a=L.arena(f,true)
    for _,r in ipairs({a.convoy,a.warning,a.charge,a.boss,a.wing,a.cue}) do
        inside(r,w,h)
        assert(r.x>=f.viewport.x and r.y>=f.viewport.y and r.x+r.w<=f.viewport.x+f.viewport.w and r.y+r.h<=f.viewport.y+f.viewport.h)
    end
    disjoint({a.convoy,a.warning,a.charge,a.boss,a.wing,a.cue})
    for _,kind in ipairs({"pause","draft","hangar","results"}) do
        local m=L.modal(w,h,kind)
        inside(m.panel,w,h)
        local controls={m.title,m.list}
        if kind~="hangar" then table.insert(controls,m.context) end
        for _,group in ipairs({m.groups or {},m.tabs or {},m.tools or {}}) do for _,r in ipairs(group) do table.insert(controls,r) end end
        if m.resume then table.insert(controls,m.resume);assert(m.resume.h>=36) end
        for _,r in ipairs(controls) do inside(r,m.panel.w,m.panel.h) end
        disjoint(controls)
        assert(m.list.h>=25,"modal list too short")
    end
end
for _,kind in ipairs({"depart","recovery","returnShip"}) do
    local duration=S.Durations[kind]
    local crossed=false
    local last=nil
    for i=0,math.ceil(duration*60) do
        local t=math.min(duration,i/60)
        local f=S.sample(kind,t)
        assert(f.progress>=0 and f.progress<=1 and f.fov>=45 and f.fov<=70 and f.caption~="")
        if last then
            local p,q=last.p,f.p
            local dist=math.sqrt((p[1]-q[1])^2+(p[2]-q[2])^2+(p[3]-q[3])^2)
            assert(dist<1,"teleporting ship")
            if (p[3]-P.LaunchAperture.z)*(q[3]-P.LaunchAperture.z)<=0 then
                crossed=true
                assert(math.abs(q[1])<P.LaunchAperture.halfWidth-2 and q[2]<P.LaunchAperture.height-2 and f.gate>.9,"shutter or aperture not clear")
            end
        end
        last=f
    end
    assert(crossed and S.sample(kind,duration).done)
    local finish=S.sample(kind,duration)
    if kind=="recovery" then
        assert(finish.p[1]==P.RecoveryBay.x and finish.p[2]==P.RecoveryBay.y and finish.p[3]==P.RecoveryBay.z)
        assert(S.sample(kind,6.3).p[3]==finish.p[3],"no landing hold")
    elseif kind=="depart" then assert(finish.p[3]<P.LaunchAperture.z-40)
    else assert(finish.p[1]==P.Bay.x and finish.p[2]==P.Bay.y and finish.p[3]==P.Bay.z) end
end
for _,name in ipairs(F.Screens) do
    local s,previous=F.build(name)
    assert(s.practice and s.passId==0 and not s.premium and s.selectedShip=="vanguard")
    if name=="First Flight" or string.sub(name,1,8)=="Training" then
        assert(s.run and s.run.firstFlight)
        if name=="Training debrief" then assert(s.settled and s.profile.cores==15 and s.run.phase=="ended")
        else assert(not s.settled and s.profile.cores==0 and not s.profile.firstFlightSeen) end
        if name=="Training beam" then assert(s.run.phase=="guide" and s.run.beam>0) end
        if name=="Training draft" then assert(s.run.phase=="draft" and #s.run.offers==3) end
        if name=="First Flight" then assert(s.run.phase=="guide" and s.run.guideBeat=="autopilot") end
    else assert(s.profile.cores==25 and s.profile.firstFlightSeen) end
    if name=="Recovery" or name=="Ship docking" then assert(previous and previous.phase=="ended" and not s.run) end
    if name=="Upgrade draft" then assert(s.run.phase=="draft" and #s.run.offers==4) end
    if name=="Combat" then assert(s.run.phase=="combat" and #s.run.slots==4) end
    if name=="Paused build" or name=="Damage dealt" or name=="Damage taken" then assert(s.run.phase=="paused" and s.run.results) end
end
print("Player experience: 13 safe-area device layouts, four modal types, 26 touch-sized training layouts, continuous cinematic routes, 16 Studio fixture screens passed")
return true
