--!strict

-- Sect Hall: a quiet parchment panel to recruit, train and release disciples.
-- Display only: the client sends (action, characterId) and renders whatever the server syncs back.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Characters = require(ReplicatedStorage.Shared.Characters)
local Realms = require(ReplicatedStorage.Shared.Realms)
local SectConfig = require(ReplicatedStorage.Shared.SectConfig)
local MurimFrame = require(ReplicatedStorage.Shared.MurimFrame)
local InfoTip = require(ReplicatedStorage.Shared.InfoTip)
local PhoneSheet = require(ReplicatedStorage.Shared.PhoneSheet)
local Viewport = require(ReplicatedStorage.Shared.Viewport)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local PanelRouter = require(ReplicatedStorage.Shared.PanelRouter)

type Snapshot = SectConfig.Snapshot

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local folder = ReplicatedStorage:WaitForChild(SectConfig.REMOTES_FOLDER_NAME)
local actionRemote = folder:WaitForChild(SectConfig.ACTION_REMOTE_NAME) :: RemoteEvent
local syncRemote = folder:WaitForChild(SectConfig.SYNC_REMOTE_NAME) :: RemoteEvent

local Colors = UITheme.Colors
local Faces = UITheme.Faces
local Actions = SectConfig.Actions
local FADE = TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local SHOWN_POSITION = UDim2.new(1, -24, 1, -136)
local HIDDEN_POSITION = UDim2.new(1, -24, 1, -124)
local INK = Colors.Lacquer
local INK_SOFT = Colors.Lacquer:Lerp(Colors.ParchmentDim, 0.35)
local ROW_COLOR = Colors.Parchment:Lerp(Colors.ParchmentDim, 0.3)

local snapshot: Snapshot? = nil
local isOpen = false
local noticeToken = 0

