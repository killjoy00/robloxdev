--!nonstrict
-- Draws every princess's pet and makes it follow her. The server marks each character with
-- a "Pet" attribute (a C.pets id); each client builds that pet (Models.pet) and moves it
-- every frame: walkers trot a step behind and to her right, hopping while she moves;
-- floaters (Snooze on her cloud, Ember) bob at shoulder height. Visual only.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Models = require(script.Parent:WaitForChild("Models"))

local folder = Instance.new("Folder")
folder.Name = "PrincessPets"
folder.Parent = workspace

local pets = {} -- character -> {id, model, info, cf}

local function drop(char)
	local p = pets[char]
	if p then p.model:Destroy() end
	pets[char] = nil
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
				p = {id = id, outfit = outfit, model = model, info = info, cf = nil}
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
			p.cf = if p.cf and (p.cf.Position - goal.Position).Magnitude < 40 then p.cf:Lerp(goal, math.min(1, dt * 8)) else goal
			p.model:PivotTo(p.cf)
			Models.animate(p.info, p.cf, t)
		end
	end
	for char in pairs(pets) do
		if not seen[char] then drop(char) end
	end
end)

return {}
