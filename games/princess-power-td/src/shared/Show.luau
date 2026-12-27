--!nonstrict
-- Royal Fashion Show rules, with no Roblox calls so the command-line tests can play whole
-- shows. One show runs per server: someone rings the bell and a theme is drawn ("dress");
-- each princess then walks the runway and strikes a pose ("walk") while the others give
-- her stars; then the scores are read out ("results"). Three pet judges always vote, on
-- how well her outfit fits the theme, so a show works for one princess alone too.
local C = if script then require(script.Parent.Content) else require("./Content")
local Show = {}

Show.dressTime = 60
Show.walkTime = 5 -- down the runway
Show.poseTime = 5.5 -- at the mirror stage: pose, then the judges' stars
Show.resultsTime = 10
Show.maxEntrants = 8

-- What each judge looks for. Every theme can be matched with the starter wardrobe
-- (tests/show.luau checks), so shows reward taste, never progress or purchases.
Show.themes = {
	{name="Moonlit Ball", hint="Deep blues, silver and starlight.", dress={"starlight","moon","nightfall"}, tone={"midnight","moon"}, tiara={"starburst","frost","nightstar"},
		hair={"silver","ebony","sky"}, pose={"curtsy","twirl"}, shoes={"glass"}, charm={"wish","brooch"}},
	{name="Rose Garden Party", hint="Petals, pinks and fresh leaves.", dress={"bluebell","roseguard","blossom"}, tone={"rose","berry"}, tiara={"petal","thorn"},
		hair={"strawberry","candy","auburn"}, pose={"curtsy","kiss"}, shoes={"ribbon"}, charm={"locket","brooch"}},
	{name="Candy Kingdom", hint="Sweet pastels from head to toe.", dress={"bluebell","starlight","blossom"}, tone={"rose","mint","lilac"}, tiara={"butterfly","petal"},
		hair={"candy","mint","lavender","sky"}, pose={"cheer","kiss"}, shoes={"ribbon","ruby"}, charm={"locket","wish"}},
	{name="Fairy Forest", hint="Greens, wings and wildflowers.", dress={"bluebell","wanderweave","roseguard","aurora"}, tone={"mint"}, tiara={"butterfly","thorn","forgetmenot"},
		hair={"mint","chestnut","auburn"}, pose={"twirl","cheer"}, shoes={"boots","cloud"}, charm={"lantern"}},
	{name="Cloud Picnic", hint="Light, breezy and sunny.", dress={"bluebell","wanderweave","swan"}, tone={"sunrise","pearl"}, tiara={"petal","butterfly","forgetmenot"},
		hair={"honey","strawberry","sky"}, pose={"cheer","star"}, shoes={"cloud","ribbon"}, charm={"locket","brooch"}},
	{name="Snow Queen", hint="Icy whites and pale blue.", dress={"starlight","moon","swan"}, tone={"pearl","moon"}, tiara={"starburst","frost","nightstar"},
		hair={"silver","sky","lavender"}, pose={"curtsy","star"}, shoes={"glass","cloud"}, charm={"mirror","brooch"}},
	{name="Royal Gala", hint="Rich colors, gold and rubies.", dress={"starlight","roseguard","nightfall"}, tone={"berry","midnight"}, tiara={"starburst","thorn"},
		hair={"ebony","auburn","chestnut","honey"}, pose={"curtsy","twirl"}, shoes={"ruby","glass"}, charm={"locket","mirror"}},
	{name="Starry Sleepover", hint="Dreamy purples and wishing stars.", dress={"starlight","moon","nightfall","aurora"}, tone={"lilac","midnight"}, tiara={"starburst","butterfly","nightstar"},
		hair={"lavender","silver","ebony"}, pose={"cheer","star","kiss"}, shoes={"cloud","ribbon"}, charm={"wish","lantern"}},
}
-- The palette each gown matches when it keeps its original colour.
Show.tones = {starlight="midnight", roseguard="rose", wanderweave="mint", bluebell="moon", moon="lilac", nightfall="midnight", aurora="mint", swan="pearl", blossom="rose"}
Show.judges = {
	{pet="bunny", looks="gown"},
	{pet="kitten", looks="hair and tiara"},
	{pet="sloth", looks="pose, slippers and charm"},
}

local function has(list, id) return id ~= nil and table.find(list, id) ~= nil end
-- The three judges' stars (2 to 5 each) for the outfit in profile `p` (as worn).
function Show.judge(theme, p)
	local function worn(slot) return p.looks[slot] or p.equip[slot] end
	local dress = worn("dress")
	local tone = p.tint or Show.tones[dress]
	local gown = 2 + (if has(theme.dress, dress) then 2 else 0) + (if has(theme.tone, tone) then 1 else 0)
	-- "My Own Hair" counts for its style, not a dye: the colour star needs a princess hairstyle.
	local head = 2 + (if has(theme.tiara, worn("tiara")) then 2 else 0) + (if p.hair ~= "own" and has(theme.hair, p.hairColor) then 1 else 0)
	local rest = 2 + (if has(theme.pose, p.pose) then 1 else 0) + (if has(theme.shoes, worn("shoes")) then 1 else 0) + (if has(theme.charm, worn("charm")) then 1 else 0)
	return {gown, head, rest}
