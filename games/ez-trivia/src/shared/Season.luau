local S={}
S.Events={
    {name="Classic Showdown",theme="studio"},
    {name="Movie & TV Night",theme="island",categories={"Movies","TV","Music","Books & Literature"}},
    {name="Sports Spotlight",theme="castle",categories={"Basketball","Football","Soccer"}},
    {name="Gaming Night",theme="space",categories={"Video Games","Inventions & Technology","Roblox","Gaming Culture","Internet Culture"}},
    {name="Science Lab",theme="space",categories={"Science","Inventions & Technology","Animals"}},
    {name="Around the World",theme="island",categories={"World Flags","Geography","History","Food & Drink"}},
    {name="Legends & Lore",theme="castle",categories={"Mythology & Legends","History","Art & Architecture"}},
    {name="Roblox & Internet",theme="space",categories={"Roblox","Internet Culture","Gaming Culture"}},
}
S.Bots={
    {id=-1,name="Bolt",personality="Fast & fearless",pace=.30,skill={easy=.85,medium=.58,hard=.29},color={85,166,255}},
    {id=-2,name="Pip",personality="Cheerful wildcard",pace=.48,skill={easy=.70,medium=.50,hard=.32},color={255,170,88}},
    {id=-3,name="Nova",personality="Patient strategist",pace=.56,skill={easy=.91,medium=.71,hard=.48},color={169,125,255}},
}
function S.event(matchNumber)
    return S.Events[(math.max(1,matchNumber)-1)%#S.Events+1]
end
function S.voteOptions(matchNumber)
    local out={}
    for offset=0,2 do
        local n=(math.max(1,matchNumber)-1+offset*2)%#S.Events+1
        table.insert(out,n)
    end
    return out
end
function S.voteWinner(options,votes)
    local counts={}
    for _,id in ipairs(options) do counts[id]=0 end
    for _,id in pairs(votes) do if counts[id]~=nil then counts[id]+=1 end end
    local best=options[1]
    for _,id in ipairs(options) do if counts[id]>counts[best] then best=id end end
    return best,counts
end
function S.distribution(choices,eligible)
    local counts={0,0,0,0}
    local skipped=0
    for _,id in ipairs(eligible) do
        local a=choices[id]
        if type(a)=="number" and counts[a]~=nil then counts[a]+=1 else skipped+=1 end
    end
    return counts,skipped
end
function S.podium(rows,winners,mode,played)
    local out={}
    local total=mode=="rapid" and 5 or mode=="survival" and played or 10
    for _,row in ipairs(rows) do if row.active and (table.find(winners,row.id) or row.attempts==total) then table.insert(out,row) end end
    table.sort(out,function(a,b)
        local aw,bw=table.find(winners,a.id)~=nil,table.find(winners,b.id)~=nil
        if aw~=bw then return aw end
        if a.points~=b.points then return a.points>b.points end
        return a.id<b.id
    end)
    return out
end
function S.botChoice(bot,tier,correct,rng)
    if rng:NextNumber() < (bot.skill[tier] or .5) then return correct end
    local n=rng:NextInteger(1,3)
    return n>=correct and n+1 or n
end
-- Decide all answers before any movement/timing draws. No bot reads another
-- bot's selection, the player's choice, or the current answer distribution.
function S.botChoices(ids,tier,correct,rng)
    local choices={}
    for _,bot in ipairs(S.Bots) do
        if table.find(ids,bot.id) then choices[bot.id]=S.botChoice(bot,tier,correct,rng) end
    end
    return choices
end
function S.botTiming(bot,duration,rng)
    -- Broadly overlapping thinking-time ranges preserve personalities without
    -- always making Nova the last mover. Leave time to land before lock.
    local travel=1.15+rng:NextNumber()*.40
    local delay=math.clamp(duration*(bot.pace+(rng:NextNumber()-.5)*.48),.65,math.max(.65,duration-travel-1))
    return delay,travel
end
function S.validPrediction(phase,competing,now,deadline,index,expected,answer)
    return phase=="question" and not competing and now<deadline and index==expected and type(answer)=="number" and answer%1==0 and answer>=1 and answer<=4
end
return S
