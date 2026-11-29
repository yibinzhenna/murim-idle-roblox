--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Gear = require(ReplicatedStorage.Shared.Gear)
local StoryActs = require(ReplicatedStorage.Shared.StoryActs)
local StoryEconomyNet = require(ReplicatedStorage.Shared.StoryEconomyNet)
local UITheme = require(ReplicatedStorage.Shared.UITheme)

type Snapshot = StoryEconomyNet.Snapshot
type Notice = StoryEconomyNet.Notice

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Palette = {
	Lacquer = Color3.fromRGB(13, 12, 15),
	LacquerRaised = Color3.fromRGB(23, 21, 26),
	LacquerHover = Color3.fromRGB(33, 30, 37),
	Jade = Color3.fromRGB(96, 170, 138),
	JadeHover = Color3.fromRGB(116, 190, 158),
	JadeMuted = Color3.fromRGB(58, 108, 90),
	Gold = Color3.fromRGB(190, 158, 92),
	GoldDim = Color3.fromRGB(128, 108, 70),
	Paper = Color3.fromRGB(236, 230, 216),
	PaperDim = Color3.fromRGB(158, 152, 140),
	Cinnabar = Color3.fromRGB(170, 78, 66),
}

local Fonts = {
	Title = UITheme.Fonts.Title,
	Body = UITheme.Fonts.Body,
	Prose = Enum.Font.Garamond,
}

local ROMAN = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X" }
local EASE = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local PANEL_SIZE = Vector2.new(640, 480)
local PANEL_POSITION = UDim2.new(0, 20, 1, -80)

type PageName = string

local snapshot: Snapshot? = nil
local activePage: PageName? = nil
local selectedActNumber = 1
local selectedEpisodeId: string? = nil
local selectedCharacterId = Gear.Characters[1].id
local useScroll = false
local toastToken = 0

-- Small UI construction helpers ------------------------------------------------

local function tween(instance: Instance, props: { [string]: any }, info: TweenInfo?): Tween
	local t = TweenService:Create(instance, info or EASE, props)
	t:Play()
	return t
end

local function corner(parent: GuiObject, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 6)
	c.Parent = parent
end

local function stroke(parent: GuiObject, color: Color3, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = 1
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function pad(parent: GuiObject, px: number)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, px)
	p.PaddingBottom = UDim.new(0, px)
	p.PaddingLeft = UDim.new(0, px)
	p.PaddingRight = UDim.new(0, px)
	p.Parent = parent
end

local function listLayout(parent: GuiObject, direction: Enum.FillDirection, spacing: number): UIListLayout
	local l = Instance.new("UIListLayout")
	l.FillDirection = direction
	l.Padding = UDim.new(0, spacing)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	l.Parent = parent
	return l
end

local function frame(parent: Instance, size: UDim2, position: UDim2?, color: Color3?): Frame
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = position or UDim2.fromOffset(0, 0)
	f.BorderSizePixel = 0
	if color then
		f.BackgroundColor3 = color
	else
		f.BackgroundTransparency = 1
	end
	f.Parent = parent
	return f
end

type LabelOptions = {
	color: Color3?,
	font: Enum.Font?,
	textSize: number?,
	xAlign: Enum.TextXAlignment?,
	yAlign: Enum.TextYAlignment?,
	autoY: boolean?,
	position: UDim2?,
	order: number?,
}

local function label(parent: Instance, text: string, size: UDim2, options: LabelOptions?): TextLabel
	local opts: LabelOptions = options or {}
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = opts.position or UDim2.fromOffset(0, 0)
	l.Text = text
	l.TextColor3 = opts.color or Palette.Paper
	l.Font = opts.font or Fonts.Body
	l.TextSize = opts.textSize or UITheme.Sizes.SmallText
	l.TextXAlignment = opts.xAlign or Enum.TextXAlignment.Left
	l.TextYAlignment = opts.yAlign or Enum.TextYAlignment.Center
	l.TextWrapped = true
	l.LayoutOrder = opts.order or 0
	if opts.autoY then
		l.AutomaticSize = Enum.AutomaticSize.Y
	end
	l.Parent = parent
	return l
