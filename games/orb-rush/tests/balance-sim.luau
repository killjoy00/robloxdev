-- Seeded planar approximation. Uses shipped score/claim/bot choices, but
-- deliberately does not claim to simulate Roblox physics, map geometry or humans.
local Rules=require("../src/shared/Rules")
local Match=require("../src/shared/Match")
local Sim={}
local function distance(x,z,xx,zz)
    return math.sqrt((x-xx)^2+(z-zz)^2)
end
local function random(seed)
    local n=seed
    return function() n=(n*48271)%2147483647; return n/2147483647 end
end
local profiles={
    novice={speed=15,threshold=6,bias=.55,think=.8,dash=7},
    typical={speed=20,threshold=10,bias=1,think=.35,dash=3.8},
    expert={speed=23,threshold=11,bias=1.25,think=.2,dash=3},
}
function Sim.run(seed,humans,style)
    local rng=random(seed); local seats=math.max(Rules.TargetPlayers,humans)
    local entries,orbs,scores={}, {}, {}
    local serial,spawned,removed,deposited,spent=0,0,0,0,0
    local function spawn(kind,x,z)
        if #orbs>=90 then return false end
        if not x then
            for _=1,30 do
                local xx,zz=rng()*102-51,rng()*102-51
                if (math.abs(xx)<35 or math.abs(xx)>49) and distance(xx,zz,0,0)>13 then
                    local valid=true
                    for _,orb in ipairs(orbs) do if distance(xx,zz,orb.x,orb.z)<3 then valid=false; break end end
                    if valid then x,z=xx,zz; break end
                end
            end
        end
        if not x then return false end
        for _,orb in ipairs(orbs) do if distance(x,z,orb.x,orb.z)<3 then return false end end
        local orb={x=x,z=z,kind=kind,active=true}
        table.insert(orbs,orb); spawned+=Rules.Orbs[kind]
        return true
    end
    for i=1,seats do
        local a=(i-1)*2*math.pi/seats
        local profile=i<=humans and profiles[style] or Match.BotProfiles[i-humans]
        local s=Rules.new(); scores[i]=s
        table.insert(entries,{id=i,slot=i,x=27*math.cos(a),z=27*math.sin(a),s=s,profile=profile,retarget=0,nextDash=0,boost=0,banking=false})
    end
    for _=1,Match.supply(seats) do spawn(Rules.kind(rng(),90)) end
    local triggers={}
    local events=0
    local activeSeconds=Rules.RoundSeconds
    local dt=.2
    for frame=0,math.floor(activeSeconds/dt)-1 do
        local now=frame*dt; local remaining=Match.remaining(now,activeSeconds)
        local e=Match.nextEvent(triggers,remaining)
        if e then
            events+=1
            local hx=rng()<.5 and -26 or 26
            local hz=rng()<.5 and -23 or 23
            for i=1,e.count do
                local a=i*2*math.pi/e.count; local radius=4+(i%2)*3
                spawn(i%3==0 and "purple" or "gold",hx+math.cos(a)*radius,hz+math.sin(a)*radius)
            end
        end
        for _,c in ipairs(entries) do
            local p=c.profile
            local toBank=distance(c.x,c.z,0,0)
            local bank=(c.banking and c.s.carry>0) or Match.shouldBank(c.s,p,toBank,remaining)
            c.banking=bank
            if bank then c.target=nil
            elseif now>=c.retarget or not c.target or not c.target.active then
                local target,utility=nil,-math.huge
                for _,orb in ipairs(orbs) do
                    local u=Match.targetUtility(p,c.s,orb.kind,distance(c.x,c.z,orb.x,orb.z),distance(orb.x,orb.z,0,0),remaining)
                    if u>utility then target,utility=orb,u end
                end
                c.target=target; c.retarget=now+p.think
                if not target and c.s.carry>0 then bank=true; c.banking=true end
            end
            local tx,tz=0,0
            if not bank and c.target and c.target.active then tx,tz=c.target.x,c.target.z end
            local d=distance(c.x,c.z,tx,tz)
            if d>.01 then
                if now>=c.nextDash and d>18 then c.nextDash=now+p.dash; c.boost=now+.28 end
                local speed=now<c.boost and 39 or p.speed
                local move=math.min(d,speed*dt)
                c.x+=(tx-c.x)/d*move; c.z+=(tz-c.z)/d*move
            end
        end
        for i=#orbs,1,-1 do
            local orb=orbs[i]
            for _,c in ipairs(entries) do
                -- Approximate .9 stud vertical separation from avatar root to pickup.
                c.distance=math.sqrt(distance(c.x,c.z,orb.x,orb.z)^2+.9^2)
            end
            local chosen=Match.claim(entries,orb.kind,serial,seats)
            if chosen then
                assert(Rules.collect(chosen.s,orb.kind)); serial+=1; removed+=Rules.Orbs[orb.kind]
                orb.active=false; table.remove(orbs,i)
            end
        end
        for _,c in ipairs(entries) do
            if distance(c.x,c.z,0,0)<=Rules.BankRadius then deposited+=Rules.deposit(c.s) end
            assert(c.s.carry>=0 and c.s.carry<=Rules.Capacity)
        end
        if Rules.canSpawn(remaining) then
            -- Approximate 0.8s respawn latency with a conservative one-per-0.2s budget.
            if frame%4==0 then
                for _=1,math.min(4,math.max(0,Match.supply(seats)-#orbs)) do spawn(Rules.kind(rng(),remaining)) end
            end
        end
    end
    local totalCarry,totalBank=0,0
    for _,s in pairs(scores) do totalCarry+=s.carry; totalBank+=s.bank end
    for _,orb in ipairs(orbs) do spent+=Rules.Orbs[orb.kind] end
    assert(totalBank==deposited and removed==totalBank+totalCarry and spawned==spent+removed,"point conservation")
    assert(events==4 and not Match.isActive("PLAYING",90,90),"round lifecycle")
    local winners=Rules.winners(scores)
    return {scores=scores,won=table.find(winners,1)~=nil,bank=totalBank,first=scores[1].bank,claims=serial,remainingCarry=totalCarry}
end
function Sim.report()
    local averages={}
    for _,style in ipairs({"novice","typical","expert"}) do
        local points,wins,claims,total,carry=0,0,0,0,0
        local min,max=math.huge,0
        for i=1,24 do
            local r=Sim.run(9000+i,1,style)
            points+=r.first; wins+=r.won and 1 or 0; claims+=r.claims; total+=r.bank; carry+=r.remainingCarry
            min=math.min(min,r.first); max=math.max(max,r.first)
            assert(r.bank>0 and r.claims>0,"empty competition")
        end
        averages[style]=points/24
        print(string.format("ORB_BALANCE_PROXY %s rounds=24 mean=%.1f range=%d-%d shared_or_solo_wins=%d claims_mean=%.1f total_bank_mean=%.1f unbanked_mean=%.1f",style,points/24,min,max,wins,claims/24,total/24,carry/24))
    end
    assert(averages.expert>averages.novice,"skill proxy separation missing")
    assert(averages.typical>20,"typical proxy failed to bank meaningful points")
    local all=0
    for i=1,12 do all+=Sim.run(10000+i,6,"typical").bank end
    print(string.format("ORB_BALANCE_PROXY six_typical rounds=12 total_bank_mean=%.1f",all/12))
    return averages
end
return Sim
