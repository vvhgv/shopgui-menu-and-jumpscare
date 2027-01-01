--!native
--!optimize 2
-- Murkhide: an original creature, sculpted in code.
-- The body is one signed distance field (blended muscles, bones and carved sockets) turned into
-- skinned meshes. Rest pose: feet on y = 0, facing -Z, about 9 studs tall.
-- Skin bends on bones; horn, teeth, claws and eyes are rigid parts carried by a bone. Keep the
-- skin light (see REGIONS): some renderers only refresh so many skinned vertices a frame, and
-- the furthest limbs freeze when there are more.
local AssetService = game:GetService("AssetService")
local noise, sqrt, abs, max, min, floor, exp = math.noise, math.sqrt, math.abs, math.max, math.min, math.floor, math.exp
local V = Vector3.new

local Sculptor = {}

---------------------------------------------------------------- skeleton (parents come first)
local BONES = {
	{ "Root", nil, V(0, 5.2, 1.8) },
	{ "Spine", "Root", V(0, 6, 1) },
	{ "Chest", "Spine", V(0, 6.9, 0) },
	{ "Neck", "Chest", V(0, 7.5, -1.2) },
	{ "Head", "Neck", V(0, 7.45, -2.4) },
	{ "Jaw", "Head", V(0, 7, -2.8) },
	{ "Tail1", "Root", V(0, 5.3, 2.1) },
	{ "Tail2", "Tail1", V(0, 4.7, 3.6) },
	{ "Tail3", "Tail2", V(0, 3.7, 5.1) },
	{ "Tail4", "Tail3", V(0, 3, 6.7) },
}
for _, s in { { "R", 1 }, { "L", -1 } } do
	local n, x = s[1], s[2]
	for _, b in {
		{ "Shoulder", "Chest", V(1.5 * x, 7.3, -0.7) },
		{ "Elbow", "Shoulder" .. n, V(2.3 * x, 4.9, 0.4) },
		{ "Hand", "Elbow" .. n, V(2.45 * x, 2.4, -1.1) },
		{ "Fingers", "Hand" .. n, V(2.5 * x, 1.6, -1.75) },
		{ "Hip", "Root", V(0.8 * x, 5.2, 1.7) },
		{ "Knee", "Hip" .. n, V(1.25 * x, 3.3, 0.3) },
		{ "Hock", "Knee" .. n, V(1.3 * x, 1.65, 2.2) },
		{ "Foot", "Hock" .. n, V(1.35 * x, 0.45, 1.1) },
	} do
		table.insert(BONES, { b[1] .. n, b[2], b[3] })
	end
end
local rest = {}
for _, b in BONES do
	rest[b[1]] = b[3]
end

---------------------------------------------------------------- shape (right half; mirrored in x)
-- prim: ax ay az  bx-ax by-ay bz-az  1/len2  ra  rb-ra  k  bone  sub  cx cy cz  reach
local prims = {}
local function cone(bone, a, ra, b, rb, k, sub)
	local d = b - a
	local l2 = d:Dot(d)
	local c = (a + b) / 2
	table.insert(prims, {
		a.X, a.Y, a.Z, d.X, d.Y, d.Z, l2 > 1e-9 and 1 / l2 or 0, ra, rb - ra, k or 0.2, bone, sub or false,
		c.X, c.Y, c.Z, sqrt(l2) / 2 + max(ra, rb),
	})
end
local function ball(bone, a, r, k, sub)
	cone(bone, a, r, a, r, k, sub)
end
local S = 1.28 -- skull scale
local HO = V(0, 7.45, -2.35)
local function H(x, y, z)
	return HO + V(x, y, z) * S
end

-- torso
cone("Chest", V(0, 6.85, -0.55), 0.98, V(0, 6.35, 0.65), 0.72, 0.3)
cone("Chest", V(0.38, 6.95, -0.55), 0.86, V(0.26, 6.4, 0.6), 0.62, 0.3)
cone("Chest", V(0, 7.55, -0.65), 0.72, V(0, 6.85, 0.7), 0.5, 0.35)
cone("Spine", V(0, 6.35, 0.75), 0.55, V(0, 5.6, 1.5), 0.46, 0.3)
cone("Root", V(0, 5.4, 1.6), 0.55, V(0, 5.25, 2), 0.5, 0.3)
cone("Root", V(0.3, 5.75, 1.45), 0.2, V(0.72, 5.5, 1.85), 0.3, 0.2)
cone("Chest", V(0.45, 7.95, 0.25), 0.2, V(1.2, 7.75, -0.6), 0.3, 0.2)
cone("Chest", V(0.3, 6.5, -1.15), 0.34, V(1.25, 7.1, -0.9), 0.36, 0.2)
-- neck
cone("Neck", V(0, 7.45, -0.9), 0.78, V(0, 7.45, -2.4), 0.52, 0.3)
cone("Neck", V(0.5, 7.9, -0.7), 0.3, V(0.3, 7.75, -2.3), 0.22, 0.2)
cone("Neck", V(0.34, 6.75, -1), 0.13, V(0.38, 7, -2.6), 0.12, 0.13)
cone("Neck", V(0.1, 6.65, -1.1), 0.12, V(0.12, 6.85, -2.6), 0.13, 0.1)
-- arm
cone("ShoulderR", V(1.5, 7.38, -0.7), 0.54, V(1.95, 6.35, -0.35), 0.3, 0.2)
cone("ShoulderR", V(1.5, 7.2, -0.7), 0.38, V(2.3, 4.9, 0.4), 0.22, 0.15)
cone("ShoulderR", V(1.8, 6.4, -0.6), 0.25, V(2.1, 5.55, -0.15), 0.22, 0.12)
cone("ShoulderR", V(1.85, 6.5, 0), 0.25, V(2.22, 5.4, 0.35), 0.19, 0.12)
cone("ElbowR", V(2.3, 4.95, 0.45), 0.19, V(2.34, 5.1, 0.85), 0.05, 0.12)
cone("ElbowR", V(2.3, 4.9, 0.4), 0.25, V(2.45, 2.4, -1.1), 0.15, 0.12)
cone("ElbowR", V(2.48, 4.6, 0.1), 0.25, V(2.52, 3.4, -0.6), 0.14, 0.1)
cone("ElbowR", V(2.25, 4.55, 0.3), 0.2, V(2.34, 3.2, -0.45), 0.11, 0.1)
ball("HandR", V(2.62, 2.45, -1), 0.14, 0.12)
cone("HandR", V(2.45, 2.4, -1.1), 0.18, V(2.5, 1.75, -1.6), 0.24, 0.15)
for i = -1, 1 do
	local x = 2.5 + i * 0.27
	local o = i * i
	cone("HandR", V(2.5 + i * 0.1, 2.2, -1.3), 0.1, V(x, 1.65, -1.78), 0.14, 0.1)
	ball("FingersR", V(x, 1.65, -1.8), 0.155, 0.06)
	cone("FingersR", V(x, 1.62, -1.8), 0.11, V(x + i * 0.13, 1.25 - 0.05 * o, -2.5 + 0.12 * o), 0.1, 0.05)
	ball("FingersR", V(x + i * 0.13, 1.25 - 0.05 * o, -2.5 + 0.12 * o), 0.13, 0.05)
	cone("FingersR", V(x + i * 0.13, 1.25 - 0.05 * o, -2.5 + 0.12 * o), 0.1, V(x + i * 0.16, 0.6, -2.72 + 0.12 * o), 0.085, 0.05)
