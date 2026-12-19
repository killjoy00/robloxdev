-- Owner-approved clean start for hot-bank scoring. These are fixed storage
-- identities, not live-tunable values. Never import or query the old era.
local S={}
S.profileNamespace="OrbRushHotBankProfiles_v1"
S.soloNamespace="OrbRushHotBankSoloBest_v1"
function S.careerKey(id) return "career:p:"..id end
function S.soloScope(kind,week)
    return kind=="global" and "all" or ("week_"..week)
end
return S
