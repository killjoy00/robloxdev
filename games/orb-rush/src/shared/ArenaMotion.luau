-- Deterministic, bounded, client-only visual choreography. Returns an offset,
-- rotation about a shared world pivot, and optional opacity for every piece.
local M={}
function M.sample(kind,t,phase,final)
    local q=t+phase
    if kind=="pace" then return 19*math.sin(q*.32),0,0,0,0,0
    elseif kind=="raceLight" then return 0,0,0,0,0,0,(final and .13 or .25)+.50*(.5+.5*math.sin(q*2.1))
    elseif kind=="skyDrone" then return 11*math.sin(q*.35),1.2*math.sin(q*.7),3*math.cos(q*.35),0,.20*math.sin(q*.35),0
    elseif kind=="skyEngine" then return 0,.75*math.sin(q*.65),0,0,(q*.55)%(2*math.pi),0
    elseif kind=="relic" then return 0,1.1*math.sin(q*.64),0,0,(q*.30)%(2*math.pi),0
    elseif kind=="glyph" then return 0,0,0,0,0,(q*.35)%(2*math.pi)
    elseif kind=="turbine" then return 0,0,0,0,0,(q*.8)%(2*math.pi)
    elseif kind=="piston" then return 0,2.1*math.sin(q*.85),0,0,0,0
    elseif kind=="scanner" then return 0,0,0,0,.75*math.sin(q*.55),0
    elseif kind=="crystal" then return 0,.25*math.sin(q*.52),0,0,0,0,.18+.36*(.5+.5*math.sin(q*.9))
    elseif kind=="cargo" then return 6*math.sin(q*.28),1.4*math.sin(q*.56),0,0,0,0
    elseif kind=="waterWake" then return 8*math.sin(q*.32),0,0,0,0,0,.56+.22*(.5+.5*math.sin(q*.9)) end
    return 0,0,0,0,0,0
end
return M