local function corner(parent: GuiObject, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function stroke(parent: GuiObject, color: Color3, transparency: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Transparency = transparency
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function label(parent: Instance, text: string, props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.FontFace = Faces.Serif
	l.TextColor3 = INK
	l.TextSize = UITheme.Sizes.BodyText
	l.Text = text
	for key, value in props do
		(l :: any)[key] = value
	end
	l.Parent = parent
	return l
end

local function button(parent: Instance, text: string, primary: boolean, onActivated: () -> ()): TextButton
	local base = if primary then Colors.JadeDark else ROW_COLOR
	local b = Instance.new("TextButton")
	b.AutoButtonColor = false
	b.BackgroundColor3 = base
	b.FontFace = Faces.Button
	b.TextSize = UITheme.Sizes.SmallText
	b.TextColor3 = if primary then Colors.Parchment else INK
	b.Text = text
	b.Size = UDim2.fromOffset(84, 26)
	b.Parent = parent
	corner(b, 5)
	stroke(b, Colors.GoldMuted, if primary then 0.6 else 0.3)
	local hover = if primary then Colors.Jade:Lerp(Colors.JadeDark, 0.55) else Colors.Parchment
	b.MouseEnter:Connect(function()
		TweenService:Create(b, FADE, { BackgroundColor3 = hover }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(b, FADE, { BackgroundColor3 = base }):Play()
	end)
	b.Activated:Connect(onActivated)
	return b
end

-- Root ----------------------------------------------------------------------------

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SectUI"
screenGui.ResetOnSpawn = false
screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 4
screenGui.Parent = playerGui

local toggle = MurimFrame.dockButton(screenGui, playerGui, "Sect", "宗", "Sect")
InfoTip.attachDock(toggle, "Sect")

local panel = Instance.new("CanvasGroup")
panel.Name = "SectHall"
panel.AnchorPoint = Vector2.new(1, 1)
panel.Position = HIDDEN_POSITION
panel.Size = UDim2.fromOffset(360, 420)
panel.BackgroundColor3 = Colors.Parchment
panel.GroupTransparency = 1
panel.Active = true
panel.Parent = screenGui
local backdrop = PanelRouter.backdrop(screenGui, 0.7)
local sheet = PhoneSheet.attach({
	panel = panel,
	designSize = Vector2.new(360, 420),
	title = "Sect Hall",
	onClose = function()
		PanelRouter.close("Sect")
	end,
})
-- Inside the phone sheet the pavilion sits centred; on desktop it slides up from the dock corner.
local function restPosition(shown: boolean): UDim2
	if sheet.hosted() then
		return UDim2.fromScale(0.5, 0.5)
	end
	return if shown then SHOWN_POSITION else HIDDEN_POSITION
end
corner(panel, UITheme.Sizes.CornerRadius)
stroke(panel, Colors.GoldMuted, 0.2)

local rule = Instance.new("Frame")
rule.BorderSizePixel = 0
rule.BackgroundColor3 = Colors.JadeDark
rule.Size = UDim2.new(1, 0, 0, 4)
rule.Parent = panel

label(panel, "Sect Hall", {
	Position = UDim2.fromOffset(20, 16),
	Size = UDim2.new(1, -40, 0, 28),
	TextSize = UITheme.Sizes.TitleText,
})
InfoTip.attach(panel, "SectHall", UDim2.new(1, -30, 0, 30))
local summaryLabel = label(panel, "", {
	Position = UDim2.fromOffset(20, 46),
	Size = UDim2.new(1, -40, 0, 18),
	TextColor3 = Colors.JadeDark,
	TextSize = UITheme.Sizes.SmallText + 1,
})
local hintLabel = label(panel, "", {
	Position = UDim2.fromOffset(20, 66),
	Size = UDim2.new(1, -40, 0, 16),
	TextColor3 = INK_SOFT,
	TextSize = UITheme.Sizes.SmallText,
})

local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(16, 92)
list.Size = UDim2.new(1, -32, 1, -136)
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollBarThickness = 3
list.ScrollBarImageColor3 = Colors.GoldMuted
list.Parent = panel

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 6)
layout.Parent = list

local noticeLabel = label(panel, "", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 20, 1, -12),
	Size = UDim2.new(1, -40, 0, 28),
	TextWrapped = true,
	TextColor3 = INK_SOFT,
	TextSize = UITheme.Sizes.SmallText,
	TextTransparency = 1,
})

-- Rendering -------------------------------------------------------------------------

local function sectionHeader(text: string, order: number)
	label(list, text, {
		Size = UDim2.new(1, 0, 0, 20),
		TextColor3 = Colors.GoldMuted:Lerp(INK, 0.35),
		TextSize = UITheme.Sizes.SmallText,
		LayoutOrder = order,
	})
end

local function characterRow(characterId: string, order: number, detail: string): Frame?
	local character = Characters.get(characterId)
	if not character then
		return nil
	end
	local row = Instance.new("Frame")
	row.Name = characterId
	row.BackgroundColor3 = ROW_COLOR
	row.BackgroundTransparency = 0.35
	row.Size = UDim2.new(1, -6, 0, 54)
	row.LayoutOrder = order
	row.Parent = list
	corner(row, 6)

	local emblem = label(row, character.emblem, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.fromOffset(36, 36),
		BackgroundTransparency = 0.1,
		BackgroundColor3 = character.accentColor:Lerp(INK, 0.45),
		TextColor3 = Colors.Parchment,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 22,
	})
	corner(emblem, 4)

	label(row, character.name, {
		Position = UDim2.fromOffset(54, 8),
		Size = UDim2.new(1, -150, 0, 20),
	})
	label(row, detail, {
		Position = UDim2.fromOffset(54, 28),
		Size = UDim2.new(1, -150, 0, 18),
		TextColor3 = INK_SOFT,
		TextSize = UITheme.Sizes.SmallText,
	})
	return row
end

local function placeButtons(row: Frame, buttons: { TextButton })
	for index, b in buttons do
		b.AnchorPoint = Vector2.new(1, 0.5)
		local count = #buttons
		local y = if count == 1 then 0.5 else (index - 0.5) / count
		b.Position = UDim2.new(1, -8, y, 0)
		b.Size = if count == 1 then UDim2.fromOffset(84, 26) else UDim2.fromOffset(84, 21)
		if Viewport.isPhone() then
			-- Touch-sized and 8px apart: Train must never be mistaken for Release.
			b.Size = UDim2.fromOffset(84, Viewport.TOUCH_MIN)
			row.Size = UDim2.new(1, -6, 0, math.max(54, count * (Viewport.TOUCH_MIN + Viewport.GAP_MIN)))
		end
		b.Parent = row
	end
end

local function send(action: string, characterId: string?)
	actionRemote:FireServer(action, characterId)
end

