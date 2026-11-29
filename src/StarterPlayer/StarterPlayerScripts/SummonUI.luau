--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Characters = require(ReplicatedStorage.Shared.Characters)
local RemotesModule = require(ReplicatedStorage.Shared.Remotes)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local Summons = require(ReplicatedStorage.Shared.Summons)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

type DisplayEntry = {
	id: string,
	name: string,
	subtitle: string?,
	rarity: string,
	bonusText: string,
	shortBonusText: string,
	lore: string,
}

local summonGui: ScreenGui? = nil
local isAnimating = false
local animationClosedEvent = Instance.new("BindableEvent")

local SummonUI = {}

-- Fires with `isTutorial: boolean` whenever a summon reveal is dismissed.
SummonUI.AnimationClosed = animationClosedEvent.Event

local function getRarityTier(rarityId: string)
	return Summons.getRarityTier(rarityId)
end

local function createSummonPanel(): ScreenGui
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "SummonPanel"
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Enabled = false

	local overlay = Instance.new("Frame")
	overlay.Name = "Overlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	overlay.BackgroundTransparency = 0.5
	overlay.BorderSizePixel = 0
	overlay.Parent = screenGui

	local panelFrame = Instance.new("Frame")
	panelFrame.Name = "PanelFrame"
	panelFrame.Size = UDim2.new(0, 500, 0, 350)
	panelFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
	panelFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	panelFrame.BackgroundColor3 = UITheme.Colors.Ink
	panelFrame.BorderSizePixel = 0
	panelFrame.Parent = screenGui

	local panelCorner = Instance.new("UICorner")
	panelCorner.CornerRadius = UDim.new(0, UITheme.Sizes.CornerRadius)
	panelCorner.Parent = panelFrame

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, UITheme.Sizes.Padding * 2)
	padding.PaddingBottom = UDim.new(0, UITheme.Sizes.Padding * 2)
	padding.PaddingLeft = UDim.new(0, UITheme.Sizes.Padding * 2)
	padding.PaddingRight = UDim.new(0, UITheme.Sizes.Padding * 2)
	padding.Parent = panelFrame

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "TitleLabel"
	titleLabel.Size = UDim2.new(1, 0, 0, 40)
	titleLabel.Position = UDim2.new(0, 0, 0, 0)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = "Martial Summon"
	titleLabel.TextColor3 = UITheme.Colors.Gold
	titleLabel.Font = UITheme.Fonts.Title
	titleLabel.TextSize = UITheme.Sizes.TitleText
	titleLabel.Parent = panelFrame

	local infoLabel = Instance.new("TextLabel")
	infoLabel.Name = "InfoLabel"
	infoLabel.Size = UDim2.new(1, 0, 0, 80)
	infoLabel.Position = UDim2.new(0, 0, 0, 50)
	infoLabel.BackgroundTransparency = 1
	infoLabel.Text =
		"Summon ancient martial manuals to boost your Qi cultivation.\n\n10x Summon guarantees at least one Rare+ manual!"
	infoLabel.TextColor3 = UITheme.Colors.Text
	infoLabel.Font = UITheme.Fonts.Body
	infoLabel.TextSize = UITheme.Sizes.SmallText
	infoLabel.TextWrapped = true
	infoLabel.TextYAlignment = Enum.TextYAlignment.Top
	infoLabel.Parent = panelFrame

	local singleButton = Instance.new("TextButton")
	singleButton.Name = "SingleButton"
	singleButton.Size = UDim2.new(1, 0, 0, 60)
	singleButton.Position = UDim2.new(0, 0, 0, 150)
	singleButton.BackgroundColor3 = UITheme.Colors.Jade
	singleButton.Text = string.format("Summon 1x\n%d Spirit Stones", Summons.SINGLE_COST)
	singleButton.TextColor3 = UITheme.Colors.Ink
	singleButton.Font = UITheme.Fonts.Body
	singleButton.TextSize = UITheme.Sizes.BodyText
	singleButton.BorderSizePixel = 0
	singleButton.Parent = panelFrame

	local singleCorner = Instance.new("UICorner")
	singleCorner.CornerRadius = UDim.new(0, UITheme.Sizes.CornerRadius)
	singleCorner.Parent = singleButton

	local multiButton = Instance.new("TextButton")
	multiButton.Name = "MultiButton"
	multiButton.Size = UDim2.new(1, 0, 0, 60)
	multiButton.Position = UDim2.new(0, 0, 0, 220)
	multiButton.BackgroundColor3 = UITheme.Colors.Gold
	multiButton.Text = string.format("Summon 10x\n%d Spirit Stones", Summons.MULTI_COST)
	multiButton.TextColor3 = UITheme.Colors.Ink
	multiButton.Font = UITheme.Fonts.Body
	multiButton.TextSize = UITheme.Sizes.BodyText
	multiButton.BorderSizePixel = 0
	multiButton.Parent = panelFrame

	local multiCorner = Instance.new("UICorner")
	multiCorner.CornerRadius = UDim.new(0, UITheme.Sizes.CornerRadius)
	multiCorner.Parent = multiButton

	local closeButton = Instance.new("TextButton")
	closeButton.Name = "CloseButton"
	closeButton.Size = UDim2.new(0, 40, 0, 40)
	closeButton.Position = UDim2.new(1, -40, 0, 0)
	closeButton.BackgroundColor3 = UITheme.Colors.InkLight
	closeButton.Text = "×"
	closeButton.TextColor3 = UITheme.Colors.Text
	closeButton.Font = UITheme.Fonts.Title
	closeButton.TextSize = 28
	closeButton.BorderSizePixel = 0
	closeButton.Parent = panelFrame

	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, UITheme.Sizes.CornerRadius)
	closeCorner.Parent = closeButton

	return screenGui