end
cone("HandR", V(2.3, 2, -1.35), 0.15, V(1.95, 1.5, -1.65), 0.11, 0.1)
ball("HandR", V(1.95, 1.5, -1.65), 0.13, 0.05)
cone("HandR", V(1.95, 1.5, -1.65), 0.1, V(1.9, 1, -1.9), 0.08, 0.05)
-- leg
cone("HipR", V(0.78, 5.15, 1.7), 0.55, V(1.25, 3.3, 0.35), 0.28, 0.25)
cone("HipR", V(0.9, 4.95, 1.25), 0.36, V(1.3, 3.75, 0.35), 0.22, 0.15)
cone("HipR", V(0.82, 4.9, 2.1), 0.42, V(1.15, 3.5, 0.95), 0.2, 0.2)
ball("KneeR", V(1.27, 3.32, 0.14), 0.23, 0.12)
cone("KneeR", V(1.25, 3.3, 0.35), 0.28, V(1.3, 1.65, 2.2), 0.14, 0.15)
cone("KneeR", V(1.25, 3.05, 0.85), 0.27, V(1.3, 2.3, 1.7), 0.12, 0.15)
cone("HockR", V(1.3, 1.7, 2.2), 0.17, V(1.3, 2, 2.5), 0.05, 0.1)
cone("HockR", V(1.3, 1.65, 2.2), 0.18, V(1.35, 0.5, 1.15), 0.2, 0.12)
for i = -1, 1 do
	local o = i * i
	cone("FootR", V(1.35 + i * 0.1, 0.5, 1.1), 0.17, V(1.35 + i * 0.32, 0.3, 0.45 + 0.12 * o), 0.15, 0.1)
	ball("FootR", V(1.35 + i * 0.32, 0.32, 0.45 + 0.12 * o), 0.17, 0.05)
	cone("FootR", V(1.35 + i * 0.32, 0.3, 0.45 + 0.12 * o), 0.14, V(1.35 + i * 0.42, 0.16, 0.15 * o), 0.11, 0.05)
end
-- tail
cone("Tail1", V(0, 5.3, 2.1), 0.5, V(0, 4.7, 3.6), 0.33, 0.25)
cone("Tail2", V(0, 4.7, 3.6), 0.33, V(0, 3.7, 5.1), 0.22, 0.15)
cone("Tail3", V(0, 3.7, 5.1), 0.22, V(0, 3, 6.7), 0.14, 0.12)
cone("Tail4", V(0, 3, 6.7), 0.14, V(0, 3, 8.3), 0.04, 0.1)
-- skull, brow and eyelids
cone("Head", H(0, 0.16, -0.1), 0.52 * S, H(0, 0.1, -0.65), 0.5 * S, 0.25)
cone("Head", H(0, 0, -0.8), 0.43 * S, H(0, -0.27, -2), 0.24 * S, 0.2)
cone("Head", H(0.2, -0.14, -1), 0.28 * S, H(0.15, -0.34, -1.98), 0.19 * S, 0.12)
cone("Head", H(0.2, 0.2, -1.5), 0.085 * S, H(0.5, 0.36, -0.98), 0.14 * S, 0.1)
cone("Head", H(0.5, 0.36, -0.98), 0.14 * S, H(0.66, 0.42, -0.45), 0.15 * S, 0.1)
cone("Head", H(0.36, -0.03, -1.35), 0.06 * S, H(0.6, 0, -0.9), 0.07 * S, 0.06)
cone("Head", H(0.28, -0.16, -1.55), 0.1 * S, H(0.64, -0.04, -0.5), 0.17 * S, 0.1)
cone("Head", H(0, 0.34, -1.05), 0.1 * S, H(0, -0.06, -2.05), 0.07 * S, 0.12)
cone("Head", H(0.42, -0.4, -0.85), 0.09 * S, H(0.17, -0.57, -2.05), 0.08 * S, 0.08)
ball("Head", H(0, -0.56, -2.13), 0.1 * S, 0.1)
ball("Head", H(0, -0.45, -0.25), 0.38 * S, 0.2)
-- carved: temples, two pairs of eye sockets, nostrils, palate
ball("Head", H(0.8, 0.2, -0.2), 0.24 * S, 0.15, true)
ball("Head", H(0.5, 0.13, -1.17), 0.135 * S, 0.04, true)
ball("Head", H(0.7, 0.18, -0.72), 0.095 * S, 0.04, true)
cone("Head", H(0.12, -0.2, -2.3), 0.05 * S, H(0.17, -0.14, -2.1), 0.05 * S, 0.04, true)
cone("Head", H(0, -0.62, -0.7), 0.25 * S, H(0, -0.74, -2), 0.14 * S, 0.06, true)
-- jaw and tongue
cone("Jaw", H(0.52, -0.25, -0.4), 0.18 * S, H(0.24, -1.33, -1.75), 0.12 * S, 0.1)
cone("Jaw", H(0.24, -1.33, -1.75), 0.12 * S, H(0, -1.4, -1.98), 0.12 * S, 0.08)
cone("Jaw", H(0.12, -0.85, -0.45), 0.2 * S, H(0.05, -1.42, -1.7), 0.11 * S, 0.15)
cone("Head", H(0.5, -0.05, -0.55), 0.15 * S, H(0.5, -0.5, -0.5), 0.14 * S, 0.12)
cone("Jaw", H(0.45, -0.42, -0.85), 0.045 * S, H(0.42, -0.72, -0.92), 0.045 * S, 0.1)
cone("Jaw", H(0, -0.72, -0.5), 0.17 * S, H(0, -1.08, -1.25), 0.14 * S, 0.06)
cone("Jaw", H(0, -1.08, -1.25), 0.14 * S, H(0, -1.05, -1.72), 0.07 * S, 0.06)

