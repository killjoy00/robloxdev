--!nonstrict
-- Where a player came from, read from Roblox launch data (Share Links with custom
-- LaunchData, deep links, or ExperienceInviteOptions.LaunchData). Follows Orb Rush's
-- module; each game keeps its own copy.
-- Launch data is untrusted: anyone can write a link. Only a short plain tag is ever kept.
-- Accepts "yt_trailer", "src=yt_trailer&x=1" or {"src":"yt_trailer"}. Returns a lowercase
-- tag, "other" for unrecognised text, and nil for none.
local J = {}
J.MaxLength = 32
J.Tries = 10
local function clean(tag)
	tag = string.lower(tag):gsub("^%s+", ""):gsub("%s+$", "")
	if tag == "" then return nil end
	if #tag > J.MaxLength or not string.match(tag, "^[%w_%-]+$") then return "other" end
	-- A long run of digits could be somebody's user ID, so it is never logged.
	if string.match(tag, "%d%d%d%d%d%d") then return "other" end
	return tag
end
function J.parse(launchData)
	if type(launchData) ~= "string" then return nil end
	launchData = (string.gsub(string.gsub(launchData, "^%s+", ""), "%s+$", ""))
	if launchData == "" then return nil end
	if #launchData > 200 then return "other" end
	local json = string.match(launchData, '"src"%s*:%s*"([^"]*)"')
	if json then return clean(json) or "other" end
	local query = string.match("&" .. launchData, "[&?]src=([^&]*)")
	if query then return clean(query) or "other" end
	if string.find(launchData, "[{=&]") then return "other" end
	return clean(launchData) or "other"
end
-- Launch data can arrive a few seconds after the player, so look a few times. Calls `log`
-- at most once, with the tag. `read` returns launch data (nil to try again, false to
-- stop, because she left) and `rest` waits between looks.
function J.track(read, log, rest)
	for _ = 1, J.Tries do
		local data = read()
		if data == false then return nil end
		local tag = J.parse(data)
		if tag then log(tag); return tag end
		rest()
	end
	return nil
end
return J
