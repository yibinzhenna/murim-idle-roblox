--!strict

--[[
	Murim Codex: a bottom-right "Codex" seal button that unrolls a lacquered scroll gallery of every
	CharacterArt portrait, with a detail pane for live MurimVFX previews.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local CharacterArt = require(ReplicatedStorage.Shared.CharacterArt)
local MurimVFX = require(ReplicatedStorage.Shared.MurimVFX)

type CharacterProfile = CharacterArt.CharacterProfile

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local PANEL_SIZE = Vector2.new(980, 620)
local CELL_SIZE = UDim2.fromOffset(172, 252)
local GRID_PADDING = 14
local SOFT = TweenInfo.new(0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local OPEN = TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local CLOSE = TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.In)

local Colors = CharacterArt.Colors
local Fonts = CharacterArt.Fonts
local GOLD = Color3.fromRGB(190, 156, 92)
local PANE = Color3.fromRGB(24, 21, 22)
local BUTTON = Color3.fromRGB(34, 29, 29)
local BUTTON_HOVER = Color3.fromRGB(46, 39, 37)

local function addCorner(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function addStroke(parent: Instance, color: Color3, transparency: number, thickness: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Transparency = transparency
	stroke.Thickness = thickness or 1
	stroke.Parent = parent
	return stroke
end

local function newLabel(
	name: string,
	parent: Instance,
	position: UDim2,
	size: UDim2,
	text: string,
	font: Enum.Font,
	textSize: number,
	color: Color3
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = position
	label.Size = size
	label.Text = text
	label.Font = font
	label.TextSize = textSize
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

local function newButton(
	name: string,
	parent: Instance,
	position: UDim2,
	size: UDim2,
	text: string
): (TextButton, UIStroke)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = position
	button.Size = size
	button.BackgroundColor3 = BUTTON
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Text = text
	button.Font = Fonts.Body
	button.TextSize = 13
	button.TextColor3 = Colors.Parchment
	button.Parent = parent
	addCorner(button, 5)
	local stroke = addStroke(button, GOLD, 0.55)

	button.MouseEnter:Connect(function()
		TweenService:Create(button, SOFT, { BackgroundColor3 = BUTTON_HOVER }):Play()
		TweenService:Create(stroke, SOFT, { Transparency = 0.1 }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(button, SOFT, { BackgroundColor3 = BUTTON }):Play()
		TweenService:Create(stroke, SOFT, { Transparency = 0.55 }):Play()
	end)
	return button, stroke
end

local function addFadedRule(parent: Instance, position: UDim2, width: UDim)
	local rule = Instance.new("Frame")
	rule.Name = "Rule"
	rule.BorderSizePixel = 0
	rule.BackgroundColor3 = GOLD
	rule.Position = position
	rule.Size = UDim2.new(width, UDim.new(0, 1))
	rule.Parent = parent
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Parent = rule
end

-- Screen ----------------------------------------------------------------------------------------

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CharacterCodex"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 4

local codexButton = Instance.new("TextButton")
codexButton.Name = "CodexButton"
codexButton.AnchorPoint = Vector2.new(1, 1)
codexButton.Position = UDim2.new(1, -24, 1, -24)
codexButton.Size = UDim2.fromOffset(132, 44)
codexButton.BackgroundColor3 = Colors.Lacquer
codexButton.BorderSizePixel = 0
codexButton.AutoButtonColor = false
codexButton.Text = ""
codexButton.ZIndex = 2
codexButton.Parent = screenGui
addCorner(codexButton, 6)
local codexStroke = addStroke(codexButton, GOLD, 0.35, 1.25)

local codexSeal = CharacterArt.BuildSealStamp("典")
codexSeal.AnchorPoint = Vector2.new(0, 0.5)
codexSeal.Position = UDim2.new(0, 9, 0.5, 0)
codexSeal.Size = UDim2.fromOffset(28, 28)
codexSeal.Rotation = -3
codexSeal.Parent = codexButton

local codexLabel = newLabel(
	"Label",
	codexButton,
	UDim2.fromOffset(46, 0),
	UDim2.new(1, -54, 1, 0),
	"Codex",
	Fonts.Display,
	22,
	Colors.Parchment
)
codexLabel.TextXAlignment = Enum.TextXAlignment.Center

codexButton.MouseEnter:Connect(function()
	TweenService:Create(codexButton, SOFT, { BackgroundColor3 = Color3.fromRGB(40, 30, 28) }):Play()
	TweenService:Create(codexStroke, SOFT, { Transparency = 0 }):Play()
end)
codexButton.MouseLeave:Connect(function()
	TweenService:Create(codexButton, SOFT, { BackgroundColor3 = Colors.Lacquer }):Play()
	TweenService:Create(codexStroke, SOFT, { Transparency = 0.35 }):Play()
end)

local backdrop = Instance.new("TextButton")
backdrop.Name = "Backdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Color3.fromRGB(6, 5, 8)
backdrop.BackgroundTransparency = 1
backdrop.BorderSizePixel = 0
backdrop.AutoButtonColor = false
backdrop.Text = ""
backdrop.Visible = false
backdrop.ZIndex = 5
backdrop.Parent = screenGui

local panel = Instance.new("CanvasGroup")
panel.Name = "CodexScroll"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(PANEL_SIZE.X, PANEL_SIZE.Y)
panel.BackgroundColor3 = Colors.Lacquer
panel.BorderSizePixel = 0
panel.GroupTransparency = 1
panel.Visible = false
panel.ZIndex = 6
panel.Parent = screenGui
addCorner(panel, 8)

-- A UIGradient on a CanvasGroup tints the whole composite, so the lacquer wash lives on its own layer.
local lacquer = Instance.new("Frame")
lacquer.Name = "Lacquer"
lacquer.Size = UDim2.fromScale(1, 1)
lacquer.BackgroundColor3 = Color3.new(1, 1, 1)
lacquer.BorderSizePixel = 0
lacquer.ZIndex = 0
lacquer.Parent = panel
addCorner(lacquer, 8)

local lacquerGradient = Instance.new("UIGradient")
lacquerGradient.Rotation = 90
lacquerGradient.Color = ColorSequence.new(Color3.fromRGB(30, 26, 27), Color3.fromRGB(12, 11, 13))
lacquerGradient.Parent = lacquer

local panelScale = Instance.new("UIScale")
panelScale.Parent = panel

-- CanvasGroups clip their own stroke, so the gold scroll border is an inset frame.
local border = Instance.new("Frame")
border.Name = "ScrollBorder"
border.BackgroundTransparency = 1
border.Position = UDim2.fromOffset(6, 6)
border.Size = UDim2.new(1, -12, 1, -12)
border.Parent = panel
addCorner(border, 6)
addStroke(border, GOLD, 0.35, 1.25)

newLabel(
	"Title",
	panel,
	UDim2.fromOffset(28, 16),
	UDim2.fromOffset(200, 34),
	"武林典籍",
	Fonts.Display,
	30,
	Colors.Parchment
)
newLabel(
	"Subtitle",
	panel,
	UDim2.fromOffset(160, 24),
	UDim2.fromOffset(520, 22),
	"Murim Codex  ·  Six Legends of the Jianghu",
	Fonts.Display,
	17,
	Colors.ParchmentDim
)
addFadedRule(panel, UDim2.fromOffset(24, 60), UDim.new(1, -48))

local closeButton = newButton("Close", panel, UDim2.new(1, -60, 0, 16), UDim2.fromOffset(34, 34), "×")
closeButton.TextSize = 22

local grid = Instance.new("ScrollingFrame")
grid.Name = "Gallery"
grid.Position = UDim2.fromOffset(24, 76)
grid.Size = UDim2.fromOffset(556, 524)
grid.BackgroundTransparency = 1
grid.BorderSizePixel = 0
grid.ScrollBarThickness = 3
grid.ScrollBarImageColor3 = GOLD
grid.ScrollBarImageTransparency = 0.4
grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
grid.CanvasSize = UDim2.new()
grid.ScrollingDirection = Enum.ScrollingDirection.Y
grid.Parent = panel

local gridPadding = Instance.new("UIPadding")
gridPadding.PaddingTop = UDim.new(0, 8)
gridPadding.PaddingLeft = UDim.new(0, 4)
gridPadding.Parent = grid

local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = CELL_SIZE
gridLayout.CellPadding = UDim2.fromOffset(GRID_PADDING, GRID_PADDING)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = grid

-- Detail pane -----------------------------------------------------------------------------------

local detail = Instance.new("Frame")
detail.Name = "Detail"
detail.Position = UDim2.fromOffset(596, 76)
detail.Size = UDim2.fromOffset(360, 524)
detail.BackgroundColor3 = PANE
detail.BackgroundTransparency = 0.2
detail.BorderSizePixel = 0
detail.Parent = panel
addCorner(detail, 6)
addStroke(detail, GOLD, 0.7)

local stage = Instance.new("Frame")
stage.Name = "Stage"
stage.Position = UDim2.fromOffset(16, 16)
stage.Size = UDim2.fromOffset(328, 200)
stage.BorderSizePixel = 0
stage.ClipsDescendants = true
stage.Parent = detail
addCorner(stage, 5)
local stageStroke = addStroke(stage, GOLD, 0.5)
local stageGradient = Instance.new("UIGradient")
stageGradient.Rotation = 90
stageGradient.Parent = stage

local nameLabel = newLabel(
	"Name",
	detail,
	UDim2.fromOffset(16, 226),
	UDim2.fromOffset(328, 32),
	"",
	Fonts.Display,
	28,
	Colors.Parchment
)
local titleLabel = newLabel(
	"Title",
	detail,
	UDim2.fromOffset(16, 258),
	UDim2.fromOffset(328, 20),
	"",
	Fonts.Display,
	17,
	Colors.Parchment
)
local sectLabel = newLabel(
	"Sect",
	detail,
	UDim2.fromOffset(16, 286),
	UDim2.fromOffset(328, 18),
	"",
	Fonts.Body,
	13,
	Colors.ParchmentDim
)
local elementLabel = newLabel(
	"Element",
	detail,
	UDim2.fromOffset(16, 304),
	UDim2.fromOffset(328, 18),
	"",
	Fonts.Body,
	13,
	Colors.ParchmentDim
)
local weaponLabel = newLabel(
	"Weapon",
	detail,
	UDim2.fromOffset(16, 322),
	UDim2.fromOffset(328, 18),
	"",
	Fonts.Body,
	13,
	Colors.ParchmentDim
)
local rarityLabel =
	newLabel("Rarity", detail, UDim2.fromOffset(16, 340), UDim2.fromOffset(328, 18), "", Fonts.Body, 13, GOLD)

local bioLabel =
	newLabel("Bio", detail, UDim2.fromOffset(16, 366), UDim2.fromOffset(328, 66), "", Fonts.Body, 13, Colors.Parchment)
bioLabel.TextWrapped = true
bioLabel.TextYAlignment = Enum.TextYAlignment.Top
bioLabel.TextTransparency = 0.12

newLabel(
	"PaletteCaption",
	detail,
	UDim2.fromOffset(16, 438),
	UDim2.fromOffset(70, 22),
	"Palette",
	Fonts.Body,
	12,
	Colors.ParchmentDim
)
local swatches: { Frame } = {}
for i = 1, 4 do
	local swatch = Instance.new("Frame")
	swatch.Name = "Swatch" .. i
	swatch.Position = UDim2.fromOffset(78 + (i - 1) * 30, 438)
	swatch.Size = UDim2.fromOffset(22, 22)
	swatch.BorderSizePixel = 0
	swatch.Parent = detail
	addCorner(swatch, 4)
	addStroke(swatch, Colors.Parchment, 0.7)
	table.insert(swatches, swatch)
end

local rippleButton = newButton("InkRipple", detail, UDim2.fromOffset(16, 474), UDim2.fromOffset(104, 32), "Ink Ripple")
local mistButton = newButton("JadeMist", detail, UDim2.fromOffset(128, 474), UDim2.fromOffset(104, 32), "Jade Mist")
local sealButton = newButton("SealReveal", detail, UDim2.fromOffset(240, 474), UDim2.fromOffset(104, 32), "Seal Reveal")

-- Behaviour -------------------------------------------------------------------------------------

local selected: CharacterProfile = CharacterArt.Profiles[1]
local cardStrokes: { [string]: UIStroke } = {}

local function renderStage(profile: CharacterProfile)
	for _, child in stage:GetChildren() do
		if child.Name == "Art" then
			child:Destroy()
		end
	end
	local palette = profile.palette
	stage.BackgroundColor3 = Color3.new(1, 1, 1)
	stageGradient.Color = ColorSequence.new(palette.secondary:Lerp(palette.accent, 0.15), palette.inkTint)
	stageStroke.Color = CharacterArt.GetRarityStyle(profile.rarity).frame

	local art = Instance.new("Frame")
	art.Name = "Art"
	art.BackgroundTransparency = 1
	art.Size = UDim2.fromScale(1, 1)
	art.Parent = stage

	local sprite = CharacterArt.BuildSprite(profile.id, UDim2.fromScale(0.9, 0.9), UDim2.fromScale(0.5, 0.95))
	if sprite then
		sprite.Parent = art
	else
		local crest = CharacterArt.BuildCrest(profile)
		crest.Position = UDim2.fromScale(0.5, 0.5)
		crest.Size = UDim2.fromScale(0.82, 0.82)
		crest.Parent = art
	end

	local seal = CharacterArt.BuildSealStamp(profile.calligraphyMark)
	seal.AnchorPoint = Vector2.new(1, 0)
	seal.Position = UDim2.new(1, -14, 0, 14)
	seal.Size = UDim2.fromOffset(40, 40)
	seal.Rotation = -3
	seal.Parent = art
end

local function selectCharacter(profile: CharacterProfile, animate: boolean)
	selected = profile
	local rarity = CharacterArt.GetRarityStyle(profile.rarity)

	for id, stroke in cardStrokes do
		TweenService:Create(stroke, SOFT, { Transparency = if id == profile.id then 0.15 else 1 }):Play()
	end

	renderStage(profile)
	nameLabel.Text = profile.name
	titleLabel.Text = profile.title
	titleLabel.TextColor3 = profile.palette.accent
	sectLabel.Text = "Sect  ·  " .. profile.sect
	elementLabel.Text = "Element  ·  " .. profile.element
	weaponLabel.Text = "Weapon  ·  " .. profile.weaponSilhouette
	rarityLabel.Text = string.format("%s  %s", rarity.label, string.rep("★", rarity.stars))
	rarityLabel.TextColor3 = rarity.glow
	bioLabel.Text = profile.bio

	local palette = profile.palette
	local colors = { palette.primary, palette.secondary, palette.accent, palette.inkTint }
	for i, swatch in swatches do
		swatch.BackgroundColor3 = colors[i]
	end

	if animate then
		for _, label in { nameLabel, titleLabel, bioLabel } do
			local target = label.TextTransparency
			label.TextTransparency = 1
			TweenService:Create(label, TweenInfo.new(0.5, Enum.EasingStyle.Sine), { TextTransparency = target }):Play()
		end
		MurimVFX.PlayInkRipple(stage, palette.accent, 1.2)
	end
end

for index, profile in CharacterArt.Profiles do
	local card = CharacterArt.BuildPortraitCard(profile.id, CELL_SIZE)
	card.LayoutOrder = index
	card.Parent = grid

	local selectionStroke = Instance.new("UIStroke")
	selectionStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	selectionStroke.Color = profile.palette.accent
	selectionStroke.Thickness = 1
	selectionStroke.Transparency = 1
	selectionStroke.Parent = card
	cardStrokes[profile.id] = selectionStroke

	card.Activated:Connect(function()
		selectCharacter(profile, true)
	end)
end

rippleButton.Activated:Connect(function()
	MurimVFX.PlayInkRipple(stage, selected.palette.accent, 1.4)
end)
mistButton.Activated:Connect(function()
	MurimVFX.PlayJadeMistDrift(stage, selected.palette.accent, 16)
end)
sealButton.Activated:Connect(function()
	MurimVFX.PlaySealReveal(stage, selected.calligraphyMark, CharacterArt.GetRarityStyle(selected.rarity).glow)
end)

local function fitScale(): number
	local camera = Workspace.CurrentCamera
	if not camera then
		return 1
	end
	local viewport = camera.ViewportSize
	return math.min(1, (viewport.X * 0.94) / PANEL_SIZE.X, (viewport.Y * 0.88) / PANEL_SIZE.Y)
end

local isOpen = false
local transitionId = 0

local function setOpen(open: boolean)
	if isOpen == open then
		return
	end
	isOpen = open
	transitionId += 1
	local myTransition = transitionId
	local scale = fitScale()

	if open then
		backdrop.Visible = true
		panel.Visible = true
		panelScale.Scale = scale * 0.96
		TweenService:Create(backdrop, OPEN, { BackgroundTransparency = 0.45 }):Play()
		TweenService:Create(panel, OPEN, { GroupTransparency = 0 }):Play()
		TweenService:Create(panelScale, OPEN, { Scale = scale }):Play()
		MurimVFX.PlayJadeMistDrift(panel, GOLD, 10)
	else
		TweenService:Create(backdrop, CLOSE, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(panel, CLOSE, { GroupTransparency = 1 }):Play()
		TweenService:Create(panelScale, CLOSE, { Scale = scale * 0.97 }):Play()
		task.delay(CLOSE.Time, function()
			if transitionId == myTransition then
				backdrop.Visible = false
				panel.Visible = false
			end
		end)
	end
end

codexButton.Activated:Connect(function()
	setOpen(not isOpen)
end)
closeButton.Activated:Connect(function()
	setOpen(false)
end)
backdrop.Activated:Connect(function()
	setOpen(false)
end)

local function watchViewport()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			if isOpen then
				panelScale.Scale = fitScale()
			end
		end)
	end
end

watchViewport()
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchViewport)

selectCharacter(selected, false)
screenGui.Parent = playerGui
