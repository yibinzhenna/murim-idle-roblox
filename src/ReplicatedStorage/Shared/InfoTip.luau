--!strict
--[[
	InfoTip: the small "what is this?" seal and the scroll card it opens (client only).

	`InfoTip.attach(parent, id, position)` puts a seal inside a panel, centred on `position`;
	`InfoTip.attachDock(plaque, id)` tucks one into the top-right corner of a HUD dock plaque. Every seal looks
	the same: a round crimson-lacquer stamp with a gold rim and a cream "i". What it says comes from
	Shared/InfoContent, keyed by `id`.

	The seal is drawn SEAL_SIZE wide, but the button around it is HIT_SIZE (Viewport.TOUCH_MIN on a phone).
	On a dock plaque that button stays inside the plaque apart from a few pixels above and to its right: less
	than half the gap to the next plaque and less than the dock board's padding, so it never reaches a
	neighbouring plaque or leaves the board.

	The card is an overlay in its own ScreenGui above every panel. It is not a PanelRouter panel and never
	touches ActivePanel: one card at a time, closed by a tap outside it, its close seal, Escape / gamepad B,
	or the panel under it changing.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local InfoContent = require(script.Parent.InfoContent)
local MurimFrame = require(script.Parent.MurimFrame)
local OnboardingConfig = require(script.Parent.OnboardingConfig)
local PanelRouter = require(script.Parent.PanelRouter)
local UITheme = require(script.Parent.UITheme)
local Viewport = require(script.Parent.Viewport)

local InfoTip = {}

InfoTip.SEAL_SIZE = 24
-- Tap target on tablet and desktop; a phone uses Viewport.TOUCH_MIN.
InfoTip.HIT_SIZE = 30
InfoTip.TITLE_TEXT_SIZE = UITheme.TextSize.Heading
InfoTip.LABEL_TEXT_SIZE = UITheme.TextSize.Body
InfoTip.BODY_TEXT_SIZE = UITheme.TextSize.Body
InfoTip.GLYPH_TEXT_SIZE = UITheme.TextSize.Body
InfoTip.ID_ATTRIBUTE = "InfoTipId"

local CARD_WIDTH = 520
local CARD_MIN_HEIGHT = 220
local CARD_PAD = 18
local HEADER_HEIGHT = 44
local DISPLAY_ORDER = 13
-- How far a dock seal's button may reach into the gap around its plaque, and the seal's inset from the corner
-- (clear of the gold "ready" dots some plaques show there).
local DOCK_OVERHANG = 1
local DOCK_OVERHANG_PHONE = Viewport.GAP_MIN / 2
local DOCK_INSET = 3
local REDUCE_MOTION_ATTRIBUTE = "ReduceMotion"
local GLOW = TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local OPEN = TweenInfo.new(0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local CLOSE = TweenInfo.new(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
local PULSE = TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, true)
local PULSE_DELAY = 1.5

local Colors = UITheme.Colors
local Faces = UITheme.Faces
local player = Players.LocalPlayer :: Player

type Placement = {
	button: TextButton,
	seal: Frame,
	glow: Frame,
	dock: boolean,
}

local placements: { [TextButton]: Placement } = {}

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local instance = Instance.new(className) :: any
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function reducedMotion(): boolean
	if player:GetAttribute(REDUCE_MOTION_ATTRIBUTE) == true then
		return true
	end
	local ok, enabled = pcall(function(): boolean
		return GuiService.ReducedMotionEnabled
	end)
	return ok and enabled == true
end

-- Card --------------------------------------------------------------------------------------------------

type Card = {
	gui: ScreenGui,
	shade: TextButton,
	frame: CanvasGroup,
	scale: UIScale,
	plaque: Frame,
	title: TextLabel,
	close: TextButton,
	body: ScrollingFrame,
	list: UIListLayout,
}

local card: Card? = nil
local openId: string? = nil
local token = 0

local function fitCard()
	local view = card
	if not view then
		return
	end
	local phone = Viewport.isPhone()
	local safe = Viewport.safeSize()
	local gap = Viewport.GAP_MIN
	-- Keep clear of Roblox's own top-left buttons on a phone, where the card can be as tall as the screen.
	local side = if phone then math.max(gap, Viewport.topbar().Min.X - Viewport.insets().left + gap) else gap
	local scale = if phone then 1 else math.clamp(safe.Y / 720, 1, 1.5)
	local roomX, roomY = (safe.X - side * 2) / scale, (safe.Y - gap * 2) / scale
	local closeSize = if phone then Viewport.TOUCH_MIN else 34
	local top = MurimFrame.ROLLER_HEIGHT + 10
	local bodyTop = top + HEADER_HEIGHT + 10
	local chrome = bodyTop + MurimFrame.ROLLER_HEIGHT + 12
	local width = math.min(CARD_WIDTH, roomX)
	local height = math.clamp(view.list.AbsoluteContentSize.Y / scale + chrome, math.min(CARD_MIN_HEIGHT, roomY), roomY)

	view.scale.Scale = scale
	view.frame.Size = UDim2.fromOffset(width, height)
	view.plaque.Position = UDim2.fromOffset(CARD_PAD, top)
	view.plaque.Size = UDim2.new(1, -(CARD_PAD * 2 + closeSize + gap), 0, HEADER_HEIGHT)
	view.close.Size = UDim2.fromOffset(closeSize, closeSize)
	view.close.Position = UDim2.new(1, -CARD_PAD, 0, top + (HEADER_HEIGHT - closeSize) / 2)
	view.body.Position = UDim2.fromOffset(CARD_PAD, bodyTop)
	view.body.Size = UDim2.new(1, -CARD_PAD * 2, 1, -chrome)
end

function InfoTip.close()
	local view = card
	if not view or not openId then
		return
	end
	openId = nil
	token += 1
	local mine = token
	TweenService:Create(view.frame, CLOSE, { GroupTransparency = 1 }):Play()
	TweenService:Create(view.shade, CLOSE, { BackgroundTransparency = 1 }):Play()
	task.delay(CLOSE.Time, function()
		if token == mine then
			view.gui.Enabled = false
		end
	end)
end

local function buildCard(): Card
	local gui: ScreenGui = make("ScreenGui", {
		Name = "MurimInfoTip",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		DisplayOrder = DISPLAY_ORDER,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = false,
	}, player:WaitForChild("PlayerGui"))

	-- Larger than the safe area so the dim also covers the notch and the home bar.
	local shade: TextButton = make("TextButton", {
		Name = "Backdrop",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(3, 3),
		BackgroundColor3 = Colors.Lacquer,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
	}, gui)
	shade:SetAttribute("AudioCue", "none")

	local frame: CanvasGroup = make("CanvasGroup", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(CARD_WIDTH, CARD_MIN_HEIGHT),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Active = true,
		ZIndex = 2,
	}, gui)
	local scale: UIScale = make("UIScale", {}, frame)
	MurimFrame.dress(frame, { inset = 4, zIndex = 0 })

	local plaque: Frame = make("Frame", { Name = "Header", ZIndex = 3 }, frame)
	MurimFrame.plaque(plaque)
	local title: TextLabel = make("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -28, 1, 0),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
	}, plaque)
	MurimFrame.title(title, InfoTip.TITLE_TEXT_SIZE)

	local close: TextButton = make("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0),
		TextSize = UITheme.TextSize.Button,
		ZIndex = 4,
	}, frame)
	MurimFrame.closeSeal(close)

	local body: ScrollingFrame = make("ScrollingFrame", {
		Name = "Body",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = MurimFrame.BRASS_DARK,
		ZIndex = 3,
	}, frame)
	local list: UIListLayout = make("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, body)

	local view: Card = {
		gui = gui,
		shade = shade,
		frame = frame,
		scale = scale,
		plaque = plaque,
		title = title,
		close = close,
		body = body,
		list = list,
	}
	shade.Activated:Connect(InfoTip.close)
	close.Activated:Connect(InfoTip.close)
	list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fitCard)
	return view
