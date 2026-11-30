--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemotesModule = require(ReplicatedStorage.Shared.Remotes)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local SummonUI = require(script.Parent:WaitForChild("SummonUI") :: ModuleScript)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

type StateData = {
	qi: number,
	realmIndex: number,
	realmName: string,
	isMeditating: boolean,
	passiveQiPerSec: number,
	meditateQiBonus: number,
	nextRealmName: string?,
	nextRealmQiRequired: number?,
	spiritStones: number,
	qiMultiplier: number,
	prologueCompleted: boolean,
	tutorialSummonClaimed: boolean,
	ownedCharacters: { [string]: number },
	characterCount: number,
	characterQiBonus: number,
}

local currentState: StateData? = nil

local function createHUD(): ScreenGui
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "CultivationHUD"
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local mainFrame = Instance.new("Frame")
	mainFrame.Name = "MainFrame"
	mainFrame.Size = UDim2.new(0, 400, 0, 350)
	mainFrame.Position = UDim2.new(1, -420, 0, 20)
	mainFrame.BackgroundColor3 = UITheme.Colors.Ink
	mainFrame.BorderSizePixel = 0
	mainFrame.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, UITheme.Sizes.CornerRadius)
	corner.Parent = mainFrame

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, UITheme.Sizes.Padding)
	padding.PaddingBottom = UDim.new(0, UITheme.Sizes.Padding)
	padding.PaddingLeft = UDim.new(0, UITheme.Sizes.Padding)
	padding.PaddingRight = UDim.new(0, UITheme.Sizes.Padding)
	padding.Parent = mainFrame

	local realmLabel = Instance.new("TextLabel")
	realmLabel.Name = "RealmLabel"
	realmLabel.Size = UDim2.new(1, 0, 0, 30)
	realmLabel.Position = UDim2.new(0, 0, 0, 0)
	realmLabel.BackgroundTransparency = 1
	realmLabel.Text = "Qi Condensation I"
	realmLabel.TextColor3 = UITheme.Colors.Gold
	realmLabel.Font = UITheme.Fonts.Title
	realmLabel.TextSize = UITheme.Sizes.TitleText
	realmLabel.TextXAlignment = Enum.TextXAlignment.Left
	realmLabel.Parent = mainFrame

	local qiLabel = Instance.new("TextLabel")
	qiLabel.Name = "QiLabel"
	qiLabel.Size = UDim2.new(1, 0, 0, 24)
	qiLabel.Position = UDim2.new(0, 0, 0, 40)
	qiLabel.BackgroundTransparency = 1
	qiLabel.Text = "Qi: 0"
	qiLabel.TextColor3 = UITheme.Colors.Text
	qiLabel.Font = UITheme.Fonts.Body
	qiLabel.TextSize = UITheme.Sizes.BodyText
	qiLabel.TextXAlignment = Enum.TextXAlignment.Left
	qiLabel.Parent = mainFrame

	local qiRateLabel = Instance.new("TextLabel")
	qiRateLabel.Name = "QiRateLabel"
	qiRateLabel.Size = UDim2.new(1, 0, 0, 20)
	qiRateLabel.Position = UDim2.new(0, 0, 0, 68)
	qiRateLabel.BackgroundTransparency = 1
	qiRateLabel.Text = "+1 Qi/sec"
	qiRateLabel.TextColor3 = UITheme.Colors.Jade
	qiRateLabel.Font = UITheme.Fonts.Body
	qiRateLabel.TextSize = UITheme.Sizes.SmallText
	qiRateLabel.TextXAlignment = Enum.TextXAlignment.Left
	qiRateLabel.Parent = mainFrame

	local spiritStonesLabel = Instance.new("TextLabel")
	spiritStonesLabel.Name = "SpiritStonesLabel"
	spiritStonesLabel.Size = UDim2.new(1, 0, 0, 20)
	spiritStonesLabel.Position = UDim2.new(0, 0, 0, 90)
	spiritStonesLabel.BackgroundTransparency = 1
	spiritStonesLabel.Text = "Spirit Stones: 100"
	spiritStonesLabel.TextColor3 = UITheme.Colors.Text
	spiritStonesLabel.Font = UITheme.Fonts.Body
	spiritStonesLabel.TextSize = UITheme.Sizes.SmallText
	spiritStonesLabel.TextXAlignment = Enum.TextXAlignment.Left
	spiritStonesLabel.Parent = mainFrame

	local companionsLabel = Instance.new("TextLabel")
	companionsLabel.Name = "CompanionsLabel"
	companionsLabel.Size = UDim2.new(1, 0, 0, 20)
	companionsLabel.Position = UDim2.new(0, 0, 0, 90)
	companionsLabel.BackgroundTransparency = 1
	companionsLabel.Text = ""
	companionsLabel.TextColor3 = UITheme.Colors.GoldMuted
	companionsLabel.Font = UITheme.Fonts.Body
	companionsLabel.TextSize = UITheme.Sizes.SmallText
	companionsLabel.TextXAlignment = Enum.TextXAlignment.Right
	companionsLabel.Parent = mainFrame

	local progressFrame = Instance.new("Frame")
	progressFrame.Name = "ProgressFrame"
	progressFrame.Size = UDim2.new(1, 0, 0, 24)
	progressFrame.Position = UDim2.new(0, 0, 0, 120)
	progressFrame.BackgroundColor3 = UITheme.Colors.InkLight
	progressFrame.BorderSizePixel = 0
	progressFrame.Parent = mainFrame

	local progressCorner = Instance.new("UICorner")
	progressCorner.CornerRadius = UDim.new(0, 4)
	progressCorner.Parent = progressFrame

	local progressBar = Instance.new("Frame")
	progressBar.Name = "ProgressBar"
	progressBar.Size = UDim2.new(0, 0, 1, 0)
	progressBar.BackgroundColor3 = UITheme.Colors.Jade
	progressBar.BorderSizePixel = 0
	progressBar.Parent = progressFrame

	local progressBarCorner = Instance.new("UICorner")
	progressBarCorner.CornerRadius = UDim.new(0, 4)
	progressBarCorner.Parent = progressBar

	local progressLabel = Instance.new("TextLabel")
	progressLabel.Name = "ProgressLabel"
	progressLabel.Size = UDim2.new(1, 0, 1, 0)
	progressLabel.BackgroundTransparency = 1
	progressLabel.Text = "0 / 100"
	progressLabel.TextColor3 = UITheme.Colors.Text
	progressLabel.Font = UITheme.Fonts.Numbers
	progressLabel.TextSize = UITheme.Sizes.SmallText
	progressLabel.ZIndex = 2
	progressLabel.Parent = progressFrame

	local meditateButton = Instance.new("TextButton")
	meditateButton.Name = "MeditateButton"
	meditateButton.Size = UDim2.new(1, 0, 0, 44)
	meditateButton.Position = UDim2.new(0, 0, 0, 160)
	meditateButton.BackgroundColor3 = UITheme.Colors.JadeDark
	meditateButton.Text = "Begin Meditation"
	meditateButton.TextColor3 = UITheme.Colors.Text
	meditateButton.Font = UITheme.Fonts.Body
	meditateButton.TextSize = UITheme.Sizes.BodyText
	meditateButton.BorderSizePixel = 0
	meditateButton.Parent = mainFrame

	local meditateCorner = Instance.new("UICorner")
	meditateCorner.CornerRadius = UDim.new(0, UITheme.Sizes.CornerRadius)
	meditateCorner.Parent = meditateButton

	local breakthroughButton = Instance.new("TextButton")
	breakthroughButton.Name = "BreakthroughButton"
	breakthroughButton.Size = UDim2.new(1, 0, 0, 44)
	breakthroughButton.Position = UDim2.new(0, 0, 0, 216)
	breakthroughButton.BackgroundColor3 = UITheme.Colors.InkLight
	breakthroughButton.Text = "Breakthrough (Locked)"
	breakthroughButton.TextColor3 = UITheme.Colors.TextDim
	breakthroughButton.Font = UITheme.Fonts.Body
	breakthroughButton.TextSize = UITheme.Sizes.BodyText
	breakthroughButton.BorderSizePixel = 0
	breakthroughButton.Parent = mainFrame

	local breakthroughCorner = Instance.new("UICorner")
	breakthroughCorner.CornerRadius = UDim.new(0, UITheme.Sizes.CornerRadius)
	breakthroughCorner.Parent = breakthroughButton

	local summonButton = Instance.new("TextButton")
	summonButton.Name = "SummonButton"
	summonButton.Size = UDim2.new(1, 0, 0, 44)
	summonButton.Position = UDim2.new(0, 0, 0, 272)
	summonButton.BackgroundColor3 = UITheme.Colors.Gold
	summonButton.Text = "Summon Manuals"
	summonButton.TextColor3 = UITheme.Colors.Ink
	summonButton.Font = UITheme.Fonts.Body
	summonButton.TextSize = UITheme.Sizes.BodyText
	summonButton.BorderSizePixel = 0
	summonButton.Parent = mainFrame

	local summonCorner = Instance.new("UICorner")
	summonCorner.CornerRadius = UDim.new(0, UITheme.Sizes.CornerRadius)
	summonCorner.Parent = summonButton

	return screenGui
