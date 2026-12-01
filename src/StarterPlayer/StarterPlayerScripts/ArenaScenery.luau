--!strict
--[[
	ArenaScenery: the "Ink & Lacquer Jianghu" stage behind the battle (client only).

	Back to front: misty sky, three ink-wash mountain ridges, drifting mist, the open hall (eave, red pillars
	with gold capitals, balustrade, swaying lanterns), a grey-stone courtyard floor, falling petals and an
	ink vignette that darkens on boss waves.

	Everything is built once. Motion is looping tweens on a fixed pool (PARTICLE_CAP instances at most);
	nothing is created, destroyed or stepped per frame.
]]

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UITheme = require(ReplicatedStorage.Shared.UITheme)

local ArenaScenery = {}

ArenaScenery.PARTICLE_CAP = 40
local PETALS = 22
local MIST_BANDS = 3
local LANTERNS = 4
local SPARKLES = 10
assert(PETALS + MIST_BANDS + LANTERNS + SPARKLES <= ArenaScenery.PARTICLE_CAP, "scenery particle budget exceeded")

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local P = {
	SkyTop = rgb(196, 208, 214),
	SkyBottom = rgb(232, 228, 214),
	RidgeFar = rgb(158, 176, 188),
	RidgeMid = rgb(118, 140, 156),
	RidgeNear = rgb(78, 98, 114),
	Mist = rgb(240, 240, 234),
	Sun = rgb(214, 96, 72),
	Pillar = rgb(150, 34, 28),
	PillarDark = rgb(92, 20, 18),
	Gold = rgb(214, 176, 92),
	GoldDark = rgb(128, 94, 40),
	Eave = rgb(42, 26, 22),
	Rail = rgb(98, 30, 24),
	Stone = rgb(150, 144, 134),
	Grout = rgb(58, 52, 48),
	Step = rgb(120, 112, 102),
	Ink = rgb(22, 16, 14),
	Lantern = rgb(204, 52, 36),
	LanternGlow = rgb(255, 214, 140),
	Petal = rgb(244, 190, 200),
	PetalDeep = rgb(226, 140, 160),
	Tassel = rgb(196, 150, 60),
}

local function frame(parent: Instance, size: UDim2, position: UDim2, color: Color3?, z: number?): Frame
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = position
	f.BorderSizePixel = 0
	if color then
		f.BackgroundColor3 = color
	else
		f.BackgroundTransparency = 1
	end
	f.ZIndex = z or 1
	f.Parent = parent
	return f
end

local function round(target: Instance, radius: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = if radius then UDim.new(0, radius) else UDim.new(1, 0)
	corner.Parent = target
end

local function gradient(target: Instance, rotation: number, colors: ColorSequence?, alpha: NumberSequence?)
	local g = Instance.new("UIGradient")
	g.Rotation = rotation
	if colors then
		g.Color = colors
	end
	if alpha then
		g.Transparency = alpha
	end
	g.Parent = target
end

local function stroke(target: Instance, color: Color3, thickness: number, transparency: number?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = target
end

local function loop(
	target: Instance,
	seconds: number,
	goals: { [string]: any },
	reverses: boolean,
	delay: number?,
	style: Enum.EasingStyle?
)
	local info =
		TweenInfo.new(seconds, style or Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, reverses, delay or 0)
	TweenService:Create(target, info, goals):Play()
end

-- Deterministic 0..1 noise, so the yard looks the same every session and needs no Random state.
local function noise(a: number, b: number): number
	return (math.sin(a * 12.9898 + b * 78.233) * 43758.5453) % 1
end

-- One ridge: diamonds standing on the horizon. Their lower halves sit behind the balustrade and floor.
local function buildRidge(parent: Instance, color: Color3, horizon: number, peaks: { { number } }, z: number)
	for _, peak in peaks do
		local x, size = peak[1], peak[2]
		local diamond = frame(parent, UDim2.fromOffset(size, size), UDim2.new(x, 0, horizon, 0), color, z)
		diamond.Name = "Peak"
		diamond.AnchorPoint = Vector2.new(0.5, 0.5)
		diamond.Rotation = 45
		-- Ink wash: dense at the summit, dissolving into mist toward the foot.
		gradient(diamond, 45, nil, NumberSequence.new(0.05, 0.75))
	end
end

local function buildSky(parent: Instance)
	local sky = frame(parent, UDim2.fromScale(1, 1), UDim2.new(), Color3.new(1, 1, 1), 1)
	sky.Name = "Sky"
	gradient(sky, 90, ColorSequence.new(P.SkyTop, P.SkyBottom))

	local sun = frame(sky, UDim2.fromOffset(64, 64), UDim2.new(0.78, 0, 0.3, 0), P.Sun, 1)
	sun.Name = "Sun"
	sun.AnchorPoint = Vector2.new(0.5, 0.5)
	sun.BackgroundTransparency = 0.25
	round(sun)

	buildRidge(sky, P.RidgeFar, 0.82, { { 0.1, 250 }, { 0.3, 330 }, { 0.52, 270 }, { 0.72, 350 }, { 0.93, 280 } }, 2)
	buildRidge(sky, P.RidgeMid, 0.9, { { 0.02, 230 }, { 0.22, 190 }, { 0.44, 250 }, { 0.64, 200 }, { 0.86, 240 } }, 3)
	buildRidge(sky, P.RidgeNear, 1.02, { { 0.14, 170 }, { 0.36, 140 }, { 0.58, 180 }, { 0.8, 150 }, { 1, 190 } }, 4)

	for index = 1, MIST_BANDS do
		local band = frame(
			sky,
			UDim2.new(0.7, 0, 0, 30 + index * 8),
			UDim2.new(-0.2 + index * 0.18, 0, 0.38 + index * 0.14, 0),
			P.Mist,
			5
		)
		band.Name = "Mist"
		band.BackgroundTransparency = 0.35
		round(band)
		gradient(
			band,
			0,
			nil,
			NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0.25),
				NumberSequenceKeypoint.new(1, 1),
			})
		)
		loop(
			band,
			26 + index * 9,
			{ Position = band.Position + UDim2.fromScale(0.34, 0) },
			true,
			0,
			Enum.EasingStyle.Sine
		)
	end
