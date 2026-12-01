--!strict

-- The opening cinematic: ink drops bloom into the Azure Dragon palace, the coming-of-age toast turns to
-- betrayal, the painting tears onto a crimson sky, a jade light carries one stubborn heartbeat down, and
-- 江湖傳說 slams in before the screen hands over to Elder Shen.
--
-- Everything is drawn from Frames, UIGradients, UIStrokes and tweens inside one ScreenGui; there are no
-- image assets. The beats, timings, subtitles and sound hooks live in Shared/PrologueTimeline; this module
-- only draws what that state machine reports. Presentation only: it reads no remotes and grants nothing.
--
-- PrologueCinematic.play(options) yields until the cinematic ends and returns true when it was skipped.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local AudioConfig = require(ReplicatedStorage.AudioConfig)
local MurimFrame = require(ReplicatedStorage.Shared.MurimFrame)
local MurimVFX = require(ReplicatedStorage.Shared.MurimVFX)
local PrologueTimeline = require(ReplicatedStorage.Shared.PrologueTimeline)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local Viewport = require(ReplicatedStorage.Shared.Viewport)
script.Parent:WaitForChild("CombatVFX") -- sibling modules may be cloned after this module is required
local CombatVFX = require(script.Parent.CombatVFX)
script.Parent:WaitForChild("SkipPlaque")
local SkipPlaque = require(script.Parent.SkipPlaque)

local Colors = UITheme.Colors
local Faces = UITheme.Faces
local TextSize = UITheme.TextSize

local PrologueCinematic = {}

export type Options = {
	-- Runs as the cinematic lets go of the screen (natural end or skip), while it is still covered.
	onHandoff: (() -> ())?,
}

PrologueCinematic.GUI_NAME = "PrologueCinematic"
PrologueCinematic.SKIP_GUI_NAME = "PrologueSkip"
PrologueCinematic.DISPLAY_ORDER = 30
-- Failsafe: the film never holds the screen longer than this, whatever went wrong with its clock.
PrologueCinematic.MAX_SECONDS = PrologueTimeline.TOTAL_SECONDS + 6

-- Scene art is laid out on a 1280x720 stage scaled to cover the screen; text sits on a 960x540 overlay
-- scaled to fit inside it, so no subtitle or title is ever cropped on a narrow phone.
local STAGE = Vector2.new(1280, 720)
local OVERLAY = Vector2.new(960, 540)
local STAGE_OVERSCAN = 1.05 -- room for the shake without showing an edge

-- TextSize tops out at 100, so the title is drawn at 100px and enlarged by its UIScale.
local TITLE_SIZE = 100
local TITLE_REST_SCALE = 1.35
local TITLE_LATIN_SIZE = 60
local TITLE_TAGLINE_SIZE = 28
-- Title card rows on the overlay, top to bottom: hanzi, Latin title, rule, tagline. Each row clears the next,
-- and the tagline ends above the subtitle box.
local TITLE_HANZI_Y = 140
local TITLE_LATIN_Y = 276
local TITLE_RULE_Y = 314
local TITLE_TAGLINE_Y = 318 -- top edge
local TITLE_SWASH = Vector2.new(760, 150)
local SUBTITLE_HEIGHT = 120
local SUBTITLE_FOOT = 62
local SUBTITLE_SIZE = 24
local SHOUT_SIZE = 46
local SPEAKER_SIZE = TextSize.PlayerName
-- The overlay is scaled down to fit a phone (about 0.7), so the subtitle and speaker are drawn larger there:
-- neither may land under this many pixels on screen.
local MIN_RENDERED = TextSize.Caption

local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)
local NIGHT_TOP = Color3.fromRGB(12, 14, 26)
local NIGHT_BOTTOM = Color3.fromRGB(38, 32, 48)
local INK_WASH = Color3.fromRGB(70, 76, 96)
local SILHOUETTE = Color3.fromRGB(10, 8, 12)
local LANTERN = Color3.fromRGB(240, 156, 72)
local LANTERN_PALE = Color3.fromRGB(252, 208, 128)
local HALL_GLOW = Color3.fromRGB(168, 78, 40)
local HALL_DARK = Color3.fromRGB(20, 8, 8)
local CRIMSON = Color3.fromRGB(190, 28, 30)
local CRIMSON_DEEP = Color3.fromRGB(60, 6, 12)
local JADE_LIGHT = Color3.fromRGB(170, 232, 200)
local EMBER = Color3.fromRGB(255, 170, 70)
local TITLE_GOLD_TOP = Color3.fromRGB(255, 236, 170)
local TITLE_GOLD = Color3.fromRGB(217, 169, 78) -- #D9A94E
local TITLE_GOLD_BOTTOM = Color3.fromRGB(184, 128, 44)
local SHOUT_COLOR = Color3.fromRGB(255, 222, 160)

-- Decaying shake offsets as fractions of the strength (x, y).
local SHAKE_STEPS = { { 1, -0.6 }, { -0.8, 0.7 }, { 0.6, 0.4 }, { -0.4, -0.3 }, { 0.2, 0.15 }, { 0, 0 } }
local SHAKE_STEP_SECONDS = 0.04

type Shaken = { target: GuiObject, rest: UDim2 }

type Scene = {
	gui: ScreenGui,
	stage: Frame,
	stageScale: UIScale,
	overlayScale: UIScale,
	palace: CanvasGroup,
	palaceArt: Frame,
	lanterns: { Frame },
	throne: CanvasGroup,
	prince: Frame,
	guard: Frame,
	cup: Frame,
	crimson: CanvasGroup,
	crimsonBlaze: Frame,
	rebirth: CanvasGroup,
	beam: Frame,
	orb: Frame,
	title: CanvasGroup,
	swash: Frame,
	embers: Frame,
	flash: Frame,
	curtain: Frame,
	barTop: Frame,
	barBottom: Frame,
	overlay: Frame,
	titleHolder: Frame,
	titleScale: UIScale,
	titleHanzi: TextLabel,
	titleLatin: TextLabel,
	titleTagline: TextLabel,
	titleRule: Frame,
	subtitle: Frame,
	speaker: TextLabel,
	line: TextLabel,
	lineScale: UIScale,
	shaken: { Shaken },
	connections: { RBXScriptConnection },
}

