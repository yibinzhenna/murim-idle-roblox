--!strict

--[[
	Alchemy Pavilion (丹房): a hanging scroll with the living pill furnace on the left (AlchemyFurnaceFX: a
	bronze 鼎 in a dim alcove, the four herb beds around it) and the pill recipes on the right.

	Display only. The client sends (action, pillId) and renders whatever the server syncs back: herb and
	pill counts come from the snapshot, and the refining cinematic plays only for the `refine` the server
	puts in its notice (which pill, its grade and flame, the herbs it consumed). A refusal shows the
	server's reason on the furnace's status line and marks the herb beds that are short.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local AlchemyConfig = require(ReplicatedStorage.Shared.AlchemyConfig)
local HerbConfig = require(ReplicatedStorage.Shared.HerbConfig)
local InfoTip = require(ReplicatedStorage.Shared.InfoTip)
local IntroGate = require(ReplicatedStorage.Shared.IntroGate)
local MurimFrame = require(ReplicatedStorage.Shared.MurimFrame)
local OfflineGainsConfig = require(ReplicatedStorage.Shared.OfflineGainsConfig)
local PanelRouter = require(ReplicatedStorage.Shared.PanelRouter)
local PhoneSheet = require(ReplicatedStorage.Shared.PhoneSheet)
local PillConfig = require(ReplicatedStorage.Shared.PillConfig)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local Viewport = require(ReplicatedStorage.Shared.Viewport)

script.Parent:WaitForChild("AlchemyFurnaceFX")
local FurnaceFX = require(script.Parent.AlchemyFurnaceFX)

type Snapshot = AlchemyConfig.Snapshot

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local folder = ReplicatedStorage:WaitForChild(AlchemyConfig.REMOTES_FOLDER_NAME)
local actionRemote = folder:WaitForChild(AlchemyConfig.ACTION_REMOTE_NAME) :: RemoteEvent
local syncRemote = folder:WaitForChild(AlchemyConfig.SYNC_REMOTE_NAME) :: RemoteEvent

local Colors = UITheme.Colors
local Faces = UITheme.Faces
local TextSize = UITheme.TextSize
local Actions = AlchemyConfig.Actions
local FADE = TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

local DESIGN = Vector2.new(720, 440)
local MARGIN = 14
local HEADER = 44 -- desktop / tablet title plaque; the phone sheet has its own
local STAGE_WIDTH = FurnaceFX.STAGE_WIDTH
local ROW_HEIGHT = 92
local BUTTON = Vector2.new(84, 34)
local IDLE_HINT = "Choose a pill and refine it. Herbs keep ripening while you are away."

local snapshot: Snapshot? = nil
local snapshotClock = os.clock()
local isOpen = false
-- Herb beds the last refused craft was short of; cleared by the next reply.
local shortHerbs: { [string]: number } = {}

local function label(parent: Instance, name: string, face: Font, size: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.FontFace = face
	l.TextSize = size
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Text = ""
	l.Parent = parent
	return l
end

-- Root ----------------------------------------------------------------------------

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AlchemyUI"
screenGui.ResetOnSpawn = false
screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 4
screenGui.Parent = playerGui

local toggle = MurimFrame.dockButton(screenGui, playerGui, "Alchemy", "丹", "Alchemy")

local panel = Instance.new("CanvasGroup")
panel.Name = "AlchemyPavilion"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(DESIGN.X, DESIGN.Y)
panel.BackgroundColor3 = Colors.Parchment
panel.BorderSizePixel = 0
panel.GroupTransparency = 1
panel.Active = true
panel.Parent = screenGui
MurimFrame.dress(panel)
local backdrop = PanelRouter.backdrop(screenGui, 0.55)

-- Crimson-lacquer signboard: 丹房 and the English name.
local header = Instance.new("Frame")
header.Name = "Header"
header.Position = UDim2.fromOffset(MARGIN, MurimFrame.ROLLER_HEIGHT + 6)
header.Size = UDim2.new(1, -(MARGIN * 2 + 44), 0, HEADER - 8)
header.Parent = panel
MurimFrame.plaque(header)
local headerHanzi = label(header, "TitleHanzi", Faces.Hanzi, TextSize.Hanzi)
headerHanzi.Position = UDim2.fromOffset(12, 0)
headerHanzi.Size = UDim2.new(0, 64, 1, 0)
headerHanzi.Text = "丹房"
UITheme.applyHanzi(headerHanzi, TextSize.Hanzi)
local headerTitle = label(header, "Title", Faces.Title, TextSize.Heading)
headerTitle.Position = UDim2.fromOffset(84, 0)
headerTitle.Size = UDim2.new(1, -96, 1, 0)
headerTitle.Text = "Alchemy Pavilion"
MurimFrame.title(headerTitle, TextSize.Heading)

local infoSeal = InfoTip.attach(panel, "Alchemy", UDim2.new(1, -MARGIN - 18, 0, MurimFrame.ROLLER_HEIGHT + 24))

local furnace = FurnaceFX.build(panel)

local summaryLabel = label(panel, "Summary", Faces.Title, TextSize.Small)
MurimFrame.textOn(summaryLabel, "parchment", "accent")

local list = Instance.new("ScrollingFrame")
list.Name = "Recipes"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.ScrollBarThickness = 5
list.ScrollBarImageColor3 = MurimFrame.BRASS_DARK
list.Parent = panel
local listLayout = Instance.new("UIListLayout")
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Padding = UDim.new(0, 8)
listLayout.Parent = list

-- Recipe rows (built once) ------------------------------------------------------------------------------

type Row = { frame: Frame, refine: TextButton, take: TextButton, need: TextLabel }
local rows: { [string]: Row } = {}

local function describeEffect(pill: PillConfig.Pill): string
	if pill.effect == PillConfig.Effects.Buff and pill.multiplier and pill.durationSeconds then
		local duration = OfflineGainsConfig.formatDuration(pill.durationSeconds)
		return `Qi {AlchemyConfig.formatMultiplier(pill.multiplier)} for {duration}`
	elseif pill.qiGrantSeconds then
		return `Instant Qi: {OfflineGainsConfig.formatDuration(pill.qiGrantSeconds)} of cultivation`
	end
	return ""
end

local function describeRecipe(pill: PillConfig.Pill): string
	local parts: { string } = {}
	for _, herb in HerbConfig.List do
		local needed = pill.herbs[herb.id]
		if needed then
			table.insert(parts, `{needed} {herb.name}`)
		end
	end
	table.insert(parts, `{pill.coins} Coins`)
	return table.concat(parts, ", ")
end

local function send(action: string, pillId: string?)
	actionRemote:FireServer(action, pillId)
end

local function actionButton(parent: Instance, name: string, caption: string, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.AnchorPoint = Vector2.new(1, 0)
	b.FontFace = Faces.Title
	b.TextSize = TextSize.Small
	b.Text = caption
	b.TextColor3 = UITheme.textOn("dark")
	b.Parent = parent
	MurimFrame.button(b, { color = color, textStroke = true })
	return b
end

for index, pill in PillConfig.List do
	local row = Instance.new("Frame")
	row.Name = "Pill_" .. pill.id
	row.LayoutOrder = index
	row.Size = UDim2.new(1, -8, 0, ROW_HEIGHT)
	row.Parent = list
	MurimFrame.carve(row, Colors.ParchmentDeep)

	local tile = label(row, "Glyph", Faces.Hanzi, TextSize.Hanzi)
	tile.Position = UDim2.fromOffset(8, 8)
	tile.Size = UDim2.fromOffset(44, 44)
	tile.BackgroundTransparency = 0
	tile.BackgroundColor3 = Colors.Lacquer
	tile.TextXAlignment = Enum.TextXAlignment.Center
	tile.Text = pill.glyph
	UITheme.applyHanzi(tile, TextSize.Hanzi)
	MurimFrame.carve(tile, Colors.Lacquer)

	local name = label(row, "PillName", Faces.Title, TextSize.Small)
	name.Position = UDim2.fromOffset(62, 5)
	name.Size = UDim2.new(1, -(62 + BUTTON.X + 14), 0, 20)
	name.Text = pill.name
	MurimFrame.textOn(name, "parchment")
	local effect = label(row, "Effect", Faces.Title, TextSize.Min)
	effect.Position = UDim2.fromOffset(62, 26)
	effect.Size = UDim2.new(1, -(62 + BUTTON.X + 14), 0, 18)
	effect.Text = describeEffect(pill)
	MurimFrame.textOn(effect, "parchment", "accent")
	local need = label(row, "Recipe", Faces.Body, TextSize.Min)
	need.Position = UDim2.fromOffset(62, 45)
	need.Size = UDim2.new(1, -(62 + BUTTON.X + 14), 1, -49)
	need.TextWrapped = true
	need.TextYAlignment = Enum.TextYAlignment.Top
	need.Text = describeRecipe(pill)
	MurimFrame.textOn(need, "parchment", "soft")

	local refine = actionButton(row, "Refine", "Refine", Colors.JadeDark)
	refine.Activated:Connect(function()
		-- A refine in a hurry: the cinematic on screen gives way to the next request.
		FurnaceFX.stop(furnace, 0)
		send(Actions.Craft, pill.id)
	end)
	local take = actionButton(row, "Take", "Take", MurimFrame.ROSEWOOD)
	take.Activated:Connect(function()
		send(Actions.Consume, pill.id)
	end)
	rows[pill.id] = { frame = row, refine = refine, take = take, need = need }
end

-- Layout ----------------------------------------------------------------------------

-- Places everything for a panel of `size`. On a phone the sheet carries the title, so the header goes.
local function arrange(size: Vector2, phone: boolean)
	local roller = MurimFrame.ROLLER_HEIGHT
	local top = roller + (if phone then 6 else HEADER + 6)
	local bottom = roller + 8
	header.Visible = not phone
	panel.Size = UDim2.fromOffset(size.X, size.Y)
	furnace.stage.Position = UDim2.fromOffset(MARGIN, top)
	FurnaceFX.layout(furnace, Vector2.new(STAGE_WIDTH, size.Y - top - bottom))

	local left = MARGIN + STAGE_WIDTH + 12
	local width = size.X - left - MARGIN
	-- On a phone the info seal sits where the header would be, so the summary stops short of it.
	summaryLabel.Position = UDim2.fromOffset(left, top)
	summaryLabel.Size = UDim2.fromOffset(width - (if phone then 44 else 0), 22)
	list.Position = UDim2.fromOffset(left, top + 28)
	list.Size = UDim2.fromOffset(width, size.Y - top - 28 - bottom)

	local touch = Viewport.TOUCH_MIN
	local buttonHeight = if phone then touch else BUTTON.Y
	local rowHeight = if phone then touch * 2 + Viewport.GAP_MIN * 3 else ROW_HEIGHT
	for _, row in pairs(rows) do
		row.frame.Size = UDim2.new(1, -8, 0, rowHeight)
		row.refine.Size = UDim2.fromOffset(BUTTON.X, buttonHeight)
		row.take.Size = UDim2.fromOffset(BUTTON.X, buttonHeight)
		local gap = (rowHeight - buttonHeight * 2) / 3
		row.refine.Position = UDim2.new(1, -8, 0, gap)
		row.take.Position = UDim2.new(1, -8, 0, gap * 2 + buttonHeight)
	end
end

local sheet = PhoneSheet.attach({
	panel = panel,
	designSize = DESIGN,
	measure = function(room: Vector2): Vector2
		local phone = Viewport.isPhone()
		local size = if phone
			then Vector2.new(
				math.min(DESIGN.X, room.X),
				math.max(room.Y, FurnaceFX.MIN_HEIGHT + MurimFrame.ROLLER_HEIGHT * 2 + 14)
			)
			else DESIGN
		arrange(size, phone)
		return size
	end,
	title = "Alchemy Pavilion",
	onClose = function()
		PanelRouter.close("Alchemy")
	end,
})
if not sheet.hosted() then
	arrange(DESIGN, false)
end

-- Rendering -------------------------------------------------------------------------

local function updateSummary()
	local data = snapshot
	if not data then
		summaryLabel.Text = "Tending the garden..."
		return
	end
	local elapsed = os.clock() - snapshotClock
	local bestId: string? = nil
	local bestMultiplier = 1
	for pillId, remaining in data.buffs do
		local pill = PillConfig.get(pillId)
		if pill and pill.multiplier and remaining - elapsed > 0 and pill.multiplier > bestMultiplier then
			bestId = pillId
			bestMultiplier = pill.multiplier
		end
	end
	if bestId then
		local remaining = AlchemyConfig.formatRemaining(data.buffs[bestId] - elapsed)
		summaryLabel.Text = `Elixir active  ·  Qi {AlchemyConfig.formatMultiplier(bestMultiplier)}  ·  {remaining}`
	else
		summaryLabel.Text = "No elixir flows in your meridians."
	end
end

local function render()
	updateSummary()
	local data = snapshot
	if not data then
		return
	end
	for _, herb in HerbConfig.List do
		local unlocked = (data.herbRates[herb.id] or 0) > 0
		if not unlocked then
			FurnaceFX.setHerb(furnace, herb.id, "Locked", "locked")
		elseif shortHerbs[herb.id] then
			FurnaceFX.setHerb(furnace, herb.id, `{data.herbs[herb.id] or 0}  (-{shortHerbs[herb.id]})`, "short")
		else
			FurnaceFX.setHerb(furnace, herb.id, tostring(data.herbs[herb.id] or 0), "ready")
		end
	end
	for _, pill in PillConfig.List do
		local row = rows[pill.id]
		local held = data.pills[pill.id] or 0
		row.take.Text = if held > 0 then `Take ×{held}` else "Take"
		row.take.TextTransparency = if held > 0 then 0 else 0.45
		row.frame:SetAttribute("Held", held)
	end
end

local function setOpen(open: boolean)
	isOpen = open
	FurnaceFX.setAwake(furnace, open)
	if open then
		shortHerbs = {}
		render()
		send(Actions.Sync)
		TweenService:Create(panel, FADE, { GroupTransparency = 0 }):Play()
	else
		FurnaceFX.stop(furnace, 0)
		TweenService:Create(panel, FADE, { GroupTransparency = 1 }):Play()
	end
end

PanelRouter.register("Alchemy", {
	roots = { backdrop, panel },
	button = toggle,
	close = { backdrop },
	closeDelay = FADE.Time,
	onOpen = function()
		setOpen(true)
	end,
	onClose = function()
		setOpen(false)
	end,
})

-- Server -> client -------------------------------------------------------------------

local function readCounts(value: any): { [string]: number }
	local counts: { [string]: number } = {}
	if typeof(value) == "table" then
		for key, count in value do
			if typeof(key) == "string" and typeof(count) == "number" and count == count then
				counts[key] = count
			end
		end
	end
	return counts
end

-- Server -> client data is still checked; malformed payloads are ignored.
local function readSnapshot(payload: unknown): Snapshot?
	if typeof(payload) ~= "table" then
		return nil
	end
	local data = payload :: any
	if typeof(data.multiplier) ~= "number" or typeof(data.realmIndex) ~= "number" then
		return nil
	end
	return {
		herbs = readCounts(data.herbs),
		herbRates = readCounts(data.herbRates),
		pills = readCounts(data.pills),
		buffs = readCounts(data.buffs),
		multiplier = data.multiplier,
		realmIndex = data.realmIndex,
	}
end

-- The pill the server says it refined; nil unless it names a pill this client knows.
local function readRefine(value: unknown): FurnaceFX.Refine?
	if typeof(value) ~= "table" then
		return nil
	end
	local data = value :: any
	local pill = if typeof(data.pillId) == "string" then PillConfig.get(data.pillId) else nil
	if not pill then
		return nil
	end
	return {
		pill = pill,
		rarity = if typeof(data.rarity) == "string" then data.rarity else pill.rarity,
		fire = if typeof(data.fire) == "string" then data.fire else pill.fire,
		herbs = readCounts(data.herbs),
		held = if typeof(data.held) == "number" and data.held == data.held then math.floor(data.held) else 1,
	}
end

syncRemote.OnClientEvent:Connect(function(payload: unknown, notice: unknown)
	local data = readSnapshot(payload)
	local message: any = if typeof(notice) == "table" then notice else nil
	if message and typeof(message.text) == "string" then
		local ok = message.ok == true
		shortHerbs = if ok then {} else readCounts(message.missing)
		FurnaceFX.setStatus(furnace, string.sub(message.text, 1, 160), ok)
		local refine = if ok then readRefine(message.refine) else nil
		if refine and isOpen and IntroGate.isOpen(player) then
			FurnaceFX.play(furnace, refine, Viewport.isPhone())
		elseif not ok then
			FurnaceFX.stop(furnace, 0)
		end
	end
	if data then
		-- A refusal's shortfall is only true for the herb counts it was made against.
		local before = snapshot
		if not message and next(shortHerbs) and before then
			for herbId in shortHerbs do
				if data.herbs[herbId] ~= before.herbs[herbId] then
					shortHerbs = {}
					FurnaceFX.setStatus(furnace, IDLE_HINT, nil)
					break
				end
			end
		end
		snapshot = data
		snapshotClock = os.clock()
	end
	if isOpen and (data or message) then
		render()
	end
end)

if infoSeal then
	infoSeal.ZIndex = 20
end
FurnaceFX.setStatus(furnace, IDLE_HINT, nil)

task.spawn(function()
	while true do
		task.wait(1)
		if isOpen then
			updateSummary()
		end
	end
end)