end

local function buildPillar(parent: Instance, x: number, anchorX: number)
	local pillar = frame(parent, UDim2.new(0, 46, 1, -18), UDim2.new(x, 0, 0, 18), Color3.new(1, 1, 1), 8)
	pillar.Name = "Pillar"
	pillar.AnchorPoint = Vector2.new(anchorX, 0)
	-- A lit centre and dark edges read as a round lacquered column.
	gradient(
		pillar,
		0,
		ColorSequence.new({
			ColorSequenceKeypoint.new(0, P.PillarDark),
			ColorSequenceKeypoint.new(0.45, P.Pillar),
			ColorSequenceKeypoint.new(1, P.PillarDark),
		})
	)
	local capital = frame(pillar, UDim2.new(1, 18, 0, 16), UDim2.new(0, -9, 0, 0), P.Gold, 9)
	capital.Name = "Capital"
	round(capital, 3)
	stroke(capital, P.GoldDark, 1.5)
	frame(pillar, UDim2.new(1, 8, 0, 5), UDim2.new(0, -4, 0, 20), P.GoldDark, 9)
	for _, y in { 0.34, 0.66 } do
		frame(pillar, UDim2.new(1, 0, 0, 3), UDim2.new(0, 0, y, 0), P.Gold, 9).BackgroundTransparency = 0.35
	end
	local plinth = frame(pillar, UDim2.new(1, 16, 0, 16), UDim2.new(0, -8, 1, -14), P.Step, 9)
	plinth.Name = "Plinth"
	round(plinth, 3)
	stroke(plinth, P.Grout, 1.5)
end

local function buildLantern(parent: Instance, x: number, drop: number, index: number)
	-- The pivot sits on the eave so the whole lantern swings from its cord.
	local pivot = frame(parent, UDim2.fromOffset(2, drop + 62), UDim2.new(x, 0, 0, 14), nil, 7)
	pivot.Name = "Lantern"
	pivot.AnchorPoint = Vector2.new(0.5, 0)
	local swing = frame(pivot, UDim2.fromScale(1, 2), UDim2.fromScale(0, -1), nil, 7)
	swing.Name = "Swing"
	frame(swing, UDim2.new(0, 2, 0, drop), UDim2.new(0, 0, 0.5, 0), P.Eave, 7)
	local body = frame(swing, UDim2.fromOffset(34, 40), UDim2.new(0, -16, 0.5, drop), P.Lantern, 7)
	round(body, 14)
	stroke(body, P.PillarDark, 1.5)
	gradient(body, 90, ColorSequence.new(P.LanternGlow, P.Lantern))
	for _, y in { 0, 1 } do
		local cap = frame(body, UDim2.new(0.6, 0, 0, 5), UDim2.new(0.2, 0, y, if y == 0 then -3 else -2), P.Gold, 8)
		round(cap, 2)
	end
	for _, rib in { 0.3, 0.5, 0.7 } do
		frame(body, UDim2.new(0, 1, 1, -8), UDim2.new(rib, 0, 0, 4), P.PillarDark, 8).BackgroundTransparency = 0.55
	end
	frame(swing, UDim2.fromOffset(3, 18), UDim2.new(0, -1, 0.5, drop + 42), P.Tassel, 7)
	swing.Rotation = -3
	loop(swing, 2.6 + index * 0.35, { Rotation = 3 }, true, index * 0.4)
