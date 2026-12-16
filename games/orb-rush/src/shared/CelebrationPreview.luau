-- Locker preview of each podium celebration: the same rings and bursts the
-- client plays in WorldVisuals on a round win, scaled to the preview pedestal
-- and looped. Pure timing math (plain tables, no Roblox types) so CI can check it.
local C={}
C.Period=2.8 -- one celebration plus a short rest, then it plays again
C.Scale=.33 -- podium studs to preview studs
C.RingScale=.23 -- ring diameters (the widest, 42 studs, still fits the frame)
C.Balls=64 -- preview part pool: sparks
C.Rings=8 -- preview part pool: rings
local gold,cyan,purple={255,208,84},{66,230,255},{198,124,255}
local function hsv(h,s,v)
    local i=math.floor(h*6)%6; local f=h*6-math.floor(h*6)
    local p,q,t=v*(1-s),v*(1-f*s),v*(1-(1-f)*s)
    local rgb=({{v,t,p},{q,v,p},{p,v,t},{p,q,v},{t,p,v},{v,p,q}})[i+1]
    local r,g,b=rgb[1],rgb[2],rgb[3]
    return {math.floor(r*255+.5),math.floor(g*255+.5),math.floor(b*255+.5)}
end
C.hsv=hsv
local function add(v,x,y,z) return {v[1]+x,v[2]+y,v[3]+z} end
-- Events in podium studs: the podium floor is y=0 and the celebration centre
-- is 5 studs above it, as in WorldVisuals.
function C.events(id)
    local e={}
    local center={0,5,0}
    local floor={0,1,0} -- just above the pedestal top
    local function burst(at,pos,rgb,count,dist,duration,rise)
        table.insert(e,{kind="burst",at=at,pos=pos,rgb=rgb,count=count,dist=dist,duration=duration or .48,rise=rise})
    end
    local function ring(at,pos,rgb,size)
        table.insert(e,{kind="ring",at=at,pos=pos,rgb=rgb,size=size,duration=.55})
    end
    -- Every celebration: the shared victory sparkle, a gold floor ring and
    -- twelve gold/cyan sparks flung outward and up.
    ring(0,floor,gold,28)
    burst(0,center,gold,12,12,1.1,"celebration")
    if id=="rings" then
        for i=1,3 do ring(i*.18,floor,i%2==0 and cyan or gold,18+i*8) end
    elseif id=="comet" then
        for i=1,5 do burst(i*.12,add(center,(i-3)*4,4+i,0),purple,8,5) end
    elseif id=="prism" then
        for i=1,6 do burst(i*.10,center,hsv(i/6,.7,1),7,8+i) end
    elseif id=="fireworks" then
        for i=1,5 do local a=i*math.pi*2/5; burst(i*.15,add(center,math.cos(a)*8,5+i%3,math.sin(a)*8),hsv(i/5,.65,1),10,6) end
    elseif id=="crown" then
        for i=1,5 do ring(i*.12,{0,2.55+i*.7,0},i%2==0 and gold or cyan,18-i*2); burst(i*.12,add(center,0,i*.7,0),gold,6,4) end
    elseif id=="galaxy" then
        for i=1,5 do local a=i*math.pi*2/5; ring(i*.13,floor,i%2==0 and cyan or purple,10+i*4); burst(i*.13,add(center,math.cos(a)*6,2+i*.8,math.sin(a)*6),i%2==0 and cyan or purple,8,5+i) end
    elseif id=="supernova" then
        for i=1,4 do ring(i*.15,floor,gold,10+i*8); burst(i*.15,add(center,0,i*2,0),i%2==0 and purple or gold,12,5+i*2) end
    end
    return e
end
-- Quad-out easing, as the TweenInfo in WorldVisuals.
local function out(u) return 1-(1-u)*(1-u) end
-- Everything visible at time t (seconds into the loop), in preview studs:
-- {kind,pos={x,y,z},size,transparency,rgb}. Rings are flat discs (diameter).
function C.sample(events,t)
    local s=C.Scale
    local list={}
    for _,ev in ipairs(events) do
        local u=(t-ev.at)/ev.duration
        if u>=0 and u<1 then
            if ev.kind=="ring" then
                local size=2+(ev.size-2)*out(u)
                table.insert(list,{kind="ring",pos={ev.pos[1]*s,ev.pos[2]*s,ev.pos[3]*s},size=size*C.RingScale,transparency=.42+.58*out(u),rgb=ev.rgb})
            else
                local k=out(u)
                for i=1,ev.count do
                    local a=i*math.pi*2/ev.count
                    local up=ev.rise=="celebration" and (5+i%4) or (1.5+(i%3))
                    local p={ev.pos[1]+math.cos(a)*ev.dist*k,ev.pos[2]+up*k,ev.pos[3]+math.sin(a)*ev.dist*k}
                    local rgb=ev.rise=="celebration" and (i%2==0 and gold or cyan) or ev.rgb
                    local size=ev.rise=="celebration" and .5 or (.32+(.08-.32)*k)
                    table.insert(list,{kind="ball",pos={p[1]*s,p[2]*s,p[3]*s},size=math.max(.18,size*1.15),transparency=ev.rise=="celebration" and k or k*.9,rgb=rgb})
                end
            end
        end
    end
    return list
end
-- Victory arm lift for the mannequin, 0..1: up fast, hold, down before the rest.
function C.lift(t)
    if t<=0 or t>=2.3 then return 0 end
    if t<.25 then local u=t/.25; return u*u*(3-2*u) end
    if t>1.95 then local u=(2.3-t)/.35; return u*u*(3-2*u) end
    return 1
end
return C
