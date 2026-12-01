--!strict
--[[
	Heavenly Tribulation Ladder (天劫階梯): a hanging scroll that shows the whole cultivation path as a cliff
	of realm plaques climbing into storm clouds. Passed realms are crimson lacquer, the current one glows
	jade, the next one carries a live Qi bar, an ETA and code-drawn lightning, and the rest wait in mist.

	Data: every rung is an entry of Shared/Realms (display fields `hanzi` / `flavor` included); the rules are
	in Shared/RealmLadder. The client only reads the existing StateSync payload (realmIndex, qi) and measures
	Qi/sec from the Qi it sees arrive. The one thing it sends is the existing, argument-less
	RequestBreakthrough event, which the server validates on its own state.

	Opens when LocalPlayer.ActivePanel == "Ladder" (PanelRouter), from the 劫 dock plaque.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local CombatVFXConfig = require(ReplicatedStorage.CombatVFXConfig)
local InfoTip = require(ReplicatedStorage.Shared.InfoTip)
local MurimFrame = require(ReplicatedStorage.Shared.MurimFrame)
local PanelRouter = require(ReplicatedStorage.Shared.PanelRouter)
local PhoneSheet = require(ReplicatedStorage.Shared.PhoneSheet)
local RealmLadder = require(ReplicatedStorage.Shared.RealmLadder)
local Realms = require(ReplicatedStorage.Shared.Realms)
local RemotesModule = require(ReplicatedStorage.Shared.Remotes)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local Viewport = require(ReplicatedStorage.Shared.Viewport)

type TextTone = "base" | "accent" | "soft"

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Colors = UITheme.Colors
local Faces = UITheme.Faces
local TextSize = UITheme.TextSize
local rgb = Color3.fromRGB

local PANEL_NAME = "Ladder"
local TITLE_HANZI = "天劫階梯"
local TITLE = "Heavenly Tribulation Ladder"

-- Merriweather Bold for realm names (UITheme only carries the ExtraBold and SemiBold weights).
local NAME_FACE = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)

local STORM = rgb(30, 30, 44)
local STORM_CLOUD = rgb(58, 60, 78)
local SLATE = rgb(52, 50, 62)
local ROCK = rgb(64, 44, 36)
local MIST = rgb(206, 212, 222)
local BOLT = rgb(246, 240, 214)

-- Design size of the scroll on tablet / desktop; a phone sheet shows it full height and scrolls instead.
local PANEL_SIZE = Vector2.new(500, 640)
local BODY_INSET = 10
local HEADER_HEIGHT = 68
local LIST_TOP = 16 + HEADER_HEIGHT + 8
local LIST_BOTTOM = 12
local CLOUD_HEIGHT = 56
local RUNG_HEIGHT = 96
local RUNG_GAP = 10
local TRIAL_TOP = 94
local TRIAL_HEIGHT = 74
local NEXT_RUNG_HEIGHT = TRIAL_TOP + TRIAL_HEIGHT + 8
local RAIL_X = 32
local PLAQUE_X = 64
local PLAQUE_RIGHT = 14
-- Each rung is this much narrower than the one below it, so the cliff tapers toward the summit.
local TAPER = 8
local NODE_Y = 46
local MARKER_SIZE = 34
local BOLT_HEIGHT = 84

local LIGHTNING_EVERY = 3.5
local LIGHTNING_JITTER = 1.5
local CLIMB_SECONDS = 0.9
local FADE_SECONDS = 0.25
-- Longest the climb waits for the full-screen breakthrough cinematic to clear before it plays anyway.
local CINEMATIC_WAIT = 7

local realmCount = #Realms
local realmIndex = 1
local qi = 0
local qiPerSecond: number? = nil
local sampleQi: number? = nil
local sampleTime = 0
local synced = false
local isOpen = false
local openToken = 0
local panelWidth = PANEL_SIZE.X
local canvasHeight = 0
local rng = Random.new()

-- Small builders ------------------------------------------------------------------------------------------

local function frame(parent: Instance, name: string, color: Color3?, zIndex: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.Active = false
	if color then
		f.BackgroundColor3 = color
	else
		f.BackgroundTransparency = 1
	end
	f.ZIndex = zIndex or 1
	f.Parent = parent
	return f
end

local function corner(parent: Instance, radius: UDim)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius
	c.Parent = parent
end

local function vertical(parent: Instance, colors: ColorSequence): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = colors
	gradient.Parent = parent
	return gradient
end

-- Cream / gold text with an ink outline: everything here sits on lacquer, jade, slate or storm cloud.
local function label(parent: Instance, name: string, face: Font, size: number, tone: TextTone?): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.FontFace = face
	l.TextSize = size
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Text = ""
	l.ZIndex = 3
	l.Parent = parent
	MurimFrame.textOn(l, "dark", tone)
	return l
end

local function tween(instance: Instance, seconds: number, goals: { [string]: any }): Tween
	local t =
		TweenService:Create(instance, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), goals)
	t:Play()
	return t
end

local function reducedMotion(): boolean
	if player:GetAttribute(CombatVFXConfig.REDUCE_MOTION_ATTRIBUTE) == true then
		return true
	end
	local ok, enabled = pcall(function(): boolean
		return GuiService.ReducedMotionEnabled
	end)
	return ok and enabled == true
end

-- Root ------------------------------------------------------------------------------------------------------

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "RealmLadderUI"
screenGui.ResetOnSpawn = false
screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 6

local toggle = MurimFrame.dockButton(screenGui, playerGui, "Ladder", "劫", "Ladder")

local shade = PanelRouter.backdrop(screenGui)
PanelRouter.hide(shade)

local scroll = frame(shade, "LadderScroll", nil, 1)
scroll.AnchorPoint = Vector2.new(0.5, 0.5)
scroll.Position = UDim2.fromScale(0.5, 0.5)
scroll.Size = UDim2.fromOffset(PANEL_SIZE.X, PANEL_SIZE.Y)
scroll.Active = true
local scrollScale = Instance.new("UIScale")
scrollScale.Parent = scroll

-- Night sky over the cliff: storm indigo at the summit, warm lacquer at the foot.
local body = frame(scroll, "Body", Color3.new(1, 1, 1), 1)
body.Position = UDim2.fromOffset(BODY_INSET, MurimFrame.ROLLER_HEIGHT / 2)
body.Size = UDim2.new(1, -BODY_INSET * 2, 1, -MurimFrame.ROLLER_HEIGHT)
body.ClipsDescendants = true
body.Active = true
vertical(
	body,
	ColorSequence.new({
		ColorSequenceKeypoint.new(0, STORM),
		ColorSequenceKeypoint.new(0.55, rgb(44, 30, 34)),
		ColorSequenceKeypoint.new(1, Colors.Lacquer),
	})
)
do
	local rim = Instance.new("UIStroke")
	rim.Color = MurimFrame.BRASS_DARK
	rim.Thickness = 2
	rim.Parent = body
end

-- Rosewood rollers with brass end-caps, top and bottom.
MurimFrame.roller(scroll, UDim2.new(), nil, 4)
MurimFrame.roller(scroll, UDim2.fromScale(0, 1), Vector2.new(0, 1), 4)

-- Header: crimson-lacquer signboard (MurimFrame.plaque carries the UIGradient sheen and the brass rim).
local header = frame(body, "Header", nil, 3)
header.Position = UDim2.fromOffset(12, 16)
header.Size = UDim2.new(1, -24, 0, HEADER_HEIGHT)
MurimFrame.plaque(header)

local headerHanzi = Instance.new("TextLabel")
headerHanzi.Name = "TitleHanzi"
headerHanzi.BackgroundTransparency = 1
headerHanzi.Position = UDim2.fromOffset(0, 4)
headerHanzi.Size = UDim2.new(1, 0, 0, 36)
headerHanzi.Text = TITLE_HANZI
headerHanzi.ZIndex = 4
headerHanzi.Parent = header
UITheme.applyHanzi(headerHanzi, TextSize.ModalTitle)

local headerTitle = Instance.new("TextLabel")
headerTitle.Name = "Title"
headerTitle.BackgroundTransparency = 1
headerTitle.Position = UDim2.fromOffset(0, 40)
headerTitle.Size = UDim2.new(1, 0, 0, 22)
headerTitle.Text = TITLE
headerTitle.ZIndex = 4
headerTitle.Parent = header
MurimFrame.title(headerTitle, TextSize.Button)

local closeButton = Instance.new("TextButton")
closeButton.Name = "Close"
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -8, 0, 8)
closeButton.Size = UDim2.fromOffset(32, 32)
closeButton.TextSize = TextSize.Button
closeButton.ZIndex = 5
closeButton.Parent = header
MurimFrame.closeSeal(closeButton)
InfoTip.attachBeside(closeButton, "Ladder")