end

-- One wrapped line of ink on the parchment; `indent` leaves room for a bullet mark.
local function line(
	view: Card,
	order: number,
	text: string,
	face: Font,
	tone: "base" | "accent",
	indent: number
): TextLabel
	local label: TextLabel = make("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -10, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = text,
		FontFace = face,
		TextSize = if tone == "accent" then InfoTip.LABEL_TEXT_SIZE else InfoTip.BODY_TEXT_SIZE,
		TextColor3 = UITheme.textOn("parchment", tone),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		LineHeight = 1.15,
		LayoutOrder = order,
		ZIndex = 3,
	}, view.body)
	if indent > 0 then
		make("UIPadding", { PaddingLeft = UDim.new(0, indent) }, label)
	end
	return label
end

local function fill(view: Card, entry: InfoContent.Entry)
	for _, child in view.body:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	view.title.Text = entry.title
	view.body.CanvasPosition = Vector2.zero
	local order = 0
	local function add(text: string, face: Font, tone: "base" | "accent", indent: number): TextLabel
		order += 1
		return line(view, order, text, face, tone, indent)
	end
	add("What it is", Faces.Button, "accent", 0)
	add(entry.what, Faces.Body, "base", 0)
	add("How it works", Faces.Button, "accent", 0)
	for _, bullet in entry.how do
		local label = add(bullet, Faces.Body, "base", 20)
		-- Cinnabar diamond bullet, drawn rather than typed so no font can show it as a missing glyph.
		make("Frame", {
			Name = "Bullet",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(-12, 11),
			Size = UDim2.fromOffset(7, 7),
			Rotation = 45,
			BackgroundColor3 = Colors.Cinnabar,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, label)
	end
	add("Tip", Faces.Button, "accent", 0)
	add(entry.tip, Faces.Body, "base", 0)
end

function InfoTip.isOpen(): boolean
	return openId ~= nil
end

function InfoTip.open(id: string)
	local entry = InfoContent.get(id)
	if not entry then
		warn(`[InfoTip] no content for "{id}"`)
		return
	end
	local view = card or buildCard()
	card = view
	openId = id
	token += 1
	fill(view, entry)
	fitCard()
	view.gui.Enabled = true
	local still = reducedMotion()
	view.frame.Position = if still then UDim2.fromScale(0.5, 0.5) else UDim2.new(0.5, 0, 0.5, 10)
	TweenService:Create(view.frame, OPEN, { GroupTransparency = 0, Position = UDim2.fromScale(0.5, 0.5) }):Play()
	TweenService:Create(view.shade, OPEN, { BackgroundTransparency = 0.45 }):Play()
end

-- Seals -------------------------------------------------------------------------------------------------

local function fit(placement: Placement)
	local phone = Viewport.isPhone()
	local hit = if phone then Viewport.TOUCH_MIN else InfoTip.HIT_SIZE
	placement.button.Size = UDim2.fromOffset(hit, hit)
	if placement.dock then
		local over = if phone then DOCK_OVERHANG_PHONE else DOCK_OVERHANG
		local centre = over + DOCK_INSET + InfoTip.SEAL_SIZE / 2
		placement.button.Position = UDim2.new(1, over, 0, -over)
		placement.seal.Position = UDim2.new(1, -centre, 0, centre)
		placement.glow.Position = placement.seal.Position
	end
end

local function build(parent: GuiObject, id: string, dock: boolean, zIndex: number?): TextButton?
	if not InfoContent.get(id) then
		warn(`[InfoTip] no content for "{id}"; its seal was not placed`)
		return nil
	end
	local z = zIndex or parent.ZIndex + 2
	local size = InfoTip.SEAL_SIZE
	local button: TextButton = make("TextButton", {
		Name = "InfoButton",
		AnchorPoint = if dock then Vector2.new(1, 0) else Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = z,
	}, nil)
	button:SetAttribute(InfoTip.ID_ATTRIBUTE, id)

	local glow: Frame = make("Frame", {
		Name = "Glow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size + 8, size + 8),
		BackgroundColor3 = Colors.GoldPale,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = z,
	}, button)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, glow)

	local seal: Frame = make("Frame", {
		Name = "Seal",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Colors.CinnabarBright,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = z + 1,
	}, button)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, seal)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(176, 176, 176)),
	}, seal)
	make("UIStroke", { Name = "Rim", Color = MurimFrame.BRASS, Thickness = 1.5 }, seal)
	local glyph: TextLabel = make("TextLabel", {
		Name = "Glyph",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = "i",
		FontFace = Faces.Title,
		TextSize = InfoTip.GLYPH_TEXT_SIZE,
		TextColor3 = UITheme.textOn("dark"),
		ZIndex = z + 2,
	}, seal)
	MurimFrame.inkStroke(glyph)

	local function glowTo(transparency: number)
		TweenService:Create(glow, GLOW, { BackgroundTransparency = transparency }):Play()
	end
	button.MouseEnter:Connect(function()
		glowTo(0.45)
	end)
	button.MouseLeave:Connect(function()
		glowTo(1)
	end)
	button.MouseButton1Down:Connect(function()
		glowTo(0.15)
	end)
	button.MouseButton1Up:Connect(function()
		glowTo(1)
	end)
	button.Activated:Connect(function()
		InfoTip.open(id)
	end)

	local placement: Placement = { button = button, seal = seal, glow = glow, dock = dock }
	placements[button] = placement
	button.Destroying:Connect(function()
		placements[button] = nil
	end)
	fit(placement)
	button.Parent = parent
	return button