end

local function resolvePull(pull: Summons.SummonPull): DisplayEntry?
	if pull.kind == "character" then
		local character = Characters.get(pull.id)
		if not character then
			return nil
		end
		local bonusPercent = math.floor(character.qiBonus * 100 + 0.5)
		return {
			id = character.id,
			name = character.name,
			subtitle = `{character.title} · {character.faction}`,
			rarity = character.rarity,
			bonusText = string.format("Companion · Qi +%d%%", bonusPercent),
			shortBonusText = string.format("Qi +%d%%", bonusPercent),
			lore = character.lore,
		}
	end

	local manual = Summons.getManual(pull.id)
	if not manual then
		return nil
	end
	local rarity = getRarityTier(manual.rarity)
	return {
		id = manual.id,
		name = (if rarity then rarity.titlePrefix else "") .. manual.name,
		subtitle = nil,
		rarity = manual.rarity,
		bonusText = string.format("Qi Bonus: ×%.2f", manual.qiMultiplier),
		shortBonusText = string.format("×%.2f", manual.qiMultiplier),
		lore = manual.lore,
	}
end

local function createAnimationGui(): ScreenGui
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "SummonReveal"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.DisplayOrder = 30
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local overlay = Instance.new("Frame")
	overlay.Name = "AnimationOverlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	overlay.BackgroundTransparency = 0.3
	overlay.BorderSizePixel = 0
	overlay.ZIndex = 10

	local centerFrame = Instance.new("Frame")
	centerFrame.Name = "CenterFrame"
	centerFrame.Size = UDim2.new(0, 400, 0, 400)
	centerFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
	centerFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	centerFrame.BackgroundTransparency = 1
	centerFrame.Parent = overlay

	overlay.Parent = screenGui
	return screenGui
end

local function createGlowEffect(parent: Frame, color: Color3, size: number)
	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.Size = UDim2.new(0, size, 0, size)
	glow.Position = UDim2.new(0.5, 0, 0.5, 0)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.BackgroundColor3 = color
	glow.BackgroundTransparency = 0.5
	glow.BorderSizePixel = 0
	glow.ZIndex = parent.ZIndex + 1
	glow.Parent = parent

	local glowCorner = Instance.new("UICorner")
	glowCorner.CornerRadius = UDim.new(1, 0)
	glowCorner.Parent = glow

	return glow
end