local playing = false

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local instance = Instance.new(className) :: any
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function tween(
	instance: Instance,
	seconds: number,
	goals: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
): Tween
	local t = TweenService:Create(
		instance,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Sine, direction or Enum.EasingDirection.Out),
		goals
	)
	t:Play()
	return t
end

local function px(x: number, y: number): UDim2
	return UDim2.fromOffset(x, y)
end

-- Plain block positioned by its top-left corner, in stage pixels.
local function block(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, alpha: number?): Frame
	return make("Frame", {
		Position = px(x, y),
		Size = px(w, h),
		BackgroundColor3 = color,
		BackgroundTransparency = alpha or 0,
		BorderSizePixel = 0,
	}, parent)
end

local function disc(parent: Instance, x: number, y: number, diameter: number, color: Color3, alpha: number?): Frame
	local circle: Frame = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = px(x, y),
		Size = px(diameter, diameter),
		BackgroundColor3 = color,
		BackgroundTransparency = alpha or 0,
		BorderSizePixel = 0,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, circle)
	return circle
end

local function vertical(parent: Instance, top: Color3, bottom: Color3)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(top, bottom) }, parent)
end

local function layer(parent: Instance, name: string, zIndex: number): CanvasGroup
	return make("CanvasGroup", {
		Name = name,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		ZIndex = zIndex,
	}, parent)
end

-- Ink-wash peak: a square on its corner, sunk below the horizon.
local function peak(parent: Instance, x: number, y: number, size: number, color: Color3, alpha: number)
	make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = px(x, y),
		Size = px(size, size),
		Rotation = 45,
		BackgroundColor3 = color,
		BackgroundTransparency = alpha,
		BorderSizePixel = 0,
	}, parent)
end

-- One palace tier: a hall with lit windows under a wide roof with upturned eaves.
local function tier(parent: Instance, centerX: number, baseY: number, width: number, height: number)
	block(parent, centerX - width / 2, baseY - height, width, height, SILHOUETTE)
	local windows = math.max(2, math.floor(width / 70))
	for index = 1, windows do
		local x = centerX - width / 2 + (index - 0.5) * (width / windows)
		block(parent, x - 7, baseY - height * 0.62, 14, height * 0.36, LANTERN_PALE, 0.35)
	end
	local roofWidth = width + 96
	local roof = block(parent, centerX - roofWidth / 2, baseY - height - 16, roofWidth, 18, SILHOUETTE)
	make("UICorner", { CornerRadius = UDim.new(0, 9) }, roof)
	block(parent, centerX - (width + 30) / 2, baseY - height - 30, width + 30, 16, SILHOUETTE)
	for _, side in { -1, 1 } do
		make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = px(centerX + side * (roofWidth / 2 - 4), baseY - height - 14),
			Size = px(22, 22),
			Rotation = 45 + side * 14,
			BackgroundColor3 = SILHOUETTE,
			BorderSizePixel = 0,
		}, parent)
	end
end

local function buildPalace(scene: CanvasGroup): (Frame, { Frame })
	local art: Frame = make("Frame", {
		Name = "Painting",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
	}, scene)
	vertical(art, NIGHT_TOP, NIGHT_BOTTOM)

	disc(art, 990, 150, 340, Colors.Parchment, 0.93)
	disc(art, 990, 150, 150, Colors.Parchment, 0.12)

	peak(art, 170, 700, 560, INK_WASH, 0.62)
	peak(art, 470, 760, 520, INK_WASH, 0.74)
	peak(art, 1130, 730, 620, INK_WASH, 0.58)

	-- Outer wall, gate towers and the three-tiered hall.
	block(art, 0, 560, STAGE.X, 160, SILHOUETTE)
	for x = 30, STAGE.X, 64 do
		block(art, x, 546, 34, 16, SILHOUETTE)
	end
	tier(art, 250, 560, 150, 70)
	tier(art, 1040, 560, 150, 70)
	block(art, 400, 520, 480, 40, SILHOUETTE)
	tier(art, 640, 520, 420, 96)
	tier(art, 640, 394, 300, 80)
	tier(art, 640, 284, 180, 64)
	block(art, 636, 170, 8, 34, SILHOUETTE)
	disc(art, 640, 166, 14, LANTERN_PALE, 0.2)

	-- Lantern bokeh: soft warm discs, hidden until the "lanterns" cue.
	local rng = Random.new(907)
	local lanterns: { Frame } = {}
	for index = 1, 22 do
		local size = rng:NextInteger(14, 64)
		local lantern = disc(
			art,
			rng:NextInteger(40, 1240),
			rng:NextInteger(330, 690),
			size,
			if index % 3 == 0 then LANTERN_PALE else LANTERN,
			1
		)
		lantern.Name = "Lantern"
		lantern:SetAttribute("Glow", rng:NextNumber(0.55, 0.86))
		make("UIStroke", { Color = LANTERN_PALE, Thickness = 1, Transparency = 1 }, lantern)
		table.insert(lanterns, lantern)
	end

	local mist = block(art, 0, 470, STAGE.X, 250, INK_WASH)
	make("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.7, 0.72),
			NumberSequenceKeypoint.new(1, 0.45),
		}),
	}, mist)
	return art, lanterns
end

-- A robed silhouette standing on (x, baseY). Returns the holder so the whole figure can move and tilt.
local function figure(parent: Instance, name: string, x: number, baseY: number, height: number): Frame
	local width = height * 0.42
	local holder: Frame = make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = px(x, baseY),
		Size = px(width, height),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, parent)
	local head = height * 0.17
	disc(holder, width / 2, head / 2, head, SILHOUETTE)
	local shoulders = block(holder, width * 0.08, head * 0.95, width * 0.84, height * 0.34, SILHOUETTE)
	make("UICorner", { CornerRadius = UDim.new(0, math.floor(width * 0.22)) }, shoulders)
	block(holder, width * 0.14, head + height * 0.2, width * 0.72, height * 0.45, SILHOUETTE)
	local hem = block(holder, 0, height * 0.72, width, height * 0.28, SILHOUETTE)
	make("UICorner", { CornerRadius = UDim.new(0, math.floor(width * 0.12)) }, hem)
	return holder
