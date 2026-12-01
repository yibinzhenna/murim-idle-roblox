--!strict

--[[
	Calm 2D combat effects for the Murim Arena courtyard, driven by MurimArenaUI on each landed action:
	faction-styled slash arcs, brief hit-flash rings, damage / gold CRIT numbers, a throttled technique
	tag on crits and a single lacquer banner for ultimates. Styles and caps live in CombatVFXConfig.

	Combat juice lives here too: hit-stop over the fighters' tweens, a small screen shake, the brush
	technique callout and the ink dissolve of a fallen unit. The callout banner and the dissolve blots
	are built once and reused, so none of it creates Instances while a battle runs.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UITheme = require(ReplicatedStorage.Shared.UITheme)
local AudioConfig = require(ReplicatedStorage.AudioConfig)
local CombatVFXConfig = require(ReplicatedStorage.CombatVFXConfig)

type Style = CombatVFXConfig.Style

export type HitInfo = {
	at: UDim2,
	amount: number,
	crit: boolean,
}

export type StrikeInfo = {
	style: Style,
	from: UDim2,
	facing: number,
	hits: { HitInfo },
	crit: boolean,
	ultimate: boolean,
	-- True when the caller shows the big technique callout for this strike instead of the small tag.
	calledOut: boolean?,
}

local P = CombatVFXConfig.Palette
local T = CombatVFXConfig.Timing
local TITLE_FONT = UITheme.Faces.Title
local BOLD_FONT = UITheme.Faces.Button

local CombatVFX = {}

local layer: Frame? = nil
local figureHeight = 150
local speed = 1
local active: { [Instance]: boolean } = {}
local activeCount = 0
local banner: Instance? = nil
local lastTechniqueTag = -math.huge

local function formatNumber(value: number): string
	local text = tostring(math.floor(value))
	local formatted = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (formatted:gsub("^,", ""))
end

local function seconds(base: number): number
	return CombatVFXConfig.duration(base, speed)
end

local function tween(
	instance: Instance,
	duration: number,
	goals: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
): Tween
	local t = TweenService:Create(
		instance,
		TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
		goals
	)
	t:Play()
	return t
end

-- True when the player asked for less motion, through Roblox's setting or the ReduceMotion attribute.
local function reducedMotion(): boolean
	local player = Players.LocalPlayer
	if player and player:GetAttribute(CombatVFXConfig.REDUCE_MOTION_ATTRIBUTE) == true then
		return true
	end
	local ok, enabled = pcall(function(): boolean
		return GuiService.ReducedMotionEnabled
	end)
	return ok and enabled == true
end

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local instance = Instance.new(className :: any)
	for key, value in props do
		(instance :: any)[key] = value
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function release(instance: Instance)
	if active[instance] then
		active[instance] = nil
		activeCount -= 1
	end
	instance:Destroy()
end

-- Parents a transient effect to the layer and destroys it after `lifetime` seconds.
local function track(instance: GuiObject, lifetime: number)
	local parent = layer
	if not parent then
		instance:Destroy()
		return
	end
	instance.Parent = parent
	active[instance] = true
	activeCount += 1
	task.delay(lifetime, release, instance)
end

local function hasRoom(): boolean
	return activeCount < CombatVFXConfig.MAX_ACTIVE_EFFECTS
end

local function body(at: UDim2): UDim2
	return at + UDim2.fromOffset(0, -math.floor(figureHeight * 0.45))
end

local function blank(size: UDim2, position: UDim2, z: number): Frame
	return make("Frame", {
		Size = size,
		Position = position,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = z,
	})
end

local function corner(parent: Instance)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, parent)
end

-- Arcs ----------------------------------------------------------------------------------------------

-- A ring whose stroke is masked by a linear gradient, leaving one tapered crescent that sweeps and fades.
local function crescent(style: Style, center: UDim2, facing: number, color: Color3, thickness: number, scale: number)
	local size = style.size * scale
	local duration = seconds(T.SLASH_SECONDS)
	local ring = blank(UDim2.fromOffset(size * 0.85, size * 0.85), center, 3)
	corner(ring)
	local line: UIStroke = make("UIStroke", { Color = color, Thickness = thickness, Transparency = 0 }, ring)
	local base = if facing > 0 then -35 else 215
	local gradient: UIGradient = make("UIGradient", {
		Color = ColorSequence.new(style.edge, color),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(0.22, 0.15),
			NumberSequenceKeypoint.new(0.42, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Rotation = base,
	}, line)
	track(ring, duration + 0.05)
	tween(gradient, duration, { Rotation = base + style.sweep * facing }, Enum.EasingStyle.Sine)
	tween(ring, duration, { Size = UDim2.fromOffset(size, size) })
	tween(line, duration, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end

local function palm(style: Style, center: UDim2)
	local duration = seconds(T.SLASH_SECONDS)
	local orb = blank(UDim2.fromOffset(style.size * 0.3, style.size * 0.3), center, 2)
	orb.BackgroundColor3 = style.arc
	orb.BackgroundTransparency = 0.55
	corner(orb)
	make("UIStroke", { Color = style.edge, Thickness = style.thickness, Transparency = 0.2 }, orb)
	track(orb, duration + 0.05)
	tween(orb, duration, { Size = UDim2.fromOffset(style.size, style.size), BackgroundTransparency = 1 })
	local edge = orb:FindFirstChildOfClass("UIStroke")
	if edge then
		tween(edge, duration, { Transparency = 1 })
	end
end

local function burst(style: Style, center: UDim2, facing: number)
	local duration = seconds(T.SLASH_SECONDS)
	local length = style.size * 0.45
	for index, angle in { -28, -9, 9, 28 } do
		local radians = math.rad(angle)
		local dx, dy = math.cos(radians) * facing, math.sin(radians)
		local needle = blank(
			UDim2.fromOffset(length, style.thickness),
			center - UDim2.fromOffset(dx * length * 0.9, dy * length * 0.9),
			3
		)
		needle.BackgroundColor3 = if index % 2 == 0 then style.arc else style.edge
		needle.BackgroundTransparency = 0.1
		needle.Rotation = if facing > 0 then angle else 180 - angle
		track(needle, duration + 0.05)
		tween(needle, duration, {
			Position = center + UDim2.fromOffset(dx * length * 0.35, dy * length * 0.35),
			BackgroundTransparency = 1,
		})
	end
	local ink = blank(UDim2.fromOffset(10, 10), center, 2)
	ink.BackgroundColor3 = style.edge
	ink.BackgroundTransparency = 0.4
	corner(ink)
	track(ink, duration + 0.05)
	tween(ink, duration, { Size = UDim2.fromOffset(style.size * 0.5, style.size * 0.5), BackgroundTransparency = 1 })
end

local function slash(style: Style, center: UDim2, facing: number)
	local duration = seconds(T.SLASH_SECONDS)
	local line = blank(UDim2.fromOffset(style.size * 0.3, style.thickness), center, 3)
	line.BackgroundColor3 = Color3.new(1, 1, 1)
	line.BackgroundTransparency = 0
	line.Rotation = 35 * facing
	make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, style.edge),
			ColorSequenceKeypoint.new(0.5, style.arc),
			ColorSequenceKeypoint.new(1, style.edge),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.25, 0.05),
			NumberSequenceKeypoint.new(0.75, 0.05),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, line)
	track(line, duration + 0.05)
	tween(line, duration * 0.4, { Size = UDim2.fromOffset(style.size, style.thickness) }, Enum.EasingStyle.Quart)
	task.delay(duration * 0.4, function()
		if line.Parent then
			tween(line, duration * 0.6, { BackgroundTransparency = 1, Size = UDim2.fromOffset(style.size, 1) })
		end
	end)
