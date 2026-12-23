--!nonstrict
-- Runs the Royal Fashion Show on the runway in the castle hall (rules: shared Show). It
-- never stops anyone from starting a battle: a princess who leaves for one leaves the show.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local shared = RS:WaitForChild("PrincessShared")
local L = require(shared.Layout)
local Show = require(shared.Show)

local FashionShow = {}
local s = Show.new()
local remote, hooks = nil, nil
local walkAt, posed = 0, true
local paid = {}

local function now() return workspace:GetServerTimeNow() end
local function player(id) return Players:GetPlayerByUserId(id) end
local function payload()
	local list = {}
	for _, id in ipairs(s.entrants) do
		local p = player(id)
		table.insert(list, {id = id, name = if p then p.DisplayName else "Princess", ready = s.ready[id] == true})
	end
	local walker = Show.current(s)
	return {phase = s.phase, theme = s.theme, endsAt = s.endsAt, entrants = list, at = s.at, walker = walker,
		poseAt = walkAt + Show.walkTime, marks = if walker then s.marks[walker] else nil, scores = s.scores, paid = paid}
end
local function publish() remote:FireAllClients(payload()) end
function FashionShow.tell(p) remote:FireClient(p, payload()) end

-- hooks: outfit(player) -> the profile as she's seen, dressed and ready to walk;
-- pose(player, seconds), stop(player), finish(player, crown) -> Stitchstones paid.
function FashionShow.start(folder, h)
	hooks = h
	remote = Instance.new("RemoteEvent")
	remote.Name = "Show"
	remote.Parent = folder
end

local function place(p, x, z, fx, fz)
	local char = p.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then return end
	local at = Vector3.new(x, L.groundY + 4, z)
	char:PivotTo(CFrame.lookAt(at, at + Vector3.new(fx, 0, fz)))
end
-- After her turn she joins the line-up behind the stage, facing the hall.
local function lineUp(i)
	local p = s.entrants[i] and player(s.entrants[i])
	if not p then return end
	hooks.stop(p)
	place(p, 137, (if i % 2 == 1 then 1 else -1) * (3.5 + (i - 1) // 2 * 3), -1, 0)
end

function FashionShow.join(p)
	local ok, why = Show.join(s, p.UserId, now(), math.random(1, #Show.themes))
	if ok then
		if #s.entrants == 1 then paid = {} end
		publish()
	end
	return ok, why
end
function FashionShow.ready(p)
	local ok, why = Show.setReady(s, p.UserId, now())
	if ok then publish() end
	return ok, why
end
function FashionShow.leave(p)
	local wasWalking = Show.current(s) == p.UserId
	if Show.leave(s, p.UserId, now()) then
		if wasWalking and p.Parent == Players then hooks.stop(p) end
		publish()
	end
end
function FashionShow.vote(p, stars) return Show.vote(s, p.UserId, stars) end
-- True while she is on the runway: her outfit is being judged, so it can't change.
function FashionShow.onStage(p) return Show.current(s) == p.UserId end

function FashionShow.step()
	if s.phase == "idle" then return end
	local t = now()
	if s.phase == "walk" and not posed and t >= walkAt + Show.walkTime then
		posed = true
		local p = player(Show.current(s))
		if p then
			place(p, 132, 0, -1, 0)
			hooks.pose(p, Show.poseTime - 1.5)
		end
	end
	local before = s.at
	local moved = Show.tick(s, t)
	if not moved then return end
	if moved == "walk" then
		if before >= 1 and posed then lineUp(before) end
		walkAt, posed = t, false
		local id = Show.current(s)
		local p = player(id)
		local outfit = p and hooks.outfit(p)
		if outfit then
			s.marks[id] = Show.judge(Show.themes[s.theme], outfit)
			place(p, 92, 0, 1, 0)
		end
	elseif moved == "results" then
		lineUp(before)
		for _, r in ipairs(s.scores) do
			local p = player(r.id)
			if p then
				task.spawn(function()
					local stones = hooks.finish(p, r.crown, #s.entrants, Show.themes[s.theme].name)
					if stones then paid[tostring(r.id)] = stones; publish() end
				end)
			end
		end
	end
	publish()
end

return FashionShow