-- The cliff ---------------------------------------------------------------------------------------------------

local list = Instance.new("ScrollingFrame")
list.Name = "Rungs"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(0, LIST_TOP)
list.Size = UDim2.new(1, 0, 1, -LIST_TOP - LIST_BOTTOM)
list.ScrollBarThickness = 6
list.ScrollBarImageColor3 = MurimFrame.BRASS_DARK
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.ZIndex = 2
list.Parent = body

-- Rock face behind the path, and the path itself.
local cliff = frame(list, "Cliff", Color3.new(1, 1, 1), 1)
cliff.Position = UDim2.fromOffset(8, CLOUD_HEIGHT / 2)
vertical(cliff, ColorSequence.new(SLATE, ROCK)).Transparency = NumberSequence.new(0.55, 0.15)
corner(cliff, UDim.new(0, 10))
local rail = frame(list, "Rail", Colors.GoldMuted, 2)
rail.AnchorPoint = Vector2.new(0.5, 0)
rail.Position = UDim2.fromOffset(RAIL_X, CLOUD_HEIGHT)
rail.BackgroundTransparency = 0.35

-- Storm clouds over the summit: soft slate discs, drifting a little while the scroll is open.
local clouds: { Frame } = {}
for index, spec in
	{
		{ 0.08, 10, 150, 40 },
		{ 0.34, 2, 190, 46 },
		{ 0.66, 8, 170, 42 },
		{ 0.9, 0, 150, 38 },
		{ 0.5, 24, 240, 30 },
	}
