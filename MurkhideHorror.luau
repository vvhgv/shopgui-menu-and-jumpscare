-- Title screen, jumpscares, night mood, sound and HUD. Everything here is local to this player.
-- The scares use the real 3D monster: it is borrowed from the map for a moment and posed on a dark
-- private stage far away, in front of the camera.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local Debris = game:GetService("Debris")

---------------------------------------------------------------- tuning
local TITLE = "MURKHIDE"
local VOLUME = 1 -- everything, 0 to 1
local AMBUSH_FIRST = { 22, 35 } -- seconds until the first random jumpscare
local AMBUSH_EVERY = { 35, 75 } -- seconds between the ones after that
local AMBUSH_MIN_DISTANCE = 75 -- never blind a player it could reach before they can see again
local DREAD_EVERY = { 14, 32 } -- seconds between noises right behind you
local ENCORE_CHANCE = 0.5 -- how often it comes back once more after it has eaten you
local NIGHT_LEVEL = 2.4 -- how well you can see without the torch

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera
local playEvent = ReplicatedStorage:WaitForChild("MurkhidePlay")
local scareEvent = ReplicatedStorage:WaitForChild("MurkhideScare")
local Sculptor = require(ReplicatedStorage:WaitForChild("MurkhideSculptor"))
local Scares = require(ReplicatedStorage:WaitForChild("MurkhideScares"))
local Sounds = require(ReplicatedStorage:WaitForChild("MurkhideSounds"))
local monster = workspace:WaitForChild("Murkhide")
local monsterRoot = monster:WaitForChild("Root")

local rng = Random.new()
local sin, noise, clamp, exp = math.sin, math.noise, math.clamp, math.exp
local V = Vector3.new
local RED, BONE, BLACK, WHITE = Color3.fromRGB(170, 12, 10), Color3.fromRGB(226, 214, 190), Color3.new(0, 0, 0), Color3.new(1, 1, 1)

local function ramp(a, b, x)
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function mix(a, b, t)
	return a + (b - a) * t
