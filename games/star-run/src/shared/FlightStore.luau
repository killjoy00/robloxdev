-- All writes use the same profile key; session fencing and reward settlement
-- are atomic with the checkpoint. No client-supplied state is ever admitted.
local Profile=if script then require(script.Parent.Profile) else require("./Profile")
local F={}
function F.claim(old,owner,at)
    assert(type(owner)=="string" and #owner>0 and #owner<100 and type(at)=="number" and at==at and at>=0 and at%1==0)
    local p=Profile.clean(old)
    if p.flightOwner==owner then return p end
    if p.flightClaimedAt and (at<p.flightClaimedAt or (at==p.flightClaimedAt and owner<=p.flightOwner)) then return nil,"stale claim" end
    p.flightOwner=owner;p.flightClaimedAt=at;return p
end
local function owned(old,owner)
    local p=Profile.clean(old)
    if p.flightOwner~=owner then return nil,"stale" end
    return p
end
function F.save(old,owner,record,start,selection)
    local p,err=owned(old,owner);if not p then return nil,err end
    if type(record)~="table" or type(record.id)~="string" or type(record.sequence)~="number" then return nil,"invalid" end
    if table.find(p.receipts,record.id) then return nil,"settled" end
    if p.flight then
        if p.flight.id~=record.id then return nil,"another flight" end
        if p.flight.sequence>=record.sequence then
            if p.flight.sequence==record.sequence then return p end
            return nil,"older checkpoint"
        end
        if start then return nil,"already started" end
    elseif not start then return nil,"missing flight" end
    if start and selection then
        local Career=Profile.Career
        for _,key in ipairs({"ship","pilot","artifact"}) do Career.preference(p,{key=key,value=selection[key]}) end
    end
    p.flight=record;return p
end
function F.mutate(old,owner,operation,id,value)
    local p,err=owned(old,owner);if not p then return nil,err end
    if p.flight then return nil,"flight exists" end
    return Profile.apply(p,operation,id,value)
end
function F.settle(old,owner,operation,id,value)
    local p,err=owned(old,owner);if not p then return nil,err end
    if not p.flight then
        if table.find(p.receipts,id) then return p end
        return nil,"missing flight"
    end
    if p.flight.id~=id then return nil,"another flight" end
    local next=Profile.apply(p,operation,id,value)
    if not next then return nil,"invalid reward" end
    next.flight=nil;return next
end
function F.clearTraining(old,owner,id,markSeen)
    local p,err=owned(old,owner);if not p then return nil,err end
    if not p.flight then return p end
    if p.flight.id~=id then return nil,"another flight" end
    if markSeen then
        p=Profile.apply(p,"firstFlightSkip",id,true)
        if not p then return nil,"invalid skip" end
    end
    p.flight=nil;return p
end
return F
