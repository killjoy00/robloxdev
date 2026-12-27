--!nonstrict
-- Draws every princess's pet and makes it follow her. The server marks each character with
-- a "Pet" attribute (a C.pets id); each client builds that pet (Models.pet) and moves it
-- every frame: walkers trot a step behind and to her right, hopping while she moves;
-- floaters (Snooze on her cloud, Ember) bob at shoulder height. While a princess cuddles it
-- (CuddleBy and CuddleAt, set by the server) it leaps into her arms, then does its trick.
-- Visual only.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Models = require(script.Parent:WaitForChild("Models"))
local Shared = RS:WaitForChild("PrincessShared")
local C = require(Shared:WaitForChild("Content"))
local Cuddle = require(Shared:WaitForChild("Cuddle"))

local folder = Instance.new("Folder")
folder.Name = "PrincessPets"
folder.Parent = workspace

local pets = {} -- character -> {id, model, info, cf, handle, cuddle}
-- onBeat(kind, id, cf) is called as a cuddle plays: "hug", "heart" and "moment".
local PetDriver = {pets = pets, onBeat = nil}

local function drop(char)
	local p = pets[char]
	if p then p.model:Destroy(); p.handle:Destroy() end
	pets[char] = nil
end

local beats = {{Cuddle.hug, "hug"}}
for t = Cuddle.hug + .45, Cuddle.down - .1, .45 do table.insert(beats, {t, "heart"}) end
local function hop(from, to, f, height)
	return from:Lerp(to, f * f * (3 - 2 * f)) + Vector3.new(0, 4 * f * (1 - f) * height, 0)
end
-- Where the pet of `char` is during a cuddle, or nil when there is none.
local function cuddling(p, char, home)
	local by, at = char:GetAttribute("CuddleBy"), char:GetAttribute("CuddleAt")
	local t = if type(at) == "number" then workspace:GetServerTimeNow() - at else -1
	local phase, f = Cuddle.phase(t)
	local friend = if phase ~= "none" and type(by) == "number" then Players:GetPlayerByUserId(by) else nil
	local her = friend and friend.Character
	local root = her and her:FindFirstChild("HumanoidRootPart")
	local torso = her and (her:FindFirstChild("UpperTorso") or root)
	if not root or not p.cf or (root.Position - home.Position).Magnitude > 60 then p.cuddle = nil; return nil end
	local c = p.cuddle
	if not c or c.at ~= at then
		c = {at = at, from = p.cf, fired = {}}
		p.cuddle = c
	end
	-- Called off (she left, or struck another pose): the pet trots home.
	if t < Cuddle.down and t > .5 and her:GetAttribute("Pose") ~= "cuddle" then c.off = true end
	if c.off then return nil end
	local h = C.pets[p.id].height
	local cf
	if phase == "open" then
		local flat = Vector3.new(root.Position.X, c.from.Y, root.Position.Z)
		cf = c.from:Lerp(CFrame.lookAt(c.from.Position, flat), f)
	elseif phase == "leap" or phase == "hug" then
		-- In her arms, head by her chin, both looking the same way.
		local depth = torso.Size.Z / 2 + .62
		local held = torso.CFrame * CFrame.new(.12, -h * .5, -depth) * CFrame.Angles(math.rad(4), math.rad(-8), math.rad(-9 + math.sin(t * 5) * 3))
		cf = if phase == "leap" then hop(c.from, held, f, .9) else held
		c.held = cf
	else
		local hum = her:FindFirstChildOfClass("Humanoid")
		if not c.spot then
			local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
			look = if look.Magnitude > .01 then look.Unit else Vector3.new(0, 0, -1)
			local feet = root.Position.Y - root.Size.Y / 2 - (if hum then hum.HipHeight else 2)
			local spot = root.Position + look * 3.6 + look:Cross(Vector3.yAxis) * 2.6
			spot = Vector3.new(spot.X, feet + (if p.info.fly then p.info.fly + .5 else 0), spot.Z)
			c.spot = CFrame.lookAt(spot, spot + look)
		end
		if phase == "down" then
			cf = hop(c.held or c.from, c.spot, f, .7)
		else
			local o = Cuddle.pose(p.id, f)
			-- Turn about its middle, which sits lower when it lies on its back or side.
			local lie = (h / 2 - .7) * math.max(math.abs(math.sin(math.rad(o.pitch))), math.abs(math.sin(math.rad(o.roll))))
			cf = c.spot * CFrame.new(o.x, o.y + h / 2 - (if p.info.fly then 0 else lie), o.z)
				* CFrame.fromEulerAnglesYXZ(math.rad(o.pitch), math.rad(o.yaw), math.rad(o.roll)) * CFrame.new(0, -h / 2, 0)
		end
	end
	if PetDriver.onBeat then
		for i, b in ipairs(beats) do
			if t >= b[1] and not c.fired[i] then
				c.fired[i] = true
				if t < b[1] + .3 then PetDriver.onBeat(b[2], p.id, cf) end
			end
		end
		local moment = Cuddle.trick + (Cuddle.length - Cuddle.trick) * (Cuddle.moment[p.id] or .4)
		if t >= moment and not c.fired.moment then
			c.fired.moment = true
			if t < moment + .3 then PetDriver.onBeat("moment", p.id, cf) end
		end
	end
	return cf