end

local function buildHall(parent: Instance)
	local eave = frame(parent, UDim2.new(1, 0, 0, 18), UDim2.new(), P.Eave, 6)
	eave.Name = "Eave"
	frame(eave, UDim2.new(1, 0, 0, 3), UDim2.new(0, 0, 1, -3), P.Gold, 7)
	-- Roof-tile ends along the eave.
	for index = 0, 31 do
		local tile = frame(eave, UDim2.new(1 / 32, -3, 0, 8), UDim2.new(index / 32, 1, 1, 0), P.Eave, 6)
		round(tile, 4)
	end

	local rail = frame(parent, UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 1, -30), P.Rail, 6)
	rail.Name = "Balustrade"
	frame(rail, UDim2.new(1, 0, 0, 4), UDim2.new(), P.Gold, 7).BackgroundTransparency = 0.2
	for index = 0, 39 do
		frame(rail, UDim2.new(0, 3, 1, -8), UDim2.new(index / 40, 6, 0, 6), P.PillarDark, 7)
	end
	frame(parent, UDim2.new(1, 0, 0, 8), UDim2.new(0, 0, 1, 0), P.Step, 6).Name = "Step"

	buildPillar(parent, 0, 0)
	buildPillar(parent, 1, 1)
	local drops = { 26, 44, 44, 26 }
	for index, x in { 0.1, 0.32, 0.68, 0.9 } do
		buildLantern(parent, x, drops[index], index)
	end
end

local function buildFloor(root: Instance, wallHeight: number)
	local floor = frame(root, UDim2.fromScale(1, 1 - wallHeight), UDim2.fromScale(0, wallHeight), P.Grout)
	floor.Name = "Floor"
	local columns, rows = 14, 7
	for row = 0, rows - 1 do
		-- Running bond: every other course is offset by half a slab.
		local offset = if row % 2 == 0 then 0 else -0.5
		for column = 0, columns do
			local tint = (noise(row, column) - 0.5) * 0.14
			local warm = noise(column, row + 7) * 0.05
			local color = P.Stone:Lerp(if tint > 0 then Color3.new(1, 1, 1) else Color3.new(0, 0, 0), math.abs(tint))
			local tile = frame(
				floor,
				UDim2.new(1 / columns, -2, 1 / rows, -2),
				UDim2.new((column + offset) / columns, 1, row / rows, 1),
				color:Lerp(rgb(176, 150, 118), warm)
			)
			tile.Name = "Tile"
		end
	end
	floor.ClipsDescendants = true

	-- Lacquer-and-gold border so the fighters read against a framed stone yard.
	local border = frame(floor, UDim2.new(1, -28, 1, -18), UDim2.fromOffset(14, 10), nil, 2)
	border.Name = "CourtyardBorder"
	stroke(border, P.Eave, 4, 0.35)
	local trim = frame(border, UDim2.new(1, -10, 1, -10), UDim2.fromOffset(5, 5), nil, 2)
	stroke(trim, P.Gold, 1.5, 0.45)

	-- Soft vignette: the hall's shadow at the top, darker corners left and right.
	local top = frame(floor, UDim2.new(1, 0, 0, 90), UDim2.new(), P.Ink, 2)
	gradient(top, 90, nil, NumberSequence.new(0.5, 1))
	local left = frame(floor, UDim2.new(0.22, 0, 1, 0), UDim2.new(), P.Ink, 2)
	gradient(left, 0, nil, NumberSequence.new(0.55, 1))
	local right = frame(floor, UDim2.new(0.22, 0, 1, 0), UDim2.fromScale(0.78, 0), P.Ink, 2)
	gradient(right, 0, nil, NumberSequence.new(1, 0.55))
	local bottom = frame(floor, UDim2.new(1, 0, 0.3, 0), UDim2.fromScale(0, 0.7), P.Ink, 2)
	gradient(bottom, 90, nil, NumberSequence.new(1, 0.6))
