-- No arbitrary product IDs, invented prices, random rewards or paid advantages.
-- Set only after the exact Deep Trouble pass is independently verified.
local P={id=0,name="Harbor Patron",recommendedRobux=79}
function P.configured()return type(P.id)=="number" and P.id>0 end
return P
