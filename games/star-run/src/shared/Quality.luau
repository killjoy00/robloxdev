-- Hysteresis prevents graphics settings flickering during frame spikes.
local Q={}
Q.Order={"auto","high","low"}
function Q.valid(v) return type(v)=="string" and table.find(Q.Order,v)~=nil end
function Q.new() return {avg=1/60,slow=0,fast=0,low=false} end
function Q.update(q,dt,setting)
    dt=math.clamp(dt,0,.25)
    q.avg+=(dt-q.avg)*math.min(1,dt*2)
    if setting=="low" then q.low=true;q.slow=0;q.fast=0
    elseif setting=="high" then q.low=false;q.slow=0;q.fast=0
    else
        if q.avg>1/33 then q.slow+=dt;q.fast=0
        elseif q.avg<1/48 then q.fast+=dt;q.slow=0
        else q.slow=0;q.fast=0 end
        if q.slow>2 then q.low=true elseif q.fast>6 then q.low=false end
    end
    return q.low
end
return Q