do
	local cloud = frame(list, `Cloud{index}`, STORM_CLOUD, 4)
	cloud.AnchorPoint = Vector2.new(0.5, 0)
	cloud.Position = UDim2.new(spec[1], 0, 0, spec[2])
	cloud.Size = UDim2.fromOffset(spec[3], spec[4])
	cloud.BackgroundTransparency = 0.25
	corner(cloud, UDim.new(0.5, 0))
	vertical(cloud, ColorSequence.new(rgb(255, 255, 255), rgb(150, 150, 170)))
	table.insert(clouds, cloud)
end

type RungView = {
	root: Frame,
	plaque: Frame,
	rim: UIStroke?,
	mist: Frame,
	status: TextLabel,
	name: TextLabel,
	flavor: TextLabel,
	threshold: TextLabel,
	y: number,
}

local rungViews: { RungView } = {}

local function plaqueWidth(index: number): number
	return panelWidth - BODY_INSET * 2 - PLAQUE_X - PLAQUE_RIGHT - (index - 1) * TAPER
end

for index, realm in Realms do
	local root = frame(list, `Rung_{realm.id}`, nil, 3)
	root:SetAttribute("RealmIndex", index)

	-- Ledge knot where this rung meets the path.
	local node = frame(root, "Node", MurimFrame.BRASS, 3)
	node.AnchorPoint = Vector2.new(0.5, 0.5)
	node.Position = UDim2.fromOffset(RAIL_X, NODE_Y)
	node.Size = UDim2.fromOffset(12, 12)
	corner(node, UDim.new(0.5, 0))
	local tie = frame(root, "Tie", Colors.GoldMuted, 2)
	tie.AnchorPoint = Vector2.new(0, 0.5)
	tie.Position = UDim2.fromOffset(RAIL_X, NODE_Y)
	tie.Size = UDim2.fromOffset(PLAQUE_X - RAIL_X, 2)
	tie.BackgroundTransparency = 0.35

	local plaque = frame(root, "Plaque", nil, 2)
	plaque.Position = UDim2.fromOffset(PLAQUE_X, 0)
	MurimFrame.plaque(plaque)
	local rim = plaque:FindFirstChild("PlaqueRim")

	local hanzi = Instance.new("TextLabel")
	hanzi.Name = "Hanzi"
	hanzi.BackgroundTransparency = 1
	hanzi.Position = UDim2.fromOffset(14, 8)
	hanzi.Size = UDim2.new(1, -150, 0, 36)
	hanzi.TextXAlignment = Enum.TextXAlignment.Left
	hanzi.Text = realm.hanzi
	hanzi.ZIndex = 3
	hanzi.Parent = plaque
	UITheme.applyHanzi(hanzi, TextSize.ModalTitle)

	local threshold = label(plaque, "Threshold", Faces.Numbers, TextSize.Heading, "accent")
	threshold.AnchorPoint = Vector2.new(1, 0)
	threshold.Position = UDim2.new(1, -14, 0, 8)
	threshold.Size = UDim2.fromOffset(130, 36)
	threshold.TextXAlignment = Enum.TextXAlignment.Right
	threshold.Text = `{RealmLadder.formatQi(realm.qiRequired)} Qi`

	local name = label(plaque, "RealmName", NAME_FACE, TextSize.Body)
	name.Position = UDim2.fromOffset(14, 46)
	name.Size = UDim2.new(1, -150, 0, 22)
	name.Text = realm.name

	local status = label(plaque, "Status", Faces.Button, TextSize.Small, "accent")
	status.AnchorPoint = Vector2.new(1, 0)
	status.Position = UDim2.new(1, -14, 0, 46)
	status.Size = UDim2.fromOffset(120, 22)
	status.TextXAlignment = Enum.TextXAlignment.Right

	local flavor = label(plaque, "Flavor", Faces.Body, TextSize.Caption, "soft")
	flavor.Position = UDim2.fromOffset(14, 70)
	flavor.Size = UDim2.new(1, -28, 0, 20)
	flavor.Text = realm.flavor

	-- Mist over a locked plaque: under the text, so the hanzi stays legible.
	local mist = frame(plaque, "Mist", MIST, 2)
	mist.Size = UDim2.fromScale(1, 1)
	mist.BackgroundTransparency = 0.55
	corner(mist, UDim.new(0, MurimFrame.BUTTON_RADIUS))
	local veil = Instance.new("UIGradient")
	veil.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.9),
		NumberSequenceKeypoint.new(0.45, 0.2),
		NumberSequenceKeypoint.new(1, 0.75),
	})
	veil.Parent = mist

	rungViews[index] = {
		root = root,
		plaque = plaque,
		rim = if rim and rim:IsA("UIStroke") then rim else nil,
		mist = mist,
		status = status,
		name = name,
		flavor = flavor,
		threshold = threshold,
		y = 0,
	}