end
local function tween(object, time, goal, style)
	local t = TweenService:Create(object, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end
local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end

---------------------------------------------------------------- sound (built-in clips, bent out of shape)
local master = make("SoundGroup", { Name = "Murkhide", Volume = VOLUME }, SoundService)
local function sound(file, speed, volume, fx, parent)
	local s = make("Sound", {
		SoundId = string.find(file, "://", 1, true) and file or "rbxasset://sounds/" .. file,
		PlaybackSpeed = speed,
		Volume = volume,
		SoundGroup = master,
		RollOffMaxDistance = 140,
	}, parent or SoundService)
	if fx and fx.grit then
		make("DistortionSoundEffect", { Level = fx.grit, Priority = 2 }, s)
	end
	if fx and fx.echo then
		make("ReverbSoundEffect", { DecayTime = fx.echo, WetLevel = -4, DryLevel = 0, Priority = 1 }, s)
	end
	return s
end
local function play(...)
	local s = sound(...)
	s:Play()
	Debris:AddItem(s, 12)
	return s
end
-- our own recording of a sound, as a file for play() and sound(); nil while it has no number yet
local function own(name)
	local id = string.match(tostring(Sounds[name] or ""), "%d+")
	return id and "rbxassetid://" .. id or nil
end
-- plays our own recording; false if there isn't one
local function voice(name, volume, parent, speed)
	local file = own(name)
	if file then
		play(file, speed or 1, volume, nil, parent)
	end
	return file ~= nil
end
local function scream(power)
	if voice("scream", 2.4 * power, nil, rng:NextNumber(0.94, 1.06)) then
		play("impact_explosion_03.mp3", 0.3, 1.2 * power, { grit = 0.3 })
		return
	end
	play("impact_explosion_03.mp3", 0.85, 0.9 * power, { grit = 0.5 })
	play("uuhhh.mp3", 0.42, 2 * power, { grit = 0.92, echo = 1.5 })
	play("uuhhh.mp3", 0.3, 2 * power, { grit = 0.9 })
	play("ouch.ogg", 0.36, 1.6 * power, { grit = 0.92, echo = 2 })
	play("unsheath.wav", 0.55, 1.5 * power, { grit = 0.85, echo = 1.5 })
	play("swordslash.wav", 0.4, 1.4 * power, { grit = 0.8 })
	play("Rocket whoosh 01.wav", 2.1, 1 * power, { grit = 0.7 })
	play("impact_explosion_03.mp3", 0.3, 1.5 * power, { grit = 0.3 }) -- felt more than heard
	play("uuhhh.mp3", 0.62, 1.4 * power, { grit = 0.95 })
	task.delay(0.3, play, "ouch.ogg", 0.24, 1.8 * power, { grit = 0.95, echo = 3 })
end
local function thunder()
	play("impact_explosion_03.mp3", 0.38, 0.55, { echo = 6 })
end
local ambience = own("ambience")
local wind = ambience and sound(ambience, 1, 0.35) or sound("action_falling.ogg", 0.32, 0.35, { echo = 5 })
wind.Looped = true
wind:Play()
local heart = sound(own("heart") or "action_jump_land.mp3", own("heart") and 1 or 0.5, 1)
-- the small sounds before a scare (the names are the cues in MurkhideScares)
local CUES = {
	breath = function()
		if not voice("breath", 1.6) then
			play("uuhhh.mp3", 0.17, 1.5, { grit = 0.55, echo = 1.2 })
		end
	end,
	wind = function()
		play("action_falling.ogg", 0.22, 0.5, { echo = 5 })
	end,
	drop = function()
		if not voice("drop", 1.6) then
			play("swoosh.wav", 0.4, 1.3)
			play("action_jump_land.mp3", 0.35, 1.6, { echo = 2 })
		end
	end,
	creak = function()
		if not voice("creak", 1.6) then
			play("snap.wav", 0.3, 1.1, { echo = 1.5 })
		end
	end,
	heart = function()
		if not voice("heart", 1.6) then
			play("action_jump_land.mp3", 0.5, 1.4)
		end
	end,
	step = function()
		if not voice("step", 1.6) then
			play("action_jump_land.mp3", 0.3, 2, { grit = 0.3, echo = 2 })
		end
	end,
	click = function()
		if not voice("click", 1.6) then
			play("switch.wav", 0.7, 1.2)
		end
	end,
	off = function()
		if not voice("click", 1.6, nil, 0.8) then
			play("switch.wav", 0.5, 1.4)
		end
	end,
}
-- warm the clips up so the first scream is not late
for _, f in { "impact_explosion_03.mp3", "uuhhh.mp3", "ouch.ogg", "unsheath.wav", "swordslash.wav", "Rocket whoosh 01.wav", "swordlunge.wav", "switch.wav", "snap.wav", "splat.wav", "swoosh.wav" } do
	play(f, 1, 0)
end
for name in Sounds do
	voice(name, 0)
end

---------------------------------------------------------------- light
-- The stage is lit by the sun and ambient light only: lamps can take a second to appear after the
-- camera jumps, far too late for a jumpscare.
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or make("Atmosphere", {}, Lighting)
atmosphere.Offset = 0
atmosphere.Color = Color3.fromRGB(40, 46, 56)
atmosphere.Decay = Color3.fromRGB(12, 14, 18)
atmosphere.Glare = 0
atmosphere.Haze = 2
local grade = make("ColorCorrectionEffect", { Name = "MurkhideGrade" }, Lighting)
for _, name in { "SunRaysEffect", "DepthOfFieldEffect" } do
	local e = Lighting:FindFirstChildOfClass(name)
	if e then
		e.Enabled = false
	end
end
Lighting.EnvironmentDiffuseScale = 0.15
Lighting.EnvironmentSpecularScale = 0.25

local STAGE_TINT = Color3.fromRGB(255, 175, 150)
-- hour moves the light from a low side angle (7) to straight in the face (12)
local function stageLight(hour, brightness, fill)
	Lighting.ClockTime = hour
	Lighting.GeographicLatitude = -60
	Lighting.Brightness = brightness
	local c = Color3.fromRGB(fill, fill * 0.5, fill * 0.5)
	Lighting.Ambient, Lighting.OutdoorAmbient = c, c
	atmosphere.Density = 0
	grade.Contrast, grade.Saturation, grade.TintColor = 0.35, -0.1, STAGE_TINT
end
local function nightLight()
	Lighting.ClockTime = 0
	Lighting.GeographicLatitude = 0
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(30 * NIGHT_LEVEL, 33 * NIGHT_LEVEL, 42 * NIGHT_LEVEL)
	Lighting.OutdoorAmbient = Color3.fromRGB(34 * NIGHT_LEVEL, 40 * NIGHT_LEVEL, 54 * NIGHT_LEVEL)
	atmosphere.Density = 0.34
	grade.Contrast, grade.Saturation, grade.TintColor = 0.06, -0.25, WHITE
end

---------------------------------------------------------------- the stage
local STAGE = V(0, 900, 6000)
local EYE = STAGE + V(0, 6.8, -20) -- camera for the scares, looking at +Z
local stage = make("Folder", { Name = "MurkhideStage" }, workspace)
local function block(props)
	props.Anchored = true
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	return make("Part", props, stage)
end
block({ Size = V(600, 2, 600), Position = STAGE - V(0, 1, 0), Color = Color3.fromRGB(28, 27, 25), Material = Enum.Material.Mud })
do -- dead trees
	local r = Random.new(5)
	local function branch(cf, length, width, depth)
		block({
			Size = V(width, length, width),
			CFrame = cf * CFrame.new(0, length / 2, 0),
			Color = Color3.fromRGB(26, 22, 19),
			Material = Enum.Material.Wood,
		})
		if depth > 0 then
			for _ = 1, 2 do
				branch(cf * CFrame.new(0, length * 0.95, 0) * CFrame.Angles(r:NextNumber(-0.7, 0.7), r:NextNumber(0, 6), r:NextNumber(-0.7, 0.7)), length * r:NextNumber(0.55, 0.8), width * 0.6, depth - 1)
			end
		end
	end
	for _, at in { { -12, 15 }, { 11, 11 }, { -21, 30 }, { 20, 28 }, { 4, 36 }, { -6, 44 }, { 30, 44 }, { -34, 48 } } do
		branch(CFrame.new(STAGE + V(at[1], -0.5, at[2])) * CFrame.Angles(r:NextNumber(-0.12, 0.12), r:NextNumber(0, 6), r:NextNumber(-0.12, 0.12)), r:NextNumber(7, 11), r:NextNumber(0.9, 1.5), 4)
	end
end
-- painted sky with a blood moon
local backdrop = block({ Name = "Backdrop", Size = V(500, 200, 1), Position = STAGE + V(0, 60, 70), Color = BLACK })
local sky = make("SurfaceGui", { Face = Enum.NormalId.Front, LightInfluence = 0, CanvasSize = Vector2.new(2000, 800) }, backdrop)
local skyFill = make("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = WHITE }, sky)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(2, 2, 5)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(14, 16, 26)),
	ColorSequenceKeypoint.new(0.8, Color3.fromRGB(70, 74, 90)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 74, 90)),
}) }, skyFill)
local function disc(size, color, transparency, z)
	local f = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.6),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = color,
		BackgroundTransparency = transparency,
		BorderSizePixel = 0,
		ZIndex = z,
	}, sky)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
	return f
