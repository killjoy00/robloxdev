-- Aggregates Harness results into compact comparable statistics.
-- Pure Luau over plain tables; no Roblox services. Not shipped.
local Report={}
local Individual={solo=true,vault=true,haul=true,power=true}
Report.Metrics={"bank","objective","collected","claims","deposits","hot","hotBonus","hauls","lost","carryEnd","stall","stallBank","wait",
    "clusterBad","clusterOk","switches","contested","lostRaces","navFail","pathReq","avoidAdds","reversals","distance","recoveries","launches","shortcuts","purple","eventClaims","raw"}
local function round(x,p) local m=10^(p or 2); return math.floor(x*m+.5)/m end
local function stats(list)
    local n=#list; if n==0 then return {n=0} end
    local sum=0; for _,v in ipairs(list) do sum+=v end
    local mean=sum/n; local var=0
    for _,v in ipairs(list) do var+=(v-mean)^2 end
    local sorted=table.clone(list); table.sort(sorted)
    return {n=n,mean=round(mean),sd=round(math.sqrt(var/math.max(1,n-1))),p10=sorted[math.max(1,math.floor(n*.1))],p50=sorted[math.max(1,math.floor(n*.5))],p90=sorted[math.max(1,math.floor(n*.9))]}
end
local function shortcuts(seat) local n=0; for _,v in pairs(seat.routes or {}) do n+=v end; return n end
local function value(seat,key) if key=="shortcuts" then return shortcuts(seat) end return seat[key] or 0 end
local function bots(match) local out={}; for _,s in ipairs(match.seats) do if s.proxy=="" then table.insert(out,s) end end; return out end
local function means(seats)
    local out={}
    for _,key in ipairs(Report.Metrics) do
        local list={}; for _,s in ipairs(seats) do table.insert(list,value(s,key)) end
        out[key]=stats(list).mean
    end
    return out
end
local function rankOf(match,seat)
    local rank=1
    for _,other in ipairs(match.seats) do if other.objective>seat.objective then rank+=1 end end
    return rank