end

function Show.new()
	return {phase = "idle", entrants = {}, ready = {}, marks = {}, votes = {}, at = 0, endsAt = 0, last = 0}
end
function Show.entered(s, id) return table.find(s.entrants, id) ~= nil end
function Show.current(s) return if s.phase == "walk" then s.entrants[s.at] else nil end

-- Join the show getting dressed, or ring the bell to start one. `roll` (1 or more) picks
-- the theme; the same theme never comes up twice in a row.
function Show.join(s, id, now, roll)
	if s.phase == "idle" then
		local n = #Show.themes
		local pick = (roll - 1) % n + 1
		if pick == s.last then pick = pick % n + 1 end
		s.phase, s.theme, s.last = "dress", pick, pick
		s.entrants, s.ready, s.marks, s.votes, s.scores, s.at = {id}, {}, {}, {}, nil, 0
		s.endsAt = now + Show.dressTime
		return true
	end
	if s.phase ~= "dress" then return false, "The show has started. Join the next one in a moment." end
	if Show.entered(s, id) then return false, "You're already in the show." end
	if #s.entrants >= Show.maxEntrants then return false, "This show is full. Join the next one." end
	table.insert(s.entrants, id)
	return true
end
-- When everyone is ready, the show starts early.
function Show.setReady(s, id, now)
	if s.phase ~= "dress" or not Show.entered(s, id) then return false, "Join the show first." end
	s.ready[id] = true
	for _, e in ipairs(s.entrants) do if not s.ready[e] then return true end end
	s.endsAt = math.min(s.endsAt, now + 2)
	return true
end
local function clear(s)
	s.phase, s.entrants, s.ready, s.at, s.scores = "idle", {}, {}, 0, nil
end
-- She leaves the show (or the game). If it was her turn, the next princess walks.
function Show.leave(s, id, now)
	local i = table.find(s.entrants, id)
	if not i or s.phase == "results" then return false end
	table.remove(s.entrants, i)
	s.ready[id], s.marks[id], s.votes[id] = nil, nil, nil
	if #s.entrants == 0 then clear(s)
	elseif s.phase == "dress" then
		local all = true
		for _, e in ipairs(s.entrants) do if not s.ready[e] then all = false end end
		if all then s.endsAt = math.min(s.endsAt, now + 2) end
	elseif s.phase == "walk" then
		if i < s.at then s.at -= 1
		elseif i == s.at then s.at -= 1; s.endsAt = now end
	end
	return true
end
-- Stars (1 to 5) from another player for the princess on the runway; voting again changes it.
function Show.vote(s, voter, stars)
	local walker = Show.current(s)
	if not walker then return false, "Wait for a princess on the runway." end
	if voter == walker then return false, "You can't vote for yourself." end
	if type(stars) ~= "number" or stars % 1 ~= 0 or stars < 1 or stars > 5 then return false, "Pick 1 to 5 stars." end
	s.votes[walker] = s.votes[walker] or {}
	s.votes[walker][voter] = stars
	return true
end
-- Her score, 1 to 5 to one decimal place: the judges' average, or halfway between it and
-- the players' average once anyone has voted.
function Show.score(s, id)
	local sum, n = 0, 0
	for _, m in ipairs(s.marks[id] or {}) do sum += m; n += 1 end
	local judges = if n > 0 then sum / n else 2
	local vs, vn = 0, 0
	for _, v in pairs(s.votes[id] or {}) do vs += v; vn += 1 end
	local total = if vn > 0 then (judges + vs / vn) / 2 else judges
	return math.floor(total * 10 + .5) / 10, vn
end
local function finish(s, now)
	local scores = {}
	for i, id in ipairs(s.entrants) do
		local score, votes = Show.score(s, id)
		table.insert(scores, {id = id, score = score, votes = votes, order = i})
	end
	table.sort(scores, function(a, b) return a.score > b.score or (a.score == b.score and a.order < b.order) end)
	-- The top score wears the crown (ties share it); alone, it takes 4 stars.
	for _, r in ipairs(scores) do r.crown = r.score == scores[1].score and (#scores > 1 or r.score >= 4) end
	s.scores = scores
	s.phase, s.endsAt = "results", now + Show.resultsTime
end
-- Move the show along. Returns "walk" when a princess steps onto the runway (set her marks
-- then), "results" when scores are ready, "idle" when the show is over, else nil.
function Show.tick(s, now)
	if s.phase == "idle" or now < s.endsAt then return nil end
	if s.phase == "results" then clear(s); return "idle" end
	if s.at >= #s.entrants then finish(s, now); return "results" end
	s.phase = "walk"
	s.at += 1
	s.endsAt = now + Show.walkTime + Show.poseTime
	return "walk"
end
return Show
