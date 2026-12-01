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
local InfoTip = require(ReplicatedStorage.Shared.InfoTip)
local MurimFrame = require(ReplicatedStorage.Shared.MurimFrame)
local PhoneSheet = require(ReplicatedStorage.Shared.PhoneSheet)
local Viewport = require(ReplicatedStorage.Shared.Viewport)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local PanelRouter = require(ReplicatedStorage.Shared.PanelRouter)

type CharacterProfile = CharacterArt.CharacterProfile

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local PANEL_SIZE = Vector2.new(980, 620)
local CELL_SIZE = UDim2.fromOffset(172, 252)
local GRID_PADDING = 14
local SOFT = TweenInfo.new(0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local OPEN = TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local CLOSE = TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.In)

local Colors = UITheme.Colors
local Faces = UITheme.Faces
local GOLD = Colors.GoldMuted
local PANE = Colors.Parchment
local BUTTON = Colors.LacquerLight
local BUTTON_HOVER = Colors.LacquerHover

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
	font: Font,
	textSize: number,
	color: Color3
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = position
	label.Size = size
	label.Text = text
	label.FontFace = font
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
	button.FontFace = Faces.Button
	button.TextSize = 15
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
screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 4

local codexButton = MurimFrame.dockButton(screenGui, playerGui, "Codex", "典", "Codex")

local backdrop = Instance.new("TextButton")
backdrop.Name = "Backdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Colors.Lacquer
backdrop.BackgroundTransparency = 1
backdrop.BorderSizePixel = 0
backdrop.AutoButtonColor = false
backdrop.Text = ""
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
panel.Active = true
panel.ZIndex = 6
panel.Parent = screenGui
addCorner(panel, 4)
MurimFrame.roller(panel, UDim2.new(), nil, 20)
MurimFrame.roller(panel, UDim2.fromScale(0, 1), Vector2.new(0, 1), 20)

-- A UIGradient on a CanvasGroup tints the whole composite, so the lacquer wash lives on its own layer.
local lacquer = Instance.new("Frame")
lacquer.Name = "Lacquer"
lacquer.Size = UDim2.fromScale(1, 1)
lacquer.BackgroundColor3 = Color3.new(1, 1, 1)
lacquer.BorderSizePixel = 0
lacquer.ZIndex = 0
lacquer.Parent = panel
addCorner(lacquer, 6)

local lacquerGradient = Instance.new("UIGradient")
lacquerGradient.Rotation = 90
lacquerGradient.Color = ColorSequence.new(Colors.LacquerLight, Colors.Lacquer)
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
	Faces.Display,
	30,
	Colors.Parchment
)
newLabel(
	"Subtitle",
	panel,
	UDim2.fromOffset(160, 24),
	UDim2.fromOffset(520, 22),
	"Murim Codex  ·  Six Legends of the Jianghu",
	Faces.Display,
	17,
	Colors.ParchmentDim
)
addFadedRule(panel, UDim2.fromOffset(24, 60), UDim.new(1, -48))

local closeButton = newButton("Close", panel, UDim2.new(1, -60, 0, 16), UDim2.fromOffset(34, 34), UITheme.Glyphs.Close)
closeButton.TextSize = 18
MurimFrame.closeSeal(closeButton)
InfoTip.attachBeside(closeButton, "Codex")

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
detail.BackgroundTransparency = 0
detail.BorderSizePixel = 0
detail.Parent = panel
addCorner(detail, 6)
addStroke(detail, GOLD, 0.1, 2)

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

local nameLabel =
	newLabel("Name", detail, UDim2.fromOffset(16, 226), UDim2.fromOffset(328, 32), "", Faces.Display, 28, Colors.Ink)
local titleLabel =
	newLabel("Title", detail, UDim2.fromOffset(16, 258), UDim2.fromOffset(328, 20), "", Faces.Display, 17, Colors.Ink)
local sectLabel =
	newLabel("Sect", detail, UDim2.fromOffset(16, 286), UDim2.fromOffset(328, 18), "", Faces.Body, 15, Colors.InkSoft)
local elementLabel = newLabel(
	"Element",
	detail,
	UDim2.fromOffset(16, 304),
	UDim2.fromOffset(328, 18),
	"",
	Faces.Body,
	15,
	Colors.InkSoft
)
local weaponLabel =
	newLabel("Weapon", detail, UDim2.fromOffset(16, 322), UDim2.fromOffset(328, 18), "", Faces.Body, 15, Colors.InkSoft)
local rarityLabel =
	newLabel("Rarity", detail, UDim2.fromOffset(16, 340), UDim2.fromOffset(328, 18), "", Faces.Body, 13, GOLD)

