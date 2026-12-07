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
return R
