-- No arbitrary product IDs, invented prices, random rewards or paid advantages.
-- Exact provider-verified off-sale Harbor Patron ID, provisioning run 47485216911.
local P={id=2108767654,name="Harbor Patron",recommendedRobux=79}
function P.configured()return type(P.id)=="number" and P.id>0 end
return P