end

-- Jade glow behind the current plaque (one frame, moved to whichever rung is current).
local glow = frame(list, "JadeGlow", Colors.JadePale, 1)
glow.Position = UDim2.fromOffset(PLAQUE_X - 5, -5)
glow.BackgroundTransparency = 0.5
corner(glow, UDim.new(0, MurimFrame.BUTTON_RADIUS + 4))

-- The next breakthrough: Qi bar, ETA, Qi/sec and the breakthrough button (one frame, moved to the next rung).
local trial = frame(list, "Trial", nil, 3)
trial.Position = UDim2.fromOffset(14, TRIAL_TOP)
trial.Size = UDim2.new(1, -28, 0, TRIAL_HEIGHT)

local bar = frame(trial, "QiBar", STORM, 3)
bar.Size = UDim2.new(1, 0, 0, 24)
corner(bar, UDim.new(0, 4))
do
	local edge = Instance.new("UIStroke")
	edge.Color = MurimFrame.BRASS_DARK
	edge.Thickness = 1.5
	edge.Parent = bar
end
local barFill = frame(bar, "Fill", Color3.new(1, 1, 1), 3)
barFill.Size = UDim2.fromScale(0, 1)
corner(barFill, UDim.new(0, 4))
do
	local fillColor = Instance.new("UIGradient")
	fillColor.Color = ColorSequence.new(Colors.Jade, Colors.GoldMuted)
	fillColor.Parent = barFill
end
local barText = label(bar, "QiText", Faces.Numbers, TextSize.Caption)
barText.Size = UDim2.fromScale(1, 1)
barText.TextXAlignment = Enum.TextXAlignment.Center
barText.ZIndex = 4

local etaLabel = label(trial, "Eta", Faces.Numbers, TextSize.Button, "accent")
etaLabel.Position = UDim2.fromOffset(0, 30)
etaLabel.Size = UDim2.new(1, -158, 0, 22)
local rateLabel = label(trial, "Rate", Faces.Body, TextSize.Caption, "soft")
rateLabel.Position = UDim2.fromOffset(0, 52)
rateLabel.Size = UDim2.new(1, -158, 0, 20)

