-- The car dance: PDHM123g on the bonnet of a red car, flashing colours, BAM BAM. MurkhideHorror plays it from
-- the title screen. Everything is made in the game: the avatar comes from the PDHM123gData modules and
-- the car, road and words are built here.
-- Prepare() once (it takes a moment), then Start(gui), Render(seconds) every frame, Stop().
local AssetService = game:GetService("AssetService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

---------------------------------------------------------------- tuning
-- The song: upload the audio of the video to Roblox and put its number here, like "rbxassetid://123456".
-- It starts together with the scene, so leave the two seconds before the first BAM in.
local SONG = ""
local SONG_VOLUME = 1
local NAME = "PDHM123g" -- on the billboards

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, rad, pi, clamp, floor, exp = math.sin, math.cos, math.rad, math.pi, math.clamp, math.floor, math.exp
local RGB = Color3.fromRGB
local WHITE, BLACK, RED = Color3.new(1, 1, 1), Color3.new(0, 0, 0), RGB(235, 20, 12)

local BEAT = 60 / 123
local DROP = 2.2 -- the first BAM
local LOOP = BEAT * 15.5 -- the dance is done twice
local FINISH = DROP + LOOP * 2 + 0.15
local STAGE = V(0, 900, -6000)
local VOID = STAGE + V(0, 0, 1500) -- the white room of the opening
local SEAT = V(0, 3.86, -4.1) -- hips, on the bonnet

local Dance = { LENGTH = FINISH + 0.45 }

local function ramp(a, b, x)
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function mix(a, b, t)
	return a + (b - a) * t
end
local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local lastYield = os.clock()
local function breathe()
	if os.clock() - lastYield > 0.012 then
		task.wait()
		lastYield = os.clock()
	end
end

---------------------------------------------------------------- unpacking the avatar (see tools/pack_avatar.py)
local function decode(chunks)
	local value = {}
	for i, c in { string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", 1, 64) } do
		value[c] = i - 1
	end
	value[61] = 0 -- padding
	local text = table.concat(chunks)
	local out = buffer.create(#text // 4 * 3)
	local at = 0
	for i = 1, #text, 4 do
		local a, b, c, d = string.byte(text, i, i + 3)
		local n = value[a] * 262144 + value[b] * 4096 + value[c] * 64 + value[d]
		buffer.writeu8(out, at, n // 65536)
		buffer.writeu8(out, at + 1, n // 256 % 256)
		buffer.writeu8(out, at + 2, n % 256)
		at += 3
		if i % 4096 == 1 then
			breathe()
		end
	end
	return out
end
local function unpack(packed)
	local size = buffer.readu32(packed, 0)
	local out = buffer.create(size)
	local from, to = 4, 0
	while to < size do
		local flags = buffer.readu8(packed, from)
		from += 1
		for bit = 0, 7 do
			if to >= size then
				break
			end
			if bit32.btest(flags, bit32.lshift(1, bit)) then
				local far, length = buffer.readu16(packed, from), buffer.readu8(packed, from + 2) + 4
				from += 3
				if far >= length then
					buffer.copy(out, to, out, to - far, length)
				else -- it overlaps itself: byte by byte
					for i = 0, length - 1 do
						buffer.writeu8(out, to + i, buffer.readu8(out, to + i - far))
					end
				end
				to += length
			else
				buffer.writeu8(out, to, buffer.readu8(packed, from))
				from += 1
				to += 1
			end
		end
		breathe()
	end
	return out
end

local function finish(em, name, parent)
	local mp = AssetService:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box })
	em:Destroy()
	mp.Name = name
	mp.Anchored = true
	mp.CanCollide, mp.CanTouch, mp.CanQuery = false, false, false
	mp.Color = WHITE
	mp.Material = Enum.Material.SmoothPlastic
	mp.Parent = parent
	return mp
end
local function newMesh()
	local em = AssetService:CreateEditableMesh()
	assert(em, "Out of EditableMesh memory")
	return em
end

-- returns name -> { part, middle of the part in the avatar's own space }
local function buildAvatar(parent)
	local chunks = {}
	for i = 1, 6 do
		chunks[i] = require(script.Parent:WaitForChild("PDHM123gData" .. i))
	end
	local d = unpack(decode(chunks))
	local at = 0
	local function u8()
		at += 1
		return buffer.readu8(d, at - 1)
	end
	local function u16()
		at += 2
		return buffer.readu16(d, at - 2)
	end
	local function f32()
		at += 4
		return buffer.readf32(d, at - 4)
	end

	local images = {}
	for i = 1, u8() do
		local w, h = u16(), u16()
		local palette = {}
		for c = 0, 255 do
			palette[c] = bit32.bor(u8(), u8() * 256, u8() * 65536, 0xff000000)
		end
		local px = buffer.create(w * h * 4)
		for p = 0, w * h - 1 do
			buffer.writeu32(px, p * 4, palette[buffer.readu8(d, at + p)])
			if p % 4096 == 0 then
				breathe()
			end
		end
		at += w * h
		local img = AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
		assert(img, "Out of EditableImage memory")
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), px)
		images[i] = img
	end

	local pieces = {}
	for _ = 1, u8() do
		local length = u8()
		local name = buffer.readstring(d, at, length)
		at += length
		local image = images[u8() + 1]
		local lo, span = V(f32(), f32(), f32()), V(f32(), f32(), f32())
		local vertices, triangles = u16(), u16()
		local em = newMesh()
		local verts, normals, uvs = {}, {}, {}
		for i = 0, vertices - 1 do
			verts[i] = em:AddVertex((V(u16(), u16(), u16()) / 65535 - V(0.5, 0.5, 0.5)) * span)
			uvs[i] = em:AddUV(Vector2.new(u16(), u16()) / 65535)
			normals[i] = em:AddNormal(V(buffer.readi8(d, at), buffer.readi8(d, at + 1), buffer.readi8(d, at + 2)) / 127)
			at += 3
			breathe()
		end
		for _ = 1, triangles do
			local a, b, c = u16(), u16(), u16()
			local face = em:AddTriangle(verts[a], verts[b], verts[c])
			em:SetFaceNormals(face, { normals[a], normals[b], normals[c] })
			em:SetFaceUVs(face, { uvs[a], uvs[b], uvs[c] })
			breathe()
		end
		local part = finish(em, name, parent)
		part.TextureContent = Content.fromObject(image)
		pieces[name] = { part = part, middle = lo + span / 2 }
	end
	return pieces
end

---------------------------------------------------------------- building blocks
local function block(parent, size, color, props)
	local p = make("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Size = size,
		Color = color,
		Material = Enum.Material.SmoothPlastic,
		TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth,
	})
	for k, v in props or {} do
		p[k] = v
	end
	p.Parent = parent
	return p
end
local TUBE, BALL = { Shape = Enum.PartType.Cylinder }, { Shape = Enum.PartType.Ball }

-- a smooth skin over cross-sections running from -Z to +Z; each goes over the top from -X to +X
local function loft(name, parent, sections)
	local lo, hi = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, s in sections do
		for _, p in s do
			lo, hi = lo:Min(p), hi:Max(p)
		end
	end
	local middle = (lo + hi) / 2
	local em = newMesh()
	local rows, around = #sections, #sections[1]
	local function point(i, j)
		return sections[clamp(i, 1, rows)][clamp(j, 1, around)]
	end
	local vert, normal = {}, {}
	for i = 1, rows do
		vert[i], normal[i] = {}, {}
		for j = 1, around do
			vert[i][j] = em:AddVertex(point(i, j) - middle)
			local n = (point(i + 1, j) - point(i - 1, j)):Cross(point(i, j + 1) - point(i, j - 1))
			normal[i][j] = em:AddNormal(n.Unit)
		end
	end
	local function face(a, b, c, na, nb, nc)
		em:SetFaceNormals(em:AddTriangle(a, b, c), { na, nb, nc })
	end
	for i = 1, rows - 1 do
		for j = 1, around - 1 do
			local a, b, c, e = vert[i][j], vert[i + 1][j], vert[i + 1][j + 1], vert[i][j + 1]
			local na, nb, nc, ne = normal[i][j], normal[i + 1][j], normal[i + 1][j + 1], normal[i][j + 1]
			face(a, b, c, na, nb, nc)
			face(a, c, e, na, nc, ne)
		end
	end
	for _, cap in { { 1, -1 }, { rows, 1 } } do -- close the ends
		local row = vert[cap[1]]
		local n = em:AddNormal(V(0, 0, cap[2]))
		for j = 2, around - 1 do
			if cap[2] < 0 then
				face(row[1], row[j], row[j + 1], n, n, n)
			else
				face(row[1], row[j + 1], row[j], n, n, n)
			end
		end
	end
	return finish(em, name, parent), CF(middle)
end

---------------------------------------------------------------- the car (nose at -Z, wheels on y = 0)
-- returns { part, offset } pairs; `paint` marks what a passing car recolours
local function buildCar(parent)
	local car = {}
	local function add(part, offset, paint)
		table.insert(car, { part = part, offset = offset, paint = paint })
		return part
	end
	local function section(z, w, low, side, top)
		local s = { V(-w * 0.94, low, z), V(-w, mix(low, side, 0.35), z), V(-w, mix(low, side, 0.75), z) }
		for i = 0, 8 do -- rounds over the shoulder, then a gentle crown
			local a = pi * (1 - i / 8)
			local c, h = cos(a), sin(a)
			local x = math.sign(c) * math.abs(c) ^ 0.55 * w * 0.985
			table.insert(s, V(x, side + (top - side) * h ^ 0.6, z))
		end
		for i = 3, 1, -1 do
			table.insert(s, s[i] * V(-1, 1, 1))
		end
		return s
	end
	local body, middle = loft("Body", parent, {
		section(-7.7, 2.5, 1.15, 1.9, 2.3), section(-7.45, 3, 0.95, 2.25, 2.75), section(-6.8, 3.3, 0.85, 2.5, 3.08),
		section(-5, 3.45, 0.8, 2.75, 3.34), section(-3, 3.5, 0.8, 2.9, 3.5), section(-1, 3.5, 0.8, 3, 3.65),
		section(3, 3.5, 0.8, 3, 3.75), section(6, 3.42, 0.9, 3, 3.75), section(7.1, 3.2, 1.1, 2.75, 3.5), section(7.5, 2.7, 1.3, 2.4, 2.9),
	})
	body.Color = RED
	body.Reflectance = 0.06
	add(body, middle, true)
	local function cabin(z, low, w, top, wide)
		return { V(-wide, low, z), V(-mix(wide, w, 0.5), mix(low, top, 0.55), z), V(-w, mix(low, top, 0.94), z), V(-w * 0.85, top, z),
			V(0, top + 0.06, z), V(w * 0.85, top, z), V(w, mix(low, top, 0.94), z), V(mix(wide, w, 0.5), mix(low, top, 0.55), z), V(wide, low, z) }
	end
	local glass, glassAt = loft("Glass", parent, {
		cabin(-1.8, 3.4, 2.85, 3.62, 3), cabin(-0.6, 3.4, 2.72, 4.55, 3.05), cabin(0.7, 3.4, 2.5, 5.35, 3.1), cabin(2.5, 3.4, 2.45, 5.5, 3.1),
		cabin(4.6, 3.4, 2.4, 5.35, 3.05), cabin(6.6, 3.4, 2.6, 3.8, 2.9),
	})
	glass.Color = RGB(52, 92, 128)
	glass.Reflectance = 0.15
	add(glass, glassAt)
	local function roof(z, w, y)
		return { V(-w, y - 0.16, z), V(-w * 0.96, y, z), V(-w * 0.6, y + 0.09, z), V(0, y + 0.12, z), V(w * 0.6, y + 0.09, z), V(w * 0.96, y, z), V(w, y - 0.16, z) }
	end
	local top, topAt = loft("Roof", parent, { roof(0.62, 2.5, 5.32), roof(1.4, 2.5, 5.48), roof(2.6, 2.48, 5.54), roof(4, 2.45, 5.5), roof(4.8, 2.42, 5.36) })
	top.Color = RED
	add(top, topAt, true)
	for x = -1, 1, 2 do
		local function bar(from, to, thick)
			local way = to - from
			add(block(parent, V(thick, 0.16, way.Magnitude), RED), CFrame.lookAt((from + to) / 2, to), true)
		end
		bar(V(2.88 * x, 3.62, -1.75), V(2.44 * x, 5.36, 0.7), 0.24)
		bar(V(2.42 * x, 5.36, 4.7), V(2.62 * x, 3.75, 6.6), 0.4)
		bar(V(2.98 * x, 3.7, 2.6), V(2.48 * x, 5.4, 2.6), 0.2)
		add(block(parent, V(0.85, 0.5, 0.4), RED), CF(3.6 * x, 4.05, -0.7), true) -- mirrors
		add(block(parent, V(1.25, 0.34, 0.5), RGB(255, 246, 214), { Name = "Lamp", Material = Enum.Material.Neon }), CF(2.2 * x, 2.32, -7.4) * A(0, -0.38 * x, 0))
		add(block(parent, V(1.3, 0.34, 0.3), RGB(150, 8, 8)), CF(2.2 * x, 2.7, 7.4) * A(0, 0.3 * x, 0))
		for _, z in { -4.9, 4.7 } do
			add(block(parent, V(0.9, 2.3, 2.3), RGB(22, 22, 25), TUBE), CF(3.2 * x, 1.15, z))
			add(block(parent, V(0.94, 1.45, 1.45), RGB(170, 174, 182), TUBE), CF(3.21 * x, 1.15, z))
			add(block(parent, V(0.97, 0.45, 0.45), RGB(60, 62, 68), TUBE), CF(3.22 * x, 1.15, z))
		end
	end
	add(block(parent, V(3.5, 0.62, 0.3), RGB(70, 72, 78)), CF(0, 2.02, -7.63)) -- grille
	for i = 0, 3 do
		add(block(parent, V(3.3, 0.07, 0.34), RGB(215, 218, 224)), CF(0, 1.79 + i * 0.15, -7.65))
	end
	add(block(parent, V(5.4, 0.42, 0.5), RGB(26, 26, 30)), CF(0, 1.15, -7.42)) -- bumper
	add(block(parent, V(6.2, 0.5, 13), RGB(26, 26, 30)), CF(0, 0.85, 0)) -- underside
	return car
end
local function placeCar(car, cf)
	for _, p in car do
		p.part.CFrame = cf * p.offset
	end
end

---------------------------------------------------------------- the dancer
-- joints in the avatar's own space (it faces -Z, so its right hand is at +X)
local HIP = V(0, 102.8, 0)
local JOINT = {
	Waist = V(0, 102.95, 0), Neck = V(0, 104.4, 0), Hip = V(-0.35, 102.65, 0), Knee = V(-0.35, 101.9, 0), Ankle = V(-0.35, 101.08, 0),
	ShoulderR = V(0.92, 104.05, 0), ShoulderL = V(-0.92, 104.05, 0), ElbowR = V(1.05, 103.58, 0), ElbowL = V(-1.05, 103.58, 0),
	WristR = V(1.05, 102.87, 0), WristL = V(-1.05, 102.87, 0),
}
-- pose fields are radians: roll is toward its right, lean is forward, arms go { out to the side, forward, elbow }
local function poseAvatar(pieces, root, p, t)
	local function joint(parent, at, parentAt, turn)
		return parent * CF(at - parentAt) * turn
	end
	local function put(name, bone, at)
		local piece = pieces[name]
		piece.part.CFrame = bone * CF(piece.middle - at)
	end
	local waist = joint(root, JOINT.Waist, HIP, A(-p.lean, p.yaw, -p.roll))
	local head = joint(waist, JOINT.Neck, JOINT.Waist, A(-p.nod, p.look, -p.tilt))
	put("LowerTorso", root, HIP)
	put("UpperTorso", waist, JOINT.Waist)
	put("Head", head, JOINT.Neck)
	put("Hair", head, JOINT.Neck)
	put("Scarf", head, JOINT.Neck)
	for side, x in { R = 1, L = -1 } do
		local arm = p[side]
		local shoulder, elbow, wrist = JOINT["Shoulder" .. side], JOINT["Elbow" .. side], JOINT["Wrist" .. side]
		local upper = joint(waist, shoulder, JOINT.Waist, A(arm[2], 0, 0) * A(0, 0, arm[1] * x))
		local lower = joint(upper, elbow, shoulder, A(arm[3], 0, 0))
		put("UpperArm" .. side, upper, shoulder)
		put("LowerArm" .. side, lower, elbow)
		put("Hand" .. side, lower, elbow)
	end
	local thigh = joint(root, JOINT.Hip, HIP, A(p.hip, 0, 0) * A(0, 0, -p.spread))
	local shin = joint(thigh, JOINT.Knee, JOINT.Hip, A(-p.knee, 0, 0))
	put("UpperLeg", thigh, JOINT.Hip)
	put("SpikesUpper", thigh, JOINT.Hip)
	put("LowerLeg", shin, JOINT.Knee)
	put("SpikesLower", shin, JOINT.Knee)
	put("Foot", shin, JOINT.Knee)
	pieces.Blade.part.CFrame = root * A(p.blade, 0, 0) * CF(pieces.Blade.middle - HIP)
	-- the ghost floats beside the shoulder, a little behind the beat
	local ghost = pieces.Ghost
	ghost.part.CFrame = root * CF(ghost.middle - HIP + V(-0.45 + 0.1 * sin(t * 2.1), 0.15 + 0.22 * sin(t * pi / BEAT - 0.9), 0)) * A(0, 0.3 * sin(t * 2.6), 0.25 * sin(t * pi / BEAT))
end

-- the dance, one pose per half beat where it changes:
-- half beat, roll, lean, yaw, head tilt, right arm { out, forward, elbow }, left arm, how far it stands up
local MOVES = {
	{ 0, 0, 0.1, 0, 0, { 1.5, 0.1, 0 }, { 1.3, 0.1, 0.2 }, 0 },
	{ 1, 0.08, 0.15, 0, 0.1, { 1.3, 0.3, 0.1 }, { 1.1, 0.4, 0.2 }, 0 },
	{ 2, -0.06, 0.2, 0.1, -0.12, { 1.85, 0.2, 0.2 }, { 0.9, 0.7, 0.3 }, 0 },
	{ 3, 0.05, 0.5, -0.2, 0.08, { 1.5, -0.1, 0.3 }, { 0.45, 2, 0.1 }, 0 }, -- reaches for the camera
	{ 4, -0.05, 0.5, 0.2, -0.08, { 0.45, 2, 0.2 }, { 1.5, -0.1, 0.2 }, 0 },
	{ 5, 0, -0.05, 0, 0, { 1.6, 0, 0 }, { 1.25, 0.1, 0 }, 0.55 }, -- pops up
	{ 6, 0.14, 0.25, 0, 0.2, { 1.35, 0.2, 0.2 }, { 1.1, 0.4, 0.2 }, 0.1 },
	{ 7, -0.12, 0.15, 0, 0.02, { 1.95, 0.1, 0 }, { 1, 0.3, 0 }, 0.2 },
	{ 8, 0.1, 0.3, 0, 0.1, { 1.4, 0.2, 0.2 }, { 1.2, 0.3, 0.2 }, 0 },
	{ 9, -0.08, 0.2, 0, -0.14, { 1.5, 0.3, 0.2 }, { 1.1, 0.4, 0.2 }, 0 },
	{ 10, -0.14, 0.2, 0, -0.12, { 1.6, 0.2, 0.2 }, { 1.05, 0.5, 0.2 }, 0 },
	{ 11, -0.38, 0.15, 0, -0.1, { 2.3, 0.2, 0.1 }, { 0.8, 0.7, 0.4 }, 0 }, -- big wave
	{ 12, -0.5, 0.15, 0.1, -0.2, { 2.45, 0.1, 0 }, { 0.7, 0.9, 0.4 }, 0 },
	{ 13, -0.1, 0.25, 0, 0.05, { 1.4, 0.3, 0.2 }, { 1.2, 0.3, 0.2 }, 0 },
	{ 14, -0.16, 0.25, 0, -0.2, { 1.5, 0.3, 0.2 }, { 1.1, 0.3, 0.2 }, 0 },
	{ 15, -0.16, 0.1, 0, 0.02, { 2, 0.1, 0 }, { 1, 0.2, 0 }, 0.2 },
	{ 16, 0.08, 0.35, 0, 0.06, { 1.45, 0.2, 0.2 }, { 1.2, 0.3, 0.2 }, 0 },
	{ 17, 0, 0.25, 0, 0.16, { 1.4, 0.3, 0.2 }, { 1.2, 0.3, 0.2 }, 0 },
	{ 18, 0.06, -0.08, 0.1, -0.08, { 1.9, 0, 0 }, { 1, 0.3, 0 }, 0.6 }, -- pops up
	{ 19, 0.02, -0.08, -0.1, 0, { 2.3, 0, 0 }, { 1, 0.2, 0 }, 0.6 },
	{ 20, 0, 0.25, 0, 0.1, { 1.4, 0.2, 0.2 }, { 1.2, 0.4, 0.2 }, 0.2 },
	{ 21, 0.12, 0.5, 0.25, 0.14, { 1.5, 0.2, 0.3 }, { 0.5, 1.8, 0.6 }, 0 },
	{ 22, 0, 0.25, 0, 0.1, { 1.4, 0.2, 0.2 }, { 1.2, 0.3, 0.2 }, 0 },
	{ 23, -0.1, 0.15, 0, 0, { 2, 0.1, 0 }, { 1, 0.2, 0 }, 0.2 },
	{ 24, 0.1, 0.35, 0, 0.1, { 1.4, 0.2, 0.2 }, { 1.2, 0.3, 0.2 }, 0 },
	{ 25, -0.14, 0.25, 0, -0.12, { 1.5, 0.3, 0.2 }, { 1.1, 0.4, 0.2 }, 0 },
	{ 26, 0, 0.5, -0.15, 0, { 0.9, 1, 0.5 }, { 0.9, 1, 0.5 }, 0 },
	{ 27, 0, -0.05, 0, 0.06, { 1.5, 0, 0 }, { 1.1, 0.2, 0 }, 0.5 },
	{ 28, -0.36, 0.1, 0.1, 0.2, { 2.4, 0.1, 0 }, { 0.8, 0.6, 0.3 }, 0.2 },
	{ 29, -0.05, 0.25, 0, -0.06, { 2.1, 0.1, 0.1 }, { 1, 0.3, 0.1 }, 0 },
	{ 30, 0.1, 0.4, 0, 0.14, { 1.4, 0.3, 0.2 }, { 1.2, 0.3, 0.2 }, 0 },
}
local function moveAt(h)
	local i = 1
	while MOVES[i + 1] and MOVES[i + 1][1] <= h do
		i += 1
	end
	local b = MOVES[i]
	local a = MOVES[i - 1] or b
	local k = clamp((h - b[1]) / 0.75, 0, 1)
	k = 1 - (1 - k) ^ 3 -- snaps in on the beat, then settles
	local function at(n)
		return mix(a[n], b[n], k)
	end
	local function arm(n)
		return { mix(a[n][1], b[n][1], k), mix(a[n][2], b[n][2], k), mix(a[n][3], b[n][3], k) }
	end
	return { roll = at(2), lean = at(3), yaw = at(4), tilt = at(5), R = arm(6), L = arm(7), up = at(8) }
end

---------------------------------------------------------------- the words: half beat, corner, word
local WORDS = {
	{ 0, "TL", "BAM" }, { 2, "TR", "BAM" }, { 2.7, "BL", "BA" }, { 3.7, "TL", "SA" }, { 5.7, "TR", "BIM" }, { 7.8, "BL", "ME" },
	{ 8.8, "TL", "SI" }, { 9.8, "TR", "BA" }, { 10.8, "BL", "BAS" }, { 13.7, "TL", "SIM" }, { 15.8, "TR", "BIS" }, { 16.8, "BL", "MI" },
	{ 17.8, "TL", "WA" }, { 19.8, "TR", "SA" }, { 20.8, "BL", "BI" }, { 23.7, "TL", "BAS" }, { 24.8, "TR", "SA" }, { 25.8, "BR", "SA" },
	{ 27.8, "BL", "BA" }, { 29.6, "TL", "BA" },
}
local CORNERS = { TL = { 0.03, 0.15, 0, -4 }, TR = { 0.97, 0.15, 1, -4 }, BL = { 0.03, 0.82, 0, -4 }, BR = { 0.97, 0.82, 1, -4 } }

---------------------------------------------------------------- putting it together
local set = nil
-- colours turn with the music: { part, saturation, value }
local function tintable(part, saturation, value)
	table.insert(set.tints, { part, saturation, value })
	return part
end

function Dance.Prepare()
	if set then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "MurkhideDance"
	set = { folder = folder, tints = {}, moving = {}, traffic = {} }
	local ok, problem = pcall(function()
		set.avatar = buildAvatar(folder)
		set.car = buildCar(folder)

		-- the road
		tintable(block(folder, V(46, 1, 900), WHITE, { Position = STAGE + V(4, -0.5, -400) }), 0.72, 0.36)
		for _, x in { -18, 26 } do
			tintable(block(folder, V(0.6, 0.1, 900), WHITE, { Position = STAGE + V(x, 0.05, -400) }), 0.06, 1)
			tintable(block(folder, V(0.5, 2, 900), WHITE, { Position = STAGE + V(x + math.sign(x) * 5, 1, -400) }), 0.35, 0.9)
		end
		for side = -1, 1, 2 do
			tintable(block(folder, V(600, 1, 900), WHITE, { Position = STAGE + V(4 + side * 323, -0.4, -400) }), 0.62, 0.74)
		end
		local function moving(part, x, y, z, every, turn)
			table.insert(set.moving, { part = part, at = V(x, y, z), every = every, turn = turn or CFrame.identity })
			return part
		end
		for i = 0, 11 do
			for _, x in { -7.5, 7.5, 17 } do
				moving(tintable(block(folder, V(0.55, 0.1, 9), WHITE), 0.06, 1), x, 0.06, i * 30, 360)
			end
		end
		local rng = Random.new(3)
		for i = 0, 13 do -- round trees
			for side = -1, 1, 2 do
				local x = 4 + side * rng:NextNumber(36, 80)
				local z, tall = i * 30 + rng:NextNumber(0, 18), rng:NextNumber(9, 15)
				moving(tintable(block(folder, V(tall, 1.6, 1.6), WHITE, TUBE), 0.6, 0.4), x, tall / 2, z, 420, A(0, 0, pi / 2))
				local d = rng:NextNumber(11, 16)
				moving(tintable(block(folder, V(d, d, d), WHITE, BALL), 0.72, rng:NextNumber(0.45, 0.62)), x, tall + d * 0.3, z, 420)
			end
		end
		-- a gantry over the road and billboards beside it
		for _, x in { -25, 33 } do
			moving(tintable(block(folder, V(1.6, 30, 1.6), WHITE), 0.3, 0.9), x, 15, 0, 420)
		end
		moving(tintable(block(folder, V(60, 2, 1.6), WHITE), 0.3, 0.9), 4, 29, 0, 420)
		for i, spot in { { 4, 29, 1, 26, 7 }, { -44, 17, 120, 22, 9 }, { 54, 17, 270, 22, 9 } } do
			local board = moving(tintable(block(folder, V(spot[4], spot[5], 0.6), WHITE), 0.75, 0.62), spot[1], spot[2], spot[3], 420)
			local face = make("SurfaceGui", { Face = Enum.NormalId.Back, LightInfluence = 0, CanvasSize = Vector2.new(spot[4] * 20, spot[5] * 20) }, board)
			make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(0.9, 0.8), Position = UDim2.fromScale(0.05, 0.1), Text = i == 1 and "BAM BAM CITY" or NAME, Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = WHITE }, face)
			if i > 1 then
				moving(tintable(block(folder, V(1, 13, 1), WHITE), 0.3, 0.5), spot[1], 6.5, spot[3], 420)
			end
		end
		-- other cars: copies of ours in the next lanes
		for i, spot in { { 12.3, 34, 0.9 }, { -12.5, 150, 1.5 }, { 21, 230, 0.75 } } do
			local copy = {}
			for _, p in set.car do
				local part = p.part:Clone()
				part.Parent = folder
				if p.paint then
					tintable(part, i == 1 and 0.3 or 0.7, 1)
				end
				table.insert(copy, { part = part, offset = p.offset })
			end
			table.insert(set.traffic, { car = copy, x = spot[1], start = spot[2], pace = spot[3] })
		end

		-- sky, and the white room
		local function screen(props, face)
			local p = block(folder, props.Size, WHITE, { Name = props.Name, Position = props.Position, CastShadow = false })
			local g = make("SurfaceGui", { Face = face, LightInfluence = 0, CanvasSize = Vector2.new(400, 200) }, p)
			return make("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = RGB(251, 251, 251) }, g)
		end
		set.sky = screen({ Name = "Sky", Size = V(2000, 700, 1), Position = STAGE + V(0, 250, -600) }, Enum.NormalId.Back)
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new(RGB(205, 205, 205), WHITE) }, set.sky)
		screen({ Name = "RoomWall", Size = V(600, 300, 1), Position = VOID + V(0, 100, -120) }, Enum.NormalId.Back)
		screen({ Name = "RoomFloor", Size = V(600, 1, 300), Position = VOID + V(0, -0.5, 0) }, Enum.NormalId.Top)
		set.shadow = block(folder, V(0.05, 1, 1), RGB(214, 214, 220), TUBE)
		set.carShadow = block(folder, V(8, 0.05, 16), RGB(214, 214, 220))
	end)
	if not ok then
		folder:Destroy()
		set = nil
		error(problem, 0)
	end