end

type ButtonStyle = "primary" | "ghost" | "disabled"

local function styleButton(button: TextButton, buttonStroke: UIStroke, style: ButtonStyle)
	button:SetAttribute("Style", style)
	button.AutoButtonColor = false
	if style == "primary" then
		button.BackgroundColor3 = Palette.Jade
		button.TextColor3 = Palette.Lacquer
		buttonStroke.Color = Palette.JadeMuted
	elseif style == "ghost" then
		button.BackgroundColor3 = Palette.LacquerRaised
		button.TextColor3 = Palette.Gold
		buttonStroke.Color = Palette.GoldDim
	else
		button.BackgroundColor3 = Palette.LacquerRaised
		button.TextColor3 = Palette.PaperDim
		buttonStroke.Color = Palette.LacquerHover
	end
end

local function button(parent: Instance, text: string, size: UDim2, style: ButtonStyle, onActivate: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.BorderSizePixel = 0
	b.Text = text
	b.Font = Fonts.Title
	b.TextSize = UITheme.Sizes.SmallText
	b.Parent = parent
	corner(b, 5)
	local s = stroke(b, Palette.GoldDim, 0.2)
	styleButton(b, s, style)

	local function restingColor(): Color3
		return if b:GetAttribute("Style") == "primary" then Palette.Jade else Palette.LacquerRaised
	end
	b.MouseEnter:Connect(function()
		if b:GetAttribute("Style") == "disabled" then
			return
		end
		local hover = if b:GetAttribute("Style") == "primary" then Palette.JadeHover else Palette.LacquerHover
		tween(b, { BackgroundColor3 = hover })
	end)
	b.MouseLeave:Connect(function()
		tween(b, { BackgroundColor3 = restingColor() })
	end)
	b.Activated:Connect(function()
		if b:GetAttribute("Style") ~= "disabled" then
			onActivate()
		end
	end)
	return b
end

local function clearChildren(parent: Instance)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function formatNumber(value: number): string
	local text = tostring(math.floor(value))
	local formatted = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if formatted:sub(1, 1) == "," then
		formatted = formatted:sub(2)
	end
	return formatted
end

local function fire(remoteName: string, ...: any)
	StoryEconomyNet.getRemote(remoteName):FireServer(...)
end

-- Root -------------------------------------------------------------------------

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "StoryEconomyUI"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 5
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Toggle bar (bottom-left) --------------------------------------------------------

local bar = frame(screenGui, UDim2.fromOffset(0, 48), UDim2.new(0, 20, 1, -20), Palette.Lacquer)
bar.Name = "ToggleBar"
bar.AnchorPoint = Vector2.new(0, 1)
bar.AutomaticSize = Enum.AutomaticSize.X
bar.BackgroundTransparency = 0.05
corner(bar, 8)
stroke(bar, Palette.GoldDim, 0.35)
local barPadding = Instance.new("UIPadding")
barPadding.PaddingLeft = UDim.new(0, 8)
barPadding.PaddingRight = UDim.new(0, 12)
barPadding.Parent = bar
listLayout(bar, Enum.FillDirection.Horizontal, 6)

local tabButtons: { [PageName]: TextButton } = {}
local setPage: (page: PageName?) -> ()

for index, page in { "Story", "Gear", "Shop" } do
	local tab = button(bar, page, UDim2.fromOffset(78, 32), "ghost", function()
		setPage(if activePage == page then nil else page)
	end)
	tab.LayoutOrder = index
	tabButtons[page] = tab
end

local divider = frame(bar, UDim2.fromOffset(1, 26), nil, Palette.GoldDim)
divider.BackgroundTransparency = 0.5
divider.LayoutOrder = 10

local function currencyChip(order: number, dotColor: Color3, caption: string): TextLabel
	local chip = frame(bar, UDim2.fromOffset(112, 32))
	chip.LayoutOrder = order
	local dot = frame(chip, UDim2.fromOffset(10, 10), UDim2.new(0, 6, 0.5, -5), dotColor)
	corner(dot, 5)
	label(chip, caption, UDim2.fromOffset(40, 32), {
		position = UDim2.fromOffset(22, 0),
		color = Palette.PaperDim,
		textSize = 12,
	})
	return label(chip, "—", UDim2.fromOffset(52, 32), {
		position = UDim2.fromOffset(60, 0),
		font = Fonts.Title,
		textSize = 15,
		xAlign = Enum.TextXAlignment.Right,
	})
end

local coinsValue = currencyChip(11, Palette.Gold, "Coins")
local gemsValue = currencyChip(12, Palette.Jade, "Gems")

-- Panel ---------------------------------------------------------------------------

local panel = Instance.new("CanvasGroup")
panel.Name = "Panel"
panel.Size = UDim2.fromOffset(PANEL_SIZE.X, PANEL_SIZE.Y)
panel.AnchorPoint = Vector2.new(0, 1)
panel.Position = PANEL_POSITION
panel.BackgroundColor3 = Palette.Lacquer
panel.BorderSizePixel = 0
panel.GroupTransparency = 1
panel.Visible = false
panel.Parent = screenGui
corner(panel, 10)
stroke(panel, Palette.GoldDim, 0.25)
pad(panel, 16)

local headerTitle = label(panel, "", UDim2.new(1, -40, 0, 26), {
	font = Fonts.Title,
	textSize = 20,
	color = Palette.Gold,
})
local headerSubtitle = label(panel, "", UDim2.new(1, -40, 0, 18), {
	position = UDim2.fromOffset(0, 26),
	color = Palette.PaperDim,
	textSize = 13,
})
local headerRule = frame(panel, UDim2.new(1, 0, 0, 1), UDim2.fromOffset(0, 52), Palette.GoldDim)
headerRule.BackgroundTransparency = 0.6

local closeButton = button(panel, "×", UDim2.fromOffset(30, 30), "ghost", function()
	setPage(nil)
end)
closeButton.Position = UDim2.new(1, -30, 0, 0)
closeButton.TextSize = 20

local body = frame(panel, UDim2.new(1, 0, 1, -64), UDim2.fromOffset(0, 64))

local pages: { [PageName]: Frame } = {
	Story = frame(body, UDim2.fromScale(1, 1)),
	Gear = frame(body, UDim2.fromScale(1, 1)),
	Shop = frame(body, UDim2.fromScale(1, 1)),
}

-- Toast -------------------------------------------------------------------------

local toast = Instance.new("CanvasGroup")
toast.Name = "Toast"
toast.Size = UDim2.fromOffset(420, 64)
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, 24)
toast.BackgroundColor3 = Palette.Lacquer
toast.BorderSizePixel = 0
toast.GroupTransparency = 1
toast.Visible = false
toast.Parent = screenGui
corner(toast, 8)
stroke(toast, Palette.GoldDim, 0.35)
local toastAccent = frame(toast, UDim2.new(0, 3, 1, -16), UDim2.fromOffset(10, 8), Palette.Gold)
local toastTitle = label(toast, "", UDim2.new(1, -34, 0, 22), {
	position = UDim2.fromOffset(22, 8),
	font = Fonts.Title,
	textSize = 15,
	color = Palette.Gold,
})
local toastText = label(toast, "", UDim2.new(1, -34, 0, 26), {
	position = UDim2.fromOffset(22, 30),
	textSize = 13,
	color = Palette.Paper,
	yAlign = Enum.TextYAlignment.Top,
})

