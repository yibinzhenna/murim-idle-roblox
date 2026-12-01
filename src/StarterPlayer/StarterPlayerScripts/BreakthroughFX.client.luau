--!strict

--[[
	Quiet client-side moment for a realm breakthrough. Display only: the server validates and applies
	breakthroughs, and this script just reacts when a StateSync shows a higher realmIndex than the last.
	Nothing is ever sent back to the server.

	Optional sound hook: place Sounds named "BreakthroughRise" and "BreakthroughSettle" in a Folder
	SoundService.MurimSFX (volume authored there). Without a "BreakthroughRise" sound, the AudioManager
	"breakthrough" cue plays instead; other missing sounds are skipped silently.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local AudioConfig = require(ReplicatedStorage.AudioConfig)
local MurimVFX = require(ReplicatedStorage.Shared.MurimVFX)
local Realms = require(ReplicatedStorage.Shared.Realms)
local RemotesModule = require(ReplicatedStorage.Shared.Remotes)
local UITheme = require(ReplicatedStorage.Shared.UITheme)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Colors = UITheme.Colors

type RealmMark = { title: string, seal: string }

-- Classical names and single-glyph seals per major realm; minor stages share their realm's mark.
local REALM_MARKS: { [string]: RealmMark } = {
	qi_condensation = { title = "煉氣", seal = "氣" },
	foundation_establishment = { title = "築基", seal = "基" },
	core_formation = { title = "結丹", seal = "丹" },
	nascent_soul = { title = "元嬰", seal = "嬰" },
	heavenly_tribulation = { title = "渡劫", seal = "劫" },
}
local DEFAULT_MARK: RealmMark = { title = "境界", seal = "道" }

local WASH_TRANSPARENCY = 0.8
local WASH_IN = 0.6
local BANNER_IN = 0.7
local BANNER_HOLD = 2.6
local BANNER_OUT = 0.9
local BANNER_SIZE = UDim2.fromOffset(440, 92)
local STAGE_SIZE = UDim2.fromOffset(320, 320)
local CENTRE_Y = 0.4

local screenGui: ScreenGui? = nil
local currentMoment: Frame? = nil
local lastRealmIndex: number? = nil

local function tween(instance: Instance, duration: number, goals: { [string]: any }, direction: Enum.EasingDirection?)
	local t = TweenService:Create(
		instance,
		TweenInfo.new(duration, Enum.EasingStyle.Sine, direction or Enum.EasingDirection.Out),
		goals
	)
	t:Play()
end

local function playSoundHook(soundName: string): boolean
	local folder = SoundService:FindFirstChild("MurimSFX")
	local sound = if folder then folder:FindFirstChild(soundName) else nil
	if sound and sound:IsA("Sound") then
		SoundService:PlayLocalSound(sound)
		return true
	end
	return false
end

local function familyOf(realmId: string): string
	return (string.gsub(realmId, "_%d+$", ""))
end

local function markFor(realmIndex: number): RealmMark
	local realm = Realms[realmIndex]
	return if realm then REALM_MARKS[familyOf(realm.id)] or DEFAULT_MARK else DEFAULT_MARK
end

local function isMajorBreakthrough(fromIndex: number, toIndex: number): boolean
	local fromRealm, toRealm = Realms[fromIndex], Realms[toIndex]
	if not fromRealm or not toRealm then
		return true
	end
	return familyOf(fromRealm.id) ~= familyOf(toRealm.id)
end

local function getScreenGui(): ScreenGui
	if screenGui and screenGui.Parent then
		return screenGui
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "BreakthroughFX"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 20
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui
	screenGui = gui
	return gui
end

local function makeLabel(parent: Instance, props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = UITheme.Faces.Serif
	l.TextColor3 = Colors.Parchment
	l.TextXAlignment = Enum.TextXAlignment.Left
	for key, value in props do
		(l :: any)[key] = value
	end
	l.Parent = parent
	return l
end

local function buildBanner(parent: Instance, realmName: string, mark: RealmMark): CanvasGroup
	local banner = Instance.new("CanvasGroup")
	banner.Name = "RealmBanner"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Size = BANNER_SIZE
	banner.BackgroundColor3 = Colors.Lacquer
	banner.BackgroundTransparency = 0.06
	banner.BorderSizePixel = 0
	banner.GroupTransparency = 1
	banner.ZIndex = 80
	banner.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = banner

	local stroke = Instance.new("UIStroke")
	stroke.Color = Colors.GoldMuted
	stroke.Thickness = 1
	stroke.Transparency = 0.45
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = banner

	for _, y in { 8, 83 } do
		local rule = Instance.new("Frame")
		rule.Name = "Rule"
		rule.AnchorPoint = Vector2.new(0.5, 0)
		rule.Position = UDim2.new(0.5, 0, 0, y)
		rule.Size = UDim2.new(1, -24, 0, 1)
		rule.BackgroundColor3 = Colors.GoldMuted
		rule.BackgroundTransparency = 0.6
		rule.BorderSizePixel = 0
		rule.Parent = banner
	end

	local seal = Instance.new("Frame")
	seal.Name = "Seal"
	seal.AnchorPoint = Vector2.new(0, 0.5)
	seal.Position = UDim2.new(0, 18, 0.5, 0)
	seal.Size = UDim2.fromOffset(52, 52)
	seal.BackgroundColor3 = Colors.Cinnabar
	seal.BorderSizePixel = 0
	seal.Rotation = -4
	seal.Parent = banner

	local sealCorner = Instance.new("UICorner")
	sealCorner.CornerRadius = UDim.new(0, 4)
	sealCorner.Parent = seal

	local markLabel = makeLabel(seal, {
		Name = "Mark",
		Size = UDim2.fromScale(1, 1),
		Text = mark.seal,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	UITheme.applyHanzi(markLabel, 34)

	makeLabel(banner, {
		Name = "Caption",
		Position = UDim2.fromOffset(86, 14),
		Size = UDim2.new(1, -104, 0, 18),
		Text = string.format("境界突破  ·  %s", mark.title),
		TextColor3 = Colors.ParchmentDim,
		TextSize = UITheme.Sizes.SmallText,
	})

	makeLabel(banner, {
		Name = "RealmName",
		Position = UDim2.fromOffset(86, 34),
		Size = UDim2.new(1, -104, 0, 40),
		Text = realmName,
		TextColor3 = Colors.Parchment,
		TextSize = 30,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	return banner
end

local function softenHudRealmLabel()
	local hud = playerGui:FindFirstChild("CultivationHUD")
	local mainFrame = if hud then hud:FindFirstChild("MainFrame") else nil
	local realmLabel = if mainFrame then mainFrame:FindFirstChild("RealmLabel") else nil
	if not realmLabel or not realmLabel:IsA("TextLabel") then
		return
	end
	local restColor = Colors.Gold
	realmLabel.TextColor3 = Colors.Parchment
	tween(realmLabel, 2.4, { TextColor3 = restColor })
end

local function playBreakthrough(fromIndex: number, toIndex: number, realmName: string)
	if currentMoment then
		currentMoment:Destroy()
	end

	local gui = getScreenGui()
	local mark = markFor(toIndex)
	local major = isMajorBreakthrough(fromIndex, toIndex)
	local accent = if major then MurimVFX.Colors.Gold else MurimVFX.Colors.Jade

	local moment = Instance.new("Frame")
	moment.Name = "Moment"
	moment.BackgroundTransparency = 1
	moment.Size = UDim2.fromScale(1, 1)
	moment.Active = false
	moment.Parent = gui
	currentMoment = moment

	local wash = Instance.new("Frame")
	wash.Name = "InkWash"
	wash.Size = UDim2.fromScale(1, 1)
	wash.BackgroundColor3 = Colors.Ink
	wash.BackgroundTransparency = 1
	wash.BorderSizePixel = 0
	wash.Active = false
	wash.ZIndex = 1
	wash.Parent = moment

	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, CENTRE_Y)
	stage.Size = STAGE_SIZE
	stage.BackgroundTransparency = 1
	stage.Active = false
	stage.ZIndex = 10
	stage.Parent = moment

	local banner = buildBanner(moment, realmName, mark)
	local bannerRest = UDim2.new(0.5, 0, CENTRE_Y, 128)
	banner.Position = bannerRest + UDim2.fromOffset(0, 10)

	if not playSoundHook("BreakthroughRise") then
		AudioConfig.cue("breakthrough")
	end
	tween(wash, WASH_IN, { BackgroundTransparency = WASH_TRANSPARENCY })
	MurimVFX.PlayInkRipple(stage, accent, 1.6)
	MurimVFX.PlayJadeMistDrift(stage, MurimVFX.Colors.Jade, if major then 10 else 6)
	if major then
		MurimVFX.PlaySealReveal(stage, mark.seal, accent, 1.6)
	end
	softenHudRealmLabel()

	task.spawn(function()
		task.wait(if major then 0.75 else 0.35)
		if not moment.Parent then
			return
		end
		tween(banner, BANNER_IN, { GroupTransparency = 0, Position = bannerRest })
		task.wait(BANNER_IN)
		playSoundHook("BreakthroughSettle")

		task.wait(BANNER_HOLD)
		if not moment.Parent then
			return
		end
		tween(banner, BANNER_OUT, { GroupTransparency = 1 }, Enum.EasingDirection.In)
		tween(wash, BANNER_OUT, { BackgroundTransparency = 1 }, Enum.EasingDirection.In)
		task.wait(BANNER_OUT + 0.6)
		if moment.Parent then
			moment:Destroy()
		end
		if currentMoment == moment then
			currentMoment = nil
		end
	end)
end

-- Server -> client data is still checked; anything malformed is ignored.
local function onStateSync(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local data = payload :: any
	local realmIndex = data.realmIndex
	if typeof(realmIndex) ~= "number" or realmIndex ~= math.floor(realmIndex) or not Realms[realmIndex] then
		return
	end

	local previous = lastRealmIndex
	lastRealmIndex = realmIndex
	if previous == nil or realmIndex <= previous then
		return
	end

	local realmName = if typeof(data.realmName) == "string"
		then string.sub(data.realmName, 1, 48)
		else Realms[realmIndex].name
	playBreakthrough(previous, realmIndex, realmName)
end

RemotesModule.GetRemote(RemotesModule.StateSync).OnClientEvent:Connect(onStateSync)