end

local function label(parent, name, props)
	props.Name = name
	props.BackgroundTransparency = 1
	props.Font = Enum.Font.GothamBlack
	props.TextScaled = true
	return make("TextLabel", props, parent)
end

---------------------------------------------------------------- sound
local function clip(file, speed, volume)
	local s = make("Sound", { SoundId = "rbxasset://sounds/" .. file, PlaybackSpeed = speed, Volume = volume }, SoundService)
	s:Play()
	Debris:AddItem(s, 3)
end
-- without the song: a plain beat from built-in clips, and a blip for every word
local function ownBeat(before, now)
	local h0, h1 = (before - DROP) / BEAT * 2, (now - DROP) / BEAT * 2
	if h1 < 0 or now > FINISH then
		return
	end
	if floor(h0) ~= floor(h1) then
		if floor(h1) % 2 == 0 then
			clip("action_jump_land.mp3", 0.7, 1.4)
		else
			clip("snap.wav", 1.5, 0.35)
		end
	end
	local loop = h1 >= 31 and 31 or 0
	for i, w in WORDS do
		if h0 < w[1] + loop and h1 >= w[1] + loop then
			clip("electronicpingshort.wav", ({ 0.5, 0.6, 0.67, 0.75, 0.9 })[i * 3 % 5 + 1], 0.8)
		end
	end