end

local function updateHUD(gui: ScreenGui, state: StateData)
	local mainFrame = gui:FindFirstChild("MainFrame") :: Frame
	if not mainFrame then
		return
	end

	local realmLabel = mainFrame:FindFirstChild("RealmLabel") :: TextLabel
	local qiLabel = mainFrame:FindFirstChild("QiLabel") :: TextLabel
	local qiRateLabel = mainFrame:FindFirstChild("QiRateLabel") :: TextLabel
	local spiritStonesLabel = mainFrame:FindFirstChild("SpiritStonesLabel") :: TextLabel
	local companionsLabel = mainFrame:FindFirstChild("CompanionsLabel") :: TextLabel
	local progressFrame = mainFrame:FindFirstChild("ProgressFrame") :: Frame
	local progressBar = progressFrame:FindFirstChild("ProgressBar") :: Frame
	local progressLabel = progressFrame:FindFirstChild("ProgressLabel") :: TextLabel
	local meditateButton = mainFrame:FindFirstChild("MeditateButton") :: TextButton
	local breakthroughButton = mainFrame:FindFirstChild("BreakthroughButton") :: TextButton

	realmLabel.Text = state.realmName

	qiLabel.Text = string.format("Qi: %.1f", state.qi)

	local qiPerSec = state.passiveQiPerSec
	if state.isMeditating then
		qiPerSec += state.meditateQiBonus
	end
	qiPerSec *= state.qiMultiplier
	local multiplierText = if state.qiMultiplier > 1.0 then string.format(" (×%.2f)", state.qiMultiplier) else ""
	qiRateLabel.Text =
		string.format("+%.1f Qi/sec%s%s", qiPerSec, if state.isMeditating then " [Med]" else "", multiplierText)

	spiritStonesLabel.Text = string.format("Spirit Stones: %d", state.spiritStones)
	companionsLabel.Text = if state.characterCount > 0
		then string.format(
			"Companions: %d (Qi +%d%%)",
			state.characterCount,
			math.floor((state.characterQiBonus - 1) * 100 + 0.5)
		)
		else ""

	if state.nextRealmName and state.nextRealmQiRequired then
		local progress = math.clamp(state.qi / state.nextRealmQiRequired, 0, 1)
		progressBar.Size = UDim2.new(progress, 0, 1, 0)
		progressLabel.Text = string.format("%.0f / %d", state.qi, state.nextRealmQiRequired)

		local canBreakthrough = state.qi >= state.nextRealmQiRequired
		breakthroughButton.Text = if canBreakthrough
			then string.format("Breakthrough to %s", state.nextRealmName)
			else string.format("Next: %s", state.nextRealmName)
		breakthroughButton.BackgroundColor3 = if canBreakthrough then UITheme.Colors.Gold else UITheme.Colors.InkLight
		breakthroughButton.TextColor3 = if canBreakthrough then UITheme.Colors.Ink else UITheme.Colors.TextDim
	else
		progressBar.Size = UDim2.new(1, 0, 1, 0)
		progressLabel.Text = "Max Realm"
		breakthroughButton.Text = "Max Realm Reached"
		breakthroughButton.BackgroundColor3 = UITheme.Colors.InkLight
		breakthroughButton.TextColor3 = UITheme.Colors.TextDim
	end

	meditateButton.Text = if state.isMeditating then "End Meditation" else "Begin Meditation"
	meditateButton.BackgroundColor3 = if state.isMeditating then UITheme.Colors.Jade else UITheme.Colors.JadeDark
