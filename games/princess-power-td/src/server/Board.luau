--!nonstrict
-- The castle leaderboard: the highest wave each princess has cleared, among her friends and
-- worldwide. Scores live in an OrderedDataStore with one whole number per player, keyed by
-- user ID, so it can also be registered on Creator Hub for Roblox's own player list.
-- Studio and practice copies never read or write it: they list this server's players.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local UserService = game:GetService("UserService")

local Board = {}
Board.storeName = "PrincessPowerTDBestWave_v1"
local size = 10
local live = not Run:IsStudio() and game.PlaceId > 0
local store = nil
if live then
	local ok, s = pcall(function() return DataStoreService:GetOrderedDataStore(Board.storeName) end)
	if ok then store = s end
end

local names = {} -- user ID -> display name
local here = {} -- player -> her score, for Studio and for her own row
local written = {} -- player -> the score last saved
local writing = {}
local global, globalAt = nil, -math.huge
local friends = setmetatable({}, {__mode = "k"}) -- player -> {at, rows}
local asking = setmetatable({}, {__mode = "k"})

local function nameRows(rows)
	local need = {}
	for _, r in ipairs(rows) do
		local player = Players:GetPlayerByUserId(r.id)
		if player then names[r.id] = player.DisplayName end
		if not names[r.id] then table.insert(need, r.id) end
	end
	if #need > 0 then
		local ok, infos = pcall(function() return UserService:GetUserInfosByUserIdsAsync(need) end)
		if ok then for _, info in ipairs(infos) do names[info.Id] = info.DisplayName end end
	end
	for _, r in ipairs(rows) do r.name = names[r.id] or "Princess" end
	return rows
end
local function ranked(rows)
	table.sort(rows, function(a, b) return a.score > b.score or (a.score == b.score and a.id < b.id) end)
	local out = {}
	for i = 1, math.min(size, #rows) do table.insert(out, rows[i]) end
	return nameRows(out)
end
local function serverRows()
	local rows = {}
	for player, score in pairs(here) do if score > 0 then table.insert(rows, {id = player.UserId, score = score}) end end
	return rows
end

-- Save her score. Written when she joins (0 for a new player) and whenever it rises; a
-- lower number never replaces a higher one.
function Board.record(player, score)
	here[player] = score
	if not store or (written[player] or -1) >= score or writing[player] then return end
	writing[player] = true
	task.spawn(function()
		local ok = pcall(function()
			store:UpdateAsync(tostring(player.UserId), function(old)
				if type(old) == "number" and old >= score then return nil end
				return score
			end)
		end)
		writing[player] = nil
		if ok then
			written[player] = score
			if friends[player] then friends[player].at = -math.huge end
			-- She may have climbed again while this was saving.
			if (here[player] or 0) > score then Board.record(player, here[player]) end
		end
	end)
end
function Board.forget(player)
	here[player], written[player] = nil, nil
end

-- The top ten worldwide, refreshed at most every two minutes per server.
function Board.top()
	if not store then return ranked(serverRows()) end
	if os.clock() - globalAt < 120 then return global end
	globalAt = os.clock()
	local ok, page = pcall(function() return store:GetSortedAsync(false, size, 1):GetCurrentPage() end)
	if ok then
		local rows = {}
		for _, entry in ipairs(page) do
			local id = tonumber(entry.key)
			if id then table.insert(rows, {id = id, score = entry.value}) end
		end
		global = ranked(rows)
	else
		globalAt = os.clock() - 90 -- try again in half a minute, showing the last list
	end
	return global
end
-- Her friends who have played, and her, refreshed at most once a minute.
local function friendRows(player)
	if not store then return ranked(serverRows()) end
	local have = friends[player]
	if have and os.clock() - have.at < 60 then return have.rows end
	local ok, rows = pcall(function()
		local keys = {tostring(player.UserId)}
		for _, id in ipairs(player:GetFriendsWhoPlayedAsync()) do
			if #keys >= 100 then break end
			table.insert(keys, tostring(id))
		end
		local out = {}
		for key, entry in pairs(store:BatchGetAsync(keys)) do
			if type(entry.value) == "number" and entry.value > 0 then table.insert(out, {id = tonumber(key), score = entry.value}) end
		end
		return ranked(out)
	end)
	if ok then friends[player] = {at = os.clock(), rows = rows}; return rows end
	return have and have.rows
end
-- What the Leaderboard panel shows her; nil lists mean "couldn't load".
function Board.view(player)
	if asking[player] then return nil end
	asking[player] = true
	local ok, out = pcall(function()
		return {friends = friendRows(player), global = Board.top(), mine = here[player] or 0, live = store ~= nil}
	end)
	asking[player] = nil
	return if ok then out else nil
end

-- Keep the worldwide list on the board in the hall up to date.
function Board.show(rowsFrame)
	task.spawn(function()
		while rowsFrame.Parent do
			local rows = Board.top()
			for i = 1, 5 do
				local line = rowsFrame:FindFirstChild("Row" .. i)
				local r = rows and rows[i]
				if line then line.Text = if r then i .. ".  " .. r.name .. "   •   Wave " .. r.score elseif i == 1 then "Be the first princess on the board!" else "" end
			end
			task.wait(if store then 125 else 5)
		end
	end)
end

return Board
