--!nonstrict
-- Awards Roblox badges (C.badges). A badge whose id is 0 hasn't been created on the
-- experience yet and is skipped. Each badge is tried once per player per session, and
-- never twice for someone who already has it. Every call is wrapped so badges can never
-- break play.
local BadgeService = game:GetService("BadgeService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS:WaitForChild("PrincessShared"):WaitForChild("Content"))

local Badges = {}
local tried = setmetatable({}, {__mode = "k"}) -- player -> {key = true}

function Badges.award(player, key)
	local def = C.badges[key]
	if not def or type(def.id) ~= "number" or def.id <= 0 then return end
	local mine = tried[player] or {}
	tried[player] = mine
	if mine[key] then return end
	mine[key] = true
	task.spawn(function()
		local ok, has = pcall(BadgeService.UserHasBadgeAsync, BadgeService, player.UserId, def.id)
		if ok and has then return end
		local awarded, err = pcall(BadgeService.AwardBadgeAsync, BadgeService, player.UserId, def.id)
		if not awarded then
			mine[key] = nil -- try again the next time it's earned
			warn("Badge " .. key .. " not awarded: " .. tostring(err))
		end
	end)
end

return Badges