end
for i = 1, 14 do
	disc(186 + i * i * 1.3 + i * 5, Color3.fromRGB(200, 40, 20), 0.955, 2)
end
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(235, 120, 70), Color3.fromRGB(110, 14, 8)) }, disc(186, WHITE, 0, 3))

---------------------------------------------------------------- borrowing the monster
-- While `show` is set, MurkhideClient's poses are replaced by ours.
local show = nil
local realPose = Sculptor.Pose
function Sculptor.Pose(pieces, ground, turn, shift)
	if not show then
		return realPose(pieces, ground, turn, shift)
	end
	local t = os.clock()
	local T = {}
	local open, reach, thrash, yaw = show.open or 0, show.reach or 0, show.thrash or 0, show.yaw or 0
	local b = sin(t * 1.6)
	local shake = thrash * sin(t * 47)
	T.Spine = V(0.015 * b, 0, 0.03 * noise(t * 0.25, 1.7))
	T.Chest = V(0.025 * b + 0.1 * reach, yaw * 0.2 + shake * 0.3, 0)
	T.Neck = V(0.02 * sin(t * 1.6 - 0.6), yaw * 0.3 + shake * 0.4, 0)
	T.Head = V((show.nod or -0.1) - 0.15 * reach, yaw * 0.5 + shake, (show.tilt or 0) + 0.08 * noise(t * 0.3, 6) + shake * 0.6)
	T.Jaw = V(0.12 + 0.02 * b - 0.74 * open + shake * 0.5, 0, 0)
	for _, s in { { "R", 1 }, { "L", -1 } } do
		local n, x = s[1], s[2]
		T["Shoulder" .. n] = V(-0.03 * b + 1.7 * reach, 0, x * 0.3 * reach)
		T["Elbow" .. n] = V(0.02 * b + 0.35 * reach, 0, 0)
		T["Hand" .. n] = V(0.05 * noise(t * 0.5, x * 5) + 0.35 * reach, 0, 0)
		T["Fingers" .. n] = V(-math.abs(noise(t * 0.9, x * 11)) * 0.5 + 0.35 * reach + shake, 0, 0)
	end
	for i = 1, 4 do
		T["Tail" .. i] = V(0, sin(t * 0.9 - i * 0.75) * (0.05 + 0.05 * i), 0)
	end
	realPose(pieces, show.ground, T, {})
end