end

local function buildThrone(scene: CanvasGroup): (Frame, Frame, Frame)
	local hall = block(scene, 0, 0, STAGE.X, STAGE.Y, WHITE)
	vertical(hall, Color3.fromRGB(44, 16, 14), HALL_DARK)

	-- Lit lattice screen behind the dais: what the silhouettes are read against.
	local screen = block(scene, 290, 90, 700, 470, HALL_GLOW, 0.2)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(LANTERN, HALL_GLOW),
		Transparency = NumberSequence.new(0.1, 0.75),
	}, screen)
	for x = 330, 950, 62 do
		block(scene, x, 90, 5, 470, HALL_DARK, 0.35)
	end
	for y = 150, 520, 74 do
		block(scene, 290, y, 700, 4, HALL_DARK, 0.45)
	end

	-- Dais, dragon throne and pillars.
	block(scene, 220, 560, 840, 26, SILHOUETTE)
	block(scene, 140, 586, 1000, 30, SILHOUETTE)
	block(scene, 0, 616, STAGE.X, 104, SILHOUETTE)
	local back = block(scene, 545, 250, 190, 310, SILHOUETTE)
	make("UICorner", { CornerRadius = UDim.new(0, 26) }, back)
	block(scene, 505, 400, 270, 160, SILHOUETTE)
	disc(scene, 545, 250, 54, SILHOUETTE)
	disc(scene, 735, 250, 54, SILHOUETTE)
	disc(scene, 640, 232, 70, SILHOUETTE)
	for _, x in { 96, 250, 970, 1124 } do
		block(scene, x, 0, 60, STAGE.Y, SILHOUETTE)
		block(scene, x - 12, 0, 84, 30, SILHOUETTE)
	end

	-- The Regent (tall court hat) and the half-brother flank the prince.
	local regent = figure(scene, "Regent", 452, 586, 250)
	block(regent, regent.Size.X.Offset / 2 - 13, -26, 26, 34, SILHOUETTE)
	figure(scene, "HalfBrother", 838, 586, 226)

	local prince = figure(scene, "Prince", 640, 586, 236)
	local princeWidth = prince.Size.X.Offset
	block(prince, princeWidth / 2 - 16, -8, 32, 7, Colors.Gold)
	block(prince, princeWidth / 2 - 3, -18, 6, 12, Colors.Gold)

	-- Mei Lan waits in the shadow of the last pillar, sword at her side.
	local guard = figure(scene, "MeiLan", 1052, 586, 216)
	local guardWidth = guard.Size.X.Offset
	make("Frame", {
		Name = "Sword",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = px(guardWidth * 0.92, 140),
		Size = px(4, 132),
		Rotation = 24,
		BackgroundColor3 = Colors.GoldPale,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
	}, guard)

	local cup: Frame = make("Frame", {
		Name = "Cup",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = px(690, 448),
		Size = px(18, 22),
		BackgroundColor3 = Colors.Gold,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, scene)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, cup)
	return prince, guard, cup
end

local function buildCrimson(scene: CanvasGroup): Frame
	local sky = block(scene, 0, 0, STAGE.X, STAGE.Y, WHITE)
	vertical(sky, CRIMSON, CRIMSON_DEEP)
	disc(scene, 640, 250, 560, CRIMSON, 0.7)
	local sun = disc(scene, 640, 250, 300, HALL_DARK, 0)
	make("UIStroke", { Color = LANTERN, Thickness = 3, Transparency = 0.2 }, sun)
	peak(scene, 150, 780, 600, SILHOUETTE, 0)
	peak(scene, 640, 880, 700, SILHOUETTE, 0)
	peak(scene, 1150, 800, 640, SILHOUETTE, 0)
	-- Brightens when the "crimsonSky" cue lands.
	local blaze = block(scene, 0, 0, STAGE.X, STAGE.Y, CRIMSON, 1)
	blaze.Name = "Blaze"
	blaze.ZIndex = 2
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 1) }, blaze)
	return blaze
end

local function buildRebirth(scene: CanvasGroup): (Frame, Frame)
	local dark = block(scene, 0, 0, STAGE.X, STAGE.Y, WHITE)
	vertical(dark, Color3.fromRGB(8, 22, 18), Color3.fromRGB(2, 5, 5))

	local beam: Frame = make("Frame", {
		Name = "JadeLight",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = px(640, 0),
		Size = px(220, 520),
		BackgroundColor3 = JADE_LIGHT,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, scene)
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.42, 0.55),
			NumberSequenceKeypoint.new(0.5, 0.1),
			NumberSequenceKeypoint.new(0.58, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, beam)

	disc(scene, 640, 500, 300, JADE_LIGHT, 0.93)
	disc(scene, 640, 500, 130, JADE_LIGHT, 0.82)
	local orb = disc(scene, 640, 500, 44, JADE_LIGHT, 1)
	orb.Name = "Heart"
	orb.ZIndex = 3
	return beam, orb
end

local function buildTitleBackdrop(scene: CanvasGroup): Frame
	local backdrop = block(scene, 0, 0, STAGE.X, STAGE.Y, WHITE)
	vertical(backdrop, Color3.fromRGB(30, 12, 10), Color3.fromRGB(5, 2, 2))
	disc(scene, 640, 330, 900, Colors.Cinnabar, 0.9)
	peak(scene, 200, 860, 620, SILHOUETTE, 0.2)
	peak(scene, 1090, 880, 700, SILHOUETTE, 0.2)

	local embers: Frame = make("Frame", {
		Name = "Embers",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, scene)
	return embers
end

local function label(parent: Instance, name: string, props: { [string]: any }): TextLabel
	local text: TextLabel = make("TextLabel", {
		Name = name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		TextTransparency = 1,
		Active = false,
	}, parent)
	for key, value in props do
		(text :: any)[key] = value
	end
	return text
end

-- Shows or hides a label together with its outline. A UIStroke keeps drawing after TextTransparency reaches 1,
-- which leaves a dark ghost of the words on screen, so the two always move as one.
local function fadeText(text: TextLabel, seconds: number, shown: boolean)
	local alpha = if shown then 0 else 1
	local stroke = text:FindFirstChildOfClass("UIStroke")
	if seconds <= 0 then
		text.TextTransparency = alpha
		if stroke then
			stroke.Transparency = alpha
		end
		return
	end
	tween(text, seconds, { TextTransparency = alpha })
	if stroke then
		tween(stroke, seconds, { Transparency = alpha })
	end
end

-- Gold calligraphy face: white text under a pale-to-deep gold gradient, inside a heavy ink outline.
local function gild(text: TextLabel, outline: number)
	text.TextColor3 = WHITE
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, TITLE_GOLD_TOP),
			ColorSequenceKeypoint.new(0.55, TITLE_GOLD),
			ColorSequenceKeypoint.new(1, TITLE_GOLD_BOTTOM),
		}),
	}, text)
	make("UIStroke", {
		Name = "DarkStroke",
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		Color = MurimFrame.INK_STROKE,
		Thickness = outline,
		LineJoinMode = Enum.LineJoinMode.Round,
	}, text)