local function showNotice(notice: Notice)
	local accent = Palette.Jade
	if notice.kind == "victory" then
		accent = Palette.Gold
	elseif notice.kind == "defeat" or notice.kind == "error" then
		accent = Palette.Cinnabar
	end
	toastAccent.BackgroundColor3 = accent
	toastTitle.TextColor3 = accent
	toastTitle.Text = notice.title
	toastText.Text = notice.text

	toastToken += 1
	local token = toastToken
	toast.Visible = true
	toast.Position = UDim2.new(0.5, 0, 0, 14)
	tween(toast, { GroupTransparency = 0, Position = UDim2.new(0.5, 0, 0, 24) })
	task.delay(2.8, function()
		if token ~= toastToken then
			return
		end
		tween(toast, { GroupTransparency = 1 }).Completed:Connect(function()
			if token == toastToken then
				toast.Visible = false
			end
		end)
	end)
end

-- Story page --------------------------------------------------------------------

local storyPage = pages.Story
local actTabs = frame(storyPage, UDim2.new(1, 0, 0, 32))
listLayout(actTabs, Enum.FillDirection.Horizontal, 8)
local episodeList = Instance.new("ScrollingFrame")
episodeList.Size = UDim2.new(0, 232, 1, -44)
episodeList.Position = UDim2.fromOffset(0, 44)
episodeList.BackgroundTransparency = 1
episodeList.BorderSizePixel = 0
episodeList.ScrollBarThickness = 3
episodeList.ScrollBarImageColor3 = Palette.GoldDim
episodeList.AutomaticCanvasSize = Enum.AutomaticSize.Y
episodeList.CanvasSize = UDim2.fromOffset(0, 0)
episodeList.Parent = storyPage

