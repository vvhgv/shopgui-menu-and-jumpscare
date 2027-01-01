-- The shop's catalogue, and the little models used both as held tools and as shop icons.
-- kind: "use" = bought again and again, used up; "tool" = kept forever; "perk" = always on once bought.
-- What each item does is in ServerScriptService.MurkhideShop.
local Items = {}

Items.List = {
	{ id = "Bandage", name = "Bandage", price = 40, kind = "use", text = "Heals 50 health." },
	{ id = "Adrenaline", name = "Adrenaline", price = 60, kind = "use", text = "Run much faster for 8 seconds." },
	{ id = "Trap", name = "Bear Trap", price = 90, kind = "use", text = "Put it in its path. 75 damage." },
	{ id = "Ghost", name = "Ghost Jar", price = 150, kind = "use", text = "It can't see or hurt you for 8 seconds." },
	{ id = "Floodlight", name = "Floodlight", price = 180, kind = "perk", text = "A much wider, brighter torch." },
	{ id = "Machete", name = "Machete", price = 250, kind = "tool", text = "Get close. 35 damage a swing." },
	{ id = "Vest", name = "Armor Vest", price = 300, kind = "perk", text = "Max health goes up to 150." },
	{ id = "Boots", name = "Runner Boots", price = 350, kind = "perk", text = "You always run a little faster." },
	{ id = "Rifle", name = "Hunting Rifle", price = 600, kind = "tool", text = "60 damage from far away. Slow reload." },
}
Items.ById = {}
for _, item in Items.List do
	Items.ById[item.id] = item
end

local C, V, A = Color3.fromRGB, Vector3.new, CFrame.Angles
local M = Enum.Material
local BALL, TUBE = Enum.PartType.Ball, Enum.PartType.Cylinder -- tubes run along X
local UP = A(0, 0, math.rad(90)) -- stands a tube on end
local AHEAD = A(0, math.rad(90), 0) -- points a tube along Z

-- each part: size, offset from the hand, colour, material, shape or nil, transparency or nil
local function at(x, y, z, turn)
	return CFrame.new(x, y, z) * (turn or CFrame.identity)