local function createCard(entry: DisplayEntry, index: number, total: number): Frame
	local rarity = getRarityTier(entry.rarity)
	if not rarity then
		rarity = Summons.RarityTiers[1]
	end

	local card = Instance.new("Frame")
	card.Name = "Card_" .. entry.id
	card.BackgroundColor3 = UITheme.Colors.InkLight
	card.BorderSizePixel = 0
	card.ZIndex = 11

	if total == 1 then
		card.Size = UDim2.new(0, 350, 0, 450)
		card.Position = UDim2.new(0.5, 0, 0.5, 0)
	else
		local columns = 5
		local rows = 2
		local cardWidth = 140
		local cardHeight = 180
		local spacing = 10

		local col = (index - 1) % columns
		local row = math.floor((index - 1) / columns)

		local totalWidth = columns * cardWidth + (columns - 1) * spacing
		local totalHeight = rows * cardHeight + (rows - 1) * spacing

		local startX = -totalWidth / 2
		local startY = -totalHeight / 2

		card.Size = UDim2.new(0, cardWidth, 0, cardHeight)
		card.Position = UDim2.new(0.5, startX + col * (cardWidth + spacing), 0.5, startY + row * (cardHeight + spacing))
	end

	card.AnchorPoint = Vector2.new(0.5, 0.5)

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 8)
	cardCorner.Parent = card

	local border = Instance.new("Frame")
	border.Name = "Border"
	border.Size = UDim2.new(1, 0, 1, 0)
	border.BackgroundColor3 = rarity.color
	border.BackgroundTransparency = 0
	border.BorderSizePixel = 0
	border.ZIndex = card.ZIndex
	border.Parent = card

	local borderCorner = Instance.new("UICorner")
	borderCorner.CornerRadius = UDim.new(0, 8)
	borderCorner.Parent = border

	local innerPadding = Instance.new("UIPadding")
	innerPadding.PaddingTop = UDim.new(0, 4)
	innerPadding.PaddingBottom = UDim.new(0, 4)
	innerPadding.PaddingLeft = UDim.new(0, 4)
	innerPadding.PaddingRight = UDim.new(0, 4)
	innerPadding.Parent = border

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.Size = UDim2.new(1, -8, 1, -8)
	content.Position = UDim2.new(0, 4, 0, 4)
	content.BackgroundColor3 = UITheme.Colors.Ink
	content.BorderSizePixel = 0
	content.ZIndex = card.ZIndex + 1
	content.Parent = card

	local contentCorner = Instance.new("UICorner")
	contentCorner.CornerRadius = UDim.new(0, 6)
	contentCorner.Parent = content

	local namePadding = Instance.new("UIPadding")
	namePadding.PaddingTop = UDim.new(0, 12)
	namePadding.PaddingBottom = UDim.new(0, 12)
	namePadding.PaddingLeft = UDim.new(0, 12)
	namePadding.PaddingRight = UDim.new(0, 12)
	namePadding.Parent = content

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "NameLabel"
	nameLabel.Size = UDim2.new(1, 0, 0, total == 1 and 50 or 30)
	nameLabel.Position = UDim2.new(0, 0, 0, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = entry.name
	nameLabel.TextColor3 = rarity.color
	nameLabel.Font = UITheme.Fonts.Title
	nameLabel.TextSize = total == 1 and 20 or 14
	nameLabel.TextWrapped = true
	nameLabel.TextYAlignment = Enum.TextYAlignment.Top
	nameLabel.ZIndex = content.ZIndex + 1
	nameLabel.Parent = content

	local rarityLabel = Instance.new("TextLabel")
	rarityLabel.Name = "RarityLabel"
	rarityLabel.Size = UDim2.new(1, 0, 0, total == 1 and 30 or 20)
	rarityLabel.Position = UDim2.new(0, 0, 0, total == 1 and 55 or 35)
	rarityLabel.BackgroundTransparency = 1
	rarityLabel.Text = if entry.subtitle and total == 1 then `{rarity.name} · {entry.subtitle}` else rarity.name
	rarityLabel.TextColor3 = rarity.color
	rarityLabel.Font = UITheme.Fonts.Body
	rarityLabel.TextSize = total == 1 and 16 or 12
	rarityLabel.ZIndex = content.ZIndex + 1
	rarityLabel.Parent = content

	if total == 1 then
		local loreLabel = Instance.new("TextLabel")
		loreLabel.Name = "LoreLabel"
		loreLabel.Size = UDim2.new(1, 0, 0, 100)
		loreLabel.Position = UDim2.new(0, 0, 0, 100)
		loreLabel.BackgroundTransparency = 1
		loreLabel.Text = entry.lore
		loreLabel.TextColor3 = UITheme.Colors.TextDim
		loreLabel.Font = UITheme.Fonts.Body
		loreLabel.TextSize = 14
		loreLabel.TextWrapped = true
		loreLabel.TextYAlignment = Enum.TextYAlignment.Top
		loreLabel.ZIndex = content.ZIndex + 1
		loreLabel.Parent = content

		local bonusLabel = Instance.new("TextLabel")
		bonusLabel.Name = "BonusLabel"
		bonusLabel.Size = UDim2.new(1, 0, 0, 40)
		bonusLabel.Position = UDim2.new(0, 0, 1, -50)
		bonusLabel.BackgroundTransparency = 1
		bonusLabel.Text = entry.bonusText
		bonusLabel.TextColor3 = UITheme.Colors.Jade
		bonusLabel.Font = UITheme.Fonts.Title
		bonusLabel.TextSize = 18
		bonusLabel.ZIndex = content.ZIndex + 1
		bonusLabel.Parent = content
	else
		local bonusLabel = Instance.new("TextLabel")
		bonusLabel.Name = "BonusLabel"
		bonusLabel.Size = UDim2.new(1, 0, 0, 20)
		bonusLabel.Position = UDim2.new(0, 0, 1, -30)
		bonusLabel.BackgroundTransparency = 1
		bonusLabel.Text = entry.shortBonusText
		bonusLabel.TextColor3 = UITheme.Colors.Jade
		bonusLabel.Font = UITheme.Fonts.Body
		bonusLabel.TextSize = 12
		bonusLabel.ZIndex = content.ZIndex + 1
		bonusLabel.Parent = content
	end

	createGlowEffect(card, rarity.glowColor, total == 1 and 380 or 150)

	return card
end

local function playSummonAnimation(highestRarity: string, manuals: { DisplayEntry }, isTutorial: boolean)
	if isAnimating then
		return
	end
	isAnimating = true

	local animOverlay = createAnimationGui()
	animOverlay.Parent = playerGui

	local overlayFrame = animOverlay:FindFirstChild("AnimationOverlay") :: Frame
	local centerFrame = overlayFrame:FindFirstChild("CenterFrame") :: Frame

	local function closeAnimation()
		if not isAnimating then
			return
		end
		animOverlay:Destroy()
		isAnimating = false
		animationClosedEvent:Fire(isTutorial)
	end

	local rarity = getRarityTier(highestRarity)
	if not rarity then
		rarity = Summons.RarityTiers[1]
	end

	local chargeGlow = createGlowEffect(centerFrame, Color3.fromRGB(255, 255, 255), 100)
	chargeGlow.BackgroundTransparency = 0.8

	local chargeTween = TweenService:Create(
		chargeGlow,
		TweenInfo.new(1.0, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = UDim2.new(0, 300, 0, 300), BackgroundTransparency = 0.3, BackgroundColor3 = rarity.glowColor }
	)
	chargeTween:Play()
	chargeTween.Completed:Wait()

	task.wait(0.3)

	local burstGlow = createGlowEffect(centerFrame, rarity.glowColor, 300)
	burstGlow.BackgroundTransparency = 0.1

	local burstTween = TweenService:Create(
		burstGlow,
		TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = UDim2.new(0, 800, 0, 800), BackgroundTransparency = 1 }
	)
	burstTween:Play()

	for i = 1, 3 do
		local ring = Instance.new("Frame")
		ring.Size = UDim2.new(0, 200, 0, 200)
		ring.Position = UDim2.new(0.5, 0, 0.5, 0)
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.BackgroundColor3 = rarity.color
		ring.BackgroundTransparency = 0.5
		ring.BorderSizePixel = 0
		ring.ZIndex = centerFrame.ZIndex + 2
		ring.Parent = centerFrame

		local ringCorner = Instance.new("UICorner")
		ringCorner.CornerRadius = UDim.new(1, 0)
		ringCorner.Parent = ring

		local ringTween = TweenService:Create(
			ring,
			TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = UDim2.new(0, 600, 0, 600), BackgroundTransparency = 1 }
		)
		task.wait(0.15 * i)
		ringTween:Play()
	end

	task.wait(0.5)

	chargeGlow:Destroy()
	burstGlow:Destroy()

	for i, manual in manuals do
		local card = createCard(manual, i, #manuals)
		card.Parent = centerFrame
		card.BackgroundTransparency = 1

		local appearTween = TweenService:Create(
			card,
			TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ BackgroundTransparency = 0 }
		)
		appearTween:Play()

		if #manuals > 1 then
			task.wait(0.1)
		end
	end

	if #manuals > 1 then
		local skipButton = Instance.new("TextButton")
		skipButton.Name = "SkipButton"
		skipButton.Size = UDim2.new(0, 180, 0, 50)
		skipButton.Position = UDim2.new(0.5, -190, 1, -70)
		skipButton.AnchorPoint = Vector2.new(0.5, 0.5)
		skipButton.BackgroundColor3 = UITheme.Colors.InkLight
		skipButton.Text = "Skip"
		skipButton.TextColor3 = UITheme.Colors.Text
		skipButton.Font = UITheme.Fonts.Body
		skipButton.TextSize = UITheme.Sizes.BodyText
		skipButton.BorderSizePixel = 0
		skipButton.ZIndex = 15
		skipButton.Parent = centerFrame

		local skipCorner = Instance.new("UICorner")
		skipCorner.CornerRadius = UDim.new(0, 8)
		skipCorner.Parent = skipButton

		skipButton.Activated:Connect(closeAnimation)
	end

	local closeButton = Instance.new("TextButton")
	closeButton.Name = "CloseButton"
	closeButton.Size = UDim2.new(0, 180, 0, 50)
	closeButton.AnchorPoint = Vector2.new(0.5, 0.5)
	closeButton.BackgroundColor3 = UITheme.Colors.Gold
	closeButton.Text = "Close"
	closeButton.TextColor3 = UITheme.Colors.Ink
	closeButton.Font = UITheme.Fonts.Body
	closeButton.TextSize = UITheme.Sizes.BodyText
	closeButton.BorderSizePixel = 0
	closeButton.ZIndex = 15
	closeButton.Parent = centerFrame

	if #manuals > 1 then
		closeButton.Position = UDim2.new(0.5, 190, 1, -70)
	else
		closeButton.Position = UDim2.new(0.5, 0, 1, -70)
	end

	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 8)
	closeCorner.Parent = closeButton

	closeButton.Activated:Connect(closeAnimation)
