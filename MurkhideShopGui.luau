-- The shop screen and the item hotbar. Press B or tap SHOP; press 1-6 or tap a slot to use an item.
-- Prices and items come from ReplicatedStorage.MurkhideItems; the server decides every purchase.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local Items = require(ReplicatedStorage:WaitForChild("MurkhideItems"))
local buy = ReplicatedStorage:WaitForChild("MurkhideBuy")

local GOTHIC, PLAIN = Enum.Font.GrenzeGotisch, Enum.Font.SpecialElite
local BONE, DIM = Color3.fromRGB(232, 222, 200), Color3.fromRGB(176, 163, 146)
local GOLD = Color3.fromRGB(240, 200, 120)
local RED, DEEP, INK = Color3.fromRGB(165, 20, 14), Color3.fromRGB(64, 12, 10), Color3.fromRGB(18, 12, 12)
local CARD, PLATE = Color3.fromRGB(40, 28, 26), Color3.fromRGB(112, 80, 72)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function text(props, parent)
	props.BackgroundTransparency = 1
	props.Font = props.Font or PLAIN
	props.TextColor3 = props.TextColor3 or BONE
	return make("TextLabel", props, parent)
end
local function round(o, r)
	make("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end
local function outline(o, color, thickness)
	return make("UIStroke", { Color = color, Thickness = thickness, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function tween(o, time, goal, style)
	TweenService:Create(o, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end
local function play(file, speed, volume)
	local s = make("Sound", { SoundId = "rbxasset://sounds/" .. file, PlaybackSpeed = speed, Volume = volume }, SoundService)
	s:Play()
	Debris:AddItem(s, 4)
end

local gui = make("ScreenGui", {
	Name = "MurkhideShop",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 50,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, -- children always draw over their parent
	Enabled = false,
}, player:WaitForChild("PlayerGui"))

---------------------------------------------------------------- icons: the item's model, drawn flat
local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local SIDE, FRONT, TOP = { -Z, Y }, { X, Y }, { X, -Z } -- which way is right, which way is up
local VIEW = { Rifle = SIDE, Floodlight = SIDE, Boots = SIDE, Trap = TOP, Machete = SIDE }
local LEAN = { Machete = 40, Adrenaline = 28, Rifle = -18, Floodlight = -20 } -- degrees

local function icon(id, parent, pixels)
	local right, up = table.unpack(VIEW[id] or FRONT)
	local toward = right:Cross(up)
	local lean = LEAN[id] or 0
	local model = Instance.new("Model")
	Items.Build(id, model)
	local flat = {}
	local lo, hi = Vector2.new(1e9, 1e9), Vector2.new(-1e9, -1e9)
	for _, p in model:GetChildren() do
		if p.Name == "Detail" then
			-- drop the axis that points at the viewer; the other two are the width and height
			local axes = { { p.CFrame.RightVector, p.Size.X }, { p.CFrame.UpVector, p.Size.Y }, { p.CFrame.LookVector, p.Size.Z } }
			table.sort(axes, function(a, b)
				return math.abs(a[1]:Dot(toward)) < math.abs(b[1]:Dot(toward))
			end)
			local w, h = axes[1], axes[2]
			local at = Vector2.new(p.Position:Dot(right), -p.Position:Dot(up))
			local along = Vector2.new(w[1]:Dot(right), -w[1]:Dot(up))
			local reach = Vector2.new(math.abs(along.X) * w[2] + math.abs(along.Y) * h[2], math.abs(along.Y) * w[2] + math.abs(along.X) * h[2]) / 2
			lo = Vector2.new(math.min(lo.X, at.X - reach.X), math.min(lo.Y, at.Y - reach.Y))
			hi = Vector2.new(math.max(hi.X, at.X + reach.X), math.max(hi.Y, at.Y + reach.Y))
			local endOn = p.Shape == Enum.PartType.Cylinder and math.abs(p.CFrame.RightVector:Dot(toward)) > 0.7
			table.insert(flat, {
				part = p, at = at, w = w[2], h = h[2], turn = math.deg(math.atan2(along.Y, along.X)),
				depth = p.Position:Dot(toward) + axes[3][2] / 2,
				circle = p.Shape == Enum.PartType.Ball or endOn,
			})
		end
	end
	table.sort(flat, function(a, b)
		return a.depth < b.depth
	end)
	local span = hi - lo
	local scale = pixels / math.max(span.X, span.Y, 1.2)
	local middle = (lo + hi) / 2
	local holder = make("Frame", { Name = "Icon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(pixels, pixels) }, parent)
	local cs, sn = math.cos(math.rad(lean)), math.sin(math.rad(lean))
	for i, f in flat do
		local o = (f.at - middle) * scale
		local piece = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, o.X * cs - o.Y * sn, 0.5, o.X * sn + o.Y * cs),
			Size = UDim2.fromOffset(math.max(2, f.w * scale), math.max(2, f.h * scale)),
			Rotation = f.turn + lean,
			BackgroundColor3 = f.part.Color,
			BackgroundTransparency = f.part.Transparency,
			BorderSizePixel = 0,
			ZIndex = i,
		}, holder)
		make("UICorner", { CornerRadius = f.circle and UDim.new(1, 0) or UDim.new(0, 2) }, piece)
	end
	model:Destroy()
end

---------------------------------------------------------------- the button
local opener = make("TextButton", {
	Name = "Open",
	Text = "",
	AutoButtonColor = false,
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.4, 0),
	Size = UDim2.fromOffset(92, 70),
	BackgroundColor3 = INK,
	BackgroundTransparency = 0.15,
}, gui)
round(opener, 6)
outline(opener, RED, 2)
text({ Text = "SHOP", Font = GOTHIC, TextSize = 30, Size = UDim2.new(1, 0, 0, 38), Position = UDim2.fromOffset(0, 3) }, opener)
local purse = text({ Text = "", TextSize = 15, TextColor3 = GOLD, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 41) }, opener)

---------------------------------------------------------------- the panel
local shade = make("TextButton", { Name = "Shade", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Visible = false, ZIndex = 5 }, gui)
local panel = make("TextButton", { -- a button, so taps on it don't fall through and close the shop
	Name = "Panel",
	Text = "",
	AutoButtonColor = false,
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = INK,
	Visible = false,
	ZIndex = 6,
}, gui)
round(panel, 10)
outline(panel, RED, 2)
local grow = make("UIScale", {}, panel)
text({ Text = "Shop", Font = GOTHIC, TextSize = 46, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(18, 8), Size = UDim2.new(0.5, 0, 0, 48) }, panel)
local money = text({ Text = "", TextSize = 19, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -66, 0, 20), Size = UDim2.new(0.45, 0, 0, 26) }, panel)
local close = make("TextButton", { Name = "Close", Text = "X", Font = PLAIN, TextSize = 22, TextColor3 = BONE, BackgroundColor3 = DEEP, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(44, 44) }, panel)
round(close, 6)
local HINT = "Survive to earn bones. It doesn't stop hunting while you shop."
local note = text({ Text = HINT, TextSize = 14, TextColor3 = DIM, TextWrapped = true, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -28, 0, 36) }, panel)
local list = make("ScrollingFrame", {
	Name = "List",
	Position = UDim2.fromOffset(12, 64),
	Size = UDim2.new(1, -24, 1, -110),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 5,
	ScrollBarImageColor3 = RED,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	CanvasSize = UDim2.new(),
}, panel)
make("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2), PaddingRight = UDim.new(0, 10) }, list)
local grid = make("UIGridLayout", { CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)

---------------------------------------------------------------- cards
local cards = {}
local function purchase(item)
	local card = cards[item.id]
	if card.waiting then
		return
	end
	card.waiting = true
	local reached, ok, message = pcall(buy.InvokeServer, buy, item.id)
	card.waiting = false
	if not reached then
		ok, message = false, "The shop didn't answer. Try again."
	end
	note.Text = ok and "Bought: " .. item.name .. "." or message
	note.TextColor3 = ok and Color3.fromRGB(150, 220, 130) or Color3.fromRGB(255, 120, 100)
	if ok then
		play("unsheath.wav", 1.1, 0.7)
		card.frame.BackgroundColor3 = Color3.fromRGB(130, 50, 30)
		tween(card.frame, 0.5, { BackgroundColor3 = CARD })
	else
		play("switch.wav", 0.6, 0.8)
	end
end

for order, item in Items.List do
	local frame = make("Frame", { Name = item.id, LayoutOrder = order, BackgroundColor3 = CARD }, list)
	round(frame, 6)
	local plate = make("Frame", { BackgroundColor3 = PLATE, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 80) }, frame)
	round(plate, 5)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 165, 165)) }, plate)
	icon(item.id, plate, 62)
	text({ Text = item.name, Font = GOTHIC, TextSize = 24, Position = UDim2.fromOffset(6, 90), Size = UDim2.new(1, -12, 0, 26) }, frame)
	text({ Text = item.text, TextSize = 14, TextColor3 = DIM, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(8, 117), Size = UDim2.new(1, -16, 0, 34) }, frame)
	local owned = text({ Text = "", TextSize = 16, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 12), Size = UDim2.fromOffset(50, 18), ZIndex = 2 }, frame)
	local button = make("TextButton", { Name = "Buy", Font = PLAIN, TextSize = 17, TextColor3 = BONE, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -16, 0, 44) }, frame)
	round(button, 5)
	cards[item.id] = { frame = frame, button = button, owned = owned, item = item, waiting = false }
	button.Activated:Connect(function()
		purchase(item)
	end)
