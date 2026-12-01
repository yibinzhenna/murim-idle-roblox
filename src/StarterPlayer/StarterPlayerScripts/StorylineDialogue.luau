--!strict

-- Calm parchment dialogue overlay for Storyline scenes: optional boss VS card, typewriter lines
-- with uploaded hero sprites, click to advance and a Skip button.
-- StorylineDialogue.play(scene) yields until the scene ends and returns true if Skip was pressed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local UITheme = require(ReplicatedStorage.Shared.UITheme)
local HeroSpriteAssets = require(ReplicatedStorage.HeroSpriteAssets)
local StorylineConfig = require(ReplicatedStorage.Shared.StorylineConfig)

type Line = StorylineConfig.Line

export type Scene = {
	title: string?,
	subtitle: string?,
	versus: { ally: Line, enemy: Line }?,
	banner: string?,
	lines: { Line },
}

local C = {
	Parchment = UITheme.Colors.Parchment,
	ParchmentDeep = UITheme.Colors.ParchmentDeep,
	Lacquer = UITheme.Colors.LacquerLight,
	Gold = UITheme.Colors.Gold,
	GoldPale = UITheme.Colors.GoldPale,
	Ink = UITheme.Colors.Ink,
	InkSoft = UITheme.Colors.InkSoft,
	Seal = UITheme.Colors.Cinnabar,
	Cream = UITheme.Colors.Text,
}
local SERIF = UITheme.Faces.Serif
local SERIF_BOLD = UITheme.Faces.Title
local SANS_BOLD = UITheme.Faces.Button

local STAGE_SIZE = Vector2.new(960, 600)
local BOX_SIZE = Vector2.new(780, 160)
local BOX_BOTTOM = 24
local PORTRAIT = 170
local TYPE_SPEED = 38 -- graphemes per second
local VS_HOLD = 2.4
local SHADE_TRANSPARENCY = 0.45
local FADE = TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

type Refs = {
	gui: ScreenGui,
	shade: Frame,
	scale: UIScale,
	vs: CanvasGroup,
	vsAlly: Frame,
	vsEnemy: Frame,
	vsTitle: TextLabel,
	vsSubtitle: TextLabel,
	box: Frame,
	portrait: Frame,
	namePlate: Frame,
	nameLabel: TextLabel,
	body: TextLabel,
	hint: TextLabel,
	banner: TextLabel,
	skip: TextButton,
}

local StorylineDialogue = {}

local refs: Refs? = nil
local playing = false
local skipped = false
local typing = false
local typeToken = 0
local advance = Instance.new("BindableEvent")

local function new(className: string, props: { [string]: any }?, parent: Instance?): any
	local instance = Instance.new(className) :: any
	if props then
		for key, value in props do
			instance[key] = value
		end
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function corner(parent: Instance, radius: number?)
	new("UICorner", { CornerRadius = UDim.new(0, radius or 10) }, parent)
end

