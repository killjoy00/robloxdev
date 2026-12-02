-- Server-side persistent profile operations; intentionally free of Roblox services.
local Profile={}
local Run=if script then require(script.Parent.Run) else require("./Run")
local Campaign=Run.Campaign
local limits={maxWorld=4,maxPrevented=10000000,maxSeeker=10,maxArc=10,swarm=1}
local function bounded(v,max)
    return type(v)=="number" and v==v and v>=0 and v<=max and v%1==0
end
function Profile.clean(v)
    local p={cores=0,hangar={damage=0,hull=0,shield=0},receipts={},stats={maxWorld=0,maxPrevented=0,maxSeeker=0,maxArc=0,swarm=0},purchasedShips={}}
    if type(v)~="table" then return p end
    if type(v.cores)=="number" and v.cores==v.cores then p.cores=math.clamp(math.floor(v.cores),0,10000000) end
    if type(v.hangar)=="table" then
        for k in pairs(p.hangar) do
            local n=v.hangar[k]
            if type(n)=="number" and n==n then p.hangar[k]=math.clamp(math.floor(n),0,10) end
        end
    end
    if type(v.stats)=="table" then
        for id,max in pairs(limits) do if bounded(v.stats[id],max) then p.stats[id]=v.stats[id] end end
    end
    if type(v.purchasedShips)=="table" and v.purchasedShips.lancer==true then p.purchasedShips.lancer=true end
    if type(v.receipts)=="table" then
        local seen={}
        for _,id in ipairs(v.receipts) do
            if type(id)=="string" and #id>0 and #id<100 and not seen[id] then
                table.insert(p.receipts,id); seen[id]=true
            end
        end
        while #p.receipts>48 do table.remove(p.receipts,1) end
    end
    return p
end
function Profile.apply(old,operation,id,value)
    if type(id)~="string" or #id==0 or #id>=100 then return nil end
    local p=Profile.clean(old)
    if table.find(p.receipts,id) then return p end
    if operation=="reward" then
        local cores=value
        if type(value)=="table" then
            cores=value.cores
            for stat,max in pairs(limits) do
                if not bounded(value[stat],max) then return nil end
                p.stats[stat]=math.max(p.stats[stat],value[stat])
            end
        end
        if not bounded(cores,10000) then return nil end
        p.cores=math.min(10000000,p.cores+cores)
    elseif operation=="shipPurchase" then
        if type(value)~="string" then return nil end
        local ship=Campaign.Ships[value]
        if not ship or not ship.cost or Campaign.owned(p,value) or p.cores<ship.cost then return nil end
        p.cores-=ship.cost; p.purchasedShips[value]=true
    elseif operation=="purchase" then
        if type(value)~="string" then return nil end
        local rank=p.hangar[value]
        if rank==nil or rank>=10 or p.cores<Run.cost(rank) then return nil end
        p.cores-=Run.cost(rank); p.hangar[value]+=1
    else return nil end
    table.insert(p.receipts,id)
    while #p.receipts>48 do table.remove(p.receipts,1) end
    return p
end
return Profile
