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
local cases={{320,568},{360,740},{390,844},{430,932},{568,300},{600,360},{666,316},{740,320},{844,390},{960,240},{768,900},{1024,768},{1280,720},{1920,1080},{2560,1440}}
for _,size in ipairs(cases) do
    local w,h=size[1],size[2]
    -- With and without the strips a notch and Roblox's top bar take away.
    for _,bleed in ipairs({{left=0,top=0,right=0,bottom=0},{left=62,top=58,right=62,bottom=21},{left=44,top=58,right=0,bottom=0}}) do
        for _,convoy in ipairs({false,true}) do
            local f=L.screen(w,h,true,bleed,convoy)
            local controls={f.info,f.health,f.pause,f.music,f.effects,f.status,f.viewport}
            for _,a in ipairs(f.ability) do table.insert(controls,a);assert(a.h>=44 and a.w>=48,"ability touch target") end
            for _,r in ipairs(controls) do inside(r,w,h) end
            disjoint(controls)
            local readouts={f.header,f.detail,f.xp,f.world,f.rail,f.hull,f.shield}
            for _,r in ipairs(readouts) do inside(r,w,h) end
            disjoint(readouts)
            assert(f.pause.h>=44)
            if h<440 then assert(f.side and f.music.h>=44 and f.effects.h>=44,"phone controls") end
            -- Every spot where ships fight is on screen, clear of the side controls.
            local v=L.camera(f);local cx,cy=bleed.left+w/2-bleed.left,(h+bleed.top+bleed.bottom)/2-bleed.top
            local function sx(x) return cx+x/v.unit end
            local function sy(z) return cy+(z-v.z)/v.unit end
            assert(sx(-14)>=f.viewport.x-1 and sx(14)<=f.viewport.x+f.viewport.w+1,"field meets the side controls")
            assert(sy(-28.5)>=f.fit.top-1 and sy(18.5)<=f.fit.bottom+1,"field leaves the clear area")
            local a=L.arena(f,convoy)
            assert(sy(14.6)<=a.cue.y+1,"cue covers the pilot's ship at "..w.."x"..h)
            for _,r in ipairs({a.warning,a.charge,a.boss,a.cue}) do
                assert(r.x>=f.viewport.x and r.y>=f.viewport.y-(f.lift or 0) and r.x+r.w<=f.viewport.x+f.viewport.w and r.y+r.h<=f.viewport.y+f.viewport.h)
            end
            -- Convoy on phones keeps the team, news and draft button out of the fight.
            if h<440 and h>=292 then assert((f.crew~=nil)==convoy,"phone Convoy layout") end
            if f.crew then
                local crew={f.crew.roster,f.crew.notice,f.crew.draft}
                assert(f.crew.draft.h>=44 and f.crew.roster.h>=88 and f.crew.roster.w>=144,"Convoy touch targets")
                assert(f.crew.notice.h>=18)
                for _,r in ipairs(crew) do inside(r,w,h);table.insert(controls,r) end
                disjoint(controls)
            end
            assert((f.lift or 0)<bleed.top or not f.lift,"messages leave the screen")
            -- A boss reaches seven studs above its z=-14 station.
            if f.lift and (not convoy or f.crew) and h>=300 then assert(a.boss.y+a.boss.h<=sy(-20),"boss bar covers the boss at "..w.."x"..h) end
        end
    end
    local f=L.screen(w,h,true,nil,true)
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
        assert(f.crew or r.x>=f.viewport.x and r.y>=f.viewport.y and r.x+r.w<=f.viewport.x+f.viewport.w and r.y+r.h<=f.viewport.y+f.viewport.h)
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
-- Upgrade cards: every tool count and both results buttons fit, and three
-- choices sit side by side on a phone held sideways.
for _,size in ipairs({{375,667},{667,375},{320,568},{568,320},{844,390},{1024,768},{1920,1080}}) do
    local w,h=size[1],size[2]
    for count=0,3 do
        for _,kind in ipairs({"draft","hangar"}) do
            local m=L.modal(w,h,kind,count)
            assert(#m.tools==count);inside(m.panel,w,h);inside(m.list,m.panel.w,m.panel.h)
            local parts={m.title,m.list};for _,r in ipairs(m.tools) do inside(r,m.panel.w,m.panel.h);assert(r.w>=70 and r.h>=34);table.insert(parts,r) end
            disjoint(parts)
            if kind=="hangar" then
                local back=L.screen(w,h).back
                assert(not L.overlaps(back,{x=m.panel.x+m.title.x,y=m.panel.y+m.title.y,w=m.title.w,h=m.title.h}),"title is under Back to port")
                assert(m.title.w>=120)
            end
        end
    end
    local m=L.modal(w,h,"results",2);disjoint({m.leave,m.resume,m.list});inside(m.leave,m.panel.w,m.panel.h);assert(m.leave.w>=130)
    for count=1,4 do
        local list=L.modal(w,h,"draft",0).list
        local columns,width=L.columns(list.w,count,130,true)
        assert(columns==1 or columns==count);assert(width*columns+L.CardGap*(columns-1)<=list.w and width>=130)
        if w>=568 and count==3 or w>=667 then assert(columns==count,"choices share one row") end
    end
end
local Icons=require("../src/shared/UpgradeIcons")
local Upgrades=require("../src/shared/Run")
for _,u in ipairs(Upgrades.Upgrades) do assert(Icons.get(u.id,u.ability and Upgrades.Abilities.ById[u.id]),"no icon: "..u.id) end
for id in pairs(Upgrades.Choices.Prototypes) do assert(Icons.get(id),"no icon: "..id) end
for id in pairs(Upgrades.Expeditions.Specs) do assert(Icons.get(id),"no icon: "..id) end
-- Every choice made during a run uses the card layout, except once a route is picked.
local Fixtures=require("../src/shared/VisualFixtures")
for screen,cards in pairs({["Upgrade draft"]=true,["Prototype lab"]=true,["Mutation lab"]=true,["Route choice"]=true,Combat=false,["Paused build"]=false,["Run results"]=false}) do
    assert(L.cards(Fixtures.build(screen).run)==cards,screen)
end
local picked=Fixtures.build("Route choice").run;picked.pendingDestination="shipyard";assert(not L.cards(picked))
local groups={}
for _,u in ipairs(Upgrades.Meta.Hangar) do assert(Icons.get(u.id),"no icon: "..u.id);groups[u.group]=(groups[u.group] or 0)+1 end
for group,count in pairs(groups) do assert(count<=14,"the Hangar page holds 14 cards: "..group) end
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
    assert(s.practice and next(s.passes)==nil and not s.premium and s.selectedShip=="vanguard")
    if name=="First Flight" or string.sub(name,1,8)=="Training" then
        assert(s.run and s.run.firstFlight)
        if name=="Training debrief" then assert(s.settled and s.profile.cores==15 and s.run.phase=="ended")
        else assert(not s.settled and s.profile.cores==0 and not s.profile.firstFlightSeen) end
        if name=="Training beam" then assert(s.run.phase=="guide" and s.run.beam>0) end
        if name=="Training draft" then assert(s.run.phase=="draft" and #s.run.offers==3) end
        if name=="First Flight" then assert(s.run.phase=="combat" and s.run.guideBeat=="autopilot") end
    else assert(s.profile.cores==25 and s.profile.firstFlightSeen) end
    if name=="Recovery" or name=="Ship docking" then assert(previous and previous.phase=="ended" and not s.run) end
    if name=="Upgrade draft" then assert(s.run.phase=="draft" and #s.run.offers==4) end
    if name=="Combat" then assert(s.run.phase=="combat" and #s.run.slots==4) end
    if name=="Paused build" or name=="Damage dealt" or name=="Damage taken" then assert(s.run.phase=="paused" and s.run.results) end
end
print("Player experience: 15 safe-area device layouts, four modal types, 30 touch-sized training layouts, continuous cinematic routes, 16 Studio fixture screens passed")
require("./arrival")
require("./referral")
return true
