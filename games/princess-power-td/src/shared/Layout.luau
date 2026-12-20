--!strict
-- 3D layout of Moonrose Castle. Plain numbers only (x, z in studs) so the
-- command-line tests can check it; Roblox code builds Vector3s from these.
-- Each lane is a polyline from its enemy gate (pos 0) to the castle gate (pos 1),
-- matching the 0..1 lane progress used by Match.
local C = if script then require(script.Parent.Content) else require("./Content")
local L = {}

L.groundY = 0 -- top of the ground: on the 4-stud terrain grid, so terrain sits flush with parts
L.roadWidth = 12
L.padInset = 14 -- road centre to pad centre, toward the middle of the map; clears the first bend
L.padRadius = 5
L.padTop = 1.4 -- height of a build plot's top above the ground; towers stand on it
L.reach = 16 -- the princess stands at a post when within this of its pad centre
L.castReach = 24 -- she may cast while within this of her post
L.spawn = {x = -48, z = 0, fx = -1, fz = 0} -- royal dais, facing the roads
L.lobby = {x = 96, z = 0, fx = 1, fz = 0} -- Royal Dressing Room in the castle courtyard
L.gate = {x = 70, z = 0}

local upper = {{-200, -42}, {-145, -42}, {-110, -26}, {-65, -26}, {-35, -38}, {5, -38}, {35, -20}, {62, 0}}
local lower = {}
for i, p in ipairs(upper) do lower[i] = {p[1], -p[2]} end
L.names = {"Thornwood Road", "Moonlake Road"}

type Lane = {points: {{number}}, cum: {number}, total: number}
local lanes: {Lane} = {}
for _, pts in ipairs({upper, lower}) do
	local cum = {0}
	for i = 2, #pts do
		local dx, dz = pts[i][1] - pts[i - 1][1], pts[i][2] - pts[i - 1][2]
		cum[i] = cum[i - 1] + math.sqrt(dx * dx + dz * dz)
	end
	table.insert(lanes, {points = pts, cum = cum, total = cum[#cum]})
end
L.lanes = lanes

-- Position and unit heading at lane progress `pos` (clamped to 0..1).
function L.point(lane: number, pos: number): (number, number, number, number)
	local l = lanes[lane]
	local d = math.clamp(pos, 0, 1) * l.total
	local pts, cum = l.points, l.cum
	for i = 2, #pts do
		if d <= cum[i] or i == #pts then
			local seg = cum[i] - cum[i - 1]
			local t = if seg > 0 then math.clamp((d - cum[i - 1]) / seg, 0, 1) else 0
			local ax, az, bx, bz = pts[i - 1][1], pts[i - 1][2], pts[i][1], pts[i][2]
			local dx, dz = bx - ax, bz - az
			local len = math.max(1e-6, math.sqrt(dx * dx + dz * dz))
			return ax + dx * t, az + dz * t, dx / len, dz / len
		end
	end
	local last = pts[#pts]
	return last[1], last[2], 1, 0
end

-- Studs of road per unit of lane progress (ranges are given as progress).
function L.studsPerPos(lane: number): number
	return lanes[lane].total
end

-- Pad centre: beside the road at the pad's lane progress, offset toward the map's middle.
function L.pad(pad: number): (number, number)
	local lane, pos, outer = C.pad(pad)
	local x, z, dx, dz = L.point(lane, pos)
	local nx, nz = -dz, dx
	if (nz > 0) ~= (z < 0) then nx, nz = -nx, -nz end
	if outer then nx, nz = -nx, -nz end -- pads 9-16 sit on the far side of the road
	return x + nx * L.padInset, z + nz * L.padInset
end

-- Nearest pad to a point and its distance.
function L.nearestPad(x: number, z: number): (number, number)
	local best, bestD = 1, math.huge
	for i = 1, C.padCount do
		local px, pz = L.pad(i)
		local d = math.sqrt((px - x) ^ 2 + (pz - z) ^ 2)
		if d < bestD then best, bestD = i, d end
	end
	return best, bestD
end

-- The post the princess holds at (x, z), or nil when she is away from every pad.
function L.postAt(x: number, z: number): number?
	local pad, d = L.nearestPad(x, z)
	return if d <= L.reach then pad else nil
end

return L