local detail = frame(storyPage, UDim2.new(1, -244, 1, -44), UDim2.fromOffset(244, 44), Palette.LacquerRaised)
corner(detail, 8)
stroke(detail, Palette.GoldDim, 0.6)
pad(detail, 14)
local detailContent = frame(detail, UDim2.new(1, 0, 1, -44))
local detailLayout = listLayout(detailContent, Enum.FillDirection.Vertical, 6)
detailLayout.VerticalAlignment = Enum.VerticalAlignment.Top
local battleButton = button(detail, "Battle", UDim2.new(1, 0, 0, 36), "primary", function()
	if selectedEpisodeId then
		fire(StoryEconomyNet.ClearEpisode, selectedEpisodeId)
	end
end)
battleButton.AnchorPoint = Vector2.new(0, 1)
battleButton.Position = UDim2.fromScale(0, 1)

local function defaultEpisodeFor(actNumber: number, cleared: { [string]: number }): string?
	local act = StoryActs.getAct(actNumber)
	if not act then
		return nil
	end
	local fallback = act.episodes[1].id
	for _, episode in act.episodes do
		if StoryActs.isUnlocked(cleared, episode.id) then
			fallback = episode.id
			if (cleared[episode.id] or 0) == 0 then
				return episode.id
			end
		end
	end
	return fallback
end

