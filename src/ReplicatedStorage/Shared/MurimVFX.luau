--!strict

--[[
	Calm, reusable UI effects for murim moments: ink, jade, petals and gold light. Every helper
	parents a self-cleaning, non-interactive layer to `parent` and returns it; destroying the layer
	cancels the effect. Pass `still` to hold the shape in place and fade it (ReduceMotion).
	Nothing here flashes the screen: a glow fades once, and strokes are thin.
]]

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local MurimVFX = {}

MurimVFX.Colors = {
	Ink = Color3.fromRGB(24, 22, 26),
	Jade = Color3.fromRGB(150, 200, 172),
	Gold = Color3.fromRGB(204, 172, 108),
	Parchment = Color3.fromRGB(236, 222, 194),
	Cinnabar = Color3.fromRGB(168, 44, 36),
}

local LAYER_Z = 50
local rng = Random.new()

local function play(
	instance: Instance,
	duration: number,
	goals: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
): Tween
	local tween = TweenService:Create(
		instance,
		TweenInfo.new(duration, style or Enum.EasingStyle.Sine, direction or Enum.EasingDirection.Out),
		goals
	)
	tween:Play()
	return tween
end

local function makeLayer(parent: Instance, name: string, zIndex: number): Frame
	local layer = Instance.new("Frame")
	layer.Name = name
	layer.BackgroundTransparency = 1
	layer.BorderSizePixel = 0
	layer.Size = UDim2.fromScale(1, 1)
	layer.Active = false
	layer.ZIndex = zIndex
	layer.Parent = parent
	return layer
end

local function makeCircle(parent: Instance, zIndex: number, color: Color3, transparency: number): Frame
	local circle = Instance.new("Frame")
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.Position = UDim2.fromScale(0.5, 0.5)
	circle.BackgroundColor3 = color
	circle.BackgroundTransparency = transparency
	circle.BorderSizePixel = 0
	circle.ZIndex = zIndex

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = circle

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = circle

	circle.Parent = parent
	return circle
end

local function destroyLater(instance: Instance, delaySeconds: number)
	task.delay(delaySeconds, function()
		if instance.Parent then
			instance:Destroy()
		end
	end)
end

--[[
	Three concentric ink rings bloom outward from the centre of `parent` and dissolve.
	Rings scale with the parent's shorter side and never cover it with solid colour.
]]
function MurimVFX.PlayInkRipple(parent: Instance, color: Color3?, duration: number?): Frame
	local inkColor = color or MurimVFX.Colors.Jade
	local length = math.max(0.3, duration or 1.4)
	local layer = makeLayer(parent, "InkRipple", LAYER_Z)

	local ringCount = 3
	local stagger = length * 0.16
	for i = 1, ringCount do
		task.delay((i - 1) * stagger, function()
			if not layer.Parent then
				return
			end
			local ring = makeCircle(layer, 1, inkColor, 0.86)
			ring.Size = UDim2.fromScale(0.08, 0.08)

			local stroke = Instance.new("UIStroke")
			stroke.Color = inkColor
			stroke.Thickness = 2.5 - (i - 1) * 0.5
			stroke.Transparency = 0.25 + (i - 1) * 0.15
			stroke.Parent = ring

			local reach = 1.5 - (i - 1) * 0.25
			play(ring, length, {
				Size = UDim2.fromScale(reach, reach),
				BackgroundTransparency = 1,
			}, Enum.EasingStyle.Quint)
			play(stroke, length, { Transparency = 1, Thickness = 0.5 }, Enum.EasingStyle.Sine)
		end)
	end

	destroyLater(layer, length + stagger * ringCount + 0.1)
	return layer
end

type Mote = {
	dot: Frame,
	halo: Frame,
	baseX: number,
	startY: number,
	rise: number,
	swayAmplitude: number,
	swayFrequency: number,
	phase: number,
	delay: number,
	life: number,
	peakAlpha: number,
}