end
function Report.summary(results,filter)
    local all,allBots,allBot={},{},{}
    for _,r in ipairs(results) do
        if not r.error and (not filter or filter(r)) then
            table.insert(all,r)
            for _,s in ipairs(bots(r)) do table.insert(allBots,s) end
            if r.proxy=="" then table.insert(allBot,r) end
        end
    end
    local out={matches=#all,botSeats=#allBots,perBot=means(allBots)}
    -- Distribution and consistency of bot scores in all-bot matches.
    local banks,cv,zero,total,spread,top={},{},0,{},{},{}
    for _,r in ipairs(allBot) do
        local list,sum={},0
        for _,s in ipairs(r.seats) do table.insert(list,s.bank); table.insert(banks,s.bank); sum+=s.bank; if s.bank==0 then zero+=1 end end
        local st=stats(list); table.insert(total,sum)
        if st.mean>0 then table.insert(cv,st.sd/st.mean) end
        table.sort(list); table.insert(spread,list[#list]-list[1])
        if Individual[r.mode] and r.mode~="haul" then table.insert(top,list[#list]) end
    end
    local stallBy={}
    for _,s in ipairs(allBots) do for kind,v in pairs(s.stallBy or {}) do stallBy[kind]=(stallBy[kind] or 0)+v end end
    for kind,v in pairs(stallBy) do stallBy[kind]=round(v/math.max(1,#allBots)) end
    out.stallBy=stallBy
    out.allBot={matches=#allBot,bank=stats(banks),matchTotal=stats(total),withinMatchCV=stats(cv),maxMinSpread=stats(spread),zeroBankSeats=zero,matchBest=stats(top)}
    -- Modes and arenas (all-bot matches).
    out.byMode={}; out.byArena={}
    for _,key in ipairs({"mode","arena"}) do
        local groups={}
        for _,r in ipairs(allBot) do groups[r[key]]=groups[r[key]] or {}; for _,s in ipairs(r.seats) do table.insert(groups[r[key]],s) end end
        for name,seats in pairs(groups) do
            local m=means(seats)
            out[key=="mode" and "byMode" or "byArena"][name]={bank=m.bank,objective=m.objective,stall=m.stall,clusterBad=m.clusterBad,contested=m.contested,switches=m.switches,lostRaces=m.lostRaces,navFail=m.navFail,reversals=m.reversals,hot=m.hot,hauls=m.hauls}
        end
    end
    -- Robots by seat index: individual modes, all-bot matches.
    out.byRobot={}
    for index=1,6 do
        local seats,wins,matches={},0,0
        for _,r in ipairs(allBot) do
            if Individual[r.mode] then
                local winners=0; for _,s in ipairs(r.seats) do if s.won then winners+=1 end end
                for _,s in ipairs(r.seats) do
                    if s.index==index then table.insert(seats,s); matches+=1; if s.won then wins+=1/winners end end
                end
            end
        end
        local m=means(seats)
        out.byRobot[tostring(index)]={persona=seats[1] and seats[1].persona or "",matches=matches,winShare=round(wins/math.max(1,matches),3),bank=m.bank,objective=m.objective,stall=m.stall,clusterBad=m.clusterBad,hot=m.hot,hauls=m.hauls,contested=m.contested,
            deposits=m.deposits,avgDeposit=round(m.raw/math.max(.01,m.deposits),2),hotShare=round(m.hot/math.max(.01,m.deposits),3),purpleShare=round(m.purple/math.max(.01,m.claims),3),eventClaims=m.eventClaims,distance=m.distance}
    end
    -- Player-strategy proxies (scripted baseline code; not human skill).
    out.proxies={}
    for _,proxy in ipairs({"novice","typical","expert","idle"}) do
        local bank,rank,wins,botBank,n,obj={}, {},0,{},0,{}
        for _,r in ipairs(all) do
            if r.proxy==proxy and r.mode~="coop" then
                n+=1
                local winners=0; for _,s in ipairs(r.seats) do if s.won then winners+=1 end end
                for _,s in ipairs(r.seats) do
                    if s.proxy~="" then
                        table.insert(bank,s.bank); table.insert(obj,s.objective); table.insert(rank,rankOf(r,s))
                        if s.won then wins+=1/math.max(1,winners) end
                    else table.insert(botBank,s.bank) end
                end
            end
        end
        out.proxies[proxy]={matches=n,proxyBank=stats(bank).mean,proxyRank=stats(rank).mean,winShare=round(wins/math.max(1,n),3),botBank=stats(botBank).mean}
    end
    -- Co-op: shared goal outcomes and the proxy's share of the vault.
    local coop={botsOnly={n=0,success=0,shared={}},withProxy={n=0,success=0,shared={},proxyShare={},proxyBank={}}}
    for _,r in ipairs(all) do
        if r.mode=="coop" then
            local group=r.proxy=="" and coop.botsOnly or coop.withProxy
            group.n+=1; if r.coopShared>=r.coopGoal then group.success+=1 end
            table.insert(group.shared,r.coopShared)
            if r.proxy~="" then
                for _,s in ipairs(r.seats) do if s.proxy~="" then table.insert(group.proxyShare,s.bank/math.max(1,r.coopShared)); table.insert(group.proxyBank,s.bank) end end
            end
        end
    end
    out.coop={botsOnly={n=coop.botsOnly.n,success=coop.botsOnly.success,shared=stats(coop.botsOnly.shared).mean},
        withProxy={n=coop.withProxy.n,success=coop.withProxy.success,shared=stats(coop.withProxy.shared).mean,proxyShare=stats(coop.withProxy.proxyShare).mean,proxyBank=stats(coop.withProxy.proxyBank).mean}}
    -- Team balance.
    local margins={}
    for _,r in ipairs(allBot) do if r.mode=="teams" then table.insert(margins,math.abs(r.teamCyan-r.teamGold)) end end
    out.teamMargin=stats(margins).mean
    -- Server cost.
    local mean,p95,max=0,0,0
    for _,r in ipairs(all) do mean+=r.tickMean; p95+=r.tickP95; max=math.max(max,r.tickMax) end
    out.serverTickMs={mean=round(mean/math.max(1,#all),3),p95=round(p95/math.max(1,#all),3),max=round(max,2)}
    return out
end
return Report