---------------------------------------------------------------- interface
local gui = make("ScreenGui", { Name = "MurkhideHorror", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 100, ZIndexBehavior = Enum.ZIndexBehavior.Global }, playerGui)
local GOTHIC = Enum.Font.GrenzeGotisch
local PLAIN = Enum.Font.SpecialElite

local function text(props, parent)
	props.BackgroundTransparency = 1
	props.TextScaled = true
	props.TextColor3 = props.TextColor3 or BONE
	props.Font = props.Font or PLAIN
	props.AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5)
	return make("TextLabel", props, parent)
end

-- darkened (or bloody) screen edges
local edges = {}
for _, e in { { 0, 0, 1, 0.3, 90 }, { 0, 0.7, 1, 0.3, -90 }, { 0, 0, 0.25, 1, 0 }, { 0.75, 0, 0.25, 1, 180 } } do
	local f = make("Frame", { Position = UDim2.fromScale(e[1], e[2]), Size = UDim2.fromScale(e[3], e[4]), BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 2 }, gui)
	make("UIGradient", { Rotation = e[5], Transparency = NumberSequence.new(0.1, 1) }, f)
	table.insert(edges, f)
end
local function setEdges(color, strength)
	for _, f in edges do
		f.BackgroundColor3 = color
		f.BackgroundTransparency = 1 - strength
	end
end

local black = make("Frame", { Name = "Black", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 50 }, gui)
local fading = nil
local function dark(alpha, time)
	if fading then
		fading:Cancel()
		fading = nil
	end
	if time then
		fading = tween(black, time, { BackgroundTransparency = 1 - alpha })
	else
		black.BackgroundTransparency = 1 - alpha
	end
end

-- three claw marks torn across the screen
local function claws(hold)
	for i = 1, 3 do
		local width = 7 + i % 2 * 5
		local f = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.16 + i * 0.17, -0.1),
			Size = UDim2.new(0, width, 0, 0),
			Rotation = 15 + i * 2,
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			ZIndex = 20,
		}, gui)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
		make("UIGradient", { Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 0, 0)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(215, 30, 24)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 0, 0)),
		}) }, f)
		task.delay((i - 1) * 0.035, function()
			tween(f, 0.12, { Size = UDim2.new(0, width, 1.2, 0) }, Enum.EasingStyle.Quart)
			task.wait(hold)
			tween(f, 0.5, { BackgroundTransparency = 1, Size = UDim2.new(0, 1, 1.25, 0) })
			Debris:AddItem(f, 0.6)
		end)
	end
end