end

local function arc(style: Style, center: UDim2, facing: number)
	local shape = style.shape
	if shape == "palm" then
		palm(style, center)
	elseif shape == "burst" then
		burst(style, center, facing)
	elseif shape == "slash" then
		slash(style, center, facing)
	elseif shape == "cleave" then
		crescent(style, center, facing, style.arc, style.thickness, 1)
		crescent(style, center, facing, style.edge, math.max(1, style.thickness - 3), 1.18)
	else
		crescent(style, center, facing, style.arc, style.thickness, 1)
	end
end

-- Hit feedback --------------------------------------------------------------------------------------

local function flash(color: Color3, center: UDim2, crit: boolean)
	local duration = seconds(T.FLASH_SECONDS)
	local ring = blank(UDim2.fromOffset(14, 14), center, 4)
	corner(ring)
	local line: UIStroke = make("UIStroke", {
		Color = color,
		Thickness = if crit then 3.5 else 2.5,
		Transparency = 0.1,
	}, ring)
	local goal = if crit then 74 else 56
	track(ring, duration + 0.05)
	tween(ring, duration, { Size = UDim2.fromOffset(goal, goal) })
	tween(line, duration, { Transparency = 1 })
end

-- { x, y, width, height } of each ink blot once it has spread.
local INK_SPLASH = { { 0, 0, 78, 30 }, { -46, -12, 14, 9 }, { 44, -14, 11, 11 }, { -38, 14, 9, 7 }, { 50, 10, 12, 8 } }

