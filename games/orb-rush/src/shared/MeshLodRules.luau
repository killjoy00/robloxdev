-- Pure LOD selection with hysteresis. Low graphics chooses coarse silhouettes
-- earlier, but close high-detail architecture remains available.
local L={}
function L.thresholds(low,touch)
    if low then return 37,49 end
    if touch then return 57,73 end
    return 83,105
end
function L.coarse(distance,wasCoarse,low,touch)
    local enterHigh,enterLow=L.thresholds(low,touch)
    return wasCoarse and distance>enterHigh or not wasCoarse and distance>=enterLow
end
function L.scale(target,source)
    assert(source[1]>0 and source[2]>0 and source[3]>0)
    return math.min(math.max(target[1],target[3])/math.max(source[1],source[3]),target[2]/source[2])
end
return L