end

---------------------------------------------------------------- playing it
function Dance.Start(gui)
	set.folder.Parent = workspace
	local layer = make("Frame", { Name = "Dance", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 30 }, gui)
	set.layer = layer
	set.words = {}
	for corner, c in CORNERS do
		local w = {}
		for _, kind in { "echo", "main" } do
			local l = label(layer, corner .. kind, { AnchorPoint = Vector2.new(c[3], 0.5), Rotation = c[4], TextColor3 = WHITE, TextTransparency = 1, ZIndex = kind == "main" and 32 or 31,
				TextXAlignment = c[3] == 0 and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right })
			w[kind] = l
			w[kind .. "Edge"] = make("UIStroke", { Color = kind == "main" and BLACK or WHITE, Thickness = 2, Transparency = 1 }, l)
		end
		set.words[corner] = w
	end
	local pill = make("Frame", { Name = "Warning", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.11), Size = UDim2.fromOffset(300, 42), BackgroundColor3 = RGB(28, 28, 30), BorderSizePixel = 0, ZIndex = 33 }, layer)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
	set.pillEdge = make("UIStroke", { Color = RGB(250, 200, 40), Thickness = 2 }, pill)
	set.pillText = label(pill, "Text", { Text = "FLASHING COLOURS", Size = UDim2.fromScale(0.84, 0.5), Position = UDim2.fromScale(0.08, 0.25), TextColor3 = WHITE, ZIndex = 34 })
	set.pill = pill
	set.white = make("Frame", { Name = "White", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 40 }, layer)
	set.last = 0
	set.song = nil
	if SONG ~= "" then
		set.song = make("Sound", { SoundId = SONG, Volume = SONG_VOLUME }, SoundService)
		set.song:Play()
	end
