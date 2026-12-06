-- Verified live universe 10780526228. IDs from free-only creation/readback.
-- Eligibility is derived exclusively from settled, server-owned profiles.
local A={}
A.Order={"training","sector","campaign","convoy","hop"}
A.Specs={
    training={id=966320446803452,name="First Flight",description="Complete First Flight and recover your training grant."},
    sector={id=1418348996168683,name="First Sector",description="Defeat the Harvester and clear your first campaign sector."},
    campaign={id=3915407116518013,name="Sector Champion",description="Clear all four sectors of the solo campaign."},
    convoy={id=1490911289797237,name="Convoy Victory",description="Complete a victorious cooperative expedition."},
    hop={id=3655253673920508,name="Gravity Hop",description="Complete all nine Gravity Hop platforms in order."},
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
return A