end

local function buildOverlay(scene: Scene, overlay: Frame)
	local middle = OVERLAY.X / 2

	-- The brush stroke the title lands on: wipes in from the left on the slam.
	local swash: Frame = make("Frame", {
		Name = "BrushStroke",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = px(middle - TITLE_SWASH.X / 2, TITLE_HANZI_Y + 6),
		Size = px(0, TITLE_SWASH.Y),
		Rotation = -3,
		BackgroundColor3 = Color3.fromRGB(104, 22, 18),
		BorderSizePixel = 0,
	}, overlay)
	make("UICorner", { CornerRadius = UDim.new(0, 48) }, swash)
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.5),
			NumberSequenceKeypoint.new(0.12, 0.08),
			NumberSequenceKeypoint.new(0.7, 0.18),
			NumberSequenceKeypoint.new(1, 0.92),
		}),
	}, swash)
	scene.swash = swash

	-- The hero: giant gold hanzi in the sky above the mountains.
	local holder: Frame = make("Frame", {
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = px(middle, TITLE_HANZI_Y),
		Size = px(620, 150),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, overlay)
	scene.titleHolder = holder
	scene.titleScale = make("UIScale", { Scale = TITLE_REST_SCALE }, holder)
	scene.titleHanzi = label(holder, "Hanzi", {
		Size = UDim2.fromScale(1, 1),
		Text = PrologueTimeline.TITLE_HANZI,
	})
	UITheme.applyHanzi(scene.titleHanzi, TITLE_SIZE)
	gild(scene.titleHanzi, 5)

	-- Its own row below: the Latin title in the brush display face, same gold.
	scene.titleLatin = label(overlay, "Latin", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = px(middle, TITLE_LATIN_Y),
		Size = px(900, 70),
		Text = PrologueTimeline.TITLE_LATIN,
		FontFace = Faces.Display,
		TextSize = TITLE_LATIN_SIZE,
		ZIndex = 2,
	})
	gild(scene.titleLatin, 4)

	scene.titleRule = make("Frame", {
		Name = "Rule",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = px(middle, TITLE_RULE_Y),
		Size = px(0, 2),
		BackgroundColor3 = Colors.Gold,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, overlay)
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, scene.titleRule)

	-- Tagline: cream, on its own line under the rule.
	scene.titleTagline = label(overlay, "Tagline", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = px(middle, TITLE_TAGLINE_Y),
		Size = px(900, 36),
		Text = PrologueTimeline.TITLE_TAGLINE,
		FontFace = Faces.Title,
		TextSize = TITLE_TAGLINE_SIZE,
		ZIndex = 2,
	})
	MurimFrame.textOn(scene.titleTagline, "dark")

	-- Subtitles sit just above the lower letterbox bar.
	scene.subtitle = make("Frame", {
		Name = "Subtitle",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = px(middle, OVERLAY.Y - SUBTITLE_FOOT),
		Size = px(860, SUBTITLE_HEIGHT),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, overlay)
	scene.speaker = label(scene.subtitle, "Speaker", {
		Size = UDim2.new(1, 0, 0, 26),
		FontFace = Faces.Title,
		TextSize = SPEAKER_SIZE,
	})
	MurimFrame.textOn(scene.speaker, "dark", "accent")
	scene.line = label(scene.subtitle, "Line", {
		Position = px(0, 30),
		Size = UDim2.new(1, 0, 1, -30),
		FontFace = Faces.Serif,
		TextSize = SUBTITLE_SIZE,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		LineHeight = 1.15,
	})
	MurimFrame.textOn(scene.line, "dark")
	scene.lineScale = make("UIScale", { Scale = 1 }, scene.line)

	-- Nothing is on screen until its cue.
	for _, text in { scene.titleHanzi, scene.titleLatin, scene.titleTagline, scene.speaker, scene.line } do
		fadeText(text, 0, false)
	end
end

-- Design size of overlay text that must stay readable once the overlay's UIScale has shrunk it.
local function readable(scene: Scene, design: number): number
	return math.max(design, math.ceil(MIN_RENDERED / scene.overlayScale.Scale))
end

-- The stage covers the whole screen; the text overlay is contained in the safe area.
local function fit(scene: Scene)
	local viewport = Viewport.size()
	local safe = Viewport.safeSize()
	local cover = math.max(viewport.X / STAGE.X, viewport.Y / STAGE.Y) * STAGE_OVERSCAN
	local contain = math.min(safe.X / OVERLAY.X, safe.Y / OVERLAY.Y)
	scene.stageScale.Scale = math.max(cover, 0.1)
	scene.overlayScale.Scale = math.clamp(contain, 0.3, 2)
	scene.speaker.TextSize = readable(scene, SPEAKER_SIZE)
	if scene.line.TextSize < SHOUT_SIZE then
		scene.line.TextSize = readable(scene, SUBTITLE_SIZE)
	end
	scene.titleTagline.TextSize = readable(scene, TITLE_TAGLINE_SIZE)
end

local function build(playerGui: Instance): Scene
	local gui: ScreenGui = make("ScreenGui", {
		Name = PrologueCinematic.GUI_NAME,
		ResetOnSpawn = false,
		-- full bleed: the film paints edge to edge, under the notch and Roblox's top bar; its text overlay is
		-- kept inside the safe area by fit().
		ScreenInsets = Enum.ScreenInsets.None,
		DisplayOrder = PrologueCinematic.DISPLAY_ORDER,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	-- Black from the first frame, and every tap is swallowed so nothing behind the film can be pressed.
	local catcher: TextButton = make("TextButton", {
		Name = "Backdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = BLACK,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
	}, gui)
	catcher:SetAttribute("AudioCue", "none")

	local stage: Frame = make("Frame", {
		Name = "Stage",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = px(STAGE.X, STAGE.Y),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, gui)
	local stageScale: UIScale = make("UIScale", {}, stage)

	local palace = layer(stage, "Palace", 1)
	local palaceArt, lanterns = buildPalace(palace)
	local throne = layer(stage, "ThroneRoom", 2)
	local prince, guard, cup = buildThrone(throne)
	local crimson = layer(stage, "CrimsonSky", 1)
	local blaze = buildCrimson(crimson)
	local rebirth = layer(stage, "Rebirth", 3)
	local beam, orb = buildRebirth(rebirth)
	local title = layer(stage, "TitleCard", 4)
	local embers = buildTitleBackdrop(title)

	local flash: Frame = make("Frame", {
		Name = "Flash",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = CRIMSON,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 5,
		Active = false,
	}, gui)

	local function bar(name: string, anchorY: number): Frame
		return make("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0, anchorY),
			Position = UDim2.fromScale(0, anchorY),
			Size = UDim2.fromScale(1, 0.09),
			BackgroundColor3 = BLACK,
			BorderSizePixel = 0,
			ZIndex = 6,
			Active = false,
		}, gui)
	end
	local barTop, barBottom = bar("LetterboxTop", 0), bar("LetterboxBottom", 1)

	local overlay: Frame = make("Frame", {
		Name = "Overlay",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = px(OVERLAY.X, OVERLAY.Y),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 7,
	}, gui)
	local overlayScale: UIScale = make("UIScale", {}, overlay)

	local curtain: Frame = make("Frame", {
		Name = "Curtain",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 9,
		Active = false,
	}, gui)

	local scene = {
		gui = gui,
		stage = stage,
		stageScale = stageScale,
		overlayScale = overlayScale,
		palace = palace,
		palaceArt = palaceArt,
		lanterns = lanterns,
		throne = throne,
		prince = prince,
		guard = guard,
		cup = cup,
		crimson = crimson,
		crimsonBlaze = blaze,
		rebirth = rebirth,
		beam = beam,
		orb = orb,
		title = title,
		embers = embers,
		flash = flash,
		curtain = curtain,
		barTop = barTop,
		barBottom = barBottom,
		overlay = overlay,
		connections = {},
	} :: any
	buildOverlay(scene, overlay)
	scene.shaken = {
		{ target = stage, rest = stage.Position },
		{ target = scene.titleHolder, rest = scene.titleHolder.Position },
	}

	local built = scene :: Scene
	fit(built)
	local camera = Workspace.CurrentCamera
	if camera then
		table.insert(
			built.connections,
			camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				fit(built)
			end)
		)
	end
	gui.Parent = playerGui
	return built
end

-- Playback ---------------------------------------------------------------------------------------------

type Run = {
	scene: Scene,
	still: boolean, -- reduced motion
	alive: boolean,
	subtitleToken: number,
	heartbeats: number,
}

local function later(run: Run, seconds: number, callback: () -> ())
	task.delay(seconds, function()
		if run.alive then
			callback()
		end
	end)
end

local function shake(run: Run, pixels: number)
	if run.still then
		return
	end
	for index, step in SHAKE_STEPS do
		later(run, (index - 1) * SHAKE_STEP_SECONDS, function()
			for _, shaken in run.scene.shaken do
				local rest = shaken.rest
				shaken.target.Position = UDim2.new(
					rest.X.Scale,
					rest.X.Offset + step[1] * pixels,
					rest.Y.Scale,
					rest.Y.Offset + step[2] * pixels
				)
			end
		end)
	end
end

-- Fades the subtitle out and empties it, so no line outlives its cue or its beat.
local function clearSubtitle(run: Run, seconds: number)
	local scene = run.scene
	run.subtitleToken += 1
	local token = run.subtitleToken
	fadeText(scene.speaker, seconds, false)
	fadeText(scene.line, seconds, false)
	later(run, seconds, function()
		if run.subtitleToken == token then
			scene.speaker.Text = ""
			scene.line.Text = ""
		end
	end)
end

local function showSubtitle(run: Run, cue: PrologueTimeline.Cue)
	local scene = run.scene
	run.subtitleToken += 1
	local token = run.subtitleToken
	local shout = cue.shout == true
	scene.speaker.Text = cue.speaker or ""
	scene.line.Text = cue.text or ""
	scene.line.FontFace = if shout then Faces.Title else Faces.Serif
	scene.line.TextSize = if shout then SHOUT_SIZE else readable(scene, SUBTITLE_SIZE)
	scene.line.TextColor3 = if shout then SHOUT_COLOR else UITheme.textOn("dark")
	scene.lineScale.Scale = if shout and not run.still then 1.35 else 1
	if shout and not run.still then
		tween(scene.lineScale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	fadeText(scene.speaker, 0.25, true)
	fadeText(scene.line, 0.25, true)
	later(run, cue.hold or 2, function()
		if run.subtitleToken == token then
			clearSubtitle(run, PrologueTimeline.SUBTITLE_FADE)
		end
	end)
end

-- Where each ink drop lands on the stage, and how far the painting has developed after it.
local INK_DROPS = { { 420, 300, 0.78 }, { 880, 420, 0.55 }, { 620, 220, 0.3 } }

local function inkDrop(run: Run, index: number)
	local scene = run.scene
	local drop = INK_DROPS[math.clamp(index, 1, #INK_DROPS)]
	local blot = disc(scene.stage, drop[1], drop[2], 24, INK_WASH, 0.25)
	blot.ZIndex = 3
	tween(blot, 1.5, { Size = px(760, 760), BackgroundTransparency = 1 }, Enum.EasingStyle.Quint)
	local well: Frame = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = px(drop[1], drop[2]),
		Size = px(420, 420),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, scene.stage)
	MurimVFX.PlayInkRipple(well, Colors.Parchment, 1.5)
	later(run, 1.9, function()
		blot:Destroy()
		well:Destroy()
	end)
	tween(scene.palace, 0.9, { GroupTransparency = drop[3] })
end

local function lightLanterns(run: Run)
	for index, lantern in run.scene.lanterns do
		local glow = lantern:GetAttribute("Glow")
		local level = if type(glow) == "number" then glow else 0.7
		later(run, (index - 1) * 0.07, function()
			tween(lantern, 0.6, { BackgroundTransparency = level })
			local rim = lantern:FindFirstChildOfClass("UIStroke")
			if rim then
				tween(rim, 0.6, { Transparency = 0.6 })
			end
			if not run.still then
				-- Slow breathing so the bokeh never sits still.
				later(run, 0.6, function()
					TweenService:Create(
						lantern,
						TweenInfo.new(
							1.4 + (index % 5) * 0.3,
							Enum.EasingStyle.Sine,
							Enum.EasingDirection.InOut,
							-1,
							true
						),
						{ BackgroundTransparency = math.min(0.95, level + 0.12) }
					):Play()
				end)
			end
		end)
	end
end

local function shatterCup(run: Run)
	local scene = run.scene
	local cup = scene.cup
	tween(cup, 0.3, { Position = px(700, 584), Rotation = 210 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	later(run, 0.3, function()
		cup.Visible = false
		local rng = Random.new(41)
		local shards = if run.still then 5 else 12
		for index = 1, shards do
			local size = rng:NextInteger(4, 10)
			local shard: Frame = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = px(700, 584),
				Size = px(size, size),
				Rotation = rng:NextInteger(0, 90),
				BackgroundColor3 = if index % 3 == 0 then CRIMSON else Colors.GoldPale,
				BorderSizePixel = 0,
				ZIndex = 3,
			}, scene.throne)
			local angle = math.rad(rng:NextInteger(200, 340))
			local reach = rng:NextInteger(50, 170)
			tween(shard, 0.9, {
				Position = px(700 + math.cos(angle) * reach, 584 + math.sin(angle) * reach * 0.7),
				Rotation = shard.Rotation + rng:NextInteger(120, 360),
				BackgroundTransparency = 1,
			}, Enum.EasingStyle.Quint)
			later(run, 1, function()
				shard:Destroy()
			end)
		end
	end)
end

local function crimsonFlash(run: Run)
	local scene = run.scene
	if run.still then
		-- No strobe under reduced motion: the hall simply stains red.
		tween(scene.flash, 0.6, { BackgroundTransparency = 0.72 })
		return
	end
	scene.flash.BackgroundTransparency = 0.05
	tween(scene.flash, 0.7, { BackgroundTransparency = 0.72 }, Enum.EasingStyle.Quad)
	-- The blade: one pale line drawn across the prince.
	local blade: Frame = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = px(470, 500),
		Size = px(0, 5),
		Rotation = -32,
		BackgroundColor3 = Colors.GoldPale,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, scene.throne)
	tween(blade, 0.12, { Size = px(420, 5) }, Enum.EasingStyle.Quint)
	later(run, 0.12, function()
		tween(blade, 0.5, { BackgroundTransparency = 1, Size = px(460, 1) })
	end)
	later(run, 0.7, function()
		blade:Destroy()
	end)
end

-- Slow motion: the letterbox closes in, the prince tips backward and Mei Lan is already running.
local function slowFall(run: Run)
	local scene = run.scene
	tween(scene.barTop, 0.5, { Size = UDim2.fromScale(1, 0.14) })
	tween(scene.barBottom, 0.5, { Size = UDim2.fromScale(1, 0.14) })
	tween(scene.prince, 2.9, { Rotation = 74, Position = px(602, 600) }, Enum.EasingStyle.Sine)
	tween(scene.guard, if run.still then 1.2 else 0.55, { Position = px(712, 590) }, Enum.EasingStyle.Quint)
	later(run, 0.6, function()
		tween(scene.guard, 1.6, { Rotation = -9 })
	end)
end

-- Splits the throne room into two paper halves with torn white edges and pulls them apart.
local function tearPaper(run: Run)
	local scene = run.scene
	scene.crimson.GroupTransparency = 0
	tween(scene.barTop, 0.4, { Size = UDim2.fromScale(1, 0.09) })
	tween(scene.barBottom, 0.4, { Size = UDim2.fromScale(1, 0.09) })
	tween(scene.flash, 0.5, { BackgroundTransparency = 1 })
	if run.still then
		tween(scene.throne, 0.9, { GroupTransparency = 1 })
		return
	end

	local seam = STAGE.Y * 0.52
	local halves: { CanvasGroup } = {}
	for index = 1, 2 do
		local top = index == 1
		local half: CanvasGroup = make("CanvasGroup", {
			Name = if top then "TornTop" else "TornBottom",
			Position = px(0, if top then 0 else seam),
			Size = px(STAGE.X, if top then seam else STAGE.Y - seam),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 2,
		}, scene.stage)
		local copy = scene.throne:Clone()
		copy.Name = "Painting"
		copy.Size = px(STAGE.X, STAGE.Y)
		copy.Position = px(0, if top then 0 else -seam)
		copy.GroupTransparency = 0
		copy.Parent = half
		-- Paper teeth along the seam: squares on their corners, cut in half by the edge of the group.
		local rng = Random.new(if top then 11 else 23)
		local x = -10
		while x < STAGE.X + 20 do
			local size = rng:NextInteger(16, 34)
			make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = px(x, if top then seam else 0),
				Size = px(size, size),
				Rotation = 45 + rng:NextInteger(-12, 12),
				BackgroundColor3 = Colors.Parchment,
				BorderSizePixel = 0,
				ZIndex = 5,
			}, half)
			x += size * 0.9
		end
		table.insert(halves, half)
	end
	scene.throne.GroupTransparency = 1

	tween(
		halves[1],
		1.1,
		{ Position = px(-70, -seam - 80), Rotation = -6 },
		Enum.EasingStyle.Quart,
		Enum.EasingDirection.In
	)
	tween(
		halves[2],
		1.1,
		{ Position = px(60, STAGE.Y + 80), Rotation = 5 },
		Enum.EasingStyle.Quart,
		Enum.EasingDirection.In
	)
	later(run, 1.2, function()
		for _, half in halves do
			half:Destroy()
		end
	end)
end

local function crimsonSky(run: Run)
	local blaze = run.scene.crimsonBlaze
	blaze.BackgroundTransparency = 0.25
	tween(blaze, 1.8, { BackgroundTransparency = 0.8 })
	-- Ash falls through the red.
	local rng = Random.new(5)
	for _ = 1, if run.still then 6 else 18 do
		local x = rng:NextInteger(0, STAGE.X)
		local ash = disc(run.scene.crimson, x, rng:NextInteger(-80, 200), rng:NextInteger(3, 7), HALL_DARK, 0.2)
		ash.ZIndex = 3
		tween(ash, rng:NextNumber(2.4, 3.6), {
			Position = px(x - rng:NextInteger(30, 120), STAGE.Y + 40),
		}, Enum.EasingStyle.Linear)
	end
end

local function jadeLight(run: Run)
	local scene = run.scene
	tween(scene.rebirth, 0.9, { GroupTransparency = 0 })
	tween(scene.beam, 1.5, { Position = px(640, 520) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	tween(scene.orb, 1.6, { BackgroundTransparency = 0.1 })
	MurimVFX.PlayJadeMistDrift(scene.rebirth, JADE_LIGHT, if run.still then 8 else 22)
	later(run, 1, function()
		scene.crimson.GroupTransparency = 1
		scene.palace.GroupTransparency = 1
	end)
end

local function heartbeat(run: Run)
	local scene = run.scene
	run.heartbeats += 1
	local orb = scene.orb
	-- Each beat is a little stronger than the last.
	local swell = 44 + run.heartbeats * 6
	orb.Size = px(swell + 18, swell + 18)
	tween(orb, 0.5, { Size = px(swell, swell) }, Enum.EasingStyle.Quad)
	local ring = disc(scene.rebirth, 640, 500, 60, JADE_LIGHT, 1)
	ring.ZIndex = 3
	local rim: UIStroke = make("UIStroke", { Color = JADE_LIGHT, Thickness = 3, Transparency = 0.15 }, ring)
	local reach = 260 + run.heartbeats * 90
	tween(ring, 0.8, { Size = px(reach, reach) }, Enum.EasingStyle.Quint)
	tween(rim, 0.8, { Transparency = 1, Thickness = 1 })
	later(run, 0.9, function()
		ring:Destroy()
	end)
end

local function titleSlam(run: Run)
	local scene = run.scene
	scene.title.GroupTransparency = 0
	scene.rebirth.GroupTransparency = 1
	-- The title owns the screen: whatever line was still up goes first.
	clearSubtitle(run, 0)
	local swashSize = px(TITLE_SWASH.X, TITLE_SWASH.Y)
	if run.still then
		fadeText(scene.titleHanzi, 0.7, true)
		tween(scene.swash, 0.7, { Size = swashSize })
		return
	end
	scene.titleScale.Scale = TITLE_REST_SCALE * 3.2
	tween(scene.titleScale, 0.2, { Scale = TITLE_REST_SCALE }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	fadeText(scene.titleHanzi, 0.14, true)
	later(run, 0.2, function()
		-- Impact: the stroke wipes in under the glyphs, a gold flare and one ripple.
		tween(scene.swash, 0.28, { Size = swashSize }, Enum.EasingStyle.Quint)
		scene.flash.BackgroundColor3 = TITLE_GOLD_TOP
		scene.flash.BackgroundTransparency = 0.45
		tween(scene.flash, 0.5, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
		MurimVFX.PlayInkRipple(scene.titleHolder, Colors.Gold, 1.3)
		scene.titleScale.Scale = TITLE_REST_SCALE * 0.94
		tween(scene.titleScale, 0.35, { Scale = TITLE_REST_SCALE }, Enum.EasingStyle.Back)
	end)
end

local function titleLatin(run: Run)
	fadeText(run.scene.titleLatin, 0.6, true)
end

local function titleTagline(run: Run)
	local scene = run.scene
	tween(scene.titleRule, 0.6, { Size = px(620, 2) }, Enum.EasingStyle.Quint)
	fadeText(scene.titleTagline, 0.6, true)
end

-- The whole title card leaves before the handoff curtain, so nothing sits frozen under it.
local function titleOut(run: Run)
	local scene = run.scene
	local seconds = PrologueTimeline.TITLE_FADE
	for _, text in { scene.titleHanzi, scene.titleLatin, scene.titleTagline } do
		fadeText(text, seconds, false)
	end
	tween(scene.titleRule, seconds, { BackgroundTransparency = 1 })
	tween(scene.swash, seconds, { BackgroundTransparency = 1 })
end

local function embers(run: Run)
	local scene = run.scene
	local rng = Random.new(77)
	local waves = if run.still then 2 else 7
	local perWave = if run.still then 4 else 6
	for wave = 1, waves do
		later(run, (wave - 1) * 0.5, function()
			for _ = 1, perWave do
				local size = rng:NextInteger(3, 8)
				local x = rng:NextInteger(60, STAGE.X - 60)
				local ember =
					disc(scene.embers, x, STAGE.Y + 10, size, EMBER:Lerp(TITLE_GOLD_TOP, rng:NextNumber()), 0.1)
				local life = rng:NextNumber(2.2, 3.8)
				tween(ember, life, {
					Position = px(x + rng:NextInteger(-140, 140), rng:NextInteger(80, 420)),
					BackgroundTransparency = 1,
				}, Enum.EasingStyle.Sine)
				later(run, life + 0.1, function()
					ember:Destroy()
				end)
			end
		end)
	end
end

local EFFECTS: { [string]: (run: Run) -> () } = {
	palace = function(run)
		tween(run.scene.palace, 1.2, { GroupTransparency = 0 })
	end,
	lanterns = lightLanterns,
	throne = function(run)
		tween(run.scene.throne, 0.8, { GroupTransparency = 0 })
		later(run, 0.9, function()
			run.scene.palace.GroupTransparency = 1
		end)
	end,
	cup = shatterCup,
	flash = crimsonFlash,
	fall = slowFall,
	tear = tearPaper,
	crimsonSky = crimsonSky,
	jadeLight = jadeLight,
	heartbeat = heartbeat,
	titleSlam = titleSlam,
	titleLatin = titleLatin,
	titleTagline = titleTagline,
	titleOut = titleOut,
	embers = embers,
	handoff = function(run)
		tween(run.scene.curtain, 0.9, { BackgroundTransparency = 0 })
	end,
}

-- Scene layers each beat can show; the rest are switched off so only two canvases render at a time.
local BEAT_LAYERS: { [string]: { string } } = {
	ink = { "Palace" },
	betrayal = { "Palace", "ThroneRoom" },
	tear = { "ThroneRoom", "CrimsonSky" },
	rebirth = { "CrimsonSky", "Rebirth" },
	title = { "Rebirth", "TitleCard" },
	handoff = { "TitleCard" },
}

local function enterBeat(run: Run, beat: string)
	local scene = run.scene
	scene.gui:SetAttribute("Beat", beat)
	-- A new beat starts with a clean overlay: no line carries over from the one before.
	if scene.line.Text ~= "" or scene.speaker.Text ~= "" then
		clearSubtitle(run, 0.15)
	end
	local wanted = BEAT_LAYERS[beat]
	if not wanted then
		return
	end
	for _, canvas in { scene.palace, scene.throne, scene.crimson, scene.rebirth, scene.title } do
		canvas.Visible = table.find(wanted, canvas.Name) ~= nil
	end
end

local function runCue(run: Run, cue: PrologueTimeline.Cue, inkDrops: number): number
	if cue.kind == "subtitle" then
		showSubtitle(run, cue)
	elseif cue.kind == "sfx" then
		if cue.name then
			AudioConfig.cue(cue.name)
		end
	elseif cue.kind == "shake" then
		shake(run, cue.pixels or 6)
	elseif cue.name == "inkDrop" then
		inkDrops += 1
		inkDrop(run, inkDrops)
	else
		local effect = if cue.name then EFFECTS[cue.name] else nil
		if effect then
			effect(run)
		end
	end
	return inkDrops
end

function PrologueCinematic.isPlaying(): boolean
	return playing
end

type Session = {
	scene: Scene?,
	run: Run?,
	skip: SkipPlaque.Plaque?,
	stepper: RBXScriptConnection?,
}

-- Builds the film and yields until it ends. Everything it creates is recorded on `session` first, so
-- PrologueCinematic.play can take it all down again even when a line in here throws.
local function film(session: Session, playerGui: Instance): boolean
	local scene = build(playerGui)
	session.scene = scene
	local run: Run = {
		scene = scene,
		still = CombatVFX.isReducedMotion(),
		alive = true,
		subtitleToken = 0,
		heartbeats = 0,
	}
	session.run = run
	local machine = PrologueTimeline.new(run.still)
	local finished = false
	local inkDrops = 0

	-- The end of the film is read from the machine before any drawing, so an effect that throws can
	-- cost its own frame but never the "done" that lets go of the screen.
	local function handle(events: { PrologueTimeline.Event })
		finished = finished or machine.status == "done"
		for _, event in events do
			if event.kind == "cue" and event.cue then
				inkDrops = runCue(run, event.cue, inkDrops)
			elseif event.kind == "beat" and event.beat then
				enterBeat(run, event.beat)
			end
		end
	end

	local skip = SkipPlaque.create({
		name = PrologueCinematic.SKIP_GUI_NAME,
		displayOrder = PrologueCinematic.DISPLAY_ORDER + 1,
		onSkip = function()
			handle(PrologueTimeline.skip(machine))
		end,
	})
	session.skip = skip
	skip.setVisible(true)

	session.stepper = RunService.Heartbeat:Connect(function(dt: number)
		if not finished then
			handle(PrologueTimeline.step(machine, dt))
		end
	end)
	-- Second layer: whatever happens to the clock above, the film ends by MAX_SECONDS.
	local started = os.clock()
	while not finished and os.clock() - started < PrologueCinematic.MAX_SECONDS do
		task.wait()
	end
	return machine.skipped
end

-- Lifts the curtain on whatever the caller has put underneath, then removes the film.
local function lift(scene: Scene, covered: boolean)
	if not covered then
		-- A skip (or a fault) lands mid-scene: cover the film first.
		tween(scene.curtain, 0.25, { BackgroundTransparency = 0 })
		task.wait(0.25)
	end
	for _, child in scene.gui:GetChildren() do
		if child ~= scene.curtain then
			child:Destroy()
		end
	end
end

function PrologueCinematic.play(options: Options?): boolean
	if playing then
		return false
	end
	playing = true

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local session: Session = {}
	local ok, result = xpcall(film, debug.traceback, session, playerGui)
	if not ok then
		warn(`PrologueCinematic: the film stopped early and was cleared.\n{result}`)
	end
	local skipped = ok and result == true

	-- Cleanup runs however the film ended (played through, skipped, timed out or threw): stop every
	-- pending effect, hand the screen to the caller, and leave nothing of the film in PlayerGui.
	local scene, run = session.scene, session.run
	if run then
		run.alive = false
	end
	if session.stepper then
		session.stepper:Disconnect()
	end
	if session.skip then
		session.skip.destroy()
	end
	local lifted = false
	if scene then
		for _, connection in scene.connections do
			connection:Disconnect()
		end
		lifted = pcall(lift, scene, ok and not skipped)
	end
	if options and options.onHandoff then
		task.spawn(options.onHandoff)
	end
	if scene and lifted then
		tween(scene.curtain, 0.7, { BackgroundTransparency = 1 })
		task.delay(0.75, function()
			scene.gui:Destroy()
		end)
	end
	if not lifted then
		for _, name in { PrologueCinematic.GUI_NAME, PrologueCinematic.SKIP_GUI_NAME } do
			local stray = playerGui:FindFirstChild(name)
			if stray then
				stray:Destroy()
			end
		end
	end
	playing = false
	return skipped
end

return PrologueCinematic
