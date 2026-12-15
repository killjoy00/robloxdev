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
-- Authored return terrace: a low structural divider with two walkable ends
-- and one one-way flight cut. Local coordinates: x=lateral, z=outward.
-- The movement constants are supplied by the existing rules, not tuned here.
R.ReturnCut={half=29.5,depth=40.5,thickness=1.4,height=3.2,entry=49,runup=52,clearance=2.1}
local function length(x,z) return math.sqrt(x*x+z*z) end
function R.cutWalk(spec,x,z,radius,margin,side)
    margin=margin or 0
    local endX=spec.half+margin
    local outer=spec.depth+spec.thickness/2+margin
    local inner=spec.depth-spec.thickness/2-margin
    if z<outer or math.abs(x)>=endX then return math.max(0,length(x,z)-radius) end
    local function around(sign)
        return length(sign*endX-x,z-outer)+(outer-inner)+math.max(0,length(endX,inner)-radius)
    end
    return side and around(side) or math.min(around(-1),around(1))
end
function R.cutTrip(spec,x,z,vertical,gravity,walk,flightSpeed,bankRadius,glide,margin,side)
    local flight=2*vertical/gravity
    local landing=spec.entry-flightSpeed*flight
    local approach=length(x,z-spec.runup)+(spec.runup-spec.entry)
    local exit=math.max(0,landing-bankRadius)
    local baseline=R.cutWalk(spec,x,z,bankRadius,margin,side)/walk
    -- Conservative contract: no post-landing boost for the bot/walk bound.
    local route=approach/walk+flight+exit/walk
    local boosted=math.min(exit,math.max(0,(glide or 0)-flight)*flightSpeed)
    local playerRoute=approach/walk+flight+boosted/flightSpeed+(exit-boosted)/walk
    return {baseline=baseline,route=route,playerRoute=playerRoute,flight=flight,landing=landing,saving=baseline-route,playerSaving=baseline-playerRoute}
end
function R.cutAudit(vertical,gravity,walk,flightSpeed,bankRadius,glide)
    local spec=R.ReturnCut
    local minimum,maximum,mean=math.huge,-math.huge,0
    local count=0
    for _,x in ipairs({-2,0,2}) do for _,z in ipairs({52,53,54}) do
        local lower=R.cutTrip(spec,x,z,vertical,gravity,walk,flightSpeed,bankRadius,glide,0)
        local ordinary=R.cutTrip(spec,x,z,vertical,gravity,walk,flightSpeed,bankRadius,glide,1.5)
        local upper=R.cutTrip(spec,x,z,vertical,gravity,walk,flightSpeed,bankRadius,glide,spec.clearance)
        -- 100 ms handling margin, no post-flight boost in the lower bound.
        minimum=math.min(minimum,lower.saving-.10)
        maximum=math.max(maximum,upper.saving)
        mean+=ordinary.playerSaving; count+=1
    end end
    mean/=count
    return {minimum=minimum,maximum=maximum,mean=mean,samples=count,
        qualified=minimum>=R.BankSavingMinimum and maximum<=R.BankSavingTargetMax and mean<=R.BankSavingTargetMax}
end
return R
