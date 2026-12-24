-- Versioned graph codec: DataStore-safe, preserving pack identity, sparse maps,
-- exact RNG, drafts and timers, and the infinity sentinel used by disabled events.
local C={}
C.Version=1
local phases={combat=true,paused=true,draft=true,evolution=true,intermission=true,merchant=true,rivalIntro=true,rivalVictory=true,fusionChoice=true,fusionSwap=true,guide=true,ejection=true,ended=true,signal=true,campaignChoice=true,endlessChoice=true,archiveIntro=true}
local function integer(n,min,max) return type(n)=="number" and n==n and n%1==0 and n>=min and n<=max end
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
local function scalar(v)
    local t=type(v)
    return t=="boolean" or (t=="string" and #v<=4096) or finite(v)
end
function C.encode(root)
    local nodes,seen={},{}
    local entries=0
    local function visit(v)
        if scalar(v) then return v end
        if v==math.huge then return {inf=1} elseif v==-math.huge then return {inf=-1} end
        assert(type(v)=="table","unsupported checkpoint value")
        if seen[v] then return {ref=seen[v]} end
        local id=#nodes+1;assert(id<=8192,"checkpoint node budget")
        local node={};nodes[id]=node;seen[v]=id
        for k,x in pairs(v) do
            assert(scalar(k),"unsupported checkpoint key")
            entries+=1;assert(entries<=30000,"checkpoint entry budget")
            table.insert(node,{k,visit(x)})
        end
        return {ref=id}
    end
    local r=visit(root)
    return {version=C.Version,nodes=nodes,root=r.ref}
end
function C.decode(data)
    assert(type(data)=="table" and data.version==C.Version and type(data.nodes)=="table","unsupported checkpoint version")
    local n=#data.nodes;assert(integer(n,1,8192) and integer(data.root,1,n),"invalid checkpoint graph")
    local tables={};for i=1,n do tables[i]={} end
    local count=0
    local function value(v)
        if scalar(v) then return v end
        assert(type(v)=="table","invalid checkpoint value")
        if v.inf==1 or v.inf==-1 then return v.inf*math.huge end
        assert(integer(v.ref,1,n),"invalid checkpoint reference");return tables[v.ref]
    end
    for i,node in ipairs(data.nodes) do
        assert(type(node)=="table","invalid checkpoint node")
        for _,entry in ipairs(node) do
            count+=1;assert(count<=30000,"checkpoint entry budget")
            assert(type(entry)=="table" and #entry==2 and scalar(entry[1]),"invalid checkpoint entry")
            assert(tables[i][entry[1]]==nil,"duplicate checkpoint key")
            tables[i][entry[1]]=value(entry[2])
        end
    end
    local s=tables[data.root]
    assert(phases[s.phase] and integer(s.world,1,4) and integer(s.stageClears,0,4) and integer(s.rng,1,2147483646) and integer(s.seed,1,2147483646) and finite(s.t) and s.t>=0 and finite(s.worldT) and s.worldT>=0,"invalid flight checkpoint")
    assert(s.mode=="campaign" or s.mode=="endless" or s.mode=="archive","invalid checkpoint mode")
    local Modes=if script then require(script.Parent.FlightModes) else require("./FlightModes")
    s.difficulty=s.difficulty or "normal";assert(Modes.Difficulties[s.difficulty],"invalid difficulty")
    if s.dailyDay~=nil then assert(Modes.validDay(s.dailyDay) and s.dailyVersion==Modes.Version and s.difficulty=="normal" and s.mode=="campaign" and not s.expeditions and not s.firstFlight,"invalid daily checkpoint") end
    if s.draftFlow~=nil then
        local Flow=if script then require(script.Parent.DraftFlow) else require("./DraftFlow")
        assert(not s.dailyDay and not s.firstFlight and Flow.Policies[s.draftFlow] and s.draftFlowVersion==Flow.Version and finite(s.lastDraftAt) and integer(s.earnedLevel,1,10000000) and integer(s.earnedXP,0,11) and integer(s.earnedNeed,3,12) and s.earnedXP<s.earnedNeed,"invalid draft flow checkpoint")
    end
    -- Flights saved before the curve have no version and finish on their original tables.
    if s.curve~=nil then
        local Curve=if script then require(script.Parent.Curve) else require("./Curve")
        assert(s.curve==Curve.Version and s.draftFlow==Curve.Draft and not s.dailyDay and not s.firstFlight and not s.coopSize,"invalid curve checkpoint")
    end
    -- Endless flights saved before Endless had its own areas finish on the old tables.
    if s.ascent~=nil then
        local Endless=if script then require(script.Parent.Endless) else require("./Endless")
        assert(s.ascent==Endless.Version and s.curve~=nil and s.mode=="endless" and integer(s.endlessDepth,1,100000),"invalid Endless checkpoint")
    end
    -- Flights saved before the busier opening finish on the original waves.
    if s.opening~=nil then
        local Opening=if script then require(script.Parent.Opening) else require("./Opening")
        assert(s.opening==Opening.Version and s.curve~=nil,"invalid opening checkpoint")
    end
    -- Flights saved before the autopilot course finish from the old fixed spot.
    s.px,s.pz,s.decoyX,s.decoyZ=s.px or 0,s.pz or 12,s.decoyX or 8,s.decoyZ or 12
    assert(finite(s.px) and finite(s.pz) and finite(s.decoyX) and finite(s.decoyZ),"invalid ship position")
    if s.course~=nil then
        local Course=if script then require(script.Parent.Course) else require("./Course")
        assert(s.course==Course.Version and Course.Movement[s.courseShip] and type(s.courseWing)=="boolean","invalid flight course")
    end
    assert(s.draftSerial==nil or integer(s.draftSerial,0,10000000),"invalid draft receipt")
    s.seenEnemies=s.seenEnemies or {}
    assert(type(s.shipId)=="string" and type(s.pilotId)=="string" and finite(s.hull) and finite(s.maxHull) and s.maxHull>0 and finite(s.shield) and finite(s.maxShield) and s.maxShield>0,"invalid flight loadout")
    for _,k in ipairs({"meta","director","engine","results","weaponRanks","abilityRanks","cooldowns","slots","enemies","bullets","friendly","mines","offers","routeHistory","routeOffers","prototypes","statuses","effects"}) do assert(type(s[k])=="table","missing checkpoint field "..k) end
    return s
end
function C.pack(id,sequence,run,tick)
    assert(type(id)=="string" and #id>0 and #id<100 and integer(sequence,1,10000000),"invalid checkpoint identity")
    return {id=id,sequence=sequence,tick=math.clamp(tick or 0,0,.999999),data=C.encode(run)}
end
function C.restore(record)
    assert(type(record)=="table" and type(record.id)=="string" and #record.id>0 and #record.id<100 and integer(record.sequence,1,10000000),"invalid checkpoint envelope")
    return C.decode(record.data),record.id,record.sequence,math.clamp(tonumber(record.tick) or 0,0,.999999)
end
return C
