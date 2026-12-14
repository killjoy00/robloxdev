-- Additional connectors connect existing raised side decks to interior routes.
-- No extra pickups, pads, score multipliers, or changes to existing spawns.
local R={}
local heights={stadium=4,sky=6,temple=3,reactor=5,frost=4,harbor=3}
local offsets={stadium=0,sky=11,temple=0,reactor=6,frost=-9,harbor=8}
function R.connectors(id)
    local out={}
    for side=-1,1,2 do
        local z=offsets[id]*side
        table.insert(out,{from={29*side,.35,z+side*19},to={36.7*side,heights[id]-.35,z+side*8},width=5.4})
        if id=="sky" then table.insert(out,{bridge={42*side,heights[id]-.5,z},size={5,1,6.4}}) end
    end
    return out
end
-- Candidate reorientation screen for the current clear-ground movement
-- model. Zero approach/egress detour, zero wait, and perfect alignment are
-- deliberately generous to each device. These are modeled estimates, not
-- observed human travel times or a bound on arbitrary new arena geometry.
R.BankSavingMinimum=1.5
R.BankSavingTargetMax=2.5
function R.reviewShortcuts(identity,mechanic,walkSpeed,railSpeed,bankRadius,gravity,shuttleHalf)
    local radial=math.sqrt(2)*49-bankRadius
    local railSaving=radial*(1/walkSpeed-1/railSpeed)
    local maxHeight=0
    for _,ring in ipairs(identity.rings) do maxHeight=math.max(maxHeight,ring[5] or 0) end
    local flight=(identity.vertical+math.sqrt(identity.vertical^2+2*gravity*maxHeight))/gravity
    -- Count the entire existing boost window, including any post-landing
    -- remainder, and the flight if longer; do not sum overlapping windows.
    local ringSaving=math.max(identity.glide or 1.25,flight)*(railSpeed/walkSpeed-1)
    local shuttleSaving=mechanic.kind=="shuttle" and (2*shuttleHalf/walkSpeed-.38*mechanic.period) or nil
    local audit={minimum=R.BankSavingMinimum,railSaving=railSaving,ringSaving=ringSaving,shuttleSaving=shuttleSaving,
        railLength=radial,ringFlight=flight,model="perfect bankward alignment; clear walk; no waiting"}
    audit.qualified=railSaving>=audit.minimum or ringSaving>=audit.minimum or (shuttleSaving~=nil and shuttleSaving>=audit.minimum)
    return audit
end
return R
