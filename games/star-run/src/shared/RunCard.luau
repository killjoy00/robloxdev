-- The facts on the run card, from the same snapshot as the rest of the results.
local Build=if script then require(script.Parent.Build) else require("./Build")
local Arsenal=if script then require(script.Parent.Arsenal) else require("./Arsenal")
local Campaign=if script then require(script.Parent.Campaign) else require("./Campaign")
local C={}
function C.number(n)
    local text=tostring(math.floor(n or 0));local out=string.gsub(string.reverse(text),"(%d%d%d)","%1,")
    return (string.gsub(string.reverse(out),"^,",""))
end
function C.time(t)
    local m=math.floor(t/60)
    if m>=60 then return string.format("%d:%02d:%02d",math.floor(m/60),m%60,math.floor(t%60)) end
    return string.format("%d:%02d",m,math.floor(t%60))
end
function C.place(r)
    if r.mode=="archive" then return "Silent Archive" end
    if r.mode=="endless" then return "Endless "..math.max(1,r.endlessDepth or 0,r.endlessCleared or 0) end
    return "World "..r.world
end
function C.build(r,simulator)
    local ship=r.personalShipId or r.shipId
    local kind=simulator and "Simulator" or r.coop and "Convoy" or r.dailyDay and "Daily" or r.difficulty~="normal" and string.upper(string.sub(r.difficulty,1,1))..string.sub(r.difficulty,2) or nil
    local weapons={}
    for _,id in ipairs(Build.WeaponOrder) do
        local rank=r.weaponRanks[id]
        if rank and rank>0 then
            local detail="Rank "..rank
            for _,spec in ipairs(Arsenal.Evolutions[id] or {}) do if r.evolutions[id]==spec.id then detail=spec.name end end
            table.insert(weapons,{id=id,name=Build.Weapons[id].name,detail=detail})
        end
    end
    return {ship=ship,title=Campaign.Ships[ship].name..(kind and " · "..kind or ""),weapons=weapons,
        stats={{"Reached",C.place(r)},{"Time",C.time(r.t)},{"Score",C.number(r.score)}}}
end
-- Everything on the card in design pixels. Wide cards fit a phone held sideways
-- without scrolling; narrow ones put the facts under the ship.
function C.layout(width,weapons)
    local wide=width>=440
    local out={stats={},weapons={}}
    local x,y,w=10,8,width-20
    if wide then
        out.ship={x=8,y=8,w=104,h=102};x=124;w=width-x-8
        out.title={x=x,y=6,w=w,h=24};y=32
    else
        out.ship={x=8,y=8,w=78,h=70}
        out.title={x=96,y=30,w=width-104,h=26};y=84
    end
    local third=math.floor(w/3)
    for i=1,3 do out.stats[i]={x=x+(i-1)*third,y=y,w=third-6,h=43} end
    y+=47
    local across=wide and 4 or 2
    local cell=math.floor(w/across)
    for i=1,weapons do
        out.weapons[i]={x=x+(i-1)%across*cell,y=y+math.floor((i-1)/across)*36,w=cell-4,h=31}
    end
    out.h=y+math.ceil(math.max(1,weapons)/across)*36-5+8
    return out
end
return C
