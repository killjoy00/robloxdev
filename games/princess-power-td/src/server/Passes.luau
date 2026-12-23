--!nonstrict
-- Royal Boutique ownership (C.passes): looks only, never power. The server asks Roblox
-- whenever it matters (joining, wearing a boutique look, after a purchase) and never saves
-- the answer, so refunds and free trials end when they should. A pass whose id is 0
-- hasn't been created on the experience: nobody owns it and nothing can be bought.
local MarketplaceService = game:GetService("MarketplaceService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS:WaitForChild("PrincessShared"):WaitForChild("Content"))

local Passes = {}

-- Which passes she holds now: pass key -> true. Roblox is asked up to three times; a check
-- that still fails counts as not owned.
function Passes.owned(player)
	local out = {}
	for key, pass in pairs(C.passes) do
		if pass.id > 0 then
			local ok, has
			for try = 1, 3 do
				ok, has = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id) end)
				if ok or not player.Parent then break end
				if try < 3 then task.wait(try * .5) end
			end
			if ok and has == true then out[key] = true end
		end
	end
	return out
end
-- Calls fn(player, passKey) after she buys (or starts a trial of) one of our passes.
function Passes.onBought(fn)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, bought)
		if not bought then return end
		for key, pass in pairs(C.passes) do
			if pass.id > 0 and pass.id == id then fn(player, key) end
		end
	end)
end

return Passes
