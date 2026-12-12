local Players=game:GetService("Players")
local Marketplace=game:GetService("MarketplaceService")
local RS=game:GetService("ReplicatedStorage")
local Config=require(RS.Shared.PassConfig)
local Shop=require(RS.Shared.ShopConfig)
local Services=require(script.Parent.SessionServices)
local P={}
local owned,last,busy={},{},{}
local entries={{key="style",id=Config.id}}
for _,item in ipairs(Shop.Passes) do table.insert(entries,item) end
local function attr(key) return key=="style" and "TriviaPremium" or Shop.attribute(key) end
function P.owns(p) return Config.id>0 and owned[p]~=nil and owned[p].style==true end
function P.entitlements(p) return owned[p] or {} end
local function refreshOne(p,item)
    if p.Parent~=Players or item.id<=0 then return false end
    if Services.studio then p:SetAttribute(attr(item.key),false);return false end
    local ok,value=pcall(function() return Marketplace:UserOwnsGamePassAsync(p.UserId,item.id) end)
    if p.Parent~=Players then return false end
    if ok then
        owned[p]=owned[p] or {};owned[p][item.key]=value==true
        p:SetAttribute(attr(item.key),value==true)
    end
    return ok and value==true
end
function P.refresh(p)
    if p.Parent~=Players or busy[p] then return end
    busy[p]=true;p:SetAttribute("TriviaPassId",Config.id)
    for _,item in ipairs(entries) do refreshOne(p,item) end
    busy[p]=nil
end
function P.init()
    if Services.studio then return end
    Marketplace.PromptGamePassPurchaseFinished:Connect(function(p,id,purchased)
        if not purchased or p.Parent~=Players then return end
        local item
        for _,candidate in ipairs(entries) do if candidate.id==id and id>0 then item=candidate;break end end
        if not item then return end
        task.spawn(function()
            for attempt=1,5 do
                if p.Parent~=Players or refreshOne(p,item) then return end
                task.wait(attempt*2)
            end
        end)
    end)
    Players.PlayerRemoving:Connect(function(p) owned[p]=nil;last[p]=nil;busy[p]=nil end)
end
function P.requestRefresh(p)
    if os.clock()-(last[p] or -1e9)<10 then return end
    last[p]=os.clock();task.spawn(P.refresh,p)
end
return P