end

local function buildPetals(root: Instance)
	local layer = frame(root, UDim2.fromScale(1, 1), UDim2.new(), nil, 6)
	layer.Name = "Petals"
	layer.ClipsDescendants = true
	for index = 1, PETALS do
		local startX = noise(index, 1)
		local size = 7 + math.floor(noise(index, 2) * 6)
		local petal = frame(
			layer,
			UDim2.fromOffset(size, math.floor(size * 0.62)),
			UDim2.new(startX, 0, -0.04, 0),
			if index % 3 == 0 then P.PetalDeep else P.Petal,
			6
		)
		petal.Name = "Petal"
		petal.BackgroundTransparency = 0.15
		petal.Rotation = noise(index, 3) * 360
		round(petal)
		local drift = 0.06 + noise(index, 4) * 0.12
		loop(
			petal,
			9 + noise(index, 5) * 9,
			{ Position = UDim2.new(startX + drift, 0, 1.04, 0), Rotation = petal.Rotation + 300 },
			false,
			noise(index, 6) * 6,
			Enum.EasingStyle.Linear
		)
	end
end

export type Scenery = {
	setBossWave: (boss: boolean) -> (),
	sparkle: (position: UDim2) -> (),
}

-- Builds the stage under `root`; `wallHeight` is the share of the screen the hall takes (0..1).
function ArenaScenery.build(root: Instance, wallHeight: number): Scenery
	buildFloor(root, wallHeight)

	local hall = frame(root, UDim2.fromScale(1, wallHeight), UDim2.new(), nil)
	hall.Name = "PalaceWall"
	buildSky(hall)
	buildHall(hall)
	buildPetals(root)

	-- Ink closing in from the screen edges while a boss is on the field.
	local vignette = frame(root, UDim2.fromScale(1, 1), UDim2.new(), nil, 7)
	vignette.Name = "BossVignette"
	local edges: { Frame } = {}
	local function edge(size: UDim2, position: UDim2, rotation: number, alpha: NumberSequence)
		local side = frame(vignette, size, position, P.Ink, 7)
		side.BackgroundTransparency = 1
		gradient(side, rotation, nil, alpha)
		table.insert(edges, side)
	end
	edge(UDim2.fromScale(0.2, 1), UDim2.new(), 0, NumberSequence.new(0, 1))
	edge(UDim2.fromScale(0.2, 1), UDim2.fromScale(0.8, 0), 0, NumberSequence.new(1, 0))
	edge(UDim2.fromScale(1, 0.2), UDim2.new(), 90, NumberSequence.new(0, 1))
	edge(UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0.8), 90, NumberSequence.new(1, 0))
	local bossShown = false

	-- Pooled gold motes for level-ups.
	local sparkleLayer = frame(root, UDim2.fromScale(1, 1), UDim2.new(), nil, 44)
	sparkleLayer.Name = "Sparkles"
	local motes: { Frame } = {}
	for _ = 1, SPARKLES do
		local mote = frame(sparkleLayer, UDim2.fromOffset(8, 8), UDim2.new(), UITheme.Colors.GoldPale, 44)
		mote.AnchorPoint = Vector2.new(0.5, 0.5)
		mote.Rotation = 45
		mote.Visible = false
		table.insert(motes, mote)
	end
	local burst = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local sparkleToken = 0

	return {
		setBossWave = function(boss: boolean)
			if boss == bossShown then
				return
			end
			bossShown = boss
			for _, side in edges do
				TweenService:Create(
					side,
					TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
					{ BackgroundTransparency = if boss then 0.35 else 1 }
				):Play()
			end
		end,
		sparkle = function(position: UDim2)
			sparkleToken += 1
			local token = sparkleToken
			for index, mote in motes do
				local angle = index / SPARKLES * math.pi * 2
				local reach = 46 + (index % 3) * 22
				mote.Position = position
				mote.Size = UDim2.fromOffset(9, 9)
				mote.BackgroundTransparency = 0
				mote.Visible = true
				TweenService:Create(mote, burst, {
					Position = position + UDim2.fromOffset(math.cos(angle) * reach, math.sin(angle) * reach - 24),
					Size = UDim2.fromOffset(2, 2),
					BackgroundTransparency = 1,
				}):Play()
			end
			task.delay(0.95, function()
				if token == sparkleToken then
					for _, mote in motes do
						mote.Visible = false
					end
				end
			end)
		end,
	}
end

return ArenaScenery
