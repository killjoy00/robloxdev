-- Badge awards are derived only from persisted server progress. Roblox owns deduplication.
local Players=game:GetService("Players")
local Service=game:GetService("BadgeService")
local Config=require(game:GetService("ReplicatedStorage").Shared.ShopConfig)
local Services=require(script.Parent.SessionServices)
local B={}
local completed,working={},{ }
function B.sync(p,old)
    if Services.studio or p.Parent~=Players then return end
    local ready=Config.badgeEligible(old)
    completed[p]=completed[p] or {};working[p]=working[p] or {}
    for key,id in pairs(Config.Badges) do
        if id>0 and ready[key] and not completed[p][key] and not working[p][key] then
            working[p][key]=true
            task.spawn(function()
                local success=false
                for attempt=1,3 do
                    if p.Parent~=Players then break end
                    local ok,has=pcall(function() return Service:UserHasBadgeAsync(p.UserId,id) end)
                    if ok and has then success=true;break end
                    if ok then
                        local awarded,value=pcall(function() return Service:AwardBadgeAsync(p.UserId,id) end)
                        if awarded and value then success=true;break end
                    end
                    task.wait(attempt*2)
                end
                if working[p] then working[p][key]=nil end
                if completed[p] and success then completed[p][key]=true end
            end)
        end
    end
end
Players.PlayerRemoving:Connect(function(p) completed[p]=nil;working[p]=nil end)
return B