local function number(hit: HitInfo)
	local duration = seconds(T.NUMBER_SECONDS)
	local crit = CombatVFXConfig.Callouts.crit
	local start = body(hit.at) + UDim2.fromOffset(math.random(-12, 12), -figureHeight * 0.55)
	local holder = blank(UDim2.fromOffset(140, 44), start, 6)
	local value: TextLabel = make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 30),
		Position = UDim2.fromScale(0, 1),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundTransparency = 1,
		Text = formatNumber(hit.amount),
		TextSize = if hit.crit then UITheme.TextSize.ModalTitle else UITheme.TextSize.Damage,
		TextColor3 = if hit.crit then crit.color else P.Cream,
		TextStrokeColor3 = crit.stroke,
		TextStrokeTransparency = 0.15,
		FontFace = UITheme.Faces.Numbers,
		ZIndex = 6,
	}, holder)
	make("UIStroke", { Color = crit.stroke, Thickness = 1.5, Transparency = 0.1 }, value)
	local fades: { TextLabel } = { value }
	if hit.crit then
		-- Ink splash behind the number: one blot and four flung droplets. They are children of the holder,
		-- so they are recycled with it and stay inside the effect cap.
		for index, blot in INK_SPLASH do
			local drop: Frame = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 1, -15),
				Size = UDim2.fromOffset(8, 8),
				BackgroundColor3 = UITheme.Colors.HanziInk,
				BackgroundTransparency = 0.25,
				BorderSizePixel = 0,
				Rotation = index * 37,
				ZIndex = 5,
			}, holder)
			corner(drop)
			tween(drop, duration * 0.35, {
				Position = UDim2.new(0.5, blot[1], 1, -15 + blot[2]),
				Size = UDim2.fromOffset(blot[3], blot[4]),
			}, Enum.EasingStyle.Quad)
			task.delay(duration * 0.45, function()
				if drop.Parent then
					tween(drop, duration * 0.5, { BackgroundTransparency = 1 })
				end
			end)
		end
		local tag: TextLabel = make("TextLabel", {
			Size = UDim2.new(1, 0, 0, 14),
			BackgroundTransparency = 1,
			Text = `{crit.glyph} {crit.text}`,
			TextSize = 15,
			TextColor3 = P.GoldPale,
			TextStrokeColor3 = crit.stroke,
			TextStrokeTransparency = 0.3,
			FontFace = BOLD_FONT,
			ZIndex = 6,
		}, holder)
		table.insert(fades, tag)
		local pop: UIScale = make("UIScale", { Scale = 1.35 }, holder)
		tween(pop, duration * 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	track(holder, duration + 0.05)
	tween(holder, duration, { Position = start + UDim2.fromOffset(0, -34) })
	task.delay(duration * 0.6, function()
		for _, text in fades do
			if text.Parent then
				tween(text, duration * 0.4, { TextTransparency = 1, TextStrokeTransparency = 1 })
			end
		end
	end)
end

local function techniqueTag(style: Style, from: UDim2)
	local now = os.clock()
	if now - lastTechniqueTag < T.TECHNIQUE_TAG_COOLDOWN or not hasRoom() then
		return
	end
	lastTechniqueTag = now
	local duration = seconds(T.TECHNIQUE_TAG_SECONDS)
	local start = from + UDim2.fromOffset(0, -figureHeight * 1.2 - 18)
	local tag: CanvasGroup = make("CanvasGroup", {
		Size = UDim2.fromOffset(0, 24),
		AutomaticSize = Enum.AutomaticSize.X,
		Position = start,
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = P.Parchment,
		GroupTransparency = 1,
		ZIndex = 7,
	})
	corner(tag)
	make("UIStroke", { Color = P.Crimson, Thickness = 1.5 }, tag)
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, tag)
	make("TextLabel", {
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Text = `{style.glyph}  {style.technique}`,
		TextSize = 15,
		TextColor3 = P.Lacquer,
		FontFace = TITLE_FONT,
		ZIndex = 8,
	}, tag)
	track(tag, duration + 0.05)
	tween(tag, duration * 0.25, { GroupTransparency = 0, Position = start + UDim2.fromOffset(0, -6) })
	task.delay(duration * 0.7, function()
		if tag.Parent then
			tween(tag, duration * 0.3, { GroupTransparency = 1 })
		end
	end)