local breakButton = Instance.new("TextButton")
breakButton.Name = "Breakthrough"
breakButton.AnchorPoint = Vector2.new(1, 0)
breakButton.Position = UDim2.new(1, 0, 0, 30)
breakButton.Size = UDim2.fromOffset(150, Viewport.TOUCH_MIN)
breakButton.FontFace = Faces.Button
breakButton.TextSize = TextSize.Button
breakButton.TextColor3 = Colors.GoldPale
breakButton.ZIndex = 4
breakButton.Parent = trial
MurimFrame.button(breakButton, { color = SLATE, textStroke = true })

-- Lightning is drawn here, above the next plaque.
local boltLayer = frame(list, "Lightning", nil, 6)

-- The climber: a jade lozenge on the path beside the current rung.
local marker = Instance.new("CanvasGroup")
marker.Name = "Climber"
marker.BackgroundTransparency = 1
marker.BorderSizePixel = 0
marker.AnchorPoint = Vector2.new(0.5, 0.5)
marker.Size = UDim2.fromOffset(MARKER_SIZE, MARKER_SIZE)
marker.ZIndex = 5
marker.Parent = list
do
	local gem = frame(marker, "Gem", Colors.Jade, 1)
	gem.AnchorPoint = Vector2.new(0.5, 0.5)
	gem.Position = UDim2.fromScale(0.5, 0.5)
	gem.Size = UDim2.fromOffset(20, 20)
	gem.Rotation = 45
	corner(gem, UDim.new(0, 3))
	local edge = Instance.new("UIStroke")
	edge.Color = Colors.GoldPale
	edge.Thickness = 2
	edge.Parent = gem
	local light = frame(marker, "Light", Colors.GoldPale, 2)
	light.AnchorPoint = Vector2.new(0.5, 0.5)
	light.Position = UDim2.fromScale(0.5, 0.5)
	light.Size = UDim2.fromOffset(6, 6)
	corner(light, UDim.new(0.5, 0))
end

-- Thunder flash over the whole scroll when the climber reaches a new rung.
local flash = frame(body, "ThunderFlash", BOLT, 8)
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundTransparency = 1

-- Layout ------------------------------------------------------------------------------------------------------

local function markerY(index: number): number
	local view = rungViews[index]
	return if view then view.y + NODE_Y else NODE_Y
end

-- Stacks the rungs, summit first, and returns the height of the whole cliff.
local function layoutRungs(): number
	local y = CLOUD_HEIGHT
	for index = realmCount, 1, -1 do
		local view = rungViews[index]
		local height = if RealmLadder.stateOf(index, realmIndex) == "next" then NEXT_RUNG_HEIGHT else RUNG_HEIGHT
		view.y = y
		view.root.Position = UDim2.fromOffset(0, y)
		view.root.Size = UDim2.new(1, 0, 0, height)
		view.plaque.Size = UDim2.fromOffset(plaqueWidth(index), height)
		y += height + RUNG_GAP
	end
	canvasHeight = y
	list.CanvasSize = UDim2.fromOffset(0, canvasHeight)
	cliff.Size = UDim2.fromOffset(48, canvasHeight - CLOUD_HEIGHT / 2 - RUNG_GAP)
	rail.Size = UDim2.fromOffset(4, canvasHeight - CLOUD_HEIGHT - RUNG_GAP)
	return canvasHeight
end

local function fitScale(): number
	if Viewport.isPhone() then
		return 1
	end
	local viewport = Viewport.safeSize()
	return math.min(1, (viewport.Y - 32) / PANEL_SIZE.Y, (viewport.X - 32) / PANEL_SIZE.X)
end

-- Sizes the scroll: a fixed window with its own scrolling list on tablet / desktop; on a phone the whole
-- cliff at full height, scrolled by the phone sheet. Returns the size the scroll now has.
local function measure(room: Vector2): Vector2
	local phone = Viewport.isPhone()
	panelWidth = if phone then math.min(PANEL_SIZE.X, math.floor(room.X)) else PANEL_SIZE.X
	local tall = layoutRungs()
	local height = if phone then MurimFrame.ROLLER_HEIGHT + LIST_TOP + tall + LIST_BOTTOM else PANEL_SIZE.Y
	scroll.Size = UDim2.fromOffset(panelWidth, height)
	list.ScrollingEnabled = not phone
	list.ScrollBarThickness = if phone then 0 else 6
	return Vector2.new(panelWidth, height)
end