end

local function onSummonResult(result: Summons.SummonResult)
	local entries = {}
	for _, pull in result.pulls do
		local entry = resolvePull(pull)
		if entry then
			table.insert(entries, entry)
		end
	end

	if #entries > 0 then
		playSummonAnimation(result.highestRarity, entries, result.isTutorial == true)
	end
end

local function requestSummon(summonType: string)
	if isAnimating then
		return
	end
	RemotesModule.GetRemote(RemotesModule.RequestSummon):FireServer(summonType)
end

function SummonUI.ToggleSummonUI()
	if not summonGui then
		summonGui = createSummonPanel()
		summonGui.Parent = playerGui

		local panelFrame = summonGui:FindFirstChild("PanelFrame") :: Frame
		local closeButton = panelFrame:FindFirstChild("CloseButton") :: TextButton
		local singleButton = panelFrame:FindFirstChild("SingleButton") :: TextButton
		local multiButton = panelFrame:FindFirstChild("MultiButton") :: TextButton

		closeButton.Activated:Connect(function()
			SummonUI.ToggleSummonUI()
		end)

		singleButton.Activated:Connect(function()
			requestSummon("single")
		end)

		multiButton.Activated:Connect(function()
			requestSummon("multi")
		end)
	end

	summonGui.Enabled = not summonGui.Enabled
end

RemotesModule.GetRemote(RemotesModule.SummonResult).OnClientEvent:Connect(onSummonResult)

return SummonUI