end

-- Hit-stop -----------------------------------------------------------------------------------------

local fighterTweens: { [Tween]: boolean } = {}
local frozenUntil = 0
local freezeToken = 0

-- Screen shake --------------------------------------------------------------------------------------

local shakeTarget: GuiObject? = nil
local shakeRest = UDim2.new()
local shakeToken = 0
-- Decaying offsets as fractions of the shake strength.
local SHAKE_STEPS = { { 1, -0.6 }, { -0.8, 0.5 }, { 0.5, 0.3 }, { -0.25, -0.15 } }

-- Technique callout -----------------------------------------------------------------------------------

type CalloutParts = {
	plate: CanvasGroup,
	wipe: UIGradient,
	hanzi: TextLabel,
	english: TextLabel,
}

local CALLOUT_REST = UDim2.new(0.5, 0, 0.05, 0)
local calloutParts: CalloutParts? = nil
local calloutToken = 0
local lastCallout = -math.huge

local function buildCallout(parent: Frame): CalloutParts
	local plate: CanvasGroup = make("CanvasGroup", {
		Name = "TechniqueCallout",
		Size = UDim2.fromOffset(560, 104),
		Position = CALLOUT_REST,
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Visible = false,
		ZIndex = 12,
	}, parent)
	-- One wide brush stroke of ink; the gradient's offset sweeps left to right to wipe it in.
	local ink: Frame = make("Frame", {
		Name = "InkStroke",
		Size = UDim2.new(1, 0, 0, 62),
		Position = UDim2.fromOffset(0, 6),
		BackgroundColor3 = UITheme.Colors.HanziInk,
		BorderSizePixel = 0,
		Rotation = -1.5,
		ZIndex = 12,
	}, plate)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ink)
	local wipe: UIGradient = make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.12),
			NumberSequenceKeypoint.new(0.42, 0.08),
			NumberSequenceKeypoint.new(0.5, 0.45),
			NumberSequenceKeypoint.new(0.56, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Offset = Vector2.new(-0.6, 0),
	}, ink)
	local tail: Frame = make("Frame", {
		Name = "InkTail",
		Size = UDim2.new(0.34, 0, 0, 5),
		Position = UDim2.new(0.6, 0, 0, 72),
		BackgroundColor3 = P.Gold,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ZIndex = 12,
	}, plate)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, tail)
	local hanzi: TextLabel = make("TextLabel", {
		Name = "Hanzi",
		Size = UDim2.new(1, 0, 0, 62),
		Position = UDim2.fromOffset(0, 6),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 13,
	}, plate)
	UITheme.applyHanzi(hanzi, 52)
	local english: TextLabel = make("TextLabel", {
		Name = "English",
		Size = UDim2.new(1, 0, 0, 24),
		Position = UDim2.fromOffset(0, 76),
		BackgroundTransparency = 1,
		Text = "",
		TextSize = 18,
		TextColor3 = P.GoldPale,
		TextStrokeColor3 = P.Lacquer,
		TextStrokeTransparency = 0.2,
		FontFace = TITLE_FONT,
		ZIndex = 13,
	}, plate)
	return { plate = plate, wipe = wipe, hanzi = hanzi, english = english }
