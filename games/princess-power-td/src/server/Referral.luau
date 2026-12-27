--!nonstrict
-- The invite reward's rules, with no Roblox calls so the command-line tests can run them.
-- A friend who is new to the game joins from someone's invite; when the friend clears a
-- first wave, both get the Forget-Me-Not Circlet (looks only, once each, never sold).
-- Follows Orb Rush's module; each game keeps its own copy.
local R = {}
R.Tries = 10
-- Who invited her, from the server's own GetJoinData (never from a client). Nil for no
-- invite, anything that isn't a user ID, and herself.
function R.inviter(joinData, userId)
	local id = if type(joinData) == "table" then joinData.ReferredByPlayerId else nil
	if type(id) ~= "number" or id ~= id or id <= 0 or id >= 2^53 or id ~= math.floor(id) or id == userId then return nil end
	return id
end
-- New: her loaded save has never had a wave cleared, and she doesn't have the circlet.
-- Leaving before that first wave doesn't use up the invite.
function R.newcomer(p)
	return p ~= nil and p.best == 0 and p.endless == 0 and p.circlet == 0
end
-- Join data can arrive a few seconds after the player, so look a few times. `read` returns
-- the join data (false to stop, because she left) and `rest` waits between looks.
function R.find(read, userId, rest)
	for _ = 1, R.Tries do
		local data = read()
		if data == false then return nil end
		local id = R.inviter(data, userId)
		if id then return id end
		rest()
	end
	return nil
end
-- The inviter to reward, once, when a new invited player (`e.newcomer`, `e.invitedBy`) has
-- cleared a wave. `cleared` counts only waves cleared while she was in the battle.
function R.claim(e, cleared)
	local id = e.invitedBy
	if not id or not e.newcomer or type(cleared) ~= "number" or cleared < 1 then return nil end
	e.invitedBy, e.newcomer = nil, false
	return id
end
return R
