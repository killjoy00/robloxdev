-- What a player meets when they join. New pilots go straight into First Flight;
-- everyone else gets the Starport. Pure rules: the server calls step() while a
-- session settles in, and it answers once.
local A={}
A.Version=1
A.ConvoyInvite="star-run-convoy-v1"
-- Roblox can deliver a link's data a moment after the player joins.
A.LinkWait=3
A.LinkLimit=10
-- Roblox may never hear back from a device. Don't hold its player for minutes.
A.PresentLimit=60
-- New, safely loaded, and with nowhere else to be.
function A.newPilot(s)
    local p=s.profile
    return not s.loading and not s.blocked and not s.loadFailed and not s.closing and not s.busy
        and not s.invited and not s.run and not s.suspended and p.flight==nil and not p.firstFlightSeen
end
-- True while a new pilot should keep seeing the loading screen, not the Starport.
function A.waiting(s) return not s.arrived and A.newPilot(s) end
-- "fight" to launch First Flight, "port" for the Starport, nil to keep waiting.
-- `present` is false while the game is still loading or behind a Roblox video ad.
function A.step(s,now)
    if s.arrived or s.loading then return nil end
    if not A.newPilot(s) then s.arrived=true;return "port" end
    local waited=now-s.joinedAt
    if not s.ready or (not s.present and waited<A.PresentLimit) or (not s.source and waited<A.LinkWait) then return nil end
    s.arrived=true;return "fight"
end
-- In the Starport with nothing loading, saving or waiting to be finished.
local function idle(s)
    return s.arrived==true and not s.loadFailed and not s.run and not s.suspended and not s.loading and not s.busy
        and not s.saving and not s.blocked and not s.closing and not s.pendingPurchase
end
-- Tell a pilot once that an invite earned them Wingmate paint.
function A.tellWingmate(s) return idle(s) and s.profile.wingmate=="new" and not s.told end
-- A Convoy invite is offered once, back in the Starport after a first World 1 win.
function A.offerConvoy(s)
    return idle(s) and s.profile.convoyOffer=="due" and not s.offered and not s.invited
end
return A
