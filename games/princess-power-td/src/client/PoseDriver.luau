--!nonstrict
-- Plays victory poses on every princess in view. The server marks a character with the
-- attributes Pose (pose ID), PoseAt (server time it began) and PoseHold (seconds to hold
-- after the last key); each client layers the pose over the joints' animation in
-- PreSimulation, as joint.Transform = offset * joint.Transform. Works with Motor6D and
-- AnimationConstraint joints alike.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Poses = require(RS:WaitForChild("PrincessShared"):WaitForChild("Poses"))

local fade = .45
local joints = setmetatable({}, {__mode = "k"}) -- character -> {name -> joint}
local watched = setmetatable({}, {__mode = "k"})

local function jointsOf(char)
	local found = joints[char]
	if found then return found end
	found = {}
	for _, name in ipairs(Poses.joints) do
		local j = char:FindFirstChild(name, true)
		if j and (j:IsA("Motor6D") or j:IsA("AnimationConstraint")) then found[name] = j end
	end
	joints[char] = found
	if not watched[char] then
		-- Joints can arrive late (avatar loading); look again when the rig changes.
		watched[char] = true
		char.DescendantAdded:Connect(function(d)
			if d:IsA("Motor6D") or d:IsA("AnimationConstraint") then joints[char] = nil end
		end)
	end
	return found
end

local function offset(v)
	return CFrame.new(0, v[4] or 0, 0) * CFrame.fromEulerAnglesYXZ(math.rad(v[1]), math.rad(v[2]), math.rad(v[3]))
end

RunService.PreSimulation:Connect(function()
	local now = workspace:GetServerTimeNow()
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local id = char and char:GetAttribute("Pose")
		local at = char and char:GetAttribute("PoseAt")
		if type(id) == "string" and type(at) == "number" and Poses.has(id) then
			local animator = char:FindFirstChildWhichIsA("Animator", true)
			if not (animator and animator.EvaluationThrottled) then
				local t = now - at
				local stop = Poses.length(id) + (char:GetAttribute("PoseHold") or 2)
				local weight = math.clamp(math.min(t / .2, (stop + fade - t) / fade), 0, 1)
				if weight > 0 then
					local js = jointsOf(char)
					for name, v in pairs(Poses.sample(id, t, weight)) do
						local j = js[name]
						if j and j.Parent then j.Transform = offset(v) * j.Transform end
					end
				end
			end
		end
	end
end)

return {}