end

local function onStateSync(state: StateData)
	currentState = state
	local gui = playerGui:FindFirstChild("CultivationHUD") :: ScreenGui?
	if gui then
		updateHUD(gui, state)
	end
end

local function setupHUD()
	local gui = createHUD()
	gui.Parent = playerGui

	-- The Murim Arena is the primary screen; this clicker HUD yields to it while it is active.
	local function yieldToArena()
		gui.Enabled = player:GetAttribute("MurimArenaActive") ~= true
	end
	player:GetAttributeChangedSignal("MurimArenaActive"):Connect(yieldToArena)
	yieldToArena()

	local mainFrame = gui:FindFirstChild("MainFrame") :: Frame
	local meditateButton = mainFrame:FindFirstChild("MeditateButton") :: TextButton
	local breakthroughButton = mainFrame:FindFirstChild("BreakthroughButton") :: TextButton
	local summonButton = mainFrame:FindFirstChild("SummonButton") :: TextButton

	meditateButton.Activated:Connect(function()
		RemotesModule.GetRemote(RemotesModule.ToggleMeditate):FireServer()
	end)

	breakthroughButton.Activated:Connect(function()
		if
			currentState
			and currentState.nextRealmQiRequired
			and currentState.qi >= currentState.nextRealmQiRequired
		then
			RemotesModule.GetRemote(RemotesModule.RequestBreakthrough):FireServer()
		end
	end)

	summonButton.Activated:Connect(function()
		SummonUI.ToggleSummonUI()
	end)

	if currentState then
		updateHUD(gui, currentState)
	end
end

RemotesModule.GetRemote(RemotesModule.StateSync).OnClientEvent:Connect(onStateSync)
setupHUD()