local function moteAlpha(progress: number): number
	if progress < 0.2 then
		return progress / 0.2
	elseif progress > 0.65 then
		return (1 - progress) / 0.35
	end
	return 1
end

--[[
	Slow spirit motes rise from the lower edge of `parent` with a gentle sine sway, fading in and out.
	Motes are clipped to the parent so they never wander across the rest of the screen.
]]
function MurimVFX.PlayJadeMistDrift(parent: Instance, accentColor: Color3?, count: number?): Frame
	local tint = accentColor or MurimVFX.Colors.Jade
	local moteCount = math.clamp(math.floor(count or 14), 1, 40)
	local layer = makeLayer(parent, "JadeMistDrift", LAYER_Z - 1)
	layer.ClipsDescendants = true

	local motes: { Mote } = {}
	for _ = 1, moteCount do
		local diameter = rng:NextInteger(3, 6)
		local color = tint:Lerp(MurimVFX.Colors.Parchment, rng:NextNumber(0, 0.35))

		local halo = makeCircle(layer, 1, color, 1)
		halo.Size = UDim2.fromOffset(diameter * 3, diameter * 3)

		local dot = makeCircle(layer, 2, color, 1)
		dot.Size = UDim2.fromOffset(diameter, diameter)

		table.insert(motes, {
			dot = dot,
			halo = halo,
			baseX = rng:NextNumber(0.06, 0.94),
			startY = rng:NextNumber(0.92, 1.04),
			rise = rng:NextNumber(0.45, 0.85),
			swayAmplitude = rng:NextNumber(0.012, 0.032),
			swayFrequency = rng:NextNumber(0.5, 0.9),
			phase = rng:NextNumber(0, math.pi * 2),
			delay = rng:NextNumber(0, 1.8),
			life = rng:NextNumber(4.5, 7.5),
			peakAlpha = rng:NextNumber(0.55, 0.8),
		})
	end

	local elapsed = 0
	local connection: RBXScriptConnection? = nil
	connection = RunService.Heartbeat:Connect(function(deltaTime: number)
		if not layer.Parent then
			if connection then
				connection:Disconnect()
			end
			return
		end
		elapsed += deltaTime

		local active = false
		for _, mote in motes do
			local progress = (elapsed - mote.delay) / mote.life
			if progress < 1 then
				active = true
			end
			if progress >= 0 and progress <= 1 then
				local t = elapsed - mote.delay
				local x = mote.baseX + math.sin(t * mote.swayFrequency + mote.phase) * mote.swayAmplitude
				local y = mote.startY - mote.rise * progress
				local position = UDim2.fromScale(x, y)
				local alpha = moteAlpha(progress) * mote.peakAlpha
				mote.dot.Position = position
				mote.halo.Position = position
				mote.dot.BackgroundTransparency = 1 - alpha
				mote.halo.BackgroundTransparency = 1 - alpha * 0.14
			end
		end

		if not active then
			if connection then
				connection:Disconnect()
			end
			layer:Destroy()
		end
	end)

	return layer
end