end

function Dance.Stop()
	set.folder.Parent = nil
	set.layer:Destroy()
	if set.song then
		set.song:Destroy()
		set.song = nil
	end
end

-- the white room: a wave, a car turns up, it runs for it, the car goes after it
local function opening(t, camera)
	local p = { roll = 0, lean = 0.02, yaw = 0, nod = 0, look = 0, tilt = 0.05 * sin(t * 9), R = { 0.12, 0, 0.05 }, L = { 0.12, 0, 0.05 }, hip = 0, knee = 0, spread = 0, blade = 0 }
	local wave = ramp(0.3, 0.45, t) * (1 - ramp(1, 1.1, t))
	p.R = { 0.12 + (2.1 + 0.45 * sin(t * 20)) * wave, 0, 0.05 }
	local scared = ramp(1.02, 1.12, t) * (1 - ramp(1.25, 1.35, t))
	p.R[1] += 2.2 * scared
	p.L[1] += 2.2 * scared
	local run = ramp(1.25, 1.38, t)
	local stride = sin(t * 26)
	p.hip, p.knee = 0.9 * stride * run, (0.6 - 0.6 * stride) * run
	p.R[2], p.L[2] = 1.1 * stride * run, -1.1 * stride * run
	p.R[3], p.L[3] = 1.2 * run + 0.05, 1.2 * run + 0.05
	p.lean = 0.02 + 0.25 * run
	local x = -2.8 * ramp(0.28, 0.45, t) - 14 * math.max(0, t - 1.3) ^ 1.2
	local hop = 0.35 * scared + 0.15 * math.abs(stride) * run + 0.9 * (1 - ramp(0.12, 0.26, t))
	local grow = t > 0.14
	local feet = VOID + V(x, 0, 0)
	-- it faces the camera (+Z), and turns to its right to run off the screen
	poseAvatar(set.avatar, CF(feet + V(0, 1.97 + hop + (grow and 0 or -60), 0)) * A(0, pi + run * pi / 2, 0), p, t)
	set.shadow.Size = V(0.05, 3.4, 2)
	set.shadow.CFrame = CF(feet + V(0.7, grow and 0.03 or -5, 0)) * A(0, 0, pi / 2)

	local arrive = 1 - (1 - clamp((t - 0.45) / 0.3, 0, 1)) ^ 3
	local leave = ramp(1.6, 2.15, t)
	local at = VOID + V(mix(mix(14, 4.3, arrive), -8, leave), 0, mix(mix(-110, -10, arrive), 1, leave)) - V(0, t < 0.45 and 60 or 0, 0)
	local cf = CF(at) * A(0, pi - 1.15 * ramp(1.55, 1.9, t), 0) -- nose to the camera, then to the left
	placeCar(set.car, cf)
	set.carShadow.CFrame = cf * CF(-0.8, 0.02, 0.4)
	for _, c in set.car do
		if c.part.Name == "Lamp" then
			c.part.Color = t > 1 and RGB(255, 236, 170) or RGB(150, 160, 175)
		end
	end
	camera.CFrame = CFrame.lookAt(VOID + V(0, 4.2, 15), VOID + V(0, 3.2, 0))
	return 46
