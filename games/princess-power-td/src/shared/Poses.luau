--!strict
-- Victory poses as joint keyframes, so they need no uploaded animation. Plain numbers
-- only (degrees and studs), so the command-line tests can check them; the client turns
-- each sample into joint offsets on the princess's own avatar.
--
-- Each key sets joints by R15 joint name: {x, y, z} rotation in degrees, plus an optional
-- fourth value that lifts (+) or lowers (-) the joint in studs. Joints a key leaves out
-- return to rest. Signs, for a rig facing -Z: shoulder +x swings the arm forward,
-- right shoulder +z / left shoulder -z lifts the arm out to the side; elbow +x bends
-- the forearm up; hip +x lifts the leg forward; knee -x bends it; waist and neck -x
-- bow forward; Root moves the whole body.
local Poses = {}

export type Joints = {[string]: {number}}
type Key = {t: number, j: Joints}
type Pose = {keys: {Key}, length: number}

local rest: Joints = {}
local defs: {[string]: Pose} = {
	curtsy = {length = 2.4, keys = {
		{t = 0, j = rest},
		{t = .7, j = {Root = {0, 0, 0, -.55}, LeftHip = {18, 0, 0}, LeftKnee = {-28, 0, 0}, RightHip = {-22, 0, -6}, RightKnee = {-46, 0, 0},
			Waist = {-16, 0, 0}, Neck = {-20, 0, 0}, LeftShoulder = {8, 0, -32}, RightShoulder = {8, 0, 32}, LeftElbow = {12, 0, 0}, RightElbow = {12, 0, 0}}},
		{t = 1.5, j = {Root = {0, 0, 0, -.55}, LeftHip = {18, 0, 0}, LeftKnee = {-28, 0, 0}, RightHip = {-22, 0, -6}, RightKnee = {-46, 0, 0},
			Waist = {-16, 0, 0}, Neck = {-20, 0, 0}, LeftShoulder = {8, 0, -32}, RightShoulder = {8, 0, 32}, LeftElbow = {12, 0, 0}, RightElbow = {12, 0, 0}}},
		{t = 2.4, j = {Neck = {8, 0, 0}, LeftShoulder = {0, 0, -48}, RightShoulder = {0, 0, 48}, LeftElbow = {16, 0, 0}, RightElbow = {16, 0, 0}}},
	}},
	cheer = {length = 2.2, keys = {
		{t = 0, j = rest},
		{t = .35, j = {Root = {0, 0, 0, -.25}, LeftShoulder = {0, 0, -150}, RightShoulder = {0, 0, 150}, Neck = {10, 0, 0}, LeftKnee = {-20, 0, 0}, RightKnee = {-20, 0, 0}}},
		{t = .6, j = {Root = {0, 0, 0, .9}, LeftShoulder = {0, 0, -160}, RightShoulder = {0, 0, 160}, Neck = {14, 0, 0}, LeftHip = {10, 0, 0}, RightHip = {10, 0, 0}, LeftKnee = {-30, 0, 0}, RightKnee = {-30, 0, 0}}},
		{t = .9, j = {Root = {0, 0, 0, -.15}, LeftShoulder = {0, 0, -145}, RightShoulder = {0, 0, 145}, Neck = {10, 0, 0}, LeftKnee = {-14, 0, 0}, RightKnee = {-14, 0, 0}}},
		{t = 1.2, j = {Root = {0, 0, 0, .7}, LeftShoulder = {0, 0, -160}, RightShoulder = {0, 0, 160}, Neck = {14, 0, 0}, LeftKnee = {-26, 0, 0}, RightKnee = {-26, 0, 0}}},
		{t = 1.55, j = {LeftShoulder = {0, 0, -150}, RightShoulder = {0, 0, 150}, LeftElbow = {20, 0, 0}, RightElbow = {20, 0, 0}, Neck = {12, 0, 0}}},
		{t = 2.2, j = {LeftShoulder = {0, 0, -140}, RightShoulder = {0, 0, 140}, LeftElbow = {10, 0, 0}, RightElbow = {10, 0, 0}, Neck = {12, 0, 0}}},
	}},
	star = {length = 1.6, keys = {
		{t = 0, j = rest},
		{t = .3, j = {Root = {0, 0, 0, -.3}, LeftKnee = {-20, 0, 0}, RightKnee = {-20, 0, 0}, RightShoulder = {20, 0, 60}, LeftShoulder = {0, 0, -20}}},
		{t = .75, j = {Root = {0, 0, 6, .15}, Waist = {0, 0, -7}, Neck = {18, -14, 0}, RightShoulder = {0, 0, 172}, RightElbow = {0, 0, 0},
			LeftShoulder = {-12, 0, -38}, LeftElbow = {70, 0, 0}, LeftHip = {0, 0, -8}, RightHip = {12, 0, 6}, RightKnee = {-14, 0, 0}}},
		{t = 1.6, j = {Root = {0, 0, 6, .1}, Waist = {0, 0, -7}, Neck = {16, -14, 0}, RightShoulder = {0, 0, 168}, RightElbow = {6, 0, 0},
			LeftShoulder = {-12, 0, -40}, LeftElbow = {72, 0, 0}, LeftHip = {0, 0, -8}, RightHip = {12, 0, 6}, RightKnee = {-14, 0, 0}}},
	}},
	twirl = {length = 2.3, keys = {
		{t = 0, j = rest},
		{t = .35, j = {Root = {0, 0, 0, .1}, LeftShoulder = {0, 0, -80}, RightShoulder = {0, 0, 80}, Neck = {6, 0, 0}}},
		{t = .95, j = {Root = {0, 180, 0, .3}, LeftShoulder = {0, 0, -86}, RightShoulder = {0, 0, 86}, Neck = {10, 0, 0}, LeftKnee = {-10, 0, 0}}},
		{t = 1.55, j = {Root = {0, 360, 0, .1}, LeftShoulder = {0, 0, -80}, RightShoulder = {0, 0, 80}, Neck = {6, 0, 0}}},
		{t = 2.3, j = {Root = {0, 360, 0, -.3}, Waist = {-8, 0, 0}, LeftHip = {14, 0, 0}, RightHip = {-16, 0, 0}, RightKnee = {-30, 0, 0}, LeftKnee = {-16, 0, 0},
			LeftShoulder = {10, 0, -55}, RightShoulder = {10, 0, 55}, LeftElbow = {14, 0, 0}, RightElbow = {14, 0, 0}, Neck = {-6, 0, 0}}},
	}},
	kiss = {length = 1.9, keys = {
		{t = 0, j = rest},
		{t = .5, j = {RightShoulder = {96, 0, 12}, RightElbow = {118, 0, 0}, Neck = {-4, 0, 0}, LeftShoulder = {0, 0, -22}}},
		{t = .85, j = {RightShoulder = {98, 0, 12}, RightElbow = {122, 0, 0}, Neck = {-6, 0, 0}, LeftShoulder = {0, 0, -22}}},
		{t = 1.3, j = {Waist = {-8, 0, 0}, RightShoulder = {82, 0, 30}, RightElbow = {8, 0, 0}, LeftShoulder = {0, 0, -55}, LeftElbow = {10, 0, 0},
			LeftHip = {-14, 0, 0}, LeftKnee = {-55, 0, 0}, Neck = {8, 0, 0}}},
		{t = 1.9, j = {Waist = {-6, 0, 0}, RightShoulder = {76, 0, 34}, RightElbow = {10, 0, 0}, LeftShoulder = {0, 0, -58}, LeftElbow = {12, 0, 0},
			LeftHip = {-14, 0, 0}, LeftKnee = {-55, 0, 0}, Neck = {8, 0, 0}}},
	}},
	-- Not a victory pose: cuddling a pet (timed to Cuddle.luau). Crouch with open arms,
	-- gather it in, sway with a pat or two, and set it down.
	cuddle = {length = 3.4, keys = {
		{t = 0, j = rest},
		{t = .4, j = {Root = {0, 0, 0, -.7}, LeftHip = {34, 0, 0}, LeftKnee = {-52, 0, 0}, RightHip = {-14, 0, 0}, RightKnee = {-52, 0, 0},
			Waist = {-14, 0, 0}, Neck = {-6, 0, 0}, LeftShoulder = {58, 0, -34}, RightShoulder = {58, 0, 34}, LeftElbow = {18, 0, 0}, RightElbow = {18, 0, 0}}},
		{t = .85, j = {Root = {0, 0, 0, -.5}, LeftHip = {24, 0, 0}, LeftKnee = {-38, 0, 0}, RightHip = {-10, 0, 0}, RightKnee = {-38, 0, 0},
			Neck = {-8, 0, 8}, LeftShoulder = {20, -34, 0}, RightShoulder = {20, 34, 0}, LeftElbow = {54, 0, 0}, RightElbow = {54, 0, 0}}},
		{t = 1.35, j = {Waist = {4, 0, -6}, Neck = {-8, 0, 14}, LeftShoulder = {20, -34, 0}, RightShoulder = {20, 34, 0}, LeftElbow = {56, 0, 0}, RightElbow = {56, 0, 0}}},
		{t = 1.75, j = {Waist = {4, 0, 6}, Neck = {-8, 0, 12}, LeftShoulder = {20, -34, 0}, RightShoulder = {34, 34, 0}, LeftElbow = {56, 0, 0}, RightElbow = {66, 0, 0}}},
		{t = 2.15, j = {Waist = {4, 0, -6}, Neck = {-8, 0, 14}, LeftShoulder = {20, -34, 0}, RightShoulder = {20, 34, 0}, LeftElbow = {56, 0, 0}, RightElbow = {56, 0, 0}}},
		{t = 2.6, j = {Waist = {4, 0, 5}, Neck = {-8, 0, 12}, LeftShoulder = {20, -34, 0}, RightShoulder = {34, 34, 0}, LeftElbow = {56, 0, 0}, RightElbow = {66, 0, 0}}},
		{t = 3, j = {Root = {0, 0, 0, -.4}, LeftHip = {20, 0, 0}, LeftKnee = {-32, 0, 0}, RightHip = {-10, 0, 0}, RightKnee = {-32, 0, 0},
			Waist = {-10, 0, 0}, LeftShoulder = {56, 0, -16}, RightShoulder = {56, 0, 16}, LeftElbow = {16, 0, 0}, RightElbow = {16, 0, 0}}},
		{t = 3.4, j = {Neck = {-4, 0, 6}, LeftShoulder = {24, -34, 0}, RightShoulder = {24, 34, 0}, LeftElbow = {56, 0, 0}, RightElbow = {56, 0, 0}}},
	}},
}

