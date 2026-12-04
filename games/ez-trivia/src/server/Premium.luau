local Players=game:GetService("Players")
local Marketplace=game:GetService("MarketplaceService")
local Config=require(game:GetService("ReplicatedStorage").Shared.PassConfig)
local P={}
local owned={}
local last={}
function P.owns(p) return Config.id>0 and owned[p]==true end
function P.refresh(p)
    if p.Parent~=Players then return end
    p:SetAttribute("TriviaPassId",Config.id)
    if Config.id<=0 then p:SetAttribute("TriviaPremium",false);return end
    local ok,value=pcall(function() return Marketplace:UserOwnsGamePassAsync(p.UserId,Config.id) end)
    if p.Parent~=Players then return end
    if ok then owned[p]=value==true;p:SetAttribute("TriviaPremium",value==true) end
    return ok and value==true
end
function P.init()
    Marketplace.PromptGamePassPurchaseFinished:Connect(function(p,id,purchased)
        if id~=Config.id or id<=0 or not purchased then return end
        -- A successful platform prompt can precede ownership propagation.
        -- Grant only after Roblox ownership verification succeeds.
        task.spawn(function()
            for attempt=1,5 do
                if p.Parent~=Players or P.refresh(p) then return end
                task.wait(attempt*2)
            end
        end)
    end)
    Players.PlayerRemoving:Connect(function(p) owned[p]=nil;last[p]=nil end)
end
function P.requestRefresh(p)
    if os.clock()-(last[p] or -1e9)<10 then return end
    last[p]=os.clock();task.spawn(P.refresh,p)
end
return P