-- title screen
local menu = make("Frame", { Name = "Menu", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 }, gui)
local titleBox = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 5 }, menu)
local ghost = text({ Text = TITLE, Font = GOTHIC, Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0.5, 0.5), TextColor3 = RED, TextTransparency = 0.35, ZIndex = 5 }, titleBox)
local title = text({ Text = TITLE, Font = GOTHIC, Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0.5, 0.5), TextColor3 = WHITE, ZIndex = 6 }, titleBox)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, BONE),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(215, 185, 160)),
	ColorSequenceKeypoint.new(0.68, Color3.fromRGB(200, 24, 16)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 0, 0)),
}) }, title)
make("UIStroke", { Color = Color3.fromRGB(20, 0, 0), Thickness = 2, Transparency = 0.2 }, title)
local tagline = text({ Text = "Every time the sky lights up, it is closer.", TextTransparency = 0.1, ZIndex = 6 }, menu)
make("UIStroke", { Color = BLACK, Thickness = 1.5, Transparency = 0.3 }, tagline)
local button = make("TextButton", {
	Name = "PlayButton",
	Text = "",
	AutoButtonColor = false,
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = WHITE,
	BorderSizePixel = 0,
	ZIndex = 6,
}, menu)
make("UICorner", { CornerRadius = UDim.new(0, 4) }, button)
local fill = make("UIGradient", { Rotation = 90 }, button)
local edge = make("UIStroke", { Color = Color3.fromRGB(255, 70, 50), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
local pulse = make("UIScale", {}, button)
text({ Text = "PLAY", Font = GOTHIC, Size = UDim2.fromScale(0.8, 0.86), Position = UDim2.fromScale(0.5, 0.48), ZIndex = 7 }, button)
local warning = text({ Text = "Headphones on. Loud, sudden jumpscares.", TextTransparency = 0.25, ZIndex = 6 }, menu)

local portrait = true
local function layout()
	local size = camera.ViewportSize
	portrait = size.X < size.Y
	if portrait then
		titleBox.Position, titleBox.Size = UDim2.fromScale(0.5, 0.17), UDim2.fromScale(0.94, 0.15)
		tagline.Position, tagline.Size = UDim2.fromScale(0.5, 0.25), UDim2.new(0.84, 0, 0, 17)
		button.Position, button.Size = UDim2.fromScale(0.5, 0.82), UDim2.new(0.66, 0, 0, 78)
		warning.Position, warning.Size = UDim2.fromScale(0.5, 0.915), UDim2.new(0.84, 0, 0, 15)
	else
		titleBox.Position, titleBox.Size = UDim2.fromScale(0.28, 0.32), UDim2.fromScale(0.48, 0.34)
		tagline.Position, tagline.Size = UDim2.fromScale(0.28, 0.5), UDim2.new(0.4, 0, 0, 20)
		button.Position, button.Size = UDim2.fromScale(0.28, 0.69), UDim2.new(0.26, 0, 0.17, 0)
		warning.Position, warning.Size = UDim2.fromScale(0.28, 0.86), UDim2.new(0.36, 0, 0, 16)
	end
end
layout()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)

-- in game
local hud = text({ Text = "", Position = UDim2.new(0.5, 0, 0, 72), Size = UDim2.new(0.5, 0, 0, 20), TextTransparency = 0.1, ZIndex = 4, Visible = false }, gui)
make("UIStroke", { Color = BLACK, Thickness = 1.5, Transparency = 0.3 }, hud)
local banner = text({ Name = "Banner", Text = "", Font = GOTHIC, Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromScale(0.9, 0.16), TextColor3 = Color3.fromRGB(215, 28, 20), TextTransparency = 1, ZIndex = 60 }, gui)
local detail = text({ Name = "Detail", Text = "", Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.new(0.84, 0, 0, 20), TextTransparency = 1, ZIndex = 60 }, gui)
local announced = 0
local function announce(big, small, hold)
	announced += 1
	local mine = announced
	banner.Text, detail.Text = big, small
	tween(banner, 0.15, { TextTransparency = 0 })
	tween(detail, 0.5, { TextTransparency = 0.1 })
	task.delay(hold, function()
		if mine == announced then
			tween(banner, 0.6, { TextTransparency = 1 })
			tween(detail, 0.6, { TextTransparency = 1 })
		end
	end)
end
local function clock(s)
	return string.format("%d:%02d", s // 60, s % 60)
end

---------------------------------------------------------------- state
local mode = "loading" -- loading, menu, scare, dark, game
local busy = true -- the title, a scare or the death screen is up
local torch = make("Part", { Name = "Torch", Size = V(0.2, 0.2, 0.2), Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false }, stage)
local beam = make("SpotLight", { Range = 60, Angle = 85, Brightness = 0, Color = Color3.fromRGB(255, 240, 214), Shadows = true, Face = Enum.NormalId.Front }, torch)
local glow = make("PointLight", { Range = 20, Brightness = 0, Color = Color3.fromRGB(190, 205, 235) }, torch)
local startedAt, best = os.clock(), 0
local nextAmbush = math.huge
local kick, hurt = 0, 0 -- fov punch and damage flash, both fade out

local function hideControls(hidden)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, not hidden)
	end)
	local touch = playerGui:FindFirstChild("TouchGui")
	if touch then
		touch.Enabled = not hidden
	end
end

-- hand the camera and controls back to the player
local function resume(fade)
	show = nil
	mode = "game"
	kick, hurt = 0, 0
	nightLight()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	camera.CameraType = Enum.CameraType.Custom
	if humanoid then
		camera.CameraSubject = humanoid
	end
	camera.FieldOfView = 70
	hideControls(false)
	hud.Visible = true
	dark(0, fade)
	busy = false
end
local function newRun()
	startedAt = os.clock()
	nextAmbush = startedAt + rng:NextNumber(AMBUSH_FIRST[1], AMBUSH_FIRST[2])
end

---------------------------------------------------------------- jumpscare
-- What each scare looks like is in MurkhideScares; this shows it, with its sounds.
local scareAt, scareKind = 0, nil
local function renderScare(t)
	local s = t - scareAt
	local f = scareKind.frame(s)
	local ground, view = Scares.Place(f, EYE, s)
	f.ground = ground
	show = f
	stageLight(f.hour, f.bright, f.fill)
	camera.CFrame = view
	camera.FieldOfView = f.fov
	black.BackgroundTransparency = 1 - f.dark
	-- the edges go red and close in when it hits
	local after = s - scareKind.hit
	setEdges(after > 0 and RED or BLACK, after > 0 and 0.55 + 0.35 * exp(-after * 2) or 0.6)
end

