-- Pure rules: fixed team sizes, equal per-slot weighting and exact tie comparisons.
local T={Names={"RED","BLUE"},Colors={{246,87,109},{67,160,255}}}
function T.mode(number,humanCount,private)
    return not private and humanCount>=2 and number%2==0 and "team" or "classic"
end
function T.assign(ids,rng)
    local order=table.clone(ids)
    for i=#order,2,-1 do local j=rng:NextInteger(1,i);order[i],order[j]=order[j],order[i] end
    local teams,slots={}, {0,0}
    for i,id in ipairs(order) do
        local side=(i-1)%2+1;teams[id]=side;slots[side]+=1
    end
    return teams,slots
end
function T.summary(teams,slots,scores,eligible)
    local out={{points=0,size=slots[1],finishers=0},{points=0,size=slots[2],finishers=0}}
    for id,side in pairs(teams) do
        local s=scores[id]
        if s then
            out[side].points+=s.points
            if eligible[id] and s.attempts==10 then out[side].finishers+=1 end
        end
    end
    for _,row in ipairs(out) do row.average=row.size>0 and row.points/row.size or 0 end
    return out
end
function T.leader(summary)
    local a,b=summary[1],summary[2]
    if a.size==0 or b.size==0 then return 0 end
    local left,right=a.points*b.size,b.points*a.size
    if left==right then return 0 end
    return left>right and 1 or 2
end
function T.result(summary)
    local a,b=summary[1],summary[2]
    if a.size==0 or b.size==0 or a.finishers==0 or b.finishers==0 then return 0,"incomplete" end
    if a.points==0 and b.points==0 then return 0,"draw" end
    local side=T.leader(summary)
    if side==0 then return 0,"draw" end
    return side,"win"
end
function T.winners(teams,eligible,scores,side)
    local out={}
    if side==0 then return out end
    for id,team in pairs(teams) do
        if team==side and eligible[id] and scores[id] and scores[id].attempts==10 then table.insert(out,id) end
    end
    table.sort(out);return out
end
return T
