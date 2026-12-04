local M=game:GetService("MarketplaceService");local Players=game:GetService("Players");local Run=game:GetService("RunService")
local Catalog=require(game:GetService("ReplicatedStorage").Shared:WaitForChild("PatronCatalog"))
local P={};local pending={};local last={};local info=nil;local infoAt=-100
function P.owns(p)
 if not Catalog.configured() or not p or p.Parent~=Players or Run:IsStudio()then return false end
 local ok,owned=pcall(function()return M:UserOwnsGamePassAsync(p.UserId,Catalog.id)end);return ok and owned==true
end
function P.offer(p)
 if not Catalog.configured() then return {configured=false,available=false}end
 if os.clock()-infoAt>=60 then
  local ok,v=pcall(function()return M:GetProductInfoAsync(Catalog.id,Enum.InfoType.GamePass)end)
  info=ok and v or nil;infoAt=os.clock()
 end
 return {configured=true,available=info~=nil and info.IsForSale==true and type(info.PriceInRobux)=="number",price=info and info.PriceInRobux,owned=P.owns(p)}
end
function P.prompt(p)
 if not Catalog.configured() or Run:IsStudio() or pending[p.UserId] or os.clock()-(last[p.UserId] or -100)<10 then return false end
 local offer=P.offer(p);if not offer.available or offer.owned then return false end;pending[p.UserId]=true;last[p.UserId]=os.clock()
 local ok=pcall(function()M:PromptGamePassPurchase(p,Catalog.id)end);if not ok then pending[p.UserId]=nil end
 task.delay(60,function()pending[p.UserId]=nil end);return ok
end
function P.bind(onChange)
 M.PromptGamePassPurchaseFinished:Connect(function(p,id,_)
  if Catalog.configured() and id==Catalog.id then pending[p.UserId]=nil;onChange(p)end
 end)
 Players.PlayerRemoving:Connect(function(p)pending[p.UserId]=nil;last[p.UserId]=nil end)
end
return P