local function scare(name, power)
	local kind = Scares.Kinds[name]
	hud.Visible = false
	hideControls(true)
	camera.CameraType = Enum.CameraType.Scriptable
	wind.Volume = 0 -- silence is half of it
	dark(1)
	show = { ground = CFrame.new(STAGE) }
	stageLight(7.4, 1.5, 12)
	camera.CFrame = CFrame.lookAt(EYE, EYE + V(0, 0, 1))
	task.wait(0.15) -- let the stage be drawn before it is revealed
	scareKind, scareAt = kind, os.clock()
	mode = "scare"
	for _, cue in kind.cues do
		task.wait(cue[1] - (os.clock() - scareAt))
		if cue[2] == "scream" then
			scream(power)
			claws(0.3)
		else
			CUES[cue[2]]()
		end
	end
	if kind.bite then
		task.wait(kind.length - 0.14 - (os.clock() - scareAt))
		if not voice("bite", 2) then
			play("snap.wav", 0.5, 2, { grit = 0.6 })
			play("splat.wav", 0.6, 1.6)
		end
	end
	task.wait(kind.length - (os.clock() - scareAt))
	mode = "dark"
	dark(1)
	setEdges(BLACK, 0.5)
	wind.Volume = 0.35
end

---------------------------------------------------------------- title screen scene
local steps, flash, nextFlash, creep = 0, 0, 0, 0
local lean = Vector2.zero
local function renderMenu(t, dt)
	if t > nextFlash then
		nextFlash = t + rng:NextNumber(6, 10)
		flash = 1
		if creep > 0 then
			steps = math.min(steps + 1, 5) -- it moves while you are dazzled
		end
		creep += 1
		task.delay(0.25, thunder)
	end
	flash *= exp(-dt * 3.2)
	stageLight(8 + 2.5 * flash, 2.1 + 5 * flash, 24 + 60 * flash)
	sky.Brightness = 1 + 1.5 * flash

	local size = camera.ViewportSize
	local m = UserInputService:GetMouseLocation()
	local aim = Vector2.new(clamp(m.X / size.X - 0.5, -0.5, 0.5), clamp(m.Y / size.Y - 0.5, -0.5, 0.5))
	lean = lean:Lerp(aim, 1 - exp(-dt * 2))
	local d = 12 - steps * 1.2 -- snout to camera
	local from = STAGE + V(-lean.X * 1.6 + 0.5 * noise(t * 0.2, 1), 3.4 - lean.Y * 0.7 + 0.15 * noise(t * 0.23, 5), -9)
	show.ground = CFrame.new(STAGE + V(0, 0, -9 + 5.1 + d))
	show.yaw = -(from.X - STAGE.X) / (d + 1)
	show.nod = -0.08
	show.open = 0.2 + 0.16 * noise(t * 0.5, 8) + 0.35 * flash
	show.tilt = 0.14 * sin(t * 0.33)
	show.reach, show.thrash = 0, 0

	-- keep its eyes just below the title; in landscape, push it to the right half
	local pitch = math.atan(4.3 / (d + 1.3)) - (portrait and 0.13 or 0.1)
	camera.CFrame = CFrame.lookAt(from, from + V(portrait and 0 or 0.42, math.tan(pitch), 1))
	camera.FieldOfView = portrait and 62 or 52

	-- title jitters now and then; the button beats like a heart
	local twitch = noise(t * 2.3, 40) > 0.28 and 1 or 0
	ghost.Position = UDim2.new(0.5, 3 + twitch * rng:NextInteger(-9, 9), 0.5, 3 + twitch * rng:NextInteger(-4, 4))
	title.Rotation = twitch * rng:NextNumber(-0.6, 0.6)
	local beat = (t * 1.05) % 1
	local thump = exp(-beat * 9) + 0.6 * exp(-math.abs(beat - 0.24) * 14)
	pulse.Scale = 1 + 0.035 * thump
	edge.Transparency = clamp(0.55 - 0.5 * thump, 0, 1)
end

---------------------------------------------------------------- in game
local nextBeat, nextGrowl, lastSting = 0, 0, -100
local nextDread = os.clock() + 30
-- a noise a few steps behind your back, where nothing is
local function dread(root)
	local at = make("Attachment", { WorldPosition = root.Position - camera.CFrame.LookVector * 7 + V(rng:NextNumber(-4, 4), 0, 0) }, workspace.Terrain)
	Debris:AddItem(at, 8)
	local pick = rng:NextInteger(1, 3)
	if pick == 1 then -- footsteps that stop
		for i = 0, rng:NextInteger(2, 4) do
			task.delay(i * 0.42, function()
				if not voice("step", 1, at, 1.15) then
					play("action_jump_land.mp3", 0.36, 1.1, { echo = 1 }, at)
				end
			end)
		end
	elseif pick == 2 then -- a breath
		if not voice("breath", 1.3, at) then
			play("uuhhh.mp3", 0.16, 1.5, { grit = 0.5, echo = 1 }, at)
		end
	else -- a branch
		if not voice("creak", 1.2, at) then
			play("snap.wav", 0.45, 1.3, { echo = 1.5 }, at)
		end
	end