end

local function onTheRoad(t, camera)
	local since = t - DROP
	local second = since >= LOOP
	local s = second and since - LOOP or since
	local h = s / BEAT * 2
	local bounce = math.abs(cos(h * pi / 2)) ^ 1.5 -- one dip a beat
	local m = moveAt(h)
	local p = {
		roll = m.roll + 0.05 * sin(h * pi / 2), lean = m.lean + 0.07 * bounce, yaw = m.yaw, tilt = m.tilt + 0.09 * sin(h * pi / 2 + 0.5),
		nod = 0.16 * bounce - 0.42 - m.lean * 0.6, look = -m.yaw * 0.8 + 0.06 * sin(h * pi / 4), R = m.R, L = m.L,
		hip = mix(1.66, 0.75, m.up) + 0.06 * bounce, knee = mix(0.2, 0.65, m.up), spread = 0.3, blade = 0.62,
	}
	-- the road shudders past
	local car = CF(STAGE) * CF(0, 0.05 * math.noise(t * 7, 2), 0) * A(0, 0.05 * sin(t * 0.9), 0.012 * math.noise(t * 5, 9))
	placeCar(set.car, car)
	local seat = car * CF(SEAT + V(0, 0.75 * m.up + 0.06 * (1 - bounce), 0))
	poseAvatar(set.avatar, seat * A(0, pi, 0), p, t)
	for _, o in set.moving do
		local z = (o.at.Z + t * 75) % o.every
		o.part.CFrame = CF(STAGE + V(o.at.X, o.at.Y, z - o.every + 30)) * o.turn
	end
	for _, o in set.traffic do
		placeCar(o.car, CF(STAGE + V(o.x, 0, (o.start + t * 34 * o.pace) % 260 - 225)))
	end
	set.shadow.CFrame, set.carShadow.CFrame = CF(VOID - V(0, 40, 0)), CF(VOID - V(0, 40, 0))

	local hue = (0.49 + since / 3.72) % 1
	for _, o in set.tints do
		o[1].Color = Color3.fromHSV(hue, o[2], o[3])
	end
	set.sky.BackgroundColor3 = Color3.fromHSV(hue, 0.36, 1)

	-- from high over the roof, dive down to its face
	local close = ramp(0.28, 0.52, s)
	local ending = ramp(FINISH - 0.45, FINISH + 0.1, t)
	local far = CFrame.lookAt(V(1.3 + 0.6 * s, 11.6, 4.6), V(0.2, 4, -5.5)) * A(0, 0, 0.06)
	local sway = V(0.22 * sin(h * pi / 8), 0.1 * sin(h * pi / 4) - 0.05 * bounce, 0)
	local near = CFrame.lookAt(V(0.3, 7, -0.95) + sway, V(0.02, 5.45, -4.3)) * A(0, 0, 0.1 + 0.05 * sin(h * pi / 8 + 1))
	local face = CFrame.lookAt(V(0.1, 6.2, -1.7), V(0, 5.8, -4.2)) * A(0, 0, -0.25)
	camera.CFrame = CF(STAGE) * far:Lerp(near, close):Lerp(face, ending)
	return mix(mix(58, 78, close) - 2.5 * bounce * close, 66, ending)