local function smooth(a, b, x)
	local t = (x - a) / (b - a)
	t = if t < 0 then 0 elseif t > 1 then 1 else t
	return t * t * (3 - 2 * t)
end

local function primDist(p, x, y, z)
	local dx, dy, dz = x - p[1], y - p[2], z - p[3]
	local bx, by, bz = p[4], p[5], p[6]
	local h = (dx * bx + dy * by + dz * bz) * p[7]
	h = if h < 0 then 0 elseif h > 1 then 1 else h
	dx -= bx * h
	dy -= by * h
	dz -= bz * h
	return sqrt(dx * dx + dy * dy + dz * dz) - p[8] - p[9] * h
end

local function field(list, sx, y, z)
	local x = abs(sx)
	local d = 1e3
	for _, p in list do
		local e = primDist(p, x, y, z)
		local k = p[10]
		if p[12] then
			local h = k - abs(d + e)
			d = max(d, -e)
			if h > 0 then
				d += h * h / (4 * k)
			end
		else
			local h = k - abs(d - e)
			d = min(d, e)
			if h > 0 then
				d -= h * h / (4 * k)
			end
		end
	end
	if d < 0.3 and d > -0.3 then
		-- ribs showing through thin skin
		if y > 5.6 and y < 7.5 and z > -1.5 and z < 1.15 then
			local t = z * 0.89 - (y - 6.7) * 0.2 + x * 0.25
			local m = smooth(0.4, 0.75, x) * (1 - smooth(1.15, 1.4, x)) * smooth(5.6, 6, y) * (1 - smooth(7, 7.45, y)) * (1 - smooth(0.8, 1.15, z)) * smooth(-1.1, -0.7, z)
			d -= 0.055 * m * math.sin(t * 17)
		end
		local w = noise(sx * 1.3, y * 1.3, z * 1.3)
		d -= 0.05 * w
		-- creases and ropey tissue
		local r = abs(noise(sx * 3.1 + w, y * 2.2, z * 3.1 + 7))
		d += 0.035 * max(0, 0.16 - r) / 0.16
		d -= 0.014 * noise(sx * 9, y * 9, z * 9)
	end
	return d
end

---------------------------------------------------------------- pigment
local mouthA, mouthB = H(0, -0.62, -0.55), H(0, -0.98, -1.95)
local function pigment(x, y, z, nx, ny, nz, ao)
	local n1 = noise(x * 0.8 + 3, y * 0.8, z * 0.8)
	local n2 = noise(x * 2.6, y * 2.6 + 9, z * 2.6)
	local n3 = noise(x * 7, y * 7, z * 7 + 4)
	-- peat-dark back, pallid underside
	local pale = smooth(-0.1, 0.9, -ny * 0.8 + n1 * 0.5 + 0.15)
	local r, g, b = 0.44, 0.41, 0.33
	r += (0.82 - r) * pale
	g += (0.69 - g) * pale
	b += (0.57 - b) * pale
	local dark = smooth(0.1, 0.8, ny * 0.95 + n2 * 0.35 + n1 * 0.3)
	r += (0.2 - r) * dark * 0.75
	g += (0.21 - g) * dark * 0.75
	b += (0.18 - b) * dark * 0.75
	-- mottling
	local m = smooth(0.12, 0.35, n2 + n3 * 0.35)
	r *= 1 - 0.17 * m
	g *= 1 - 0.16 * m
	b *= 1 - 0.14 * m
	-- raw, blood-flushed patches
	local raw = smooth(0.25, 0.5, noise(x * 1.7 + 20, y * 1.7, z * 1.7)) * 0.4
	r += (0.5 - r) * raw
	g += (0.25 - g) * raw
	b += (0.2 - b) * raw
	-- extremities darken
	local ext = (1 - smooth(0.3, 2.8, y)) * 0.65
	r *= 1 - ext
	g *= 1 - ext
	b *= 1 - ext
	-- mouth lining
	if z < -2.6 and y > 5 then
		local ab = mouthB - mouthA
		local pa = V(x, y, z) - mouthA
		local h = math.clamp(pa:Dot(ab) / ab:Dot(ab), 0, 1)
		local q = pa - ab * h
		local len = q.Magnitude
		local facing = -(q.X * nx + q.Y * ny + q.Z * nz) / max(len, 1e-3)
		local f = smooth(0.1, 0.5, facing) * (1 - smooth(0.5, 0.72, len))
		r += (0.46 - r) * f
		g += (0.15 - g) * f
		b += (0.14 - b) * f
	end
	local a = ao * (0.92 + 0.3 * n3)
	local warm = 0.9 + 0.1 * ao
	return Color3.new(math.clamp(r * a, 0, 1), math.clamp(g * a * warm, 0, 1), math.clamp(b * a * warm, 0, 1))
end

---------------------------------------------------------------- mesh parts
local lastYield = os.clock()
local function breathe()
	if os.clock() - lastYield > 0.03 then
		task.wait()
		lastYield = os.clock()
	end