local function renderStory()
	local state = snapshot
	if not state then
		return
	end
	local cleared = state.clearedEpisodes

	clearChildren(actTabs)
	for _, act in StoryActs.Acts do
		local isSelected = act.actNumber == selectedActNumber
		local suffix = if state.clearedActs[act.id] then " · Cleared" else ""
		local tab = button(
			actTabs,
			`Act {ROMAN[act.actNumber] or act.actNumber} · {act.title}{suffix}`,
			UDim2.fromOffset(290, 32),
			if isSelected then "primary" else "ghost",
			function()
				selectedActNumber = act.actNumber
				selectedEpisodeId = defaultEpisodeFor(act.actNumber, cleared)
				renderStory()
			end
		)
		tab.LayoutOrder = act.actNumber
		tab.TextSize = 13
	end

	local act = StoryActs.getAct(selectedActNumber)
	if not act then
		return
	end
	local selectedEpisode = if selectedEpisodeId then StoryActs.getEpisode(selectedEpisodeId) else nil
	if not selectedEpisode or selectedEpisode.actNumber ~= selectedActNumber then
		selectedEpisodeId = defaultEpisodeFor(selectedActNumber, cleared)
		selectedEpisode = if selectedEpisodeId then StoryActs.getEpisode(selectedEpisodeId) else nil
	end

	clearChildren(episodeList)
	local listLayoutInstance = episodeList:FindFirstChildOfClass("UIListLayout")
	if not listLayoutInstance then
		local l = listLayout(episodeList, Enum.FillDirection.Vertical, 6)
		l.VerticalAlignment = Enum.VerticalAlignment.Top
	end

	for _, episode in act.episodes do
		local unlocked = StoryActs.isUnlocked(cleared, episode.id)
		local clears = cleared[episode.id] or 0
		local isSelected = selectedEpisode ~= nil and selectedEpisode.id == episode.id

		local row = Instance.new("TextButton")
		row.Size = UDim2.new(1, -6, 0, 54)
		row.LayoutOrder = episode.episodeNumber
		row.Text = ""
		row.AutoButtonColor = false
		row.BorderSizePixel = 0
		row.BackgroundColor3 = if isSelected then Palette.LacquerHover else Palette.LacquerRaised
		row.Parent = episodeList
		corner(row, 6)
		stroke(row, if isSelected then Palette.Gold else Palette.GoldDim, if isSelected then 0.2 else 0.75)

		local indicatorColor = if clears > 0
			then Palette.Jade
			elseif unlocked then Palette.Gold
			else Palette.LacquerHover
		frame(row, UDim2.new(0, 3, 1, -16), UDim2.fromOffset(8, 8), indicatorColor)

		label(row, `{episode.episodeNumber}. {episode.title}`, UDim2.new(1, -24, 0, 22), {
			position = UDim2.fromOffset(18, 7),
			font = Fonts.Title,
			textSize = 13,
			color = if unlocked then Palette.Paper else Palette.PaperDim,
		})
		local status = if clears > 0 then `Cleared ×{clears}` elseif unlocked then "Available" else "Sealed"
		label(row, `{status}  ·  Power {episode.recommendedPower}`, UDim2.new(1, -24, 0, 18), {
			position = UDim2.fromOffset(18, 29),
			textSize = 12,
			color = if clears > 0 then Palette.Jade elseif unlocked then Palette.Gold else Palette.PaperDim,
		})

		row.MouseEnter:Connect(function()
			if not isSelected then
				tween(row, { BackgroundColor3 = Palette.LacquerHover })
			end
		end)
		row.MouseLeave:Connect(function()
			if not isSelected then
				tween(row, { BackgroundColor3 = Palette.LacquerRaised })
			end
		end)
		row.Activated:Connect(function()
			selectedEpisodeId = episode.id
			renderStory()
		end)
	end

	clearChildren(detailContent)
	if not selectedEpisode then
		return
	end
	local episode = selectedEpisode
	local unlocked = StoryActs.isUnlocked(cleared, episode.id)
	local clears = cleared[episode.id] or 0

	label(
		detailContent,
		`ACT {ROMAN[episode.actNumber] or episode.actNumber}  ·  EPISODE {episode.episodeNumber}`,
		UDim2.new(1, 0, 0, 14),
		{ textSize = 11, color = Palette.GoldDim, font = Fonts.Title, order = 1 }
	)
	label(detailContent, episode.title, UDim2.fromScale(1, 0), {
		autoY = true,
		font = Fonts.Title,
		textSize = 19,
		color = Palette.Gold,
		order = 2,
	})
	label(detailContent, episode.synopsis, UDim2.fromScale(1, 0), {
		autoY = true,
		textSize = 13,
		color = Palette.PaperDim,
		order = 3,
	})
	local rule = frame(detailContent, UDim2.new(1, 0, 0, 1), nil, Palette.GoldDim)
	rule.BackgroundTransparency = 0.65
	rule.LayoutOrder = 4

	local vignette = if unlocked
		then table.concat(episode.vignette, "\n")
		else "The path ahead is veiled in mist. Clear the previous episode to continue the tale."
	label(detailContent, vignette, UDim2.fromScale(1, 0), {
		autoY = true,
		font = Fonts.Prose,
		textSize = 17,
		color = Palette.Paper,
		yAlign = Enum.TextYAlignment.Top,
		order = 5,
	})

	local meetsPower = state.powerRating >= episode.recommendedPower
	label(
		detailContent,
		`Recommended Power {episode.recommendedPower}  ·  Yours {state.powerRating}`,
		UDim2.new(1, 0, 0, 18),
		{ textSize = 13, color = if meetsPower then Palette.Jade else Palette.Cinnabar, order = 6 }
	)
	local rewardText = if clears == 0
		then `First clear: {formatNumber(episode.firstClearCoins)} Coins · {episode.firstClearGems} Gems`
		else `Replay: {formatNumber(episode.repeatCoins)} Coins`
	label(detailContent, rewardText, UDim2.new(1, 0, 0, 18), { textSize = 13, color = Palette.Gold, order = 7 })

	local battleStroke = battleButton:FindFirstChildOfClass("UIStroke")
	if battleStroke then
		if not unlocked then
			battleButton.Text = "Sealed"
			styleButton(battleButton, battleStroke, "disabled")
		elseif clears > 0 then
			battleButton.Text = "Battle Again"
			styleButton(battleButton, battleStroke, "ghost")
		else
			battleButton.Text = "Battle"
			styleButton(battleButton, battleStroke, "primary")
		end
	end