end

local function showWords(t, view)
	local big = math.min(view.X, view.Y) * 0.125
	local h = (t - DROP) / BEAT * 2
	if h >= 31 then
		h -= 31
	end
	for corner, w in set.words do
		local word, age = nil, 0
		for _, o in WORDS do
			if o[2] == corner and h >= o[1] then
				word, age = o[3], (h - o[1]) * BEAT / 2
			end
		end
		local c = CORNERS[corner]
		local shown = word and t < FINISH and 1 - ramp(0.85, 1.1, age) or 0
		local pop = 0.45 + 0.55 * (1 - (1 - clamp(age / 0.11, 0, 1)) ^ 3)
		local dim = 0.55 * ramp(0.5, 0.62, age)
		local below = string.sub(corner, 1, 1) == "B" and -1 or 1
		for kind, slide in { main = 0, echo = ramp(0.06, 0.2, age) } do
			local l = w[kind]
			l.Visible = shown > 0
			l.Text = word or ""
			l.Size = UDim2.fromOffset(big * 4, big * pop * 1.15)
			l.Position = UDim2.new(c[1], 0, c[2], below * big * 0.86 * slide)
			w[kind .. "Edge"].Thickness = kind == "main" and big * 0.1 * pop or math.max(1, big * 0.028)
		end
		w.main.TextTransparency = 1 - shown * (1 - dim)
		w.mainEdge.Transparency = 1 - shown * (1 - dim * 1.2)
		w.echo.TextTransparency = 1
		w.echoEdge.Transparency = 1 - shown * (1 - ramp(0.42, 0.55, age))
	end
