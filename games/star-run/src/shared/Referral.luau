-- Invite reward: when a friend who is new to Star/Run finishes their first run,
-- win or lose, both friends get Wingmate paint, once each. Looks only.
-- The inviter comes from Roblox's own join data, never from a client message.
-- No Roblox services here, so CI can test it. See docs/invite-reward.md.
local Profile=if script then require(script.Parent.Profile) else require("./Profile")
local R={}
R.Attempts=4
-- Roblox user ID of the friend who sent the invite, or nil.
function R.inviter(join,userId)
    local id=type(join)=="table" and join.ReferredByPlayerId or nil
    if type(id)~="number" or id~=id or id<=0 or id>=2^53 or id%1~=0 or id==userId then return nil end
    return id
end
-- The inviter's stored save, changed only by adding the paint. It may be in use
-- on another server, so its owner, saved run and everything else stay as they are.
-- nil leaves the save untouched.
function R.grant(old)
    local p=type(old)=="table" and old or Profile.clean(nil)
    if p.wingmate=="new" or p.wingmate=="seen" then return nil end
    p.wingmate="new"
    return p
end
-- True when this call added the paint, false when they already had it or every try failed.
function R.give(store,id,wait)
    for attempt=1,R.Attempts do
        local added=false
        local ok=pcall(function()
            store:UpdateAsync("p:"..id,function(old) local p=R.grant(old);added=p~=nil;return p end)
        end)
        if ok then return added end
        if attempt<R.Attempts then wait(attempt) end
    end
    return false
end
return R
