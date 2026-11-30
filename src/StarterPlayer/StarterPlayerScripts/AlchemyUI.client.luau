--!strict

-- Alchemy Pavilion: a quiet parchment panel showing the spirit garden and the pill furnace.
-- Display only: the client sends (action, pillId) and renders whatever the server syncs back.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local AlchemyConfig = require(ReplicatedStorage.Shared.AlchemyConfig)
local CharacterArt = require(ReplicatedStorage.Shared.CharacterArt)
local HerbConfig = require(ReplicatedStorage.Shared.HerbConfig)
local MurimVFX = require(ReplicatedStorage.Shared.MurimVFX)
local OfflineGainsConfig = require(ReplicatedStorage.Shared.OfflineGainsConfig)
local PillConfig = require(ReplicatedStorage.Shared.PillConfig)
local Realms = require(ReplicatedStorage.Shared.Realms)
local UITheme = require(ReplicatedStorage.Shared.UITheme)

type Snapshot = AlchemyConfig.Snapshot

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local folder = ReplicatedStorage:WaitForChild(AlchemyConfig.REMOTES_FOLDER_NAME)
local actionRemote = folder:WaitForChild(AlchemyConfig.ACTION_REMOTE_NAME) :: RemoteEvent
local syncRemote = folder:WaitForChild(AlchemyConfig.SYNC_REMOTE_NAME) :: RemoteEvent

local Colors = UITheme.Colors
local Fonts = UITheme.Fonts
local Actions = AlchemyConfig.Actions
local FADE = TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
-- Sits left of the Sect button (Codex is below Sect) so the bottom-right stack stays clear.
local BUTTON_POSITION = UDim2.new(1, -168, 1, -80)
local SHOWN_POSITION = UDim2.new(1, -168, 1, -136)
local HIDDEN_POSITION = UDim2.new(1, -168, 1, -124)
local INK = Colors.Lacquer
local INK_SOFT = Colors.Lacquer:Lerp(Colors.ParchmentDim, 0.35)
local ROW_COLOR = Colors.Parchment:Lerp(Colors.ParchmentDim, 0.3)

local snapshot: Snapshot? = nil
local snapshotClock = os.clock()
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
	l.Font = Fonts.Serif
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
	b.Font = Fonts.Button
	b.TextSize = UITheme.Sizes.SmallText
	b.TextColor3 = if primary then Colors.Parchment else INK
	b.Text = text
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Size = UDim2.fromOffset(72, 22)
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
screenGui.Name = "AlchemyUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 4
screenGui.Parent = playerGui

local toggle = Instance.new("TextButton")
toggle.Name = "AlchemyButton"
toggle.AnchorPoint = Vector2.new(1, 1)
toggle.Position = BUTTON_POSITION
toggle.Size = UDim2.fromOffset(132, 44)
toggle.BackgroundColor3 = Colors.Lacquer
toggle.AutoButtonColor = false
toggle.Text = ""
toggle.Parent = screenGui
corner(toggle, 6)
local toggleStroke = stroke(toggle, Colors.GoldMuted, 0.35)

local toggleSeal = CharacterArt.BuildSealStamp("丹")
toggleSeal.AnchorPoint = Vector2.new(0, 0.5)
toggleSeal.Position = UDim2.new(0, 9, 0.5, 0)
toggleSeal.Size = UDim2.fromOffset(28, 28)
toggleSeal.Rotation = 3
toggleSeal.Parent = toggle

label(toggle, "Alchemy", {
	Position = UDim2.fromOffset(42, 0),
	Size = UDim2.new(1, -48, 1, 0),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextColor3 = Colors.Parchment,
	TextSize = 20,
})

toggle.MouseEnter:Connect(function()
	TweenService:Create(toggleStroke, FADE, { Transparency = 0 }):Play()
end)
toggle.MouseLeave:Connect(function()
	TweenService:Create(toggleStroke, FADE, { Transparency = 0.35 }):Play()
end)

local panel = Instance.new("CanvasGroup")
panel.Name = "AlchemyPavilion"
panel.AnchorPoint = Vector2.new(1, 1)
panel.Position = HIDDEN_POSITION
panel.Size = UDim2.fromOffset(360, 440)
panel.BackgroundColor3 = Colors.Parchment
panel.GroupTransparency = 1
panel.Visible = false
panel.Parent = screenGui
corner(panel, UITheme.Sizes.CornerRadius)
stroke(panel, Colors.GoldMuted, 0.2)

local rule = Instance.new("Frame")
rule.BorderSizePixel = 0
rule.BackgroundColor3 = Colors.GoldMuted
rule.BackgroundTransparency = 0.2
rule.Size = UDim2.new(1, 0, 0, 4)
rule.Parent = panel