local function stroke(parent: Instance, color: Color3, thickness: number)
	new("UIStroke", { Color = color, Thickness = thickness, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
end

local function text(parent: Instance, props: { [string]: any }): TextLabel
	local label = new("TextLabel", {
		BackgroundTransparency = 1,
		TextWrapped = true,
		FontFace = SANS_BOLD,
		TextSize = 16,
		TextColor3 = C.Ink,
	}, parent)
	for key, value in props do
		(label :: any)[key] = value
	end
	return label
end

local function tween(instance: Instance, goal: { [string]: any })
	TweenService:Create(instance, FADE, goal):Play()
end

local function rescale(ui: Refs)
	local camera = Workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else STAGE_SIZE
	ui.scale.Scale = math.clamp(math.min(viewport.X / STAGE_SIZE.X, viewport.Y / STAGE_SIZE.Y), 0.5, 1.25)
end

local function finishTyping(ui: Refs)
	typeToken += 1
	typing = false
	ui.body.MaxVisibleGraphemes = -1
	ui.hint.Visible = true
end

local function typeText(ui: Refs, line: string)
	typeToken += 1
	local token = typeToken
	typing = true
	ui.body.Text = line
	ui.body.MaxVisibleGraphemes = 0
	ui.hint.Visible = false
	local total = utf8.len(line) or #line
	local start = os.clock()
	while token == typeToken do
		local shown = math.floor((os.clock() - start) * TYPE_SPEED)
		if shown >= total then
			finishTyping(ui)
			return
		end
		ui.body.MaxVisibleGraphemes = shown
		task.wait()
	end
end

local function waitForAdvance(timeout: number?)
	local fired = false
	local connection = advance.Event:Connect(function()
		fired = true
	end)
	local start = os.clock()
	while not fired and not skipped and (timeout == nil or os.clock() - start < timeout) do
		task.wait()
	end
	connection:Disconnect()
end

local function fillPortrait(holder: Frame, line: Line, faceLeft: boolean)
	holder:ClearAllChildren()
	local sprite = HeroSpriteAssets.CreateSpriteLabel(line.sprite or line.speaker, line.faction, {
		flipX = faceLeft,
		size = UDim2.fromScale(1, 1),
		parent = holder :: Instance,
	})
	if sprite then
		return
	end
	-- No sprite applies: a quiet lacquer seal with the speaker's initial.
	local seal = new("Frame", {
		Size = UDim2.fromScale(0.6, 0.6),
		Position = UDim2.fromScale(0.2, 0.3),
		BackgroundColor3 = C.Lacquer,
	}, holder)
	corner(seal, 999)
	stroke(seal, C.Gold, 2)
	text(seal, {
		Size = UDim2.fromScale(1, 1),
		Text = string.sub(line.speaker, 1, 1),
		FontFace = SERIF_BOLD,
		TextSize = 44,
		TextColor3 = C.GoldPale,
	})
end

local function build(): Refs
	local gui = new("ScreenGui", {
		Name = "StorylineDialogue",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		DisplayOrder = 18,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = false,
	})
	local shade = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.Ink,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, gui)
	local catcher: TextButton = new("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
	}, gui)
	local stage = new("Frame", {
		Size = UDim2.fromOffset(STAGE_SIZE.X, STAGE_SIZE.Y),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
	}, gui)
	local scale = new("UIScale", {}, stage)

	-- VS card: lacquer band, ally sprite left, boss sprite right, seal in the middle.
	local vs: CanvasGroup = new("CanvasGroup", {
		Size = UDim2.fromOffset(760, 330),
		Position = UDim2.fromOffset((STAGE_SIZE.X - 760) / 2, 90),
		BackgroundTransparency = 1,
		GroupTransparency = 1,
		Visible = false,
	}, stage)
	local band = new("Frame", {
		Size = UDim2.new(1, -8, 0, 150),
		Position = UDim2.fromOffset(4, 80),
		BackgroundColor3 = C.Lacquer,
	}, vs)
	corner(band, 6)
	stroke(band, C.Gold, 2)
	local vsAlly = new("Frame", {
		Size = UDim2.fromOffset(230, 230),
		Position = UDim2.fromOffset(40, 10),
		BackgroundTransparency = 1,
	}, vs)
	local vsEnemy = new("Frame", {
		Size = UDim2.fromOffset(230, 230),
		Position = UDim2.fromOffset(490, 10),
		BackgroundTransparency = 1,
	}, vs)
	local seal = new("Frame", {
		Size = UDim2.fromOffset(92, 92),
		Position = UDim2.fromOffset(334, 109),
		BackgroundColor3 = C.Seal,
	}, vs)
	corner(seal, 999)
	stroke(seal, C.Gold, 3)
	text(seal, {
		Size = UDim2.fromScale(1, 1),
		Text = "VS",
		FontFace = SERIF_BOLD,
		TextSize = 34,
		TextColor3 = C.Cream,
	})
	local vsTitle = text(vs, {
		Size = UDim2.new(1, 0, 0, 36),
		Position = UDim2.fromOffset(0, 246),
		FontFace = SERIF_BOLD,
		TextSize = 30,
		TextColor3 = C.Cream,
	})
	local vsSubtitle = text(vs, {
		Size = UDim2.new(1, 0, 0, 24),
		Position = UDim2.fromOffset(0, 286),
		FontFace = SERIF,
		TextSize = 20,
		TextColor3 = C.GoldPale,
	})

	-- Dialogue box: lacquer frame with a parchment page inside.
	local boxTop = STAGE_SIZE.Y - BOX_BOTTOM - BOX_SIZE.Y
	local boxLeft = (STAGE_SIZE.X - BOX_SIZE.X) / 2
	local portrait = new("Frame", {
		Size = UDim2.fromOffset(PORTRAIT, PORTRAIT),
		BackgroundTransparency = 1,
		Visible = false,
	}, stage)
	local box = new("Frame", {
		Size = UDim2.fromOffset(BOX_SIZE.X, BOX_SIZE.Y),
		Position = UDim2.fromOffset(boxLeft, boxTop),
		BackgroundColor3 = C.Lacquer,
		Visible = false,
	}, stage)
	corner(box, 6)
	stroke(box, C.Gold, 2)
	local page = new("Frame", {
		Size = UDim2.new(1, -12, 1, -12),
		Position = UDim2.fromOffset(6, 6),
		BackgroundColor3 = C.Parchment,
	}, box)
	corner(page, 6)
	stroke(page, C.Gold, 1)
	local body = text(page, {
		Size = UDim2.new(1, -56, 1, -54),
		Position = UDim2.fromOffset(28, 30),
		FontFace = SERIF,
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	local hint = text(page, {
		Size = UDim2.fromOffset(24, 20),
		Position = UDim2.new(1, -34, 1, -26),
		Text = "▼",
		TextSize = 15,
		TextColor3 = C.InkSoft,
		Visible = false,
	})
	local namePlate = new("Frame", {
		Size = UDim2.fromOffset(240, 34),
		BackgroundColor3 = C.Seal,
		ZIndex = 2,
	}, box)
	corner(namePlate, 6)
	stroke(namePlate, C.Gold, 1.5)
	local nameLabel = text(namePlate, {
		Size = UDim2.new(1, -16, 1, 0),
		Position = UDim2.fromOffset(8, 0),
		FontFace = SERIF_BOLD,
		TextSize = 18,
		TextColor3 = C.Cream,
		ZIndex = 2,
	})

	local banner = text(stage, {
		Size = UDim2.fromOffset(560, 40),
		Position = UDim2.fromOffset((STAGE_SIZE.X - 560) / 2, boxTop - PORTRAIT + 10),
		BackgroundTransparency = 0,
		BackgroundColor3 = C.Lacquer,
		FontFace = SERIF_BOLD,
		TextSize = 20,
		TextColor3 = C.GoldPale,
		Visible = false,
	})
	corner(banner, 6)
	stroke(banner, C.Gold, 1.5)

	local skip: TextButton = new("TextButton", {
		Size = UDim2.fromOffset(96, 34),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -24, 0, 24),
		BackgroundColor3 = C.Lacquer,
		Text = "Skip  »",
		FontFace = SANS_BOLD,
		TextSize = 15,
		TextColor3 = C.GoldPale,
		AutoButtonColor = true,
	}, gui)
	corner(skip, 6)
	stroke(skip, C.Gold, 1.5)

	local ui: Refs = {
		gui = gui,
		shade = shade,
		scale = scale,
		vs = vs,
		vsAlly = vsAlly,
		vsEnemy = vsEnemy,
		vsTitle = vsTitle,
		vsSubtitle = vsSubtitle,
		box = box,
		portrait = portrait,
		namePlate = namePlate,
		nameLabel = nameLabel,
		body = body,
		hint = hint,
		banner = banner,
		skip = skip,
	}

	catcher.Activated:Connect(function()
		if typing then
			finishTyping(ui)
		else
			advance:Fire()
		end
	end)
	skip.Activated:Connect(function()
		skipped = true
		if typing then
			finishTyping(ui)
		end
		advance:Fire()
	end)

	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			rescale(ui)
		end)
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return ui
end