--[[
	A cinnabar seal descends and presses into place over a soft, rarity-tinted aura bloom,
	followed by a single ink ripple. The whole reveal settles, holds, then fades away.
]]
function MurimVFX.PlaySealReveal(parent: Instance, kanjiMark: string, rarityColor: Color3?, holdTime: number?): Frame
	local auraColor = rarityColor or MurimVFX.Colors.Gold
	local hold = math.max(0.2, holdTime or 1.6)
	local layer = makeLayer(parent, "SealReveal", LAYER_Z + 10)

	local auraRings: { Frame } = {}
	local auraSpec = { { 0.5, 0.74 }, { 0.78, 0.84 }, { 1.08, 0.92 } }
	for i, spec in auraSpec do
		local aura = makeCircle(layer, i, auraColor, 1)
		aura.Size = UDim2.fromScale(0.2, 0.2)
		table.insert(auraRings, aura)
		play(aura, 1.1 + i * 0.15, {
			Size = UDim2.fromScale(spec[1], spec[1]),
			BackgroundTransparency = spec[2],
		}, Enum.EasingStyle.Sine)
	end

	local seal = Instance.new("CanvasGroup")
	seal.Name = "Seal"
	seal.AnchorPoint = Vector2.new(0.5, 0.5)
	seal.Position = UDim2.fromScale(0.5, 0.5)
	seal.Size = UDim2.fromScale(0.28, 0.28)
	seal.BackgroundColor3 = MurimVFX.Colors.Cinnabar
	seal.BorderSizePixel = 0
	seal.GroupTransparency = 1
	seal.Rotation = -14
	seal.ZIndex = 10
	seal.Parent = layer

	local sealAspect = Instance.new("UIAspectRatioConstraint")
	sealAspect.AspectRatio = 1
	sealAspect.Parent = seal

	local sealLimit = Instance.new("UISizeConstraint")
	sealLimit.MaxSize = Vector2.new(150, 150)
	sealLimit.Parent = seal

	local sealCorner = Instance.new("UICorner")
	sealCorner.CornerRadius = UDim.new(0.08, 0)
	sealCorner.Parent = seal

	local inset = Instance.new("Frame")
	inset.Name = "Inset"
	inset.AnchorPoint = Vector2.new(0.5, 0.5)
	inset.Position = UDim2.fromScale(0.5, 0.5)
	inset.Size = UDim2.fromScale(0.82, 0.82)
	inset.BackgroundTransparency = 1
	inset.Parent = seal

	local insetCorner = Instance.new("UICorner")
	insetCorner.CornerRadius = UDim.new(0.06, 0)
	insetCorner.Parent = inset

	local insetStroke = Instance.new("UIStroke")
	insetStroke.Color = MurimVFX.Colors.Parchment
	insetStroke.Thickness = 1.5
	insetStroke.Transparency = 0.25
	insetStroke.Parent = inset

	local mark = Instance.new("TextLabel")
	mark.Name = "Mark"
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(0.5, 0.5)
	mark.Size = UDim2.fromScale(0.7, 0.7)
	mark.BackgroundTransparency = 1
	mark.Text = kanjiMark
	mark.TextScaled = true
	mark.Font = Enum.Font.Garamond
	mark.TextColor3 = MurimVFX.Colors.Parchment
	mark.Parent = seal

	local scale = Instance.new("UIScale")
	scale.Scale = 1.7
	scale.Parent = seal

	task.spawn(function()
		task.wait(0.3)
		if not layer.Parent then
			return
		end

		local pressTime = 0.42
		play(seal, pressTime, { GroupTransparency = 0, Rotation = -4 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		play(scale, pressTime, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(pressTime)
		if not layer.Parent then
			return
		end

		MurimVFX.PlayInkRipple(layer, auraColor, 1.3)
		play(scale, 0.12, { Scale = 0.96 }, Enum.EasingStyle.Sine)
		task.wait(0.12)
		play(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)

		task.wait(hold)
		if not layer.Parent then
			return
		end

		local fadeTime = 0.7
		play(seal, fadeTime, { GroupTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		for _, aura in auraRings do
			play(aura, fadeTime, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		end
		destroyLater(layer, fadeTime + 0.05)
	end)

	return layer
end

-- Shorter side of `parent`, in pixels. AbsoluteSize is 0 until the frame has drawn, so a fixed
-- offset size is used until then.
local function shorterSide(parent: Instance): number
	if parent:IsA("GuiObject") then
		local absolute = parent.AbsoluteSize
		local seen = math.min(absolute.X, absolute.Y)
		if seen >= 40 then
			return seen
		end
		local size = parent.Size
		if size.X.Scale == 0 and size.Y.Scale == 0 and size.X.Offset > 0 and size.Y.Offset > 0 then
			return math.min(size.X.Offset, size.Y.Offset)
		end
	end
	return 240
end

--[[
	Gold light from the centre, like sun through mist. Rays stretch once and fade; they are thin
	strokes, not a screen flash. With `still`, only the soft disc fades in place.
]]
function MurimVFX.PlayGoldenRays(parent: Instance, rayCount: number?, duration: number?, still: boolean?): Frame
	local length = math.max(0.45, duration or 1.2)
	local layer = makeLayer(parent, "GoldenRays", LAYER_Z + 5)
	local glow = makeCircle(layer, 1, MurimVFX.Colors.Gold, 0.72)
	glow.Size = UDim2.fromScale(0.34, 0.34)
	play(glow, length, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)

	if still then
		destroyLater(layer, length + 0.1)
		return layer
	end

	local rays = math.clamp(math.floor(rayCount or 12), 4, 16)
	local reach = shorterSide(parent)
	for i = 1, rays do
		-- GuiObject.Rotation spins around the geometric centre, not the anchor. A full-size pivot
		-- keeps that centre on the host centre, and the ray's left edge stays there as it grows.
		local pivot = Instance.new("Frame")
		pivot.Name = "RayPivot"
		pivot.AnchorPoint = Vector2.new(0.5, 0.5)
		pivot.Position = UDim2.fromScale(0.5, 0.5)
		pivot.Size = UDim2.fromScale(1, 1)
		pivot.BackgroundTransparency = 1
		pivot.BorderSizePixel = 0
		pivot.Rotation = (i / rays) * 360
		pivot.ZIndex = 2
		pivot.Parent = layer

		local ray = Instance.new("Frame")
		ray.Name = "Ray"
		ray.AnchorPoint = Vector2.new(0, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromOffset(0, 2 + (i % 3))
		ray.BackgroundColor3 = MurimVFX.Colors.Gold:Lerp(MurimVFX.Colors.Parchment, 0.35)
		ray.BackgroundTransparency = 0.2
		ray.BorderSizePixel = 0
		ray.ZIndex = 2
		ray.Parent = pivot

		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(MurimVFX.Colors.Gold, MurimVFX.Colors.Parchment)
		gradient.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15),
			NumberSequenceKeypoint.new(0.55, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		gradient.Parent = ray

		local maxLength = reach * (0.28 + (i % 3) * 0.06)
		play(ray, length, {
			Size = UDim2.fromOffset(maxLength, ray.Size.Y.Offset),
			BackgroundTransparency = 1,
		}, Enum.EasingStyle.Quad)
	end

	destroyLater(layer, length + 0.1)
	return layer
end

--[[
	Petals leave the centre and drift, tumbling once as they fade. With `still`, they rest in a
	ring and only fade. One scatter, not a repeating pulse.
]]
function MurimVFX.PlayPetalScatter(
	parent: Instance,
	petalCount: number?,
	color: Color3?,
	duration: number?,
	still: boolean?
): (Frame, number)
	local petals = math.clamp(math.floor(petalCount or 12), 4, 20)
	local tint = color or MurimVFX.Colors.Jade
	local length = math.max(0.5, duration or 1.4)
	local layer = makeLayer(parent, "PetalScatter", LAYER_Z + 2)

	for i = 1, petals do
		local petal = Instance.new("Frame")
		petal.Name = "Petal"
		petal.AnchorPoint = Vector2.new(0.5, 0.5)
		petal.Size = UDim2.fromOffset(rng:NextInteger(4, 7), rng:NextInteger(10, 16))
		petal.BackgroundColor3 = tint:Lerp(MurimVFX.Colors.Parchment, rng:NextNumber(0.05, 0.4))
		petal.BackgroundTransparency = 0.08
		petal.BorderSizePixel = 0
		petal.ZIndex = 2
		petal.Parent = layer

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = petal

		local angle = (i / petals) * math.pi * 2
		if still then
			local radius = 0.16 + (i % 3) * 0.05
			petal.Position = UDim2.fromScale(0.5 + math.cos(angle) * radius, 0.5 + math.sin(angle) * radius)
			petal.Rotation = math.deg(angle)
			play(petal, length, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
		else
			local speed = rng:NextNumber(0.26, 0.5)
			petal.Position = UDim2.fromScale(0.5, 0.5)
			petal.Rotation = rng:NextNumber(0, 360)
			play(petal, length, {
				Position = UDim2.fromScale(
					0.5 + math.cos(angle) * speed,
					0.5 + math.sin(angle) * speed + rng:NextNumber(0.02, 0.08)
				),
				BackgroundTransparency = 1,
				Rotation = petal.Rotation + rng:NextNumber(-120, 120),
			}, Enum.EasingStyle.Quad)
		end
	end

	local life = length + 0.1
	destroyLater(layer, life)
	return layer, life
end

--[[
	Qi strokes draw inward to the centre before a technique. Four arcs, each a single sweep.
	With `still`, one ring fades where it is. The second return is how long the layer lives, including
	the stagger before the last stroke, so a parent holder can wait for the fade.
]]
function MurimVFX.PlayQiGathering(parent: Instance, color: Color3?, duration: number?, still: boolean?): (Frame, number)
	local qiColor = color or MurimVFX.Colors.Jade
	local length = math.max(0.35, duration or 0.8)
	local layer = makeLayer(parent, "QiGathering", LAYER_Z + 3)
	-- Gaps between the four strokes. Not scaled again by the caller: `length` is already the stroke time.
	local stagger = 0.08

	if still then
		local ring = makeCircle(layer, 1, qiColor, 0.84)
		ring.Size = UDim2.fromScale(0.55, 0.55)
		local stroke = Instance.new("UIStroke")
		stroke.Color = qiColor
		stroke.Thickness = 2
		stroke.Transparency = 0.2
		stroke.Parent = ring
		play(ring, length, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
		play(stroke, length, { Transparency = 1 }, Enum.EasingStyle.Sine)
		local life = length + 0.1
		destroyLater(layer, life)
		return layer, life
	end

	local reach = shorterSide(parent)
	local spiralCount = 4
	for i = 1, spiralCount do
		task.delay((i - 1) * stagger, function()
			if not layer.Parent then
				return
			end

			local spiral = Instance.new("Frame")
			spiral.Name = "Spiral"
			spiral.AnchorPoint = Vector2.new(0.5, 0.5)
			spiral.Position = UDim2.fromScale(0.5, 0.5)
			spiral.Size = UDim2.fromOffset(math.floor(reach * (0.46 + i * 0.08)), math.floor(reach * (0.46 + i * 0.08)))
			spiral.BackgroundTransparency = 1
			spiral.BorderSizePixel = 0
			spiral.ZIndex = 1
			spiral.Parent = layer

			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(1, 0)
			corner.Parent = spiral

			local stroke = Instance.new("UIStroke")
			stroke.Color = qiColor:Lerp(MurimVFX.Colors.Parchment, 0.25)
			stroke.Thickness = 2.4 - (i - 1) * 0.35
			stroke.Transparency = 0.35
			stroke.Parent = spiral

			local gradient = Instance.new("UIGradient")
			gradient.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.28, 0.05),
				NumberSequenceKeypoint.new(0.62, 0.2),
				NumberSequenceKeypoint.new(1, 1),
			})
			gradient.Rotation = -50 + i * 40
			gradient.Parent = stroke

			play(spiral, length, {
				Size = UDim2.fromOffset(math.floor(reach * 0.14), math.floor(reach * 0.14)),
				Rotation = -150 - i * 28,
			}, Enum.EasingStyle.Sine)
			play(stroke, length, { Transparency = 1 }, Enum.EasingStyle.Sine)
		end)
	end

	local life = length + spiralCount * stagger + 0.1
	destroyLater(layer, life)
	return layer, life
end

return MurimVFX