end

RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	local seen = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local id = char and char:GetAttribute("Pet")
		if root and hum and type(id) == "string" and char.Parent then
			seen[char] = true
			local p = pets[char]
			local outfit = char:GetAttribute("PetOutfit") or "none"
			if p and (p.id ~= id or p.outfit ~= outfit) then drop(char); p = nil end
			-- Swap the stand-in for the plush mesh once the server has loaded it.
			local meshes = RS:FindFirstChild("PetMeshes")
			if p and not p.info.mesh and meshes and meshes:FindFirstChild(id) then drop(char); p = nil end
			if not p then
				local model, info = Models.pet(id)
				Models.petOutfit(model, id, outfit)
				model.Parent = folder
				-- What the Cuddle prompt hangs on, just above its head.
				local handle = Instance.new("Part")
				handle.Name = "PetHandle"
				handle.Anchored, handle.CanCollide, handle.CanQuery, handle.CanTouch = true, false, false, false
				handle.Transparency, handle.Size = 1, Vector3.one
				handle.Parent = folder
				p = {id = id, outfit = outfit, model = model, info = info, cf = nil, handle = handle}
				pets[char] = p
			end
			local feet = root.Position.Y - root.Size.Y / 2 - hum.HipHeight
			local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
			look = if look.Magnitude > .01 then look.Unit else Vector3.new(0, 0, -1)
			local right = look:Cross(Vector3.yAxis)
			local moving = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > 2
			local spot = root.Position + right * 3.8 - look * 1.4 -- clear of a ball gown's hem
			local y = feet + (if p.info.fly then p.info.fly + 1.6 + math.sin(t * 2) * .25 else (if moving then math.abs(math.sin(t * 9)) * .45 else 0))
			local goal = CFrame.lookAt(Vector3.new(spot.X, y, spot.Z), Vector3.new(spot.X, y, spot.Z) + look)
			-- A little waddle while trotting; floaters sway gently.
			goal *= if p.info.fly then CFrame.Angles(math.sin(t * 1.7) * .06, 0, math.sin(t * 1.3) * .08)
				elseif moving then CFrame.Angles(0, 0, math.sin(t * 9) * .1) else CFrame.identity
			local cuddle = cuddling(p, char, goal)
			p.cf = if cuddle then cuddle elseif p.cf and (p.cf.Position - goal.Position).Magnitude < 40 then p.cf:Lerp(goal, math.min(1, dt * 8)) else goal
			p.model:PivotTo(p.cf)
			p.handle.CFrame = CFrame.new(p.cf.Position + Vector3.new(0, C.pets[p.id].height + .3, 0))
			Models.animate(p.info, p.cf, t)
		end
	end
	for char in pairs(pets) do
		if not seen[char] then drop(char) end
	end
end)

return PetDriver
