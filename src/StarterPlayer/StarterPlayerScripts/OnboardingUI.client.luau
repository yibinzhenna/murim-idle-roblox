--!strict

-- Elder Shen's onboarding overlay: a parchment scroll with his portrait, plus a pulsing cinnabar ring and brush
-- arrow over the exact control to press. Steps come from Shared/OnboardingConfig; progress is the server-owned
-- `OnboardingStep` attribute. The client only reports what it saw (never rewards), never writes ActivePanel and
-- never touches the battle: the overlay sinks no input except its own two buttons.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BattleRemotes = require(ReplicatedStorage.BattleRemotes)
local HeroSpriteAssets = require(ReplicatedStorage.HeroSpriteAssets)
local MurimFrame = require(ReplicatedStorage.Shared.MurimFrame)
local OnboardingConfig = require(ReplicatedStorage.Shared.OnboardingConfig)
local PanelRouter = require(ReplicatedStorage.Shared.PanelRouter)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local Viewport = require(ReplicatedStorage.Shared.Viewport)

type Step = OnboardingConfig.Step

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
local Colors = UITheme.Colors
local TextSize = UITheme.TextSize
local Faces = UITheme.Faces

local SCROLL_SIZE = UDim2.fromOffset(560, 178)
local FOLDED_SIZE = UDim2.fromOffset(420, 76)
local PORTRAIT = 132
local RING_PAD = 8
local SCAN_INTERVAL = 0.25

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local instance = Instance.new(className) :: any
	for key, value in props do
		instance[key] = value
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function text(
	parent: Instance,
	name: string,
	size: number,
	face: Font,
	tone: ("base" | "accent" | "soft")?
): TextLabel
	local label: TextLabel = make("TextLabel", {
		Name = name,
		BackgroundTransparency = 1,
		FontFace = face,
		TextSize = size,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		Text = "",
	}, parent)
	MurimFrame.textOn(label, "parchment", tone)
	return label
end

-- Overlay ------------------------------------------------------------------------------------------------------

local gui: ScreenGui = make("ScreenGui", {
	Name = "Onboarding",
	ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	ResetOnSpawn = false,
	DisplayOrder = 12,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = false,
}, playerGui)

local ring: Frame = make("Frame", {
	Name = "Ring",
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 50,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 14) }, ring)
local ringStroke: UIStroke = make("UIStroke", {
	Color = Colors.Cinnabar,
	Thickness = 3,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, ring)
local ringScale: UIScale = make("UIScale", {}, ring)

-- Brush arrow: a tapered cinnabar stroke with a rotated-square head, pointing down at the ring.
local arrow: Frame = make("Frame", {
	Name = "BrushArrow",
	AnchorPoint = Vector2.new(0.5, 1),
	BackgroundTransparency = 1,
	Size = UDim2.fromOffset(28, 46),
	Visible = false,
	ZIndex = 51,
}, gui)
local shaft: Frame = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromOffset(7, 32),
	BackgroundColor3 = Colors.Cinnabar,
	BorderSizePixel = 0,
	ZIndex = 51,
}, arrow)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, shaft)
make("UIGradient", {
	Rotation = 90,
	Transparency = NumberSequence.new(0.45, 0),
}, shaft)
local head: Frame = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 1, -12),
	Size = UDim2.fromOffset(17, 17),
	Rotation = 45,
	BackgroundColor3 = Colors.Cinnabar,
	BorderSizePixel = 0,
	ZIndex = 51,
}, arrow)
make("UIGradient", {
	Rotation = 45,
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 1),
		NumberSequenceKeypoint.new(0.501, 0),
		NumberSequenceKeypoint.new(1, 0),
	}),
}, head)

local pulse = TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
TweenService:Create(ringStroke, pulse, { Transparency = 0.55, Thickness = 5 }):Play()
TweenService:Create(ringScale, pulse, { Scale = 1.06 }):Play()
TweenService:Create(shaft, pulse, { Position = UDim2.new(0.5, 0, 0, -6) }):Play()
TweenService:Create(head, pulse, { Position = UDim2.new(0.5, 0, 1, -18) }):Play()

local scroll: Frame = make("Frame", {
	Name = "Scroll",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 112),
	Size = SCROLL_SIZE,
	BackgroundTransparency = 1,
	ZIndex = 2,
}, gui)
MurimFrame.dress(scroll, { inset = 4 })