end

-- t: seconds since Start
function Dance.Render(t, camera)
	local view = camera.ViewportSize
	local fov
	if t < DROP - 0.05 then
		fov = opening(t, camera)
	else
		fov = onTheRoad(math.max(t, DROP), camera)
	end
	if view.X < view.Y then -- upright phones: keep the same width in view
		fov = math.deg(2 * math.atan(math.tan(rad(fov) / 2) * math.min(view.Y / view.X, 1.7)))
	end
	camera.FieldOfView = fov
	showWords(t, view)

	local again = DROP + LOOP
	local white = math.max(
		1 - ramp(0, 0.12, t),
		ramp(DROP - 0.22, DROP - 0.06, t) * (1 - ramp(DROP, DROP + 0.25, t)),
		0.9 * ramp(again - 0.22, again - 0.04, t) * (1 - ramp(again, again + 0.25, t)),
		ramp(FINISH - 0.05, FINISH + 0.15, t)
	)
	set.white.BackgroundTransparency = 1 - white
	local gone = ramp(1.55, 1.75, t)
	set.pill.BackgroundTransparency, set.pillText.TextTransparency, set.pillEdge.Transparency = gone, gone, gone
	if not set.song then
		ownBeat(set.last, t)
	end
	set.last = t
end

return Dance
