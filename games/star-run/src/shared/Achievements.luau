-- Verified live universe 10780526228. IDs from free-only creation/readback.
-- Eligibility is derived exclusively from settled, server-owned profiles.
local A={}
A.Order={"training","sector","campaign","convoy","hop"}
A.Specs={
    training={id=966320446803452,name="First Flight",description="Finish First Flight."},
    sector={id=1418348996168683,name="First Sector",description="Beat the Harvester in World 1."},
    campaign={id=3915407116518013,name="Sector Champion",description="Beat all four worlds solo."},
    convoy={id=1490911289797237,name="Convoy Victory",description="Win a Convoy run."},
    hop={id=3655253673920508,name="Gravity Hop",description="Land on all nine Gravity Hop pads in order."},
}
function A.eligible(p)
    local stats=p.stats or {}
    local world=stats.maxWorld or 0
    local eligible={}
    if p.firstFlightRewarded and type(p.firstFlightReceipt)=="string" and p.firstFlightReceipt~="" then eligible.training=true end
    if world>=1 then eligible.sector=true end
    if world>=4 then eligible.campaign=true end
    if p.coopVictory==true then eligible.convoy=true end
    if (p.bestHop or 0)>=1000 and p.bestHop<=60000 then eligible.hop=true end
    return eligible
end
-- Inject the platform service so duplicate checks, disabled badges and
-- transport failures can be tested without awarding real player badges.
function A.project(service,userId,id)
    local ok,has=pcall(service.UserHasBadgeAsync,service,userId,id)
    if not ok then return false end
    if has then return true end
    local infoOK,info=pcall(service.GetBadgeInfoAsync,service,id)
    if not infoOK or not info or not info.IsEnabled then return false end
    local awarded,result=pcall(service.AwardBadgeAsync,service,userId,id)
    return awarded and result==true
end
return A
