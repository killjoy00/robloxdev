-- Roblox badges: which moments earn one, and a queue that never blocks play.
-- Server-only. Pure apart from the injected award call, so CI can test it.
local Rules=if script then require(game:GetService("ReplicatedStorage").Shared.Rules) else require("../shared/Rules")
local B={}
-- Paste each badge ID here once it exists in Creator Hub. 0 = not created yet:
-- the badge is skipped. Names, descriptions and icon briefs: docs/badges.md.
B.List={
    {key="first_bank",name="First Bank",id=0},
    {key="first_win",name="First Win",id=0},
    {key="hot_bank",name="Hot Bank",id=0},
    {key="last_second",name="Last-Second Bank",id=0},
    {key="all_arenas",name="All Six Arenas",id=0},
}
B.LastSeconds=1
B.Attempts=3
-- amount: points the server paid for this deposit; hot: paid at the hot rate;
-- remaining: exact (unrounded) seconds left when the server scored it.
function B.deposit(amount,hot,remaining)
    local keys={}
    if amount<=0 or remaining<=0 then return keys end
    table.insert(keys,"first_bank")
    if hot then table.insert(keys,"hot_bank") end
    if remaining<=B.LastSeconds then table.insert(keys,"last_second") end
    return keys
end
-- profile: the career with this finished round already applied.
function B.finish(won,profile)
    local keys={}
    if won then table.insert(keys,"first_win") end
    local all=true
    for _,id in ipairs(Rules.Maps) do if not (profile.arenas or {})[id] then all=false; break end end
    if all then table.insert(keys,"all_arenas") end
    return keys
end
-- award(userId,badgeId) may yield or throw. Each badge is asked for at most
-- once per session; if every attempt throws, earning it again retries.
-- (Roblox itself ignores a badge the player already owns.)
function B.new(list,award,spawn,wait,report)
    local ids={}
    for _,badge in ipairs(list) do ids[badge.key]=badge.id end
    local self={}
    function self.earn(st,userId,key)
        local id=ids[key]
        if type(id)~="number" or id<=0 then return false end
        st.badges=st.badges or {}
        if st.badges[key] then return false end
        st.badges[key]=true
        spawn(function()
            local why
            for attempt=1,B.Attempts do
                local ok,err=pcall(award,userId,id)
                if ok then return end
                why=err
                if attempt<B.Attempts then wait(2^attempt) end
            end
            st.badges[key]=nil
            report("Orb Rush badge award failed",key,why)
        end)
        return true
    end
    return self
end
return B
