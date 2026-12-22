--!nonstrict
-- Loads each pet's plush mesh (C.pets[id].mesh: a Model asset made with Studio's mesh
-- generator, owned by the game's creator) into ReplicatedStorage.PetMeshes. Each one is
-- normalised there: anchored and non-colliding, scaled to C.pets[id].height studs tall,
-- with its pivot at the bottom centre facing -Z, so clients can clone it straight onto a
-- spot (Models.pet). Until a mesh arrives, or if its load fails, clients draw the built-in
-- primitive pet instead.
local RS = game:GetService("ReplicatedStorage")
local InsertService = game:GetService("InsertService")
local C = require(RS:WaitForChild("PrincessShared"):WaitForChild("Content"))

local folder = Instance.new("Folder")
folder.Name = "PetMeshes"
folder.Parent = RS

local function load(id, def)
	local ok, asset = pcall(InsertService.LoadAsset, InsertService, def.mesh)
	if not ok or not asset then
		warn("Pet mesh for " .. id .. " did not load: " .. tostring(asset))
		return
	end
	local m = Instance.new("Model")
	m.Name = id
	for _, d in ipairs(asset:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
			d.Parent = m
		end
	end
	asset:Destroy()
	if #m:GetChildren() == 0 then return end
	m.WorldPivot = CFrame.Angles(0, math.rad(def.turn or 0), 0)
	local _, size = m:GetBoundingBox()
	m:ScaleTo((def.height or 2) / size.Y)
	local box
	box, size = m:GetBoundingBox()
	m.WorldPivot = box * CFrame.new(0, -size.Y / 2, 0)
	m:PivotTo(CFrame.identity)
	m.Parent = folder
end

for _, id in ipairs(C.petOrder) do
	local def = C.pets[id]
	if def.mesh then task.spawn(load, id, def) end
end

return folder