local portraitFrame: Frame = make("Frame", {
	Name = "Portrait",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, -PORTRAIT // 3, 0.5, 0),
	Size = UDim2.fromOffset(PORTRAIT, PORTRAIT),
	BackgroundColor3 = Colors.Lacquer,
	ZIndex = 3,
}, scroll)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, portraitFrame)
make("UIStroke", { Color = Colors.Gold, Thickness = 3 }, portraitFrame)
local portrait: ImageLabel = make("ImageLabel", {
	Name = "ElderShen",
	BackgroundTransparency = 1,
	Size = UDim2.fromScale(1, 1),
	Image = HeroSpriteAssets.GetExactSprite(OnboardingConfig.GUIDE.spriteKey) or OnboardingConfig.GUIDE.image,
	ScaleType = Enum.ScaleType.Crop,
	ZIndex = 4,
}, portraitFrame)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, portrait)

local content: Frame = make("Frame", {
	Name = "Content",
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(PORTRAIT - PORTRAIT // 3 + 14, 20),
	Size = UDim2.new(1, -(PORTRAIT - PORTRAIT // 3 + 30), 1, -40),
	ZIndex = 3,
}, scroll)

local speaker = text(content, "Speaker", TextSize.Caption, Faces.Button, "accent")
speaker.Size = UDim2.new(1, -120, 0, 18)
speaker.Text = `{string.upper(OnboardingConfig.GUIDE.name)}  ·  {OnboardingConfig.GUIDE.title}`
local counter = text(content, "Counter", TextSize.Caption, Faces.Numbers, "soft")
counter.AnchorPoint = Vector2.new(1, 0)
counter.Position = UDim2.fromScale(1, 0)
counter.Size = UDim2.fromOffset(110, 18)
counter.TextXAlignment = Enum.TextXAlignment.Right
local title = text(content, "Title", TextSize.Heading, Faces.Title)
title.Position = UDim2.fromOffset(0, 18)
title.Size = UDim2.new(1, 0, 0, 28)
local body = text(content, "Body", TextSize.Body, Faces.Body)
body.Position = UDim2.fromOffset(0, 48)
body.Size = UDim2.new(1, 0, 1, -88)
local status = text(content, "Status", TextSize.Caption, Faces.Numbers, "soft")
status.AnchorPoint = Vector2.new(0, 1)
status.Position = UDim2.fromScale(0, 1)
status.Size = UDim2.new(1, -310, 0, 30)
status.TextYAlignment = Enum.TextYAlignment.Center

local skipButton: TextButton = make("TextButton", {
	Name = "SkipTutorial",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -168, 1, 0),
	Size = UDim2.fromOffset(124, 30),
	BackgroundColor3 = Colors.Lacquer,
	FontFace = Faces.Button,
	TextSize = TextSize.Small,
	Text = "Skip Tutorial",
	AutoButtonColor = true,
	ZIndex = 4,
}, content)
MurimFrame.button(skipButton)
skipButton.TextColor3 = UITheme.textOn("dark", "soft")

local primary: TextButton = make("TextButton", {
	Name = "Primary",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.fromScale(1, 1),
	Size = UDim2.fromOffset(156, 34),
	BackgroundColor3 = Colors.Cinnabar,
	FontFace = Faces.Button,
	TextSize = TextSize.Button,
	Text = "",
	AutoButtonColor = true,
	Visible = false,
	ZIndex = 4,
}, content)
MurimFrame.button(primary)
primary.TextColor3 = UITheme.textOn("dark")

-- State --------------------------------------------------------------------------------------------------------

local actionRemote =
	ReplicatedStorage:WaitForChild(OnboardingConfig.FOLDER_NAME):WaitForChild(OnboardingConfig.ACTION) :: RemoteEvent

type CultivationState = {
	qi: number,
	realmIndex: number,
	nextRealmName: string?,
	nextRealmQiRequired: number?,
	prologueCompleted: boolean?,
	tutorialSummonClaimed: boolean?,
}

local stepIndex = OnboardingConfig.DONE
local prologueDone = false
local cultivation: CultivationState? = nil
local lastGold: number? = nil
local goldBaseline: number? = nil
local target: GuiObject? = nil
local folded = false

local function currentStep(): Step?
	return if prologueDone then OnboardingConfig.getStep(stepIndex) else nil
end

local function report(step: Step)
	actionRemote:FireServer(OnboardingConfig.Actions.Complete, step.id)
end

local function shown(object: GuiObject): boolean
	local node: Instance? = object
	while node and node ~= playerGui do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		elseif node:IsA("ScreenGui") and not node.Enabled then
			return false
		end
		node = node.Parent
	end
	return node == playerGui and object.AbsoluteSize.X > 0 and object.AbsoluteSize.Y > 0
end

local function findPath(path: string): GuiObject?
	local node: Instance? = playerGui
	for part in string.gmatch(path, "[^/]+") do
		node = node and node:FindFirstChild(part)
	end
	return if node and node:IsA("GuiObject") then node else nil
end

local function findButton(prefix: string): GuiObject?
	for _, screen in playerGui:GetChildren() do
		if screen:IsA("ScreenGui") and screen.Enabled and screen ~= gui then
			for _, object in screen:GetDescendants() do
				if
					object:IsA("TextButton")
					and string.sub(object.Text, 1, #prefix) == prefix
					and object.Active
					and shown(object)
				then
					return object
				end
			end
		end
	end
	return nil
end

-- The arena wallet is the top-right list of currency pills; gold is its first pill.
local function findGoldPill(): GuiObject?
	local root = findPath("MurimArena/Root")
	if not root then
		return nil
	end
	for _, child in root:GetChildren() do
		if child:IsA("Frame") and child.AnchorPoint.X == 1 and child:FindFirstChildOfClass("UIListLayout") then
			for _, pill in child:GetChildren() do
				if pill:IsA("Frame") and pill.LayoutOrder == 1 then
					return pill
				end
			end
		end
	end
	return nil
end

local function resolve(key: string): GuiObject?
	local kind, value = string.match(key, "^(%w+):(.+)$")
	local found: GuiObject? = nil
	if kind == "self" then
		found = if primary.Visible and not folded then primary else nil
	elseif kind == "nav" then
		local nav = findPath("MurimArena/Root/BottomNav")
		local button = nav and nav:FindFirstChild(value :: string, true)
		found = if button and button:IsA("GuiObject") then button else nil
	elseif kind == "button" then
		found = findButton(value :: string)
	elseif kind == "wallet" then
		found = findGoldPill()
	elseif kind == "path" then
		found = findPath(value :: string)
	end
	return if found and shown(found) then found else nil
end

local function refreshTarget()
	local step = currentStep()
	target = nil
	if step then
		for _, key in step.targets do
			target = resolve(key)
			if target then
				break
			end
		end
	end
end

local function updateStatus(step: Step)
	if step.kind == "realm" then
		local state = cultivation
		if state and state.nextRealmQiRequired then
			local qi = math.floor(state.qi)
			status.Text = `Qi {qi} / {state.nextRealmQiRequired}  ·  next: {state.nextRealmName or "?"}`
			primary.AutoButtonColor = qi >= state.nextRealmQiRequired
		else
			status.Text = "Qi gathers..."
		end
	elseif step.kind == "goldGained" and lastGold then
		status.Text = `Gold {lastGold}`
	else
		status.Text = ""
	end
end

local function render()
	local step = currentStep()
	gui.Enabled = step ~= nil
	if not step then
		ring.Visible = false
		arrow.Visible = false
		return
	end
	folded = PanelRouter.current() ~= PanelRouter.NONE
	-- On a phone the scroll sits between the shortened stage banner and the bottom bar, and its two buttons
	-- are touch-sized.
	local phone = Viewport.isPhone()
	local buttonHeight = if phone then Viewport.TOUCH_MIN else 34
	scroll.Size = if folded then FOLDED_SIZE elseif phone then UDim2.fromOffset(560, 170) else SCROLL_SIZE
	scroll.Position = if folded
		then UDim2.new(0.5, 0, 0, 10)
		elseif phone then UDim2.new(0.5, 0, 0, 136)
		else UDim2.new(0.5, 0, 0, 112)
	primary.Size = UDim2.fromOffset(156, buttonHeight)
	skipButton.Size = UDim2.fromOffset(124, if phone then Viewport.TOUCH_MIN else 30)
	body.Size = UDim2.new(1, 0, 1, if phone then -98 else -88)
	portraitFrame.Size = if folded then UDim2.fromOffset(64, 64) else UDim2.fromOffset(PORTRAIT, PORTRAIT)
	portraitFrame.Position = if folded then UDim2.new(0, -18, 0.5, 0) else UDim2.new(0, -PORTRAIT // 3, 0.5, 0)
	content.Position = if folded then UDim2.fromOffset(60, 12) else UDim2.fromOffset(PORTRAIT - PORTRAIT // 3 + 14, 20)
	content.Size = if folded then UDim2.new(1, -72, 1, -24) else UDim2.new(1, -(PORTRAIT - PORTRAIT // 3 + 30), 1, -40)
	speaker.Visible = not folded
	counter.Visible = not folded
	body.Visible = not folded
	status.Visible = not folded
	title.Position = if folded then UDim2.new() else UDim2.fromOffset(0, 18)
	title.Size = if folded then UDim2.new(1, -132, 1, 0) else UDim2.new(1, 0, 0, 28)
	title.TextYAlignment = if folded then Enum.TextYAlignment.Center else Enum.TextYAlignment.Top
	title.Text = if folded then step.hint else step.title
	skipButton.Position = if folded then UDim2.fromScale(1, 1) else UDim2.new(1, -168, 1, 0)
	counter.Text = `{stepIndex + 1} / {#OnboardingConfig.Steps}`
	body.Text = step.body
	primary.Text = step.button or ""
	primary.Visible = step.button ~= nil and not folded
	updateStatus(step)
	refreshTarget()
end

local function arm()
	local step = currentStep()
	goldBaseline = lastGold
	render()
	if not step then
		return
	end
	local panelOpen = step.kind == "panelOpened"
		and step.panels ~= nil
		and table.find(step.panels, PanelRouter.current()) ~= nil
	local realmReached = step.kind == "realm" and cultivation ~= nil and cultivation.realmIndex >= (step.realm or 2)
	if panelOpen or realmReached then
		report(step)
	end
end

-- Real game signals -> reports ---------------------------------------------------------------------------------

primary.Activated:Connect(function()
	local step = currentStep()
	if not step then
		return
	end
	if step.kind == "ack" then
		report(step)
	elseif step.kind == "realm" then
		local state = cultivation
		if state and state.nextRealmQiRequired and state.qi >= state.nextRealmQiRequired then
			Remotes.GetRemote(Remotes.RequestBreakthrough):FireServer()
		else
			status.Text = "Your vessel is not yet full. Fight on; Qi gathers on its own."
		end
	end
end)

skipButton.Activated:Connect(function()
	actionRemote:FireServer(OnboardingConfig.Actions.Skip)
	stepIndex = OnboardingConfig.DONE
	render()
end)

local function onStepAttribute()
	local value = player:GetAttribute(OnboardingConfig.ATTRIBUTE)
	stepIndex = if type(value) == "number" then value else OnboardingConfig.DONE
	arm()
end
player:GetAttributeChangedSignal(OnboardingConfig.ATTRIBUTE):Connect(onStepAttribute)

Remotes.GetRemote(Remotes.StateSync).OnClientEvent:Connect(function(state: CultivationState)
	cultivation = state
	local ready = state.prologueCompleted == true and state.tutorialSummonClaimed == true
	if ready ~= prologueDone then
		prologueDone = ready
		arm()
		return
	end
	local step = currentStep()
	if step and step.kind == "realm" then
		if state.realmIndex >= (step.realm or 2) then
			report(step)
		end
		updateStatus(step)
	end
end)

PanelRouter.onChanged(function(name: string)
	local step = currentStep()
	if step and step.kind == "panelOpened" and step.panels and table.find(step.panels, name) then
		report(step)
	end
	render()
end)

task.spawn(function()
	BattleRemotes.get(BattleRemotes.BattleEnd).OnClientEvent:Connect(function(payload: BattleRemotes.EndPayload)
		local step = currentStep()
		if step and step.kind == "battleVictory" and payload.result == "victory" then
			report(step)
		end
	end)
end)

task.spawn(function()
	BattleRemotes.get(BattleRemotes.BattleSync).OnClientEvent:Connect(function(payload: BattleRemotes.SyncPayload)
		lastGold = payload.gold
		local step = currentStep()
		if not step or step.kind ~= "goldGained" then
			return
		end
		if goldBaseline == nil then
			goldBaseline = payload.gold
		elseif payload.gold > goldBaseline then
			report(step)
		end
		updateStatus(step)
	end)
end)

-- Highlight tracking: re-resolve the target a few times a second, follow it every frame.
local sinceScan = 0
RunService.RenderStepped:Connect(function(dt: number)
	if not gui.Enabled then
		return
	end
	sinceScan += dt
	if sinceScan >= SCAN_INTERVAL then
		sinceScan = 0
		refreshTarget()
	end
	local object = target
	if not (object and object.Parent and shown(object)) then
		ring.Visible = false
		arrow.Visible = false
		return
	end
	-- Both positions are in the same screen space, whatever ScreenInsets either ScreenGui uses.
	local position = object.AbsolutePosition - gui.AbsolutePosition
	local size = object.AbsoluteSize
	ring.Position = UDim2.fromOffset(position.X - RING_PAD, position.Y - RING_PAD)
	ring.Size = UDim2.fromOffset(size.X + RING_PAD * 2, size.Y + RING_PAD * 2)
	local above = position.Y - RING_PAD > 60
	arrow.Rotation = if above then 0 else 180
	arrow.AnchorPoint = if above then Vector2.new(0.5, 1) else Vector2.new(0.5, 0)
	arrow.Position = UDim2.fromOffset(
		position.X + size.X / 2,
		if above then position.Y - RING_PAD - 4 else position.Y + size.Y + RING_PAD + 4
	)
	ring.Visible = true
	arrow.Visible = true
end)

onStepAttribute()