end

---------------------------------------------------------------- hotbar (replaces Roblox's own)
local bar = make("Frame", { Name = "Hotbar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(330, 50), BackgroundTransparency = 1 }, gui)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, bar)
local slots = {}
local function toolFor(id)
	for _, place in { player.Character, player:FindFirstChildOfClass("Backpack") } do
		for _, t in place:GetChildren() do
			if t:IsA("Tool") and t:GetAttribute("Item") == id then
				return t
			end
		end
	end
	return nil
end
local using = false
local function press(item)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local tool = toolFor(item.id)
	if using or not tool or not humanoid or humanoid.Health <= 0 then
		return
	end
	if item.kind == "tool" then -- weapons: take out or put away; tap the screen to attack
		if tool.Parent == character then
			humanoid:UnequipTools()
		else
			humanoid:EquipTool(tool)
		end
		return
	end
	-- consumables are used at once, then your weapon comes back
	using = true
	local held = character:FindFirstChildOfClass("Tool")
	humanoid:EquipTool(tool)
	task.wait(0.2)
	if tool.Parent == character then
		tool:Activate()
	end
	task.wait(0.35)
	if humanoid.Health > 0 and player.Character == character then
		humanoid:UnequipTools()
		if held and held ~= tool and held.Parent then
			humanoid:EquipTool(held)
		end
	end
	using = false
end
for order, item in Items.List do
	if item.kind ~= "perk" then
		local slot = make("TextButton", { Name = item.id, LayoutOrder = order, Text = "", Size = UDim2.fromOffset(50, 50), BackgroundColor3 = PLATE, BackgroundTransparency = 0.15, Visible = false }, bar)
		round(slot, 6)
		local stroke = outline(slot, DEEP, 2)
		icon(item.id, slot, 36)
		local count = text({ Text = "", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -2), Size = UDim2.fromOffset(40, 15), ZIndex = 2 }, slot)
		make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5 }, count)
		table.insert(slots, { item = item, frame = slot, stroke = stroke, count = count })
		slot.Activated:Connect(function()
			press(item)
		end)
	end