Poses.joints = {"Root", "Waist", "Neck", "LeftShoulder", "RightShoulder", "LeftElbow", "RightElbow", "LeftHip", "RightHip", "LeftKnee", "RightKnee"}

function Poses.length(id: string): number
	local def = defs[id]
	return if def then def.length else 0
end

local function smooth(a: number): number return a * a * (3 - 2 * a) end
local zero = {0, 0, 0, 0}

-- Joint values at `t` seconds into pose `id`, scaled by `weight` (0..1). After the last
-- key the pose holds. Unknown poses give an empty table.
function Poses.sample(id: string, t: number, weight: number?): Joints
	local def = defs[id]
	local out: Joints = {}
	if not def then return out end
	local keys = def.keys
	local a, b = keys[1], keys[#keys]
	for i = 1, #keys - 1 do
		if t < keys[i + 1].t then a, b = keys[i], keys[i + 1]; break end
	end
	local f = if b.t > a.t then smooth(math.clamp((t - a.t) / (b.t - a.t), 0, 1)) else 1
	if t >= keys[#keys].t then a, b, f = keys[#keys], keys[#keys], 1 end
	local w = math.clamp(weight or 1, 0, 1)
	for _, name in ipairs(Poses.joints) do
		local from, to = a.j[name] or zero, b.j[name] or zero
		local v = {}
		local any = false
		for k = 1, 4 do
			local value = (from[k] or 0) + ((to[k] or 0) - (from[k] or 0)) * f
			-- A full turn is the same as none, so a twirl that ends at 360 fades out
			-- without spinning back.
			if k <= 3 then value = (value + 180) % 360 - 180 end
			v[k] = value * w
			if v[k] ~= 0 then any = true end
		end
		if any then out[name] = v end
	end
	return out
end

function Poses.has(id: string): boolean return defs[id] ~= nil end

return Poses