end

-- Ink dissolve ----------------------------------------------------------------------------------------

local puffPool: { Frame } = {}
-- { x, y, size } each blot drifts to, in field pixels.
local PUFF_SPREAD = { { -26, -18, 40 }, { 24, -24, 34 }, { -8, -44, 30 }, { 14, 6, 26 } }

local function fillPuffPool(parent: Frame)
	table.clear(puffPool)
	for index = 1, CombatVFXConfig.PUFF_POOL_SIZE do
		local blot: Frame = make("Frame", {
			Name = "InkPuff",
			Size = UDim2.fromOffset(10, 10),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = UITheme.Colors.HanziInk,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 5,
		}, parent)
		corner(blot)
		puffPool[index] = blot
	end
end

local function inkPuff(center: UDim2, duration: number)
	for index = 1, CombatVFXConfig.PUFF_BLOTS do
		local blot = table.remove(puffPool)
		if not blot then
			return
		end
		local spread = PUFF_SPREAD[(index - 1) % #PUFF_SPREAD + 1]
		blot.Position = center
		blot.Size = UDim2.fromOffset(10, 10)
		blot.BackgroundTransparency = 0.3
		blot.Visible = true
		tween(blot, duration, {
			Position = center + UDim2.fromOffset(spread[1], spread[2]),
			Size = UDim2.fromOffset(spread[3], spread[3]),
			BackgroundTransparency = 1,
		})
		task.delay(duration + 0.02, function()
			if blot.Parent then
				blot.Visible = false
				table.insert(puffPool, blot)
			end
		end)
	end
end

-- Public API ----------------------------------------------------------------------------------------

-- `shakeRoot` is the frame nudged by CombatVFX.shake (the arena root); it must rest at a fixed Position.
function CombatVFX.mount(field: Frame, figHeight: number, shakeRoot: GuiObject?)
	if layer then
		layer:Destroy()
	end
	figureHeight = figHeight
	shakeTarget = shakeRoot
	if shakeRoot then
		shakeRest = shakeRoot.Position
	end
	local created: Frame = make("Frame", {
		Name = "CombatVFX",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 118,
	}, field)
	layer = created
	calloutParts = buildCallout(created)
	fillPuffPool(created)
end

function CombatVFX.isReducedMotion(): boolean
	return reducedMotion()
end

-- A tween on a fighter (lunge out / back) that CombatVFX.hitStop can freeze. Created paused while a
-- hit-stop is running, and started when it ends.
function CombatVFX.fighterTween(
	instance: Instance,
	duration: number,
	goals: { [string]: any },
	style: Enum.EasingStyle?
): Tween
	local t = TweenService:Create(
		instance,
		TweenInfo.new(duration, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		goals
	)
	fighterTweens[t] = true
	t.Completed:Once(function()
		fighterTweens[t] = nil
	end)
	if os.clock() >= frozenUntil then
		t:Play()
	end
	return t
end

-- Freezes every fighter tween in flight for `base` seconds (shortened at 2x / 3x), then resumes them.
-- Returns the real seconds frozen so the caller can hold its own follow-up for as long.
function CombatVFX.hitStop(base: number): number
	local duration = seconds(base)
	local now = os.clock()
	if now + duration <= frozenUntil then
		return math.max(0, frozenUntil - now)
	end
	frozenUntil = now + duration
	freezeToken += 1
	local token = freezeToken
	for t in fighterTweens do
		t:Pause()
	end
	task.delay(duration, function()
		if token ~= freezeToken then
			return
		end
		frozenUntil = 0
		for t in fighterTweens do
			t:Play()
		end
	end)
	return duration
end

-- Small decaying nudge of the arena root, `pixels` at its widest. Skipped under reduced motion.
function CombatVFX.shake(pixels: number)
	local target = shakeTarget
	if not target or reducedMotion() then
		return
	end
	shakeToken += 1
	local token = shakeToken
	local step = T.SHAKE_SECONDS / (#SHAKE_STEPS + 1)
	task.spawn(function()
		for _, offset in SHAKE_STEPS do
			if token ~= shakeToken then
				return
			end
			tween(
				target,
				step,
				{ Position = shakeRest + UDim2.fromOffset(offset[1] * pixels, offset[2] * pixels) },
				Enum.EasingStyle.Sine
			)
			task.wait(step)
		end
		if token == shakeToken then
			tween(target, step, { Position = shakeRest }, Enum.EasingStyle.Sine)
		end
	end)
end

-- Brush calligraphy banner: hanzi technique name over an ink stroke that wipes in, English beneath.
-- `throttled` callouts (hero crits) respect CALLOUT_COOLDOWN; skill callouts always replace the last.
function CombatVFX.callout(hanzi: string, english: string, throttled: boolean?)
	local parts = calloutParts
	if not parts or not parts.plate.Parent then
		return
	end
	local now = os.clock()
	if throttled and now - lastCallout < T.CALLOUT_COOLDOWN then
		return
	end
	lastCallout = now
	calloutToken += 1
	local token = calloutToken
	local duration = seconds(T.CALLOUT_SECONDS)
	local plate = parts.plate
	local still = reducedMotion()

	parts.hanzi.Text = hanzi
	parts.english.Text = english
	plate.GroupTransparency = 1
	plate.Position = if still then CALLOUT_REST else CALLOUT_REST + UDim2.fromOffset(-48, 0)
	parts.wipe.Offset = if still then Vector2.new(0.6, 0) else Vector2.new(-0.6, 0)
	plate.Visible = true

	tween(plate, duration * 0.2, { GroupTransparency = 0, Position = CALLOUT_REST })
	if not still then
		tween(parts.wipe, duration * 0.32, { Offset = Vector2.new(0.6, 0) }, Enum.EasingStyle.Sine)
	end
	task.delay(duration * 0.68, function()
		if token == calloutToken and plate.Parent then
			tween(plate, duration * 0.32, { GroupTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end)
	task.delay(duration, function()
		if token == calloutToken and plate.Parent then
			plate.Visible = false
		end
	end)
end

-- Death of a unit: its figure fades and shrinks into a small ink puff, then `onDone` runs so the
-- caller can remove the unit. `onDone` is scheduled by time, never by a tween's Completed signal, so a
-- cancelled or overwritten tween can not leave a half-faded figure behind.
function CombatVFX.dissolve(figure: CanvasGroup, scale: UIScale?, at: UDim2, onDone: () -> ())
	local duration = seconds(T.DISSOLVE_SECONDS)
	tween(figure, duration, { GroupTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	if scale then
		tween(scale, duration, { Scale = scale.Scale * 0.82 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	inkPuff(body(at), duration)
	task.delay(duration, onDone)
end

function CombatVFX.setSpeed(value: number)
	speed = math.max(1, value)
end

function CombatVFX.clear()
	for instance in active do
		instance:Destroy()
	end
	table.clear(active)
	activeCount = 0
	banner = nil
	-- Fighters of the previous battle are gone: drop their tweens and any hit-stop over them.
	for t in fighterTweens do
		t:Cancel()
	end
	table.clear(fighterTweens)
	freezeToken += 1
	frozenUntil = 0
	calloutToken += 1
	if calloutParts then
		calloutParts.plate.Visible = false
	end
end

-- Called when an attack lands: one styled arc per target (capped), a flash ring and a damage number.
function CombatVFX.strike(info: StrikeInfo)
	local style = info.style
	if #info.hits > 0 then
		AudioConfig.cue(if info.crit or info.ultimate then "crit_hit" else "sword_hit")
		if info.crit then
			AudioConfig.cue("crit_impact")
		end
	end
	for index, hit in info.hits do
		local center = body(hit.at)
		if index <= CombatVFXConfig.MAX_ARCS_PER_ACTION and hasRoom() then
			arc(style, center, info.facing)
			flash(if hit.crit then CombatVFXConfig.Callouts.crit.color else style.flash, center, hit.crit)
		end
		number(hit)
	end
	if info.crit and not info.ultimate and not info.calledOut then
		techniqueTag(style, info.from)
	end
end

-- Single lacquer banner across the top of the courtyard; a new ultimate replaces the previous one.
function CombatVFX.ultimate(style: Style, skill: string)
	if banner then
		release(banner)
		banner = nil
	end
	local callout = CombatVFXConfig.Callouts.ultimate
	local duration = seconds(T.BANNER_SECONDS)
	local start = UDim2.new(0.5, -16, 0.08, 0)
	local plate: CanvasGroup = make("CanvasGroup", {
		Name = "UltimateBanner",
		Size = UDim2.fromOffset(0, 46),
		AutomaticSize = Enum.AutomaticSize.X,
		Position = start,
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = P.CrimsonDeep,
		GroupTransparency = 1,
		ZIndex = 10,
	})
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, plate)
	make("UIStroke", { Color = P.Gold, Thickness = 1.5 }, plate)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 18) }, plate)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, plate)
	local seal: Frame = make("Frame", {
		Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = P.Parchment,
		LayoutOrder = 1,
		ZIndex = 11,
	}, plate)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, seal)
	make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = style.glyph,
		TextSize = 20,
		TextColor3 = P.CrimsonDeep,
		FontFace = TITLE_FONT,
		ZIndex = 12,
	}, seal)
	local copy: Frame = make("Frame", {
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		ZIndex = 11,
	}, plate)
	make("TextLabel", {
		Size = UDim2.fromOffset(0, 14),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Text = `{callout.text} · {style.school}`,
		TextSize = 15,
		TextColor3 = P.GoldPale,
		TextXAlignment = Enum.TextXAlignment.Left,
		FontFace = BOLD_FONT,
		ZIndex = 12,
	}, copy)
	make("TextLabel", {
		Size = UDim2.fromOffset(0, 24),
		Position = UDim2.fromOffset(0, 15),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Text = `{callout.glyph} · {skill}`,
		TextSize = 20,
		TextColor3 = callout.color,
		TextStrokeColor3 = callout.stroke,
		TextStrokeTransparency = 0.4,
		TextXAlignment = Enum.TextXAlignment.Left,
		FontFace = TITLE_FONT,
		ZIndex = 12,
	}, copy)
	banner = plate
	track(plate, duration + 0.05)
	tween(plate, duration * 0.22, { GroupTransparency = 0, Position = UDim2.new(0.5, 0, 0.08, 0) })
	task.delay(duration * 0.75, function()
		if plate.Parent then
			tween(plate, duration * 0.25, { GroupTransparency = 1, Position = UDim2.new(0.5, 16, 0.08, 0) })
		end
	end)
end

return CombatVFX