local function showLine(ui: Refs, line: Line)
	local boxTop = STAGE_SIZE.Y - BOX_BOTTOM - BOX_SIZE.Y
	local boxLeft = (STAGE_SIZE.X - BOX_SIZE.X) / 2
	local narrator = line.side == "narrator"
	local onLeft = line.side == "ally"
	ui.portrait.Visible = not narrator
	ui.namePlate.Visible = not narrator
	ui.body.TextXAlignment = if narrator then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	ui.body.TextColor3 = if narrator then C.InkSoft else C.Ink
	if not narrator then
		fillPortrait(ui.portrait, line, not onLeft)
		ui.portrait.Position = if onLeft
			then UDim2.fromOffset(boxLeft + 12, boxTop - PORTRAIT + 18)
			else UDim2.fromOffset(boxLeft + BOX_SIZE.X - PORTRAIT - 12, boxTop - PORTRAIT + 18)
		ui.namePlate.Position = if onLeft
			then UDim2.fromOffset(PORTRAIT + 24, -17)
			else UDim2.new(1, -PORTRAIT - 264, 0, -17)
		ui.nameLabel.Text = line.speaker
		ui.nameLabel.TextXAlignment = if onLeft then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right
	end
	task.spawn(typeText, ui, line.text)
end

local function showVersus(ui: Refs, scene: Scene)
	local versus = scene.versus
	if not versus then
		return
	end
	fillPortrait(ui.vsAlly, versus.ally, false)
	fillPortrait(ui.vsEnemy, versus.enemy, true)
	ui.vsTitle.Text = scene.title or ""
	ui.vsSubtitle.Text = scene.subtitle or ""
	ui.vs.GroupTransparency = 1
	ui.vs.Visible = true
	tween(ui.vs, { GroupTransparency = 0 })
	waitForAdvance(VS_HOLD)
	tween(ui.vs, { GroupTransparency = 1 })
	task.wait(FADE.Time)
	ui.vs.Visible = false
end

function StorylineDialogue.isPlaying(): boolean
	return playing
end

function StorylineDialogue.play(scene: Scene): boolean
	while playing do
		task.wait()
	end
	playing = true
	skipped = false
	local ui = refs or build()
	refs = ui
	rescale(ui)
	ui.vs.Visible = false
	ui.box.Visible = false
	ui.portrait.Visible = false
	ui.banner.Visible = false
	ui.gui.Enabled = true
	tween(ui.shade, { BackgroundTransparency = SHADE_TRANSPARENCY })

	if not skipped then
		showVersus(ui, scene)
	end
	if scene.banner then
		ui.banner.Text = scene.banner
		ui.banner.Visible = true
	end
	for _, line in scene.lines do
		if skipped then
			break
		end
		ui.box.Visible = true
		showLine(ui, line)
		waitForAdvance()
	end

	typeToken += 1
	typing = false
	tween(ui.shade, { BackgroundTransparency = 1 })
	ui.vs.Visible = false
	ui.box.Visible = false
	ui.portrait.Visible = false
	ui.banner.Visible = false
	task.wait(FADE.Time)
	ui.gui.Enabled = false
	playing = false
	return skipped
end

return StorylineDialogue