end

local function refresh()
	local bones = player:GetAttribute("Bones") or 0
	purse.Text = bones .. " bones"
	money.Text = bones .. " bones"
	for id, card in cards do
		local count = player:GetAttribute("Has_" .. id) or 0
		local done = card.item.kind ~= "use" and count > 0
		local afford = bones >= card.item.price
		card.owned.Text = card.item.kind == "use" and count > 0 and "x" .. count or ""
		card.button.Text = done and "OWNED" or card.item.price .. " bones"
		card.button.BackgroundColor3 = done and Color3.fromRGB(44, 52, 36) or afford and RED or DEEP
		card.button.TextColor3 = (done or not afford) and DIM or BONE
	end
	for _, s in slots do
		local count = player:GetAttribute("Has_" .. s.item.id) or 0
		s.frame.Visible = count > 0
		s.count.Text = count > 1 and "x" .. count or ""
	end
end
player.AttributeChanged:Connect(refresh)
refresh()

local function layout()
	local size = camera.ViewportSize
	local portrait = size.X < size.Y
	local width = math.min(size.X * 0.94, portrait and 520 or 860)
	local height = math.min(size.Y * (portrait and 0.76 or 0.9), 640)
	panel.Position = UDim2.fromScale(0.5, portrait and 0.5 or 0.52)
	panel.Size = UDim2.fromOffset(width, height)
	local columns = portrait and 2 or 4
	local cell = math.floor((width - 24 - 12 - 8 * (columns - 1)) / columns)
	grid.CellSize = UDim2.fromOffset(cell, 210)
	list.CanvasSize = UDim2.fromOffset(0, math.ceil(#Items.List / columns) * 218 + 4)
end
layout()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)

---------------------------------------------------------------- open and close
local open = false
local function setOpen(on)
	if on == open then
		return
	end
	open = on
	shade.Visible, panel.Visible, opener.Visible, bar.Visible = on, on, not on, not on
	if on then
		note.Text, note.TextColor3 = HINT, DIM
		grow.Scale = 0.85
		tween(grow, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
		play("button.wav", 0.7, 0.7)
	end
end
opener.Activated:Connect(function()
	setOpen(true)
end)
close.Activated:Connect(function()
	setOpen(false)
end)
shade.Activated:Connect(function()
	setOpen(false)
end)
local NUMBERS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six }
UserInputService.InputBegan:Connect(function(input, used)
	if used or not gui.Enabled then
		return
	end
	if input.KeyCode == Enum.KeyCode.B then
		setOpen(not open)
		return
	end
	local n = table.find(NUMBERS, input.KeyCode)
	if n and not open then
		for _, s in slots do -- count only the slots you can see
			if s.frame.Visible then
				n -= 1
				if n == 0 then
					press(s.item)
					break
				end
			end
		end
	end
end)

-- being hit throws you out of the shop
local function onCharacter(character)
	using = false
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then
		local last = humanoid.Health
		humanoid.HealthChanged:Connect(function(h)
			if h < last - 1 then
				setOpen(false)
			end
			last = h
		end)
	end
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

---------------------------------------------------------------- floodlight: a second, wider beam that follows the torch
local torch = workspace:WaitForChild("MurkhideStage"):WaitForChild("Torch")
local beam = torch:WaitForChild("SpotLight")
local flood = make("SpotLight", { Name = "Flood", Range = 60, Angle = 140, Brightness = 0, Color = Color3.fromRGB(255, 246, 228), Shadows = false, Face = Enum.NormalId.Front }, torch)

RunService.RenderStepped:Connect(function()
	-- hidden on the title screen and during jumpscares, when the camera is scripted, and while you are
	-- the monster or watching it
	local playing = player:GetAttribute("Playing") == true and not player:GetAttribute("View") and camera.CameraType ~= Enum.CameraType.Scriptable
	if gui.Enabled ~= playing then
		gui.Enabled = playing
		if playing then
			pcall(function()
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
			end)
		else
			setOpen(false)
		end
	end
	flood.Brightness = (player:GetAttribute("Has_Floodlight") or 0) > 0 and beam.Brightness * 1.2 or 0
	local character = player.Character
	local held = character and character:FindFirstChildOfClass("Tool")
	local id = held and held:GetAttribute("Item")
	for _, s in slots do
		s.stroke.Color = s.item.id == id and GOLD or DEEP
	end
end)