-- The frame that scrolls the cliff (the phone sheet's on a phone) and how far down it the cliff starts.
local function scroller(): (ScrollingFrame, number)
	local host = scroll:FindFirstAncestorWhichIsA("ScrollingFrame")
	if host then
		return host, PhoneSheet.MARGIN + MurimFrame.ROLLER_HEIGHT / 2 + LIST_TOP
	end
	return list, 0
end

local function scrollToRung(index: number, animate: boolean)
	local target, offset = scroller()
	local view = rungViews[index]
	if not view then
		return
	end
	local window = target.AbsoluteSize.Y
	local middle = offset + view.y + RUNG_HEIGHT / 2
	local limit = math.max(0, target.CanvasSize.Y.Offset - window)
	local goal = Vector2.new(0, math.clamp(middle - window / 2, 0, limit))
	if animate then
		tween(target, CLIMB_SECONDS, { CanvasPosition = goal })
	else
		target.CanvasPosition = goal
	end
end

-- Rendering ---------------------------------------------------------------------------------------------------

local STATUS: { [string]: string } = {
	passed = "Ascended",
	current = "You are here",
	next = "Next breakthrough",
	locked = "Sealed in mist",
}

local function nextRealm(): Realms.Realm?
	return Realms[realmIndex + 1]
end

local function renderTrial()
	local target = nextRealm()
	if not target then
		return
	end
	local ready = qi >= target.qiRequired
	barFill.Size = UDim2.fromScale(RealmLadder.progress(qi, target.qiRequired), 1)
	barText.Text = `{RealmLadder.formatQi(qi)} / {RealmLadder.formatQi(target.qiRequired)} Qi`
	etaLabel.Text = RealmLadder.formatEta(qi, target.qiRequired, qiPerSecond)
	rateLabel.Text = if qiPerSecond then string.format("at +%.1f Qi/sec", qiPerSecond) else "Reading the heavens…"
	breakButton.Text = if ready then "Break Through" else "Gathering Qi"
	MurimFrame.button(breakButton, { color = if ready then Colors.Cinnabar else SLATE, textStroke = true })
	breakButton:SetAttribute("Ready", ready)
end

local function render()
	for _, rung in RealmLadder.rungs(realmCount, realmIndex) do
		local view = rungViews[rung.index]
		local state = rung.state
		view.root:SetAttribute("RungState", state)
		view.status.Text = STATUS[state]
		view.mist.Visible = state == "locked"

		local color, rimColor = Colors.Cinnabar, MurimFrame.BRASS
		if state == "current" then
			color, rimColor = Colors.JadeDark, Colors.JadePale
		elseif state == "next" then
			color = Colors.LacquerHover
		elseif state == "locked" then
			color, rimColor = SLATE, MurimFrame.BRASS_DARK
		end
		MurimFrame.plaque(view.plaque, color)
		if view.rim then
			view.rim.Color = rimColor
		end
		-- Locked rungs are dimmed, but only their captions: the hanzi keeps its full cream.
		local dim = state == "locked"
		MurimFrame.textOn(view.name, "dark", if dim then "soft" else nil)
		MurimFrame.textOn(view.threshold, "dark", if dim then "soft" else "accent")
		MurimFrame.textOn(view.status, "dark", if dim then "soft" else "accent")

		if state == "current" then
			glow.Parent = view.root
			glow.Size = UDim2.fromOffset(plaqueWidth(rung.index) + 10, RUNG_HEIGHT + 10)
		elseif state == "next" then
			trial.Parent = view.plaque
		end
	end
	local hasNext = nextRealm() ~= nil
	trial.Visible = hasNext
	boltLayer.Visible = hasNext
	if hasNext then
		local view = rungViews[realmIndex + 1]
		boltLayer.Position = UDim2.fromOffset(PLAQUE_X, view.y - BOLT_HEIGHT)
		boltLayer.Size = UDim2.fromOffset(plaqueWidth(realmIndex + 1), BOLT_HEIGHT)
	end
	marker:SetAttribute("Rung", realmIndex)
	renderTrial()
end

local sheet: PhoneSheet.Sheet? = nil

-- Re-stacks the cliff after the realm changes (the taller "next" rung moves up one).
local function relayout()
	local before = canvasHeight
	measure(PhoneSheet.room())
	render()
	if sheet and sheet.hosted() and canvasHeight ~= before then
		sheet.refresh()
	end
end

-- Lightning ---------------------------------------------------------------------------------------------------

local function segment(from: Vector2, to: Vector2, thickness: number, transparency: number): Frame
	local delta = to - from
	local piece = frame(boltLayer, "Bolt", BOLT, 6)
	piece.AnchorPoint = Vector2.new(0.5, 0.5)
	piece.Position = UDim2.fromOffset((from.X + to.X) / 2, (from.Y + to.Y) / 2)
	piece.Size = UDim2.fromOffset(delta.Magnitude + thickness / 2, thickness)
	piece.Rotation = math.deg(math.atan2(delta.Y, delta.X))
	piece.BackgroundTransparency = transparency
	corner(piece, UDim.new(0.5, 0))
	return piece
end

-- One forked bolt from the clouds down to the top edge of the next plaque, gone within a second.
local function strike()
	if not boltLayer.Visible then
		return
	end
	boltLayer:ClearAllChildren()
	local still = reducedMotion()
	local width = boltLayer.Size.X.Offset
	local x = rng:NextNumber(width * 0.25, width * 0.75)
	local points = { Vector2.new(x + rng:NextNumber(-30, 30), 0) }
	local steps = 5
	for step = 1, steps do
		local sway = if step == steps then 0 else rng:NextNumber(-22, 22)
		table.insert(points, Vector2.new(x + sway, BOLT_HEIGHT * step / steps))
	end
	local pieces: { Frame } = {}
	local core = if still then 0.5 else 0.05
	for index = 1, steps do
		table.insert(pieces, segment(points[index], points[index + 1], 8, 0.8))
		table.insert(pieces, segment(points[index], points[index + 1], 3, core))
	end
	local fork = points[3]
	local side = if rng:NextInteger(0, 1) == 0 then -1 else 1
	local tip = fork + Vector2.new(side * rng:NextNumber(24, 40), 22)
	table.insert(pieces, segment(fork, tip, 2, core + 0.2))

	local fade = if still then 0.9 else 0.45
	for _, piece in pieces do
		tween(piece, fade, { BackgroundTransparency = 1 })
	end
	local view = rungViews[realmIndex + 1]
	local rim = if view then view.rim else nil
	if rim and not still then
		rim.Color = BOLT
		tween(rim, fade, { Color = MurimFrame.BRASS })
	end
	task.delay(fade + 0.05, function()
		for _, piece in pieces do
			piece:Destroy()
		end
	end)
end

-- Opening, closing and the climb -----------------------------------------------------------------------------

local glowTween: Tween? = nil
local cloudTweens: { Tween } = {}

local function stopLoops()
	if glowTween then
		glowTween:Cancel()
		glowTween = nil
	end
	for _, cloudTween in cloudTweens do
		cloudTween:Cancel()
	end
	table.clear(cloudTweens)
	boltLayer:ClearAllChildren()
end

local function startLoops(token: number)
	stopLoops()
	glow.BackgroundTransparency = 0.5
	if not reducedMotion() then
		local pulse = TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		local started = TweenService:Create(glow, pulse, { BackgroundTransparency = 0.85 })
		started:Play()
		glowTween = started
		for index, cloud in clouds do
			local drift = TweenInfo.new(6 + index, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			local goal = cloud.Position + UDim2.fromOffset(if index % 2 == 0 then 14 else -14, 0)
			local cloudTween = TweenService:Create(cloud, drift, { Position = goal })
			cloudTween:Play()
			table.insert(cloudTweens, cloudTween)
		end
	end
	task.spawn(function()
		task.wait(0.8)
		while isOpen and openToken == token do
			strike()
			task.wait(LIGHTNING_EVERY + rng:NextNumber(0, LIGHTNING_JITTER))
		end
	end)
end

local function placeMarker(index: number)
	marker.Position = UDim2.fromOffset(RAIL_X, markerY(index))
	marker.GroupTransparency = 0
end

local function setOpen(open: boolean)
	isOpen = open
	openToken += 1
	if not open then
		stopLoops()
		return
	end
	scrollScale.Scale = fitScale()
	relayout()
	placeMarker(realmIndex)
	startLoops(openToken)
	-- After the phone sheet has laid itself out.
	task.defer(scrollToRung, realmIndex, false)
end

-- The breakthrough cinematic covers the screen for a few seconds on the same sync; the climb waits for it.
local function waitForCinematic()
	local deadline = os.clock() + CINEMATIC_WAIT
	task.wait(0.1)
	while os.clock() < deadline do
		local fx = playerGui:FindFirstChild("BreakthroughFX")
		-- BreakthroughCinematic: its ScreenGui is enabled only while it plays.
		local cinematic = playerGui:FindFirstChild("BreakthroughCinematic")
		local playing = cinematic ~= nil and cinematic:IsA("ScreenGui") and cinematic.Enabled
		if not playing and not (fx and fx:FindFirstChild("Moment")) then
			return
		end
		task.wait(0.1)
	end
end

-- The climber goes up one rung with a thunder flash; with ReduceMotion it only fades out and back in.
local function climb(fromIndex: number, toIndex: number)
	local token = openToken
	marker.Position = UDim2.fromOffset(RAIL_X, markerY(fromIndex))
	task.spawn(function()
		waitForCinematic()
		if not isOpen or openToken ~= token or realmIndex ~= toIndex then
			placeMarker(realmIndex)
			return
		end
		local goal = UDim2.fromOffset(RAIL_X, markerY(toIndex))
		local still = reducedMotion()
		-- Read by the smoke test: which of the two animations ran.
		marker:SetAttribute("LastClimb", if still then "fade" else "climb")
		if still then
			tween(marker, FADE_SECONDS, { GroupTransparency = 1 })
			task.wait(FADE_SECONDS)
			marker.Position = goal
			tween(marker, FADE_SECONDS, { GroupTransparency = 0 })
			scrollToRung(toIndex, false)
			return
		end
		tween(marker, CLIMB_SECONDS, { Position = goal })
		scrollToRung(toIndex, true)
		task.wait(CLIMB_SECONDS)
		flash.BackgroundTransparency = 0.45
		tween(flash, 0.6, { BackgroundTransparency = 1 })
	end)
end

-- Server -> client data is still checked; anything malformed is ignored.
local function onStateSync(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local data = payload :: any
	local newIndex, newQi = data.realmIndex, data.qi
	if typeof(newIndex) ~= "number" or newIndex ~= math.floor(newIndex) or not Realms[newIndex] then
		return
	elseif typeof(newQi) ~= "number" or newQi ~= newQi or math.abs(newQi) == math.huge then
		return
	end

	-- Qi/sec is measured from the Qi that actually arrives, so sect, alchemy and meditation all count.
	local now = os.clock()
	local before = sampleQi
	if before == nil or newQi < before then
		sampleQi, sampleTime = newQi, now
	elseif now - sampleTime >= RealmLadder.MIN_SAMPLE_SECONDS then
		qiPerSecond = RealmLadder.rateBetween(before, newQi, now - sampleTime) or qiPerSecond
		sampleQi, sampleTime = newQi, now
	end

	local previous = realmIndex
	local first = not synced
	synced = true
	qi = newQi
	if newIndex == previous and not first then
		renderTrial()
		return
	end
	realmIndex = newIndex
	relayout()
	if isOpen and not first and newIndex > previous then
		climb(previous, newIndex)
	else
		placeMarker(realmIndex)
	end
end

breakButton.Activated:Connect(function()
	local target = nextRealm()
	if not target or qi < target.qiRequired then
		return
	end
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local remote = if remotes then remotes:FindFirstChild(RemotesModule.RequestBreakthrough) else nil
	if remote and remote:IsA("RemoteEvent") then
		-- No arguments: the server checks its own Qi and realm.
		remote:FireServer()
	end
end)

screenGui.Parent = playerGui
sheet = PhoneSheet.attach({
	panel = scroll,
	designSize = PANEL_SIZE,
	measure = measure,
	scale = scrollScale,
	title = TITLE,
	visibleFrom = shade,
	hide = closeButton,
	onClose = function()
		PanelRouter.close(PANEL_NAME)
	end,
})
Viewport.onChanged(function()
	if isOpen then
		scrollScale.Scale = fitScale()
	end
end)
relayout()
placeMarker(realmIndex)
PanelRouter.register(PANEL_NAME, {
	roots = { shade },
	button = toggle,
	close = { closeButton, shade },
	onOpen = function()
		setOpen(true)
	end,
	onClose = function()
		setOpen(false)
	end,
})

-- Listening starts last and never blocks the panel: it opens (at the first realm) even with no server.
task.spawn(function()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(RemotesModule.StateSync)
	if remote:IsA("RemoteEvent") then
		remote.OnClientEvent:Connect(onStateSync)
	end
end)
