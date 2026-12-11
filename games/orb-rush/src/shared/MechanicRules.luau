-- Deterministic arena cycles driven by elapsed match time, not frame count.
local M={}
M.ShuttleHalfTravel=12
M.Config={
    stadium={kind="pulse",label="PULSE LANE",x=0,z=39,period=12,open=7},
    sky={kind="shuttle",label="SKY SHUTTLE",x=0,z=40,period=12,open=12},
    temple={kind="gate",label="RUIN GATE",x=0,z=39,period=12,open=7},
    reactor={kind="conveyor",label="COOLANT CONVEYOR",x=0,z=40,period=10,open=7},
    frost={kind="glide",label="ICE GLIDE",x=0,z=40,period=12,open=8},
    harbor={kind="shuttle",label="CARGO SHUTTLE",x=0,z=40,period=14,open=14},
}
function M.cycle(config,elapsed)
    local phase=math.max(0,elapsed)%config.period
    local open=phase<config.open
    return open,math.ceil((open and config.open or config.period)-phase),phase
end
function M.shuttle(config,elapsed)
    -- Smooth round trip; stationary at each end to allow boarding.
    local phase=(math.max(0,elapsed)%config.period)/config.period
    local x
    if phase<.12 then x=-1 elseif phase<.50 then
        local u=(phase-.12)/.38; x=-1+2*u*u*(3-2*u)
    elseif phase<.62 then x=1 else
        local u=(phase-.62)/.38; x=1-2*u*u*(3-2*u)
    end
    return x*M.ShuttleHalfTravel
end
function M.shuttleStatus(config,elapsed)
    local phase=(math.max(0,elapsed)%config.period)/config.period
    if phase<.12 then return "BOARD",math.ceil((.12-phase)*config.period) end
    if phase<.50 then return "ARRIVING",math.ceil((.50-phase)*config.period) end
    if phase<.62 then return "BOARD",math.ceil((.62-phase)*config.period) end
    return "ARRIVING",math.ceil((1-phase)*config.period)
end
function M.onDeck(dx,dy,dz,halfX,halfZ)
    return math.abs(dx)<=halfX-.45 and math.abs(dz)<=halfZ-.45 and dy>=1.8 and dy<=4.4
end
function M.inLane(dx,dy,dz)
    return math.abs(dx)<3.4 and math.abs(dz)<10 and dy>0 and dy<5.5
end
function M.gateOpen(wantsOpen,occupied)
    return wantsOpen or occupied
end
return M