end

-- Without `carrier` the mesh is skinned; with it, the whole mesh rides rigidly on that bone.
local function newMesh(carrier)
	local em = AssetService:CreateEditableMesh()
	assert(em, "Out of EditableMesh memory")
	return { em = em, carrier = carrier, ids = {}, at = {}, lo = V(1e9, 1e9, 1e9), hi = V(-1e9, -1e9, -1e9), tris = 0 }
end
local function addVertex(m, p)
	m.lo = m.lo:Min(p)
	m.hi = m.hi:Max(p)
	local v = m.em:AddVertex(p)
	m.at[v] = p
	return v
end
local function boneId(m, name)
	local id = m.ids[name]
	if not id then
		id = m.em:AddBone({ Name = name, CFrame = CFrame.new(rest[name]), Virtual = false })
		m.ids[name] = id
	end
	return id
end
-- corner: { vertex, normal, color, uv, position, direction }
local function addFace(m, x, y, z)
	if (y[5] - x[5]):Cross(z[5] - x[5]):Dot(x[6] + y[6] + z[6]) < 0 then
		y, z = z, y
	end
	local em = m.em
	local face = em:AddTriangle(x[1], y[1], z[1])
	em:SetFaceNormals(face, { x[2], y[2], z[2] })
	em:SetFaceColors(face, { x[3], y[3], z[3] })
	em:SetFaceUVs(face, { x[4], y[4], z[4] })
	m.tris += 1
end

local function finish(m, name, parent)
	-- centre the mesh on itself: culling and skinning both measure from the mesh's own middle
	local c = (m.lo + m.hi) / 2
	local em = m.em
	for v, p in m.at do
		em:SetPosition(v, p - c)
	end
	for bone, id in m.ids do
		em:SetBoneCFrame(id, CFrame.new(rest[bone] - c))
	end
	local mp = AssetService:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box })
	em:Destroy() -- the part keeps its shape; this frees the edit memory for the next piece
	mp.Name = name
	mp.Anchored = true
	mp.CanCollide = false
	mp.CanTouch = false
	mp.CanQuery = false
	mp.Color = Color3.new(1, 1, 1)
	mp.Material = Enum.Material.SmoothPlastic
	local made = {}
	for bone in m.ids do
		local b = Instance.new("Bone")
		b.Name = bone
		b.CFrame = CFrame.new(rest[bone] - c)
		b.Parent = mp
		made[bone] = b
	end
	mp.Parent = parent
	return {
		part = mp,
		bones = made,
		carrier = m.carrier,
		offset = CFrame.new(m.carrier and c - rest[m.carrier] or c),
		tris = m.tris,
	}
end

---------------------------------------------------------------- posing
-- turn / shift: bone name -> Vector3 of radians / studs, both optional per bone
local spot = {}
function Sculptor.Pose(pieces, ground, turn, shift)
	for _, b in BONES do
		local name = b[1]
		local r, s = turn[name], shift[name]
		local step = b[3] - (b[2] and rest[b[2]] or Vector3.zero)
		local cf = CFrame.new(s and step + s or step)
		if r then
			cf *= CFrame.Angles(r.X, r.Y, r.Z)
		end
		spot[name] = b[2] and spot[b[2]] * cf or cf
	end
	for _, p in pieces do
		if p.carrier then
			p.part.CFrame = ground * spot[p.carrier] * p.offset
		else
			p.part.CFrame = ground * p.offset
			for name, bone in p.bones do
				bone.Transform = CFrame.new(-rest[name]) * spot[name]
			end
		end
	end
end

---------------------------------------------------------------- skin (surface nets)
local function sideBone(name, x)
	if x < 0 and string.sub(name, -1) == "R" then
		return string.sub(name, 1, -2) .. "L"
	end
	return name
end

local CORNERS = { { 0, 0, 0 }, { 1, 0, 0 }, { 0, 1, 0 }, { 1, 1, 0 }, { 0, 0, 1 }, { 1, 0, 1 }, { 0, 1, 1 }, { 1, 1, 1 } }
local EDGES = { { 1, 2 }, { 3, 4 }, { 5, 6 }, { 7, 8 }, { 1, 3 }, { 2, 4 }, { 5, 7 }, { 6, 8 }, { 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 } }
local UVS = 1 / 1.5

