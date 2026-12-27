--!nonstrict
-- Player analytics, logged from the server with AnalyticsService. Roblox records these only
-- in the published experience (Studio playtests are not recorded), and charts appear on the
-- Creator Dashboard about a day after the first events. Every call is wrapped so analytics
-- can never break play.
--
-- What is tracked:
--   Onboarding funnel (once per player): the first-time path from loading in to a win.
--   "Battle" funnel (once per run): how far each run gets.
--   Economy: Stitchstones and Blueprints earned from runs and spent on outfit levels and
--   the Royal Workshop.
--   Custom events: RunEnded (value = waves cleared; result, crown, team size) and
--   TowerBuilt (tower kind), FirstLook (the ready-made look a new player started in) and
--   JoinSource (the tag on the link or invite she came from, once per session; see
--   JoinSource.luau) and InviteReward (an invited friend's first wave). No event carries a user ID or name.
local AnalyticsService = game:GetService("AnalyticsService")

local Analytics = {}

Analytics.ONBOARDING = {"Loaded in", "Entered a battle", "Built a first tower", "Cleared wave 1", "Cleared wave 5", "Won a battle"}
Analytics.BATTLE = {"Started", "Built a tower", "Cleared wave 1", "Cleared wave 5", "Cleared wave 10", "Won"}

local function fields(a, b, c)
	local out = {}
	for i, v in ipairs({a or false, b or false, c or false}) do
		if v then out[Enum.AnalyticsCustomFieldKeys["CustomField0" .. i].Name] = tostring(v) end
	end
	return out
end

function Analytics.onboarding(player, step)
	pcall(function() AnalyticsService:LogOnboardingFunnelStepEvent(player, step, Analytics.ONBOARDING[step]) end)
end

-- runId keeps each run's steps apart (one funnel session per run).
function Analytics.battle(player, runId, step)
	pcall(function() AnalyticsService:LogFunnelStepEvent(player, "Battle", runId, step, Analytics.BATTLE[step]) end)
end

-- Amounts are always positive; balance is the amount after the change.
function Analytics.earned(player, currency, amount, balance)
	if amount <= 0 then return end
	pcall(function()
		AnalyticsService:LogEconomyEvent(player, Enum.AnalyticsEconomyFlowType.Source, currency, amount, balance, Enum.AnalyticsEconomyTransactionType.Gameplay.Name)
	end)
end

function Analytics.spent(player, currency, amount, balance, item)
	if amount <= 0 then return end
	pcall(function()
		AnalyticsService:LogEconomyEvent(player, Enum.AnalyticsEconomyFlowType.Sink, currency, amount, balance, Enum.AnalyticsEconomyTransactionType.Shop.Name, item)
	end)
end

function Analytics.event(player, name, value, a, b, c)
	pcall(function() AnalyticsService:LogCustomEvent(player, name, value or 1, fields(a, b, c)) end)
end

return Analytics
