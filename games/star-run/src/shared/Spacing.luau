-- Enemy ships keep their distance. Each needs room for its own hull, holds behind
-- a ship in its way, and slides around bosses. No random numbers are used.
local Campaign=if script then require(script.Parent.Campaign) else require("./Campaign")
local S={}
-- Half width and half length of each model.
S.Size={
    scout={1.55,1.15},fighter={1.75,1.4},drone={1.55,.95},gunship={2.75,1.9},sniper={1.3,2.1},interceptor={1.65,1.75},
    rusher={1.2,1.8},missile_bomber={2.0,1.3},carrier={2.45,2.4},shieldguard={2.35,1.7},minelayer={1.6,1.0},boulder={1.1,1.0},station={2.3,2.4},
    ion_frigate={1.8,1.65},corroder={1.6,1.3},disruptor={1.7,1.1},arc_spire={2.55,2.5},storm_weaver={1.8,1.5},
    forge_turret={2.2,2.2},slag_bomber={2.6,2.0},ember_hunter={1.95,1.5},splitter={1.8,1.3},splitling={1.15,.95},
    phase_stalker={2.15,1.45},void_lancer={1.45,2.3},gravity_sentinel={2.25,2.4},echo_carrier={2.6,2.45},
    archive_relay={1.7,1.7},archive_shard={1.25,1.75},archive_courier={1.8,1.6},
}
local fallback={1.8,1.6}
-- The gap behind a ship leaves room for its engine flames.
S.Gap={.25,.85}
S.Edge=13.9 -- half the width of a phone held upright
S.Front=1
-- Room kept clear around a boss and its side modules.
S.Boss={7.5,7}
function S.size(kind) return S.Size[kind] or fallback end
-- 1 means two hulls just touch with the gap between them; less means they overlap.
local function reach(x,z,a,o,b)
    local w,l=a[1]+b[1]+S.Gap[1],a[2]+b[2]+S.Gap[2]
    return math.sqrt(((x-o.x)/w)^2+((z-o.z)/l)^2),w,l
end
function S.step(s,dt)
    local ships,bosses,back={},{},{}
    for _,e in ipairs(s.enemies) do
        if Campaign.isBoss(e.kind) then
            e.z=math.min(-14,e.z+dt*e.speed*2.7);table.insert(bosses,e)
        elseif e.kind~="module" then table.insert(ships,e);back[e]=math.min(e.z,-20) end
    end
    for _,e in ipairs(ships) do
        local a=S.size(e.kind);local z=math.min(S.Front,e.z+dt*e.speed*2.7);local hold=false;local past=false
        for _,b in ipairs(bosses) do
            local side=e.x-b.x;local room=math.min(S.Edge-a[1],S.Boss[1]+a[1]);local deep=S.Boss[2]+a[2]
            if math.abs(z-b.z)<deep and math.abs(side)<room then
                local way=side==0 and (e.id%2==0 and 1 or -1) or (side>0 and 1 or -1)
                e.x=b.x+way*math.min(room,math.abs(side)+9*dt);hold=e.z<b.z and z>-20.5 -- wait on screen, behind the boss
            elseif e.z>=b.z+deep then back[e]=b.z+deep;past=true end
        end
        -- Ships still arriving always finish entering the screen.
        if not hold and e.z>-18 then
            for _,o in ipairs(ships) do
                if o~=e and (o.z>e.z or o.z==e.z and o.id<e.id) and reach(e.x,z,a,o,S.size(o.kind))<1 then hold=true;break end
            end
            -- Past a boss, a blocked ship moves inward if there is room, so the sides stay open.
            if hold and past and math.abs(e.x)>.5 then
                local x=e.x-math.min(4*dt,math.abs(e.x))*math.sign(e.x);local free=true
                for _,o in ipairs(ships) do if o~=e and reach(x,e.z,a,o,S.size(o.kind))<1 then free=false;break end end
                if free then e.x=x end
            end
        end
        if not hold then e.z=math.max(e.z,z) end
    end
    local limit=6*dt
    for _=1,2 do
        for i=1,#ships do
            local e=ships[i];local a=S.size(e.kind)
            for j=i+1,#ships do
                local o=ships[j]
                if math.abs(e.x-o.x)<6 and math.abs(e.z-o.z)<6 then
                    local d,w,l=reach(e.x,e.z,a,o,S.size(o.kind))
                    if d<1 then
                        local dx,dz=(e.x-o.x)/w,(e.z-o.z)/l
                        -- Older ships keep the front; equal positions still separate.
                        if math.abs(dx)<.02 then dx=e.id%2==0 and .02 or -.02 end
                        if math.abs(dz)<.05 then dz=.05 end
                        local n=math.sqrt(dx*dx+dz*dz);local push=(1-d)*.5
                        local px=math.clamp(dx/n*push*w,-limit,limit);local pz=math.clamp(dz/n*push*l,-limit,limit)
                        local first,second=e.rival and 0 or o.rival and 2 or 1,o.rival and 0 or e.rival and 2 or 1
                        e.x+=px*first;e.z+=pz*first;o.x-=px*second;o.z-=pz*second
                    end
                end
            end
        end
        for _,e in ipairs(ships) do
            local edge=S.Edge-S.size(e.kind)[1];e.x=math.clamp(e.x,-edge,edge)
            e.z=math.clamp(e.z,back[e],S.Front)
        end
    end
end
return S