end
local lastAmbush = nil
local function ambush()
	busy = true
	beam.Brightness, glow.Brightness = 0, 0
	play("switch.wav", 0.7, 1.2) -- the torch dies first
	dark(1)
	local pick = Scares.Ambush[rng:NextInteger(1, #Scares.Ambush)]
	while pick == lastAmbush do -- never the same one twice in a row
		pick = Scares.Ambush[rng:NextInteger(1, #Scares.Ambush)]
	end
	lastAmbush = pick
	scare(pick, 0.9)
	resume(0.35)
end

-- monster rounds: the camera follows Murkhide while you are it, or after it has caught you
local watching = false
local normalMin, normalMax = player.CameraMinZoomDistance, player.CameraMaxZoomDistance
local function renderWatch(view)
	if not watching then
		watching = true
		player.CameraMaxZoomDistance = 24
		player.CameraMinZoomDistance = 15
	end
	if camera.CameraSubject ~= monsterRoot then
		camera.CameraSubject = monsterRoot
	end
	hud.Visible = false
	beam.Brightness, glow.Brightness = 0, 0
	camera.FieldOfView = 75
	local m = view == "Monster" -- it sees in the dark
	Lighting.Ambient = m and Color3.fromRGB(150, 105, 100) or Color3.fromRGB(100, 105, 120)
	Lighting.OutdoorAmbient = Lighting.Ambient
	grade.TintColor = m and Color3.fromRGB(255, 170, 155) or WHITE
	setEdges(m and RED or BLACK, 0.4)
end
local function stopWatching()
	watching = false
	player.CameraMinZoomDistance = normalMin
	player.CameraMaxZoomDistance = normalMax
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
	hud.Visible = true
	nightLight()
	newRun()
end

local function renderGame(t, dt)
	local view = player:GetAttribute("View")
	if view then
		renderWatch(view)
		return
	elseif watching then
		stopWatching()
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local head = character and character:FindFirstChild("Head")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not head or not humanoid then
		return
	end
	local distance = (root.Position - monsterRoot.Position).Magnitude
	local state = monster:GetAttribute("State")
	local hunting = state == "Chase" or state == "Attack"
	local fear = hunting and clamp(1 - (distance - 8) / 60, 0, 1) or 0
	local alive = humanoid.Health > 0

	torch.CFrame = CFrame.new(head.Position + V(0, 0.8, 0) + camera.CFrame.LookVector * 1.6) * camera.CFrame.Rotation
	local stutter = fear > 0.55 and noise(t * 2.5, 12) > 0.3 and 0.4 or 1
	beam.Brightness = alive and 6 * stutter or 0
	glow.Brightness = alive and 0.9 or 0

	kick *= exp(-dt * 4)
	hurt *= exp(-dt * 2.5)
	camera.FieldOfView = 70 + 14 * kick + 5 * fear
	humanoid.CameraOffset = V(noise(t * 20, 1), noise(t * 20, 2), 0) * (hurt * 0.9 + kick * 0.3)
	setEdges(BLACK:Lerp(RED, clamp(hurt + fear * 0.3, 0, 1)), clamp(0.4 + 0.25 * fear + 0.4 * hurt, 0, 1))
	grade.TintColor = WHITE:Lerp(Color3.fromRGB(255, 120, 110), clamp(hurt, 0, 1) * 0.7)

	if alive then
		hud.Text = "SURVIVED " .. clock(t - startedAt)
		if fear > 0 and t > nextBeat then
			nextBeat = t + 1.15 - 0.72 * fear
			heart.Volume = 0.3 + 1.3 * fear
			heart:Play()
		end
		if hunting and t > nextGrowl then
			nextGrowl = t + rng:NextNumber(3.5, 7)
			if not voice("growl", 1.6, monsterRoot, rng:NextNumber(0.85, 1.1)) then
				play("uuhhh.mp3", rng:NextNumber(0.2, 0.28), 1.6, { grit = 0.8, echo = 2 }, monsterRoot)
			end
		end
		if t > nextAmbush and not busy and state ~= "Attack" and distance > AMBUSH_MIN_DISTANCE then
			nextAmbush = t + rng:NextNumber(AMBUSH_EVERY[1], AMBUSH_EVERY[2])
			task.spawn(ambush)
		end
		if t > nextDread then
			nextDread = t + rng:NextNumber(DREAD_EVERY[1], DREAD_EVERY[2])
			if not hunting and not busy then
				dread(root)
			end
		end
	end
end

-- it has seen you
monster:GetAttributeChangedSignal("State"):Connect(function()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local t = os.clock()
	if mode == "game" and not busy and root and monster:GetAttribute("State") == "Chase" and t - lastSting > 25 and (root.Position - monsterRoot.Position).Magnitude < 80 then
		lastSting = t
		kick = 1
		if not voice("sting", 1.6) then
			play("swordlunge.wav", 0.28, 1.6, { grit = 0.75, echo = 3 })
			play("impact_explosion_03.mp3", 0.6, 0.6, { echo = 3 })
		end
		announce("RUN", "", 0.9)
	end
end)

RunService:BindToRenderStep("MurkhideHorror", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local t = os.clock()
	if mode == "menu" then
		renderMenu(t, dt)
	elseif mode == "scare" then
		renderScare(t)
	elseif mode == "game" then
		renderGame(t, dt)
	end
end)

---------------------------------------------------------------- characters
local function onCharacter(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	startedAt = os.clock()
	local last = humanoid.Health
	humanoid.HealthChanged:Connect(function(h)
		if h < last - 1 and mode == "game" then
			hurt = 1
			claws(0.25)
			play("splat.wav", 0.75, 1)
		end
		last = h
	end)
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

local function respawned()
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	return h and h.Health > 0 and c:FindFirstChild("HumanoidRootPart")
end
scareEvent.OnClientEvent:Connect(function()
	local lasted = os.clock() - startedAt
	best = math.max(best, lasted)
	while busy do -- let a random scare finish first
		task.wait()
	end
	busy = true
	dark(1)
	scare("Closer", 1)
	announce("IT FED", "You lasted " .. clock(lasted) .. ".  Best " .. clock(best) .. ".", 1.9)
	local shown = os.clock()
	if rng:NextNumber() < ENCORE_CHANCE then -- just when you think it is over
		task.wait(rng:NextNumber(1.3, 1.9))
		banner.TextTransparency, detail.TextTransparency = 1, 1
		scare("Again", 1)
	end
	repeat
		task.wait(0.1)
	until os.clock() - shown > 2.1 and (respawned() or os.clock() - shown > 10)
	resume(0.8)
	newRun()
end)

---------------------------------------------------------------- start
hideControls(true)
camera.CameraType = Enum.CameraType.Scriptable
menu.Visible = false
setEdges(BLACK, 0.5)
local waking = text({ Text = "Something is waking up...", Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.8, 0, 0, 20), TextTransparency = 0.3, ZIndex = 61 }, gui)
while not monster:GetAttribute("Ready") do
	task.wait(0.1)
end
waking:Destroy()

-- eyes that catch the light in the dark
local eyes = monster:WaitForChild("Visual"):WaitForChild("Eyes")
for x = -1, 1, 2 do
	local a = make("Attachment", { Position = V(0.72 * x, 0.05, -0.55) }, eyes)
	make("PointLight", { Range = 2.6, Brightness = 2.2, Color = Color3.fromRGB(255, 120, 30) }, a)
end

local function hover(on)
	tween(edge, 0.15, { Thickness = on and 4 or 2 })
	fill.Color = on and ColorSequence.new(Color3.fromRGB(215, 30, 20), Color3.fromRGB(90, 4, 4)) or ColorSequence.new(Color3.fromRGB(150, 14, 10), Color3.fromRGB(48, 2, 2))
end
hover(false)
button.MouseEnter:Connect(function()
	hover(true)
	play("switch.wav", 0.5, 0.5)
end)
button.MouseLeave:Connect(function()
	hover(false)
end)

show = { ground = CFrame.new(STAGE) }
nextFlash = os.clock() + 1.5
mode = "menu"
hideControls(true)
menu.Visible = true
dark(0, 1.6)

local pressed = false
local function begin()
	if pressed or mode ~= "menu" then
		return
	end
	pressed = true
	play("swordslash.wav", 0.6, 1.2, { grit = 0.5 })
	claws(0.3)
	task.wait(0.4)
	dark(1)
	menu.Visible = false
	wind.Volume = 0
	task.wait(0.5)
	scare("Hanging", 1)
	playEvent:FireServer()
	task.wait(0.9)
	resume(1.2)
	newRun()
	announce("SURVIVE", "It is a little slower than you. Keep moving.", 2.4)
end
button.Activated:Connect(begin)
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.ButtonA then
		begin()
	end
end)
-- lets another script start the game without a click
player:GetAttributeChangedSignal("StartMurkhide"):Connect(begin)
