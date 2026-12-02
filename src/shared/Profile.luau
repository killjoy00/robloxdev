-- Server-side persistent profile operations; intentionally free of Roblox services.
local Profile={}
local Run=if script then require(script.Parent.Run) else require("./Run")
function Profile.clean(v)
    local p={cores=0,hangar={damage=0,hull=0,shield=0},receipts={}}
    if type(v)~="table" then return p end
    if type(v.cores)=="number" and v.cores==v.cores then p.cores=math.clamp(math.floor(v.cores),0,10000000) end
    if type(v.hangar)=="table" then
        for k in pairs(p.hangar) do
            local n=v.hangar[k]
            if type(n)=="number" and n==n then p.hangar[k]=math.clamp(math.floor(n),0,10) end
        end
    end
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
        if type(value)~="number" or value~=value or value<0 or value>10000 or value%1~=0 then return nil end
        p.cores=math.min(10000000,p.cores+value)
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