local function render()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local data = snapshot
	if not data then
		summaryLabel.Text = "Gathering the sect..."
		hintLabel.Text = ""
		return
	end

	summaryLabel.Text = `Seats {#data.disciples}/{data.slots}  ·  +{SectConfig.formatRate(data.qiPerSecond)} Qi/s`
	local nextRealm = if data.nextSlotRealm then Realms[data.nextSlotRealm] else nil
	hintLabel.Text = if nextRealm then `Another seat opens at {nextRealm.name}.` else "Every seat in the hall is open."

	local order = 0
	sectionHeader("Disciples", order)
	for _, disciple in data.disciples do
		order += 1
		local rate = SectConfig.formatRate(disciple.qiPerSecond)
		local row = characterRow(disciple.characterId, order, `Level {disciple.level}  ·  +{rate} Qi/s`)
		if row then
			local cost = disciple.levelUpCost
			local train = button(row, if cost then `Train · {cost}` else "Mastered", cost ~= nil, function()
				if cost then
					send(Actions.LevelUp, disciple.characterId)
				end
			end)
			local release = button(row, "Release", false, function()
				send(Actions.Dismiss, disciple.characterId)
			end)
			placeButtons(row, { train, release })
		end
	end
	if #data.disciples == 0 then
		order += 1
		label(list, "The hall is empty. Invite a companion below.", {
			Size = UDim2.new(1, 0, 0, 20),
			TextColor3 = INK_SOFT,
			TextSize = UITheme.Sizes.SmallText,
			LayoutOrder = order,
		})
	end

	order += 1
	sectionHeader("Awaiting your call", order)
	local seatsFull = #data.disciples >= data.slots
	for _, characterId in data.candidates do
		order += 1
		local character = Characters.get(characterId)
		local rarity = if character then character.rarity else ""
		local base = SectConfig.getDiscipleQiPerSecond(characterId, 1)
		local row = characterRow(characterId, order, `{rarity}  ·  +{SectConfig.formatRate(base)} Qi/s`)
		if row then
			local recruit = button(row, "Recruit", not seatsFull, function()
				send(Actions.Recruit, characterId)
			end)
			placeButtons(row, { recruit })
		end
	end
	if #data.candidates == 0 then
		order += 1
		label(list, "Companions you summon will appear here.", {
			Size = UDim2.new(1, 0, 0, 20),
			TextColor3 = INK_SOFT,
			TextSize = UITheme.Sizes.SmallText,
			LayoutOrder = order,
		})
	end
end

local function showNotice(text: string, ok: boolean)
	noticeToken += 1
	local token = noticeToken
	noticeLabel.Text = text
	noticeLabel.TextColor3 = if ok then Colors.JadeDark else Colors.Cinnabar
	TweenService:Create(noticeLabel, FADE, { TextTransparency = 0 }):Play()
	task.delay(4, function()
		if token == noticeToken then
			TweenService:Create(noticeLabel, FADE, { TextTransparency = 1 }):Play()
		end
	end)
end

local function setOpen(open: boolean)
	isOpen = open
	if open then
		render()
		send(Actions.Sync)
		TweenService:Create(panel, FADE, { GroupTransparency = 0, Position = restPosition(true) }):Play()
	else
		TweenService:Create(panel, FADE, { GroupTransparency = 1, Position = restPosition(false) }):Play()
	end
end

PanelRouter.register("Sect", {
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

-- Server -> client data is still checked; malformed payloads are ignored.
local function readSnapshot(payload: unknown): Snapshot?
	if typeof(payload) ~= "table" then
		return nil
	end
	local data = payload :: any
	if
		typeof(data.slots) ~= "number"
		or typeof(data.qiPerSecond) ~= "number"
		or typeof(data.disciples) ~= "table"
		or typeof(data.candidates) ~= "table"
	then
		return nil
	end
	local disciples: { SectConfig.DiscipleView } = {}
	for _, d in data.disciples do
		if typeof(d) == "table" and typeof(d.characterId) == "string" and typeof(d.level) == "number" then
			table.insert(disciples, {
				characterId = d.characterId,
				level = d.level,
				qiPerSecond = if typeof(d.qiPerSecond) == "number" then d.qiPerSecond else 0,
				levelUpCost = if typeof(d.levelUpCost) == "number" then d.levelUpCost else nil,
			})
		end
	end
	local candidates: { string } = {}
	for _, id in data.candidates do
		if typeof(id) == "string" then
			table.insert(candidates, id)
		end
	end
	return {
		slots = data.slots,
		nextSlotRealm = if typeof(data.nextSlotRealm) == "number" then data.nextSlotRealm else nil,
		qiPerSecond = data.qiPerSecond,
		disciples = disciples,
		candidates = candidates,
	}
end

syncRemote.OnClientEvent:Connect(function(payload: unknown, notice: unknown)
	local data = readSnapshot(payload)
	if data then
		snapshot = data
		if isOpen then
			render()
		end
	end
	if typeof(notice) == "table" and typeof((notice :: any).text) == "string" then
		showNotice(string.sub((notice :: any).text, 1, 160), (notice :: any).ok == true)
	end
end)
