-- Single source for the intended event footprint. Server clearance checks
-- may shift or skip a candidate; the preview is a guide, never a reservation.
local Experience=if script then require(script.Parent.Experience) else require("./Experience")
local Arcade=if script then require(script.Parent.Arcade) else require("./Arcade")
local F={}
function F.offset(pattern,index,count,turn)
    local x,z=Experience.eventOffset(pattern,index,count)
    if x==nil then return Arcade.formation(pattern,index,count,turn) end
    local a=(turn or 0)*math.pi/2
    return x*math.cos(a)-z*math.sin(a),x*math.sin(a)+z*math.cos(a)
end
return F