end

-- Places a seal inside `parent`, centred on `position`. Returns nil (with a warning) for an unknown id.
function InfoTip.attach(parent: GuiObject, id: string, position: UDim2, zIndex: number?): TextButton?
	local button = build(parent, id, false, zIndex)
	if button then
		button.Position = position
	end
	return button
end

-- Tucks a seal into the top-right corner of a HUD dock plaque (MurimFrame.dockButton).
function InfoTip.attachDock(plaque: TextButton, id: string): TextButton?
	return build(plaque, id, true, plaque.ZIndex + 3)
end

-- Height a one-line section header needs to hold a seal's whole tap target.
function InfoTip.rowHeight(): number
	return if Viewport.isPhone() then Viewport.TOUCH_MIN else InfoTip.HIT_SIZE
end

-- Wiring ------------------------------------------------------------------------------------------------

Viewport.onChanged(function()
	for _, placement in placements do
		fit(placement)
	end
	fitCard()
end)

UserInputService.InputBegan:Connect(function(input: InputObject)
	if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB then
		InfoTip.close()
	end
end)

PanelRouter.onChanged(function()
	InfoTip.close()
end)

-- Once per session, when Elder Shen's guide is over, the dock seals glow once so they get noticed.
-- Nothing is saved: a returning player sees it once after joining.
local pulsed = false
local function pulseDock()
	if pulsed or player:GetAttribute(OnboardingConfig.ATTRIBUTE) ~= OnboardingConfig.DONE then
		return
	end
	pulsed = true
	task.delay(PULSE_DELAY, function()
		if reducedMotion() then
			return
		end
		for _, placement in placements do
			if placement.dock then
				placement.glow.BackgroundTransparency = 1
				TweenService:Create(placement.glow, PULSE, { BackgroundTransparency = 0.35 }):Play()
			end
		end
	end)
end
player:GetAttributeChangedSignal(OnboardingConfig.ATTRIBUTE):Connect(pulseDock)
pulseDock()

return InfoTip