label(panel, "Alchemy Pavilion", {
	Position = UDim2.fromOffset(20, 16),
	Size = UDim2.new(1, -40, 0, 28),
	TextSize = UITheme.Sizes.TitleText,
})
local summaryLabel = label(panel, "", {
	Position = UDim2.fromOffset(20, 46),
	Size = UDim2.new(1, -40, 0, 18),
	TextColor3 = Colors.JadeDark,
	TextSize = UITheme.Sizes.SmallText + 1,
})
label(
	panel,
	`Herbs keep ripening while you are away (up to {OfflineGainsConfig.formatDuration(HerbConfig.OFFLINE_MAX_SECONDS)}).`,
	{
		Position = UDim2.fromOffset(20, 66),
		Size = UDim2.new(1, -40, 0, 16),
		TextColor3 = INK_SOFT,
		TextSize = UITheme.Sizes.SmallText,
	}
)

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

local function row(order: number, height: number, glyph: string, title: string, lines: { string }): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = ROW_COLOR
	frame.BackgroundTransparency = 0.35
	frame.Size = UDim2.new(1, -6, 0, height)
	frame.LayoutOrder = order
	frame.Parent = list
	corner(frame, 6)

	local tile = label(frame, glyph, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.fromOffset(30, 30),
		BackgroundTransparency = 0.1,
		BackgroundColor3 = Colors.JadeDark:Lerp(INK, 0.45),
		TextColor3 = Colors.Parchment,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 18,
	})
	corner(tile, 4)

	label(frame, title, {
		Position = UDim2.fromOffset(46, 4),
		Size = UDim2.new(1, -130, 0, 18),
		TextSize = UITheme.Sizes.SmallText + 1,
	})
	for index, line in lines do
		label(frame, line, {
			Position = UDim2.fromOffset(46, 4 + index * 17),
			Size = UDim2.new(1, -130, 0, 16),
			TextColor3 = INK_SOFT,
			TextSize = UITheme.Sizes.SmallText - 1,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
	end
	return frame
end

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
			table.insert(parts, `{needed} {herb.glyph}`)
		end
	end
	table.insert(parts, `{pill.coins} Coins`)
	return table.concat(parts, "  ·  ")
end

local function send(action: string, pillId: string?)
	actionRemote:FireServer(action, pillId)
end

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
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	updateSummary()
	local data = snapshot
	if not data then
		return
	end

	local order = 0
	sectionHeader("Spirit Garden", order)
	for _, herb in HerbConfig.List do
		order += 1
		local rate = data.herbRates[herb.id] or 0
		local detail = if rate > 0
			then `{data.herbs[herb.id] or 0} / {HerbConfig.MAX_STORED}  ·  +{math.floor(rate * 10 + 0.5) / 10}/h`
			else `Ripens at {(Realms[herb.unlockRealm] or Realms[1]).name}`
		row(order, 42, herb.glyph, `{herb.name}  ·  {herb.rarity}`, { detail })
	end

	order += 1
	sectionHeader("Pill Furnace", order)
	for _, pill in PillConfig.List do
		order += 1
		local held = data.pills[pill.id] or 0
		local frame = row(order, 60, pill.glyph, `{pill.name}  ·  held {held}`, {
			describeEffect(pill),
			describeRecipe(pill),
		})
		local refine = button(frame, "Refine", true, function()
			send(Actions.Craft, pill.id)
		end)
		refine.Position = UDim2.new(1, -8, 0.3, 0)
		local take = button(frame, "Take", false, function()
			send(Actions.Consume, pill.id)
		end)
		take.Position = UDim2.new(1, -8, 0.72, 0)
		take.TextTransparency = if held > 0 then 0 else 0.5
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
		panel.Visible = true
		render()
		send(Actions.Sync)
		TweenService:Create(panel, FADE, { GroupTransparency = 0, Position = SHOWN_POSITION }):Play()
	else
		local fade = TweenService:Create(panel, FADE, { GroupTransparency = 1, Position = HIDDEN_POSITION })
		fade.Completed:Connect(function()
			if not isOpen then
				panel.Visible = false
			end
		end)
		fade:Play()
	end
end

toggle.Activated:Connect(function()
	setOpen(not isOpen)
end)

local function readCounts(value: any): { [string]: number }
	local counts: { [string]: number } = {}
	if typeof(value) == "table" then
		for key, count in value do
			if typeof(key) == "string" and typeof(count) == "number" then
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

syncRemote.OnClientEvent:Connect(function(payload: unknown, notice: unknown)
	local data = readSnapshot(payload)
	if data then
		snapshot = data
		snapshotClock = os.clock()
		if isOpen then
			render()
		end
	end
	if typeof(notice) == "table" and typeof((notice :: any).text) == "string" then
		local ok = (notice :: any).ok == true
		showNotice(string.sub((notice :: any).text, 1, 160), ok)
		local effect = (notice :: any).effect
		if ok and isOpen and (effect == "craft" or effect == "consume") then
			MurimVFX.PlayInkRipple(panel, if effect == "craft" then Colors.GoldMuted else MurimVFX.Colors.Jade, 1.4)
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(1)
		if isOpen then
			updateSummary()
		end
	end
end)