end

-- Gear page ---------------------------------------------------------------------

local gearPage = pages.Gear
local characterTabs = frame(gearPage, UDim2.new(1, 0, 0, 40))
listLayout(characterTabs, Enum.FillDirection.Horizontal, 8)
local gearInfo = label(gearPage, "", UDim2.new(1, -176, 0, 28), {
	position = UDim2.fromOffset(0, 48),
	textSize = 13,
	color = Palette.PaperDim,
})
local scrollToggle: TextButton
local renderGear: () -> ()
scrollToggle = button(gearPage, "", UDim2.fromOffset(168, 28), "ghost", function()
	useScroll = not useScroll
	renderGear()
end)
scrollToggle.Position = UDim2.new(1, -168, 0, 48)
scrollToggle.TextSize = 12

local gearGrid = frame(gearPage, UDim2.new(1, 0, 1, -86), UDim2.fromOffset(0, 86))

renderGear = function()
	local state = snapshot
	if not state then
		return
	end

	clearChildren(characterTabs)
	for index, character in Gear.Characters do
		local tab = button(
			characterTabs,
			`{character.name}\n{character.title}`,
			UDim2.new(1 / #Gear.Characters, -6, 1, 0),
			if character.id == selectedCharacterId then "primary" else "ghost",
			function()
				selectedCharacterId = character.id
				renderGear()
			end
		)
		tab.LayoutOrder = index
		tab.TextSize = 12
	end

	local slotLevels = state.gearLevels[selectedCharacterId] or {}
	local characterPower = Gear.getCharacterPower(slotLevels)
	gearInfo.Text =
		`Team Power {state.powerRating}  ·  This disciple +{characterPower}  ·  Scrolls {state.refinementScrolls}`

	if useScroll and state.refinementScrolls <= 0 then
		useScroll = false
	end
	local toggleStroke = scrollToggle:FindFirstChildOfClass("UIStroke")
	if toggleStroke then
		if state.refinementScrolls <= 0 then
			scrollToggle.Text = "No Refinement Scrolls"
			styleButton(scrollToggle, toggleStroke, "disabled")
		else
			scrollToggle.Text = if useScroll then "Refinement Scroll: On" else "Refinement Scroll: Off"
			styleButton(scrollToggle, toggleStroke, if useScroll then "primary" else "ghost")
		end
	end

	clearChildren(gearGrid)
	local grid = gearGrid:FindFirstChildOfClass("UIGridLayout")
	if not grid then
		local g = Instance.new("UIGridLayout")
		g.CellSize = UDim2.new(0.5, -5, 0.5, -5)
		g.CellPadding = UDim2.fromOffset(10, 10)
		g.SortOrder = Enum.SortOrder.LayoutOrder
		g.Parent = gearGrid
	end

	for index, slotId in Gear.SlotOrder do
		local slot = Gear.Slots[slotId]
		local level = slotLevels[slotId] or 0
		local bonus = Gear.getPowerBonus(slotId, level)
		local nextGain = Gear.getPowerBonus(slotId, level + 1) - bonus
		local cost = Gear.getUpgradeCost(slotId, level, useScroll)

		local card = frame(gearGrid, UDim2.fromScale(1, 1), nil, Palette.LacquerRaised)
		card.LayoutOrder = index
		corner(card, 8)
		stroke(card, Palette.GoldDim, 0.6)
		pad(card, 12)

		label(card, slot.name, UDim2.new(0.6, 0, 0, 20), { font = Fonts.Title, textSize = 16, color = Palette.Gold })
		label(card, slot.stat, UDim2.new(0.4, 0, 0, 20), {
			position = UDim2.fromScale(0.6, 0),
			textSize = 12,
			color = Palette.PaperDim,
			xAlign = Enum.TextXAlignment.Right,
		})
		label(card, if level == 0 then "Unforged" else `Lv {level} / {Gear.MAX_LEVEL}`, UDim2.new(1, 0, 0, 18), {
			position = UDim2.fromOffset(0, 24),
			font = Fonts.Title,
			textSize = 14,
			color = Palette.Paper,
		})
		local gainText = if cost then `  ·  next +{nextGain}` else ""
		label(card, `Power +{bonus}{gainText}`, UDim2.new(1, 0, 0, 16), {
			position = UDim2.fromOffset(0, 44),
			textSize = 12,
			color = Palette.Jade,
		})
		label(card, slot.description, UDim2.new(1, 0, 0, 16), {
			position = UDim2.fromOffset(0, 62),
			textSize = 11,
			color = Palette.PaperDim,
		})

		local actionText: string
		local style: ButtonStyle
		if not cost then
			actionText = "Perfected"
			style = "disabled"
		else
			local verb = if level == 0 then "Forge" else "Refine"
			actionText = `{verb}  ·  {formatNumber(cost)} Coins`
			style = if state.coins >= cost then "primary" else "disabled"
		end
		local upgrade = button(card, actionText, UDim2.new(1, 0, 0, 30), style, function()
			fire(StoryEconomyNet.UpgradeGear, selectedCharacterId, slotId, useScroll)
		end)
		upgrade.AnchorPoint = Vector2.new(0, 1)
		upgrade.Position = UDim2.fromScale(0, 1)
	end
end

-- Shop page ---------------------------------------------------------------------

local shopPage = pages.Shop
label(
	shopPage,
	"Gems are earned from story clears and act milestones. Exchange them for Coins, summon stones, or scrolls.",
	UDim2.new(1, 0, 0, 20),
	{ textSize = 12, color = Palette.PaperDim }
)
local shopColumns = frame(shopPage, UDim2.new(1, 0, 1, -30), UDim2.fromOffset(0, 30))

local function renderShop()
	local state = snapshot
	if not state then
		return
	end

	clearChildren(shopColumns)
	if not shopColumns:FindFirstChildOfClass("UIListLayout") then
		local l = listLayout(shopColumns, Enum.FillDirection.Horizontal, 10)
		l.VerticalAlignment = Enum.VerticalAlignment.Top
	end

	local columnCount = #Economy.CategoryOrder
	for columnIndex, category in Economy.CategoryOrder do
		local column = frame(shopColumns, UDim2.new(1 / columnCount, -7, 1, 0))
		column.LayoutOrder = columnIndex
		local columnLayout = listLayout(column, Enum.FillDirection.Vertical, 8)
		columnLayout.VerticalAlignment = Enum.VerticalAlignment.Top
		label(column, category, UDim2.new(1, 0, 0, 20), { font = Fonts.Title, textSize = 14, color = Palette.Gold })

		local order = 1
		for _, item in Economy.ShopItems do
			if item.category ~= category then
				continue
			end
			order += 1
			local card = frame(column, UDim2.new(1, 0, 0, 144), nil, Palette.LacquerRaised)
			card.LayoutOrder = order
			corner(card, 8)
			stroke(card, Palette.GoldDim, 0.6)
			pad(card, 10)

			label(card, item.name, UDim2.new(1, 0, 0, 18), { font = Fonts.Title, textSize = 13 })
			label(card, item.description, UDim2.new(1, 0, 0, 32), {
				position = UDim2.fromOffset(0, 20),
				textSize = 11,
				color = Palette.PaperDim,
				yAlign = Enum.TextYAlignment.Top,
			})
			label(card, Economy.describeGrant(item.grant), UDim2.new(1, 0, 0, 16), {
				position = UDim2.fromOffset(0, 56),
				textSize = 12,
				color = Palette.Jade,
			})
			local affordable = state.gems >= item.gemCost
			local buy = button(
				card,
				`{item.gemCost} Gems`,
				UDim2.new(1, 0, 0, 30),
				if affordable then "primary" else "disabled",
				function()
					fire(StoryEconomyNet.BuyShopItem, item.id)
				end
			)
			buy.AnchorPoint = Vector2.new(0, 1)
			buy.Position = UDim2.fromScale(0, 1)
		end
	end
end

-- Page switching ------------------------------------------------------------------

local PAGE_HEADERS: { [PageName]: { string } } = {
	Story = { "Chronicle of the Jianghu", "Clear episodes in order to unseal the next chapter." },
	Gear = { "Forge & Refine", "Spend Coins to strengthen each disciple's equipment." },
	Shop = { "Pavilion of Treasures", "Spend Gems on Coins, Spirit Stones, and Refinement Scrolls." },
}

local function renderActive()
	local tabStrokes: { [PageName]: UIStroke? } = {}
	for page, tab in tabButtons do
		tabStrokes[page] = tab:FindFirstChildOfClass("UIStroke")
		local s = tabStrokes[page]
		if s then
			styleButton(tab, s, if page == activePage then "primary" else "ghost")
		end
	end

	if activePage == "Story" then
		renderStory()
	elseif activePage == "Gear" then
		renderGear()
	elseif activePage == "Shop" then
		renderShop()
	end
end

setPage = function(page: PageName?)
	local wasOpen = activePage ~= nil
	activePage = page

	if page == nil then
		renderActive()
		tween(panel, { GroupTransparency = 1, Position = PANEL_POSITION + UDim2.fromOffset(0, 12) }).Completed:Connect(
			function()
				if activePage == nil then
					panel.Visible = false
				end
			end
		)
		return
	end

	headerTitle.Text = PAGE_HEADERS[page][1]
	headerSubtitle.Text = PAGE_HEADERS[page][2]
	for name, pageFrame in pages do
		pageFrame.Visible = name == page
	end
	renderActive()

	panel.Visible = true
	if not wasOpen then
		panel.Position = PANEL_POSITION + UDim2.fromOffset(0, 12)
		panel.GroupTransparency = 1
	else
		panel.GroupTransparency = 0.35
	end
	tween(panel, { GroupTransparency = 0, Position = PANEL_POSITION })
end

-- Networking ----------------------------------------------------------------------

local function onSync(newSnapshot: Snapshot)
	snapshot = newSnapshot
	coinsValue.Text = formatNumber(newSnapshot.coins)
	gemsValue.Text = formatNumber(newSnapshot.gems)
	renderActive()
end

StoryEconomyNet.getRemote(StoryEconomyNet.StoryEconomySync).OnClientEvent:Connect(onSync)
StoryEconomyNet.getRemote(StoryEconomyNet.StoryEconomyNotice).OnClientEvent:Connect(showNotice)
fire(StoryEconomyNet.StoryEconomySync)