end
local STEEL, DARK, WOOD, BLOOD = C(150, 152, 156), C(38, 39, 42), C(84, 54, 34), C(150, 16, 12)
local MODELS = {
	Bandage = {
		{ V(1, 0.62, 0.62), at(0, 0.15, 0), C(226, 220, 206), M.Fabric },
		{ V(0.14, 0.42, 0.66), at(0, 0.15, 0), BLOOD, M.Fabric },
		{ V(0.42, 0.14, 0.66), at(0, 0.15, 0), BLOOD, M.Fabric },
	},
	Adrenaline = {
		{ V(1.2, 0.36, 0.36), at(0, 0.3, 0, UP), C(200, 215, 220), M.Glass, TUBE, 0.45 },
		{ V(0.8, 0.28, 0.28), at(0, 0.18, 0, UP), C(110, 255, 90), M.Neon, TUBE },
		{ V(0.14, 0.56, 0.56), at(0, 0.92, 0, UP), STEEL, M.Metal, TUBE },
		{ V(0.3, 0.1, 0.1), at(0, 1.06, 0, UP), STEEL, M.Metal, TUBE },
		{ V(0.6, 0.04, 0.04), at(0, -0.55, 0, UP), STEEL, M.Metal, TUBE },
	},
	Trap = {
		{ V(0.12, 2, 2), at(0, 0, 0, UP), DARK, M.CorrodedMetal, TUBE },
		{ V(0.1, 0.7, 0.7), at(0, 0.12, 0, UP), BLOOD, M.Metal, TUBE },
		{ V(2.9, 0.14, 0.3), at(0, 0.02, 0), DARK, M.CorrodedMetal },
	},
	Ghost = {
		{ V(1, 0.85, 0.85), at(0, 0.2, 0, UP), C(190, 220, 235), M.Glass, TUBE, 0.55 },
		{ V(0.5, 0.5, 0.5), at(0, 0.25, 0), C(150, 230, 255), M.Neon, BALL },
		{ V(0.3, 0.3, 0.3), at(0.05, -0.05, 0), C(110, 190, 240), M.Neon, BALL },
		{ V(0.25, 0.6, 0.6), at(0, 0.8, 0, UP), WOOD, M.Wood, TUBE },
	},
	Floodlight = {
		{ V(1.5, 0.42, 0.42), at(0, 0, 0.3, AHEAD), DARK, M.Metal, TUBE },
		{ V(0.5, 0.85, 0.85), at(0, 0, -0.65, AHEAD), C(190, 120, 20), M.Metal, TUBE },
		{ V(0.06, 0.72, 0.72), at(0, 0, -0.92, AHEAD), C(255, 244, 200), M.Neon, TUBE },
	},
	Machete = {
		{ V(0.16, 0.9, 0.28), at(0, 0, 0), WOOD, M.Wood },
		{ V(0.24, 0.12, 0.5), at(0, 0.5, 0), DARK, M.Metal },
		{ V(0.07, 2.1, 0.42), at(0, 1.6, 0), STEEL, M.Metal },
		{ V(0.07, 0.5, 0.3), at(0, 2.8, 0.03, A(math.rad(14), 0, 0)), STEEL, M.Metal },
		{ V(0.08, 1.1, 0.16), at(0, 2.1, -0.15), BLOOD, M.Metal },
	},
	Vest = {
		{ V(1.7, 1.8, 0.8), at(0, 0, 0), C(58, 64, 48), M.Fabric },
		{ V(0.4, 0.5, 0.82), at(-0.55, 1.05, 0), C(48, 53, 40), M.Fabric },
		{ V(0.4, 0.5, 0.82), at(0.55, 1.05, 0), C(48, 53, 40), M.Fabric },
		{ V(0.45, 0.55, 0.25), at(-0.5, -0.45, -0.5), C(74, 80, 60), M.Fabric },
		{ V(0.45, 0.55, 0.25), at(0.5, -0.45, -0.5), C(74, 80, 60), M.Fabric },
		{ V(1.72, 0.14, 0.84), at(0, 0.1, 0), DARK, M.Fabric },
	},
	Boots = {
		{ V(0.55, 1, 0.6), at(-0.4, 0.3, 0.25), C(92, 24, 20), M.Leather },
		{ V(0.55, 0.45, 1.2), at(-0.4, -0.2, -0.05), C(92, 24, 20), M.Leather },
		{ V(0.6, 0.14, 1.28), at(-0.4, -0.47, -0.05), C(225, 220, 208), M.Rubber },
		{ V(0.55, 1, 0.6), at(0.4, 0.3, 0.25), C(92, 24, 20), M.Leather },
		{ V(0.55, 0.45, 1.2), at(0.4, -0.2, -0.05), C(92, 24, 20), M.Leather },
		{ V(0.6, 0.14, 1.28), at(0.4, -0.47, -0.05), C(225, 220, 208), M.Rubber },
	},
	Rifle = {
		{ V(0.2, 0.55, 0.22), at(0, -0.05, 0, A(math.rad(-20), 0, 0)), WOOD, M.Wood },
		{ V(0.22, 0.45, 1.2), at(0, 0.18, 0.85, A(math.rad(8), 0, 0)), WOOD, M.Wood },
		{ V(0.24, 0.3, 1.6), at(0, 0.32, -0.5), WOOD, M.Wood },
		{ V(2.6, 0.13, 0.13), at(0, 0.44, -1.7, AHEAD), DARK, M.Metal, TUBE },
		{ V(0.9, 0.2, 0.2), at(0, 0.68, -0.3, AHEAD), DARK, M.Metal, TUBE },
	},
}
for i = 1, 10 do -- the trap's teeth
	local turn = A(0, i / 10 * math.pi * 2, 0)
	table.insert(MODELS.Trap, { V(0.1, 0.55, 0.16), turn * at(0, 0.3, 0.88, A(math.rad(-16), 0, 0)), STEEL, M.Metal })
end

-- builds the parts of an item around an invisible handle
function Items.Build(id, container)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = V(0.3, 0.3, 0.3)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = container
	for _, d in MODELS[id] do
		local p = Instance.new("Part")
		p.Name = "Detail"
		if d[5] then
			p.Shape = d[5]
		end
		p.Size = d[1]
		p.CFrame = handle.CFrame * d[2]
		p.Color = d[3]
		p.Material = d[4]
		p.Transparency = d[6] or 0
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanCollide = false
		p.CanQuery = false
		p.Massless = true
		p.Parent = container
		local w = Instance.new("WeldConstraint")
		w.Part0 = handle
		w.Part1 = p
		w.Parent = p
	end
	return handle
end

return Items