local bioLabel =
	newLabel("Bio", detail, UDim2.fromOffset(16, 366), UDim2.fromOffset(328, 66), "", Faces.Body, 15, Colors.Ink)
bioLabel.TextWrapped = true
bioLabel.TextYAlignment = Enum.TextYAlignment.Top
bioLabel.TextTransparency = 0.12

newLabel(
	"PaletteCaption",
	detail,
	UDim2.fromOffset(16, 438),
	UDim2.fromOffset(70, 22),
	"Palette",
	Faces.Body,
	15,
	Colors.InkSoft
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
	addStroke(swatch, Colors.Ink, 0.6)
	table.insert(swatches, swatch)
end

local rippleButton = newButton("InkRipple", detail, UDim2.fromOffset(16, 474), UDim2.fromOffset(104, 32), "Ink Ripple")
local mistButton = newButton("JadeMist", detail, UDim2.fromOffset(128, 474), UDim2.fromOffset(104, 32), "Jade Mist")
local sealButton = newButton("SealReveal", detail, UDim2.fromOffset(240, 474), UDim2.fromOffset(104, 32), "Seal Reveal")
-- Phone: touch-sized, still 8px apart, raised so they stay inside the detail card.
for index, effectButton in { rippleButton, mistButton, sealButton } do
	local x = 16 + (index - 1) * 112
	Viewport.adapt(
		effectButton,
		{ Size = UDim2.fromOffset(104, 32), Position = UDim2.fromOffset(x, 474) },
		{ Size = UDim2.fromOffset(104, Viewport.TOUCH_MIN), Position = UDim2.fromOffset(x, 466) }
	)
end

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
	titleLabel.TextColor3 = profile.palette.accent:Lerp(Colors.Ink, 0.5)
	sectLabel.Text = "Sect  ·  " .. profile.sect
	elementLabel.Text = "Element  ·  " .. profile.element
	weaponLabel.Text = "Weapon  ·  " .. profile.weaponSilhouette
	rarityLabel.Text = string.format("%s  %s", rarity.label, string.rep("★", rarity.stars))
	rarityLabel.TextColor3 = rarity.frame:Lerp(Colors.Ink, 0.35)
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
	if Viewport.isPhone() then
		return 1
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		return 1
	end
	local viewport = camera.ViewportSize
	return math.min(1, (viewport.X * 0.94) / PANEL_SIZE.X, (viewport.Y * 0.88) / PANEL_SIZE.Y)
end

-- On a phone the scroll narrows to the sheet (the gallery column gives up the width, the detail page keeps
-- its 360px) instead of shrinking; text stays at its design size and the sheet scrolls vertically.
PhoneSheet.attach({
	panel = panel,
	designSize = PANEL_SIZE,
	scale = panelScale,
	title = "Codex",
	hide = closeButton,
	measure = function(window: Vector2): Vector2
		local width = PANEL_SIZE.X
		if Viewport.isPhone() then
			width = math.clamp(window.X - Viewport.GAP_MIN * 2, 620, PANEL_SIZE.X)
		end
		panel.Size = UDim2.fromOffset(width, PANEL_SIZE.Y)
		grid.Size = UDim2.fromOffset(width - 424, 524)
		detail.Position = UDim2.fromOffset(width - 384, 76)
		return Vector2.new(width, PANEL_SIZE.Y)
	end,
	onClose = function()
		PanelRouter.close("Codex")
	end,
})

local isOpen = false

local function setOpen(open: boolean)
	if isOpen == open then
		return
	end
	isOpen = open
	local scale = fitScale()

	if open then
		panelScale.Scale = scale * 0.96
		TweenService:Create(backdrop, OPEN, { BackgroundTransparency = 0.45 }):Play()
		TweenService:Create(panel, OPEN, { GroupTransparency = 0 }):Play()
		TweenService:Create(panelScale, OPEN, { Scale = scale }):Play()
		MurimVFX.PlayJadeMistDrift(panel, GOLD, 10)
	else
		TweenService:Create(backdrop, CLOSE, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(panel, CLOSE, { GroupTransparency = 1 }):Play()
		TweenService:Create(panelScale, CLOSE, { Scale = scale * 0.97 }):Play()
	end
end

PanelRouter.register("Codex", {
	roots = { backdrop, panel },
	button = codexButton,
	close = { closeButton, backdrop },
	closeDelay = CLOSE.Time,
	onOpen = function()
		setOpen(true)
	end,
	onClose = function()
		setOpen(false)
	end,
})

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
