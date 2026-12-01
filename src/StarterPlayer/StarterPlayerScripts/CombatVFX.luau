--!strict

--[[
	Calm 2D combat effects for the Murim Arena courtyard, driven by MurimArenaUI on each landed action:
	faction-styled slash arcs, brief hit-flash rings, damage / gold CRIT numbers, a throttled technique
	tag on crits and a single lacquer banner for ultimates. Styles and caps live in CombatVFXConfig.
]]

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

-- Public API ----------------------------------------------------------------------------------------

function CombatVFX.mount(field: Frame, figHeight: number)
	if layer then
		layer:Destroy()
	end
	figureHeight = figHeight
	local created: Frame = make("Frame", {
		Name = "CombatVFX",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 118,
	}, field)
	layer = created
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
end

-- Called when an attack lands: one styled arc per target (capped), a flash ring and a damage number.
function CombatVFX.strike(info: StrikeInfo)
	local style = info.style
	if #info.hits > 0 then
		AudioConfig.cue(if info.crit or info.ultimate then "crit_hit" else "sword_hit")
	end
	for index, hit in info.hits do
		local center = body(hit.at)
		if index <= CombatVFXConfig.MAX_ARCS_PER_ACTION and hasRoom() then
			arc(style, center, info.facing)
			flash(if hit.crit then CombatVFXConfig.Callouts.crit.color else style.flash, center, hit.crit)
		end
		number(hit)
	end
	if info.crit and not info.ultimate then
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
