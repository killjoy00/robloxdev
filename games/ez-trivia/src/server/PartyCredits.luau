local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Market=game:GetService("MarketplaceService")
local Http=game:GetService("HttpService")
local Services=require(script.Parent.SessionServices)
local Stores=Services.stores
local Config=require(RS.Shared.ShopConfig)
local Rules=require(RS.Shared.PartyCredits)
local P={}
local store=Stores:GetDataStore("EZTriviaCelebrationCredits_v1")
local busy,pending={},0
local lastParty=-1e9
local function display(p,row)
    if p and p.Parent==Players then p:SetAttribute("TriviaPartyCredits",Rules.profile(row).balance) end
end
function P.pending() return pending end
function P.refresh(p)
    if Config.Product.id<=0 then return end
    local ok,row=pcall(function() return store:GetAsync(tostring(p.UserId)) end)
    if ok then display(p,row) end
end
function P.init()
    if Services.studio or Config.Product.id<=0 then return end
    -- Single ProcessReceipt owner in this experience. Do not grant from a prompt event.
    Market.ProcessReceipt=function(receipt)
        if receipt.ProductId~=Config.Product.id or type(receipt.PurchaseId)~="string" or type(receipt.PlayerId)~="number" then return Enum.ProductPurchaseDecision.NotProcessedYet end
        pending+=1
        local ok,row=pcall(function()
            return store:UpdateAsync(tostring(receipt.PlayerId),function(old) return (Rules.grant(old,receipt.PurchaseId)) end)
        end)
        pending-=1
        if not ok or type(row)~="table" or not row.purchases[receipt.PurchaseId] then return Enum.ProductPurchaseDecision.NotProcessedYet end
        display(Players:GetPlayerByUserId(receipt.PlayerId),row)
        return Enum.ProductPurchaseDecision.PurchaseGranted
    end
end
local function celebrate(parent)
    local f=Instance.new("Folder");f.Name="Studio celebration";f.Parent=parent
    local colors={Color3.fromRGB(95,245,192),Color3.fromRGB(255,219,113),Color3.fromRGB(124,167,255),Color3.fromRGB(255,139,183)}
    local Tween=game:GetService("TweenService")
    for i=1,48 do
        local a=i*math.pi*2/48;local r=5+i%4*3
        local p=Instance.new("Part");p.Name="Celebration confetti";p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Size=Vector3.new(.28,.6,.12);p.Material=Enum.Material.Neon;p.Color=colors[i%4+1]
        p.CFrame=CFrame.new(math.cos(a)*r,5+i%5,118+math.sin(a)*r)*CFrame.Angles(a,a*2,a)
        p.Parent=f
        Tween:Create(p,TweenInfo.new(2.4,Enum.EasingStyle.Sine),{Position=p.Position+Vector3.new(math.cos(a)*2,-3,math.sin(a)*2),Transparency=1}):Play()
    end
    game:GetService("Debris"):AddItem(f,3)
end
function P.redeem(p,parent,admit,notice)
    if Config.Product.id<=0 or busy[p] or not admit(p) or p:GetAttribute("TriviaInLobby")~=true then return end
    if os.clock()-lastParty<7 then notice(p,"A studio celebration is already running. Try again shortly.");return end
    busy[p]=true;lastParty=os.clock();pending+=1
    local id=Http:GenerateGUID(false)
    task.spawn(function()
        local ok,row=pcall(function()
            return store:UpdateAsync(tostring(p.UserId),function(old) return (Rules.redeem(old,id)) end)
        end)
        pending-=1;busy[p]=nil
        if ok and type(row)=="table" then
            display(p,row)
            if row.redeemed[id] then celebrate(parent);notice(p,"Showtime! Celebration launched.") else notice(p,"No celebration credits available.") end
        else notice(p,"Could not redeem. Try again.") end
    end)
end
return P