-- adds the part of the surface inside a box to mesh m; family is the set of bones that belong there
local function skin(m, family, lo, hi, cell)
	local B = 8
	-- a small overlap hides the joins between pieces: both sides lie on the same surface
	lo -= V(cell, cell, cell) * 1.5
	hi += V(cell, cell, cell) * 1.5
	local bxn, byn, bzn = math.ceil((hi.X - lo.X) / cell / B), math.ceil((hi.Y - lo.Y) / cell / B), math.ceil((hi.Z - lo.Z) / cell / B)
	local nx, ny = bxn * B + 1, byn * B + 1
	local nxy = nx * ny
	local vals, verts, cells = {}, {}, {}
	local em = m.em
	local R = B * cell * 0.87
	for bz = 0, bzn - 1 do
		for by = 0, byn - 1 do
			for bx = 0, bxn - 1 do
				-- only blocks near the surface are sampled, with only the muscles that reach them
				local cx, cy, cz = lo.X + (bx + 0.5) * B * cell, lo.Y + (by + 0.5) * B * cell, lo.Z + (bz + 0.5) * B * cell
				local list = {}
				for _, p in prims do
					local dx, dy, dz = abs(cx) - p[13], cy - p[14], cz - p[15]
					if dx * dx + dy * dy + dz * dz < (p[16] + R + 0.9) ^ 2 and primDist(p, abs(cx), cy, cz) < R + 0.6 then
						table.insert(list, p)
					end
				end
				if #list == 0 or abs(field(list, cx, cy, cz)) > R * 1.25 + 0.1 then
					continue
				end
				local i0, j0, k0 = bx * B, by * B, bz * B
				for k = k0, k0 + B do
					for j = j0, j0 + B do
						local row = k * nxy + j * nx
						for i = i0, i0 + B do
							if not vals[row + i] then
								vals[row + i] = field(list, lo.X + i * cell, lo.Y + j * cell, lo.Z + k * cell)
							end
						end
					end
				end
				for k = k0, k0 + B - 1 do
					for j = j0, j0 + B - 1 do
						for i = i0, i0 + B - 1 do
							local id = k * nxy + j * nx + i
							local neg = 0
							local c = {}
							for q, o in CORNERS do
								local v = vals[id + o[1] + o[2] * nx + o[3] * nxy]
								c[q] = v
								if v < 0 then
									neg += 1
								end
							end
							if neg == 0 or neg == 8 then
								continue
							end
							local sx, sy, sz, cnt = 0, 0, 0, 0
							for _, e in EDGES do
								local a, b = c[e[1]], c[e[2]]
								if (a < 0) ~= (b < 0) then
									local t = a / (a - b)
									local oa, ob = CORNERS[e[1]], CORNERS[e[2]]
									sx += oa[1] + (ob[1] - oa[1]) * t
									sy += oa[2] + (ob[2] - oa[2]) * t
									sz += oa[3] + (ob[3] - oa[3]) * t
									cnt += 1
								end
							end
							local x, y, z = lo.X + (i + sx / cnt) * cell, lo.Y + (j + sy / cnt) * cell, lo.Z + (k + sz / cnt) * cell
							-- skin weights come from whichever muscles are closest
							local best, owner = 1e3, nil
							local ds = {}
							for q, p in list do
								if not p[12] then
									local d = primDist(p, abs(x), y, z)
									ds[q] = d
									if d < best then
										best, owner = d, p[11]
									end
								end
							end
							if not family[owner] then
								continue -- a neighbouring limb poking into this box
							end
							local w = {}
							for q, d in ds do
								local g = exp(-(d - best) / 0.13)
								if g > 0.04 and family[list[q][11]] then
									local bn = sideBone(list[q][11], x)
									w[bn] = max(w[bn] or 0, g)
								end
							end
							local arr = {}
							for bn, g in w do
								table.insert(arr, { bn, g - 0.04 })
							end
							table.sort(arr, function(a, b)
								return a[2] > b[2]
							end)
							local total = 0
							for q = 1, min(4, #arr) do
								total += arr[q][2]
							end
							local wi, ww = {}, {}
							for q = 1, min(4, #arr) do
								wi[q] = boneId(m, arr[q][1])
								ww[q] = arr[q][2] / total
							end
							local e = 0.025
							local f1, f2, f3, f4 = field(list, x + e, y - e, z - e), field(list, x - e, y - e, z + e), field(list, x - e, y + e, z - e), field(list, x + e, y + e, z + e)
							local n = V(f1 - f2 - f3 + f4, -f1 - f2 + f3 + f4, -f1 + f2 - f3 + f4)
							n = n.Magnitude > 1e-6 and n.Unit or V(0, 1, 0)
							-- baked shading in folds and sockets
							local o1 = field(list, x + n.X * 0.12, y + n.Y * 0.12, z + n.Z * 0.12)
							local o2 = field(list, x + n.X * 0.4, y + n.Y * 0.4, z + n.Z * 0.4)
							local ao = 1 - 0.45 * math.clamp(1 - o1 / 0.12, 0, 1) - 0.5 * math.clamp(1 - o2 / 0.4, 0, 1)
							local pos = V(x, y, z)
							local vid = addVertex(m, pos)
							em:SetVertexBones(vid, wi)
							em:SetVertexBoneWeights(vid, ww)
							verts[id] = { vid, em:AddNormal(n), em:AddColor(pigment(x, y, z, n.X, n.Y, n.Z, max(ao, 0.12)), 1), pos, n }
							table.insert(cells, id)
						end
					end
				end
				breathe()
			end
		end
	end
	local function corner(v, axis)
		local key = 5 + axis
		local c = v[key]
		if not c then
			local p = v[4] * UVS
			local u = em:AddUV(axis == 1 and Vector2.new(p.Z, p.Y) or axis == 2 and Vector2.new(p.X, p.Z) or Vector2.new(p.X, p.Y))
			c = { v[1], v[2], v[3], u, v[4], v[5] }
			v[key] = c
		end
		return c
	end
	local steps = { { 1, nx, nxy }, { nx, 1, nxy }, { nxy, 1, nx } }
	for q, id in cells do
		local v0 = vals[id]
		for _, s in steps do
			local v1 = vals[id + s[1]]
			if v1 and (v0 < 0) ~= (v1 < 0) then
				local a, b, d, e = verts[id], verts[id - s[2]], verts[id - s[2] - s[3]], verts[id - s[3]]
				if a and b and d and e then
					local n = a[5] + b[5] + d[5] + e[5]
					local ax, ay, az = abs(n.X), abs(n.Y), abs(n.Z)
					local axis = (ax >= ay and ax >= az) and 1 or (ay >= az and 2 or 3)
					a, b, d, e = corner(a, axis), corner(b, axis), corner(d, axis), corner(e, axis)
					if (a[5] - d[5]).Magnitude < (b[5] - e[5]).Magnitude then
						addFace(m, a, b, d)
						addFace(m, a, d, e)
					else
						addFace(m, a, b, e)
						addFace(m, b, d, e)
					end
				end
			end
		end
		if q % 300 == 0 then
			breathe()
		end
	end
end

---------------------------------------------------------------- horn, teeth, claws
local function addSpike(m, a, ctrl, tip, r, opts)
	local em = m.em
	local rings, sides = opts.rings, opts.sides
	local prev
	local up = abs((tip - a).Unit.Y) > 0.9 and V(1, 0, 0) or V(0, 1, 0)
	local seed = a.X * 13 + a.Z * 7
	for i = 0, rings do
		local t = i / rings
		local p = a * (1 - t) ^ 2 + ctrl * (2 * t * (1 - t)) + tip * t ^ 2
		local tan = ((ctrl - a) * (1 - t) + (tip - ctrl) * t).Unit
		local sx = tan:Cross(up).Unit
		local sy = sx:Cross(tan)
		local rr = r * (1 - t) ^ 0.75
		if opts.ridged then
			rr *= 1 + 0.09 * math.sin(i * 2.1) * (1 - t) + 0.08 * noise(i * 0.7, seed)
		end
		local c = t < 0.45 and opts.base:Lerp(opts.mid, t / 0.45) or opts.mid:Lerp(opts.top, (t - 0.45) / 0.55)
		local ring = {}
		for s = 0, sides do
			local g = s / sides * math.pi * 2
			local n = sx * math.cos(g) + sy * math.sin(g)
			local q = p + n * max(rr, 0.002)
			local k = 0.85 + 0.35 * noise(s * 0.9 + seed, t * 9, seed)
			ring[s] = { addVertex(m, q), em:AddNormal((n + tan * 0.25).Unit), em:AddColor(Color3.new(min(1, c.R * k), min(1, c.G * k), min(1, c.B * k)), 1), em:AddUV(Vector2.new(s / sides, t * 2)), q, n }
		end
		if prev then
			for s = 0, sides - 1 do
				addFace(m, prev[s], prev[s + 1], ring[s + 1])
				addFace(m, prev[s], ring[s + 1], ring[s])
			end
		end
		prev = ring
	end
end

local function drop(x, y, z)
	-- walk down onto the skin
	for _ = 1, 60 do
		local d = field(prims, x, y, z)
		if d < 0.01 then
			break
		end
		y -= d * 0.8
	end
	return V(x, y, z)
end

-- collects spikes by the bone that carries them, then makes one rigid part for each
local function spikeSet()
	local sets, order = {}, {}
	local function spike(bone, ...)
		if not sets[bone] then
			sets[bone] = {}
			table.insert(order, bone)
		end
		table.insert(sets[bone], { ... })
	end
	local function build(suffix, parent)
		local out = {}
		for _, bone in order do
			local m = newMesh(bone)
			for _, s in sets[bone] do
				addSpike(m, table.unpack(s))
			end
			table.insert(out, finish(m, bone .. suffix, parent))
			breathe()
		end
		return out
	end
	return spike, build
end

local C = Color3.new
local function keratin(parent)
	local spike, build = spikeSet()
	local rng = Random.new(41)
	local function jit(a)
		return rng:NextNumber(-a, a)
	end
	local TOOTH = { base = C(0.3, 0.17, 0.1), mid = C(0.62, 0.52, 0.34), top = C(0.82, 0.76, 0.6), rings = 6, sides = 7 }
	local HORN = { ridged = true, rings = 26, sides = 12, base = C(0.1, 0.08, 0.065), mid = C(0.2, 0.165, 0.125), top = C(0.5, 0.43, 0.32) }
	local CLAW = { rings = 10, sides = 9, base = C(0.07, 0.055, 0.045), mid = C(0.13, 0.1, 0.08), top = C(0.4, 0.33, 0.24) }
	local SPINE = { ridged = true, rings = 14, sides = 9, base = C(0.1, 0.085, 0.07), mid = C(0.19, 0.155, 0.12), top = C(0.52, 0.44, 0.33) }
	for side = -1, 1, 2 do
		local function M(v)
			return V(v.X * side, v.Y, v.Z)
		end
		local n = side > 0 and "R" or "L"
		-- upper teeth
		for i = 0, 9 do
			local t = i / 9
			local a = H(0.41 - 0.24 * t, -0.45 - 0.15 * t, -0.88 - 1.2 * t)
			local L = ((i == 7 and 0.5) or (i == 4 and 0.34) or (i == 9 and 0.24) or rng:NextNumber(0.13, 0.25)) * S
			spike("Head", M(a), M(a + V(0.05 + jit(0.03), -L * 0.6, -0.05 + jit(0.03))), M(a + V(-0.02 + jit(0.04), -L, 0.06 + jit(0.05))), 0.05 + L * 0.09, TOOTH)
		end
		-- lower teeth
		for i = 0, 8 do
			local t = 0.36 + 0.64 * i / 8
			local a = H(0.52 - 0.28 * t, -0.25 - 1.08 * t, -0.4 - 1.35 * t) + V(-0.02, 0.09, -0.06)
			local L = ((i == 7 and 0.46) or (i == 4 and 0.3) or rng:NextNumber(0.13, 0.23)) * S
			spike("Jaw", M(a), M(a + V(0.06 + jit(0.03), L * 0.55, -L * 0.38)), M(a + V(0.01 + jit(0.04), L * 0.95, -L * 0.25 + jit(0.04))), 0.05 + L * 0.09, TOOTH)
		end
		spike("Jaw", M(H(0.09, -1.34, -1.98)), M(H(0.1, -1.24, -2.08)), M(H(0.1, -1.12, -2.06)), 0.055, TOOTH)
		spike("Head", M(H(0.07, -0.6, -2.15)), M(H(0.08, -0.72, -2.2)), M(H(0.07, -0.84, -2.15)), 0.055, TOOTH)
		-- horns
		spike("Head", M(H(0.42, 0.38, -0.25)), M(H(1.35, 1.25, 0.15)), M(H(0.85, 1.1 + 0.12 * side, 1.5)), 0.25, HORN)
		spike("Head", M(H(0.55, 0.12, -0.05)), M(H(1.25, 0.1, 0.25)), M(H(1.15, -0.2, 1)), 0.15, HORN)
		spike("Head", M(H(0.45, 0.42, -0.8)), M(H(0.62, 0.68, -0.75)), M(H(0.66, 0.78, -0.45)), 0.09, HORN)
		-- finger, thumb and toe claws
		for i = -1, 1 do
			local o = i * i
			local a = V(2.5 + i * 0.43, 0.68, -2.68 + 0.12 * o)
			spike("Fingers" .. n, M(a), M(a + V(0, -0.35, -0.24)), M(a + V(0, -0.65, 0.12)), 0.095, CLAW)
			local f = V(1.35 + i * 0.41, 0.19, 0.03 + 0.15 * o)
			spike("Foot" .. n, M(f), M(f + V(i * 0.04, 0.1, -0.28)), M(f + V(i * 0.06, -0.17, -0.5)), 0.11, CLAW)
		end
		spike("Hand" .. n, M(V(1.9, 1.06, -1.87)), M(V(1.87, 0.75, -2.12)), M(V(1.88, 0.45, -1.9)), 0.085, CLAW)
		-- shoulder thorns
		for i = 0, 3 do
			local p = drop(0.75 + i * 0.24, 9, -0.2 - i * 0.18)
			local L = 0.4 - i * 0.05 + jit(0.08)
			spike(i < 3 and "Chest" or "Shoulder" .. n, M(p - V(0, 0.06, 0)), M(p + V(0.05, L * 0.6, 0.05)), M(p + V(0.14, L, 0.3)), 0.1, HORN)
		end
	end
	-- dorsal spines
	for i = 0, 27 do
		local z = -2 + i * 0.34
		local bone = z < -1.1 and "Neck" or z < 0.7 and "Chest" or z < 1.5 and "Spine" or z < 2.3 and "Root" or z < 3.6 and "Tail1" or z < 5.1 and "Tail2" or z < 6.7 and "Tail3" or "Tail4"
		local p = drop(0, 9.5, z)
		local L = (0.28 + 0.75 * exp(-((z - 0.1) / 1.25) ^ 2)) * (1 - 0.55 * smooth(3, 7.2, z)) * rng:NextNumber(0.75, 1.15)
		if p.Y > 1 then
			spike(bone, p - V(0, 0.08, 0), p + V(jit(0.05), L * 0.65, L * 0.15), p + V(jit(0.1), L * 0.9, L * 0.75), 0.06 + L * 0.1, SPINE)
		end
	end
	return build("Keratin", parent)
end

---------------------------------------------------------------- eyes
local function eyes(parent)
	local m = newMesh("Head")
	local em = m.em
	-- centre, radius, gaze
	for _, e in { { V(0.445, 0.135, -1.11), 0.118, V(0.62, 0.02, -0.8) }, { V(0.645, 0.18, -0.71), 0.078, V(0.9, 0.12, -0.45) } } do
		for side = -1, 1, 2 do
			local c = H(e[1].X * side, e[1].Y, e[1].Z)
			local r = e[2] * S
			local f = V(e[3].X * side, e[3].Y, e[3].Z).Unit
			local right = f:Cross(V(0, 1, 0)).Unit
			local up = right:Cross(f)
			local prev
			for i = 0, 22 do
				local th = (i / 22) ^ 1.3 * 2
				local ring = {}
				for s = 0, 28 do
					local g = s / 28 * math.pi * 2
					local u, v = math.cos(g) * math.sin(th), math.sin(g) * math.sin(th)
					local n = f * math.cos(th) + right * u + up * v
					local p = c + n * r * (1 + 0.1 * max(0, 1 - th / 0.7)) -- cornea bulge
					local col
					if abs(u) / 0.13 + (v / 0.62) ^ 2 < 1 then
						col = C(0.01, 0.006, 0.004) -- slit pupil
					elseif th < 0.82 then
						local fib = 0.75 + 0.5 * noise(s * 1.1, th * 2, side * 3 + e[2] * 40)
						col = C(0.95, 0.72, 0.25):Lerp(C(0.45, 0.2, 0.04), (th / 0.82) ^ 1.4)
						col = C(min(1, col.R * fib), col.G * fib, col.B * fib)
					else
						col = C(0.07, 0.02, 0.015):Lerp(C(0.2, 0.06, 0.045), math.clamp((th - 0.9) * 2, 0, 1))
					end
					ring[s] = { addVertex(m, p), em:AddNormal(n), em:AddColor(col, 1), em:AddUV(Vector2.new(s / 28, i / 22)), p, n }
				end
				if prev then
					for s = 0, 27 do
						if i > 1 then
							addFace(m, prev[s], prev[s + 1], ring[s + 1])
						end
						addFace(m, prev[s], ring[s + 1], ring[s])
					end
				end
				prev = ring
			end
		end
	end
	return finish(m, "Eyes", parent)
end

---------------------------------------------------------------- saliva
local function saliva(parent)
	local spike, build = spikeSet()
	local W = { base = C(0.8, 0.8, 0.75), mid = C(0.85, 0.85, 0.8), top = C(0.9, 0.9, 0.85), rings = 10, sides = 6 }
	for _, s in { { 0.2, -1.95, 0.75 }, { -0.16, -2.05, 0.5 }, { -0.27, -1.6, 0.6 }, { 0.3, -1.45, 0.35 } } do
		local a = H(s[1], -0.62, s[2])
		spike("Head", a, a - V(0, s[3] * 0.5, 0), a - V(0.01, s[3], -0.01), 0.022, W)
	end
	for _, s in { { 0.14, 0.7 }, { -0.1, 0.4 } } do
		local a = H(s[1], -1.45, -1.9)
		spike("Jaw", a, a - V(0, s[2] * 0.5, 0), a - V(0, s[2], 0), 0.024, W)
	end
	local out = build("Saliva", parent)
	for _, r in out do
		r.part.Transparency = 0.55
		r.part.Reflectance = 0.1
		r.part.Material = Enum.Material.Glass
		r.part.CastShadow = false
	end
	return out
end

---------------------------------------------------------------- pebbled hide texture (tiles)
local function image(size, px)
	local img = AssetService:CreateEditableImage({ Size = Vector2.new(size, size) })
	assert(img, "Out of EditableImage memory")
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(size, size), px)
	return img
end
local function rgb(r, g, b)
	return bit32.bor(floor(math.clamp(r, 0, 1) * 255), floor(math.clamp(g, 0, 1) * 255) * 256, floor(math.clamp(b, 0, 1) * 255) * 65536, 0xff000000)
end

local function hide()
	local N, K = 512, 30
	local rng = Random.new(7)
	local px, py, ph = {}, {}, {}
	for i = 0, K * K - 1 do
		px[i], py[i], ph[i] = rng:NextNumber(0.1, 0.9), rng:NextNumber(0.1, 0.9), rng:NextNumber()
	end
	local h = table.create(N * N, 0)
	-- noise that wraps at the tile edge
	local function tn(x, y, f, s)
		local a, b = x / N, y / N
		local u, v = a * f, b * f
		local n00, n10 = noise(u, v, s), noise(u - f, v, s)
		local n01, n11 = noise(u, v - f, s), noise(u - f, v - f, s)
		return (n00 * (1 - a) + n10 * a) * (1 - b) + (n01 * (1 - a) + n11 * a) * b
	end
	for y = 0, N - 1 do
		for x = 0, N - 1 do
			local u, v = (x / N) * K + tn(x, y, 6, 1.5) * 1.2, (y / N) * K + tn(x, y, 6, 8.5) * 1.2
			local iu, iv = floor(u), floor(v)
			local f1, f2, id = 9, 9, 0
			for oy = -1, 1 do
				for ox = -1, 1 do
					local q = ((iv + oy) % K) * K + (iu + ox) % K
					local dx, dy = iu + ox + px[q] - u, iv + oy + py[q] - v
					local d = dx * dx + dy * dy
					if d < f1 then
						f2 = f1
						f1 = d
						id = q
					elseif d < f2 then
						f2 = d
					end
				end
			end
			local edge = min(1, (sqrt(f2) - sqrt(f1)) * 2.6)
			h[y * N + x + 1] = edge * (2 - edge) * (0.55 + 0.45 * ph[id]) + 0.5 * tn(x, y, 5, 3.3) + 0.14 * tn(x, y, 90, 5.5)
		end
		if y % 8 == 0 then
			breathe()
		end
	end
	local cb, nb, rb = buffer.create(N * N * 4), buffer.create(N * N * 4), buffer.create(N * N * 4)
	for y = 0, N - 1 do
		for x = 0, N - 1 do
			local i = y * N + x
			local c = h[i + 1]
			local gx = h[y * N + (x + 1) % N + 1] - h[y * N + (x - 1) % N + 1]
			local gy = h[((y + 1) % N) * N + x + 1] - h[((y - 1) % N) * N + x + 1]
			local n = V(-gx * 1.5, gy * 1.5, 1).Unit
			buffer.writeu32(nb, i * 4, rgb(n.X * 0.5 + 0.5, n.Y * 0.5 + 0.5, n.Z * 0.5 + 0.5))
			local k = math.clamp(0.5 + 0.5 * c, 0, 1)
			buffer.writeu32(cb, i * 4, rgb(k, k, k * 0.98))
			-- damp on the raised scales, dull in the cracks
			local r = math.clamp(0.72 - 0.34 * c, 0.3, 0.85)
			buffer.writeu32(rb, i * 4, rgb(r, r, r))
		end
		if y % 32 == 0 then
			breathe()
		end
	end
	return image(N, cb), image(N, nb), image(N, rb)
end

local function flat(v)
	local b = buffer.create(16 * 16 * 4)
	for i = 0, 255 do
		buffer.writeu32(b, i * 4, rgb(v, v, v))
	end
	return image(16, b)
end
local function gloss(piece, map)
	AssetService:CreateSurfaceAppearanceAsync({ RoughnessMap = Content.fromObject(map) }).Parent = piece.part
end

---------------------------------------------------------------- assemble
local function set(...)
	local s = {}
	for _, n in { ... } do
		s[n] = true
	end
	return s
end
local ARM = set("Chest", "ShoulderR", "ElbowR", "HandR", "FingersR")
-- name, bones that belong to it, then boxes: low corner, high corner, detail in studs (smaller is finer)
local REGIONS = {
	{ "HeadSkin", set("Neck", "Head", "Jaw"), { V(-1.35, 4.9, -5.6), V(1.35, 8.6, -2.05), 0.092 } },
	{ "Torso", set("Root", "Spine", "Chest", "Neck", "ShoulderR", "HipR", "Tail1"), { V(-1.75, 4.4, -2.05), V(1.75, 8.9, 2.6), 0.17 } },
	{ "ArmR", ARM, { V(1.75, 2.2, -2.05), V(3.1, 8.3, 1.3), 0.13 }, { V(1.6, 0.3, -3.1), V(3.2, 2.2, -0.6), 0.072 } },
	{ "ArmL", ARM, { V(-3.1, 2.2, -2.05), V(-1.75, 8.3, 1.3), 0.13 }, { V(-3.2, 0.3, -3.1), V(-1.6, 2.2, -0.6), 0.072 } },
	{ "Legs", set("Root", "HipR", "KneeR", "HockR", "FootR"), { V(-2, -0.1, -0.5), V(2, 4.4, 2.8), 0.13 } },
	{ "Tail", set("Root", "Tail1", "Tail2", "Tail3", "Tail4"), { V(-0.7, 2.6, 2.6), V(0.7, 5.9, 8.5), 0.125 } },
}

-- Returns the pieces (for Sculptor.Pose), the triangle count and the seconds taken.
function Sculptor.Build(parent)
	local t0 = os.clock()
	local hides = {}
	for _, r in REGIONS do
		local m = newMesh()
		for i = 3, #r do
			skin(m, r[2], r[i][1], r[i][2], r[i][3])
		end
		table.insert(hides, finish(m, r[1], parent))
	end
	local pieces = keratin(parent)
	local satin = flat(0.32)
	for _, p in pieces do
		gloss(p, satin)
	end
	local eye = eyes(parent)
	gloss(eye, flat(0.05))
	table.insert(pieces, eye)
	for _, p in saliva(parent) do
		table.insert(pieces, p)
	end

	local color, normal, rough = hide()
	for _, p in hides do
		p.part.TextureContent = Content.fromObject(color)
		AssetService:CreateSurfaceAppearanceAsync({ NormalMap = Content.fromObject(normal), RoughnessMap = Content.fromObject(rough) }).Parent = p.part
		table.insert(pieces, p)
	end
	local tris = 0
	for _, p in pieces do
		tris += p.tris
	end
	return pieces, tris, os.clock() - t0
end

return Sculptor
