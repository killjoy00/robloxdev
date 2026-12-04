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
end
function P.init()
    Marketplace.PromptGamePassPurchaseFinished:Connect(function(p,id,purchased)
        if id==Config.id and purchased then task.spawn(P.refresh,p) end
    end)
    Players.PlayerRemoving:Connect(function(p) owned[p]=nil;last[p]=nil end)
end
function P.requestRefresh(p)
    if os.clock()-(last[p] or -1e9)<10 then return end
    last[p]=os.clock();task.spawn(P.refresh,p)
end
return P
