--!strict

-- Sect Rebirth scroll: a small lacquer "道" button above the bottom-right stack (gold dot once a rebirth is
-- available) that opens a parchment scroll showing Dao Seals, the current bonus, what a rebirth would grant, and
-- what it resets / keeps. Rebirth needs a second "Confirm" press. Display only: the server validates everything.
-- Opens when LocalPlayer.ActivePanel == "Rebirth".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Economy = require(ReplicatedStorage.Shared.Economy)
local RebirthConfig = require(ReplicatedStorage.RebirthConfig)
local RebirthRemotes = require(ReplicatedStorage.RebirthRemotes)
local UITheme = require(ReplicatedStorage.Shared.UITheme)

type Snapshot = RebirthRemotes.Snapshot

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local actionRemote = RebirthRemotes.getRemote(RebirthRemotes.ACTION)
local syncRemote = RebirthRemotes.getRemote(RebirthRemotes.SYNC)

local Fonts = UITheme.Fonts
local Actions = RebirthRemotes.Actions
local rgb = Color3.fromRGB

local PARCHMENT = rgb(246, 231, 200) -- #F6E7C8
local LACQUER = rgb(74, 24, 18) -- #4A1812
local GOLD = rgb(217, 169, 78) -- #D9A94E
local INK = UITheme.Colors.Ink
local INK_SOFT = UITheme.Colors.InkSoft
local CINNABAR = UITheme.Colors.Cinnabar
local JADE = UITheme.Colors.JadeDark
local ROW_COLOR = PARCHMENT:Lerp(UITheme.Colors.ParchmentShade, 0.35)
local TRACK_COLOR = UITheme.Colors.ParchmentShade

local PANEL_NAME = "Rebirth"
local STAGE_ATTRIBUTE = "BattleHighestStage"
local FADE = TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local NOTICE_SECONDS = 3
local CONFIRM_SECONDS = 5

-- Above Sect/Codex, left of BountyUI's narrow-screen fallback slot at (1,-24,1,-136).
local BUTTON_SIZE = 44
local BUTTON_POSITION = UDim2.new(1, -76, 1, -136)
local SCROLL_SIZE = Vector2.new(460, 520)

local snapshot: Snapshot? = nil
local isOpen = false
local noticeToken = 0
local noticeActive = false
local confirmToken = 0
local confirming = false

local function corner(parent: GuiObject, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function stroke(parent: GuiObject, color: Color3, transparency: number, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Transparency = transparency
	s.Thickness = thickness or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function frame(parent: Instance, size: UDim2, position: UDim2, color: Color3?): Frame
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = position
	f.BorderSizePixel = 0
	if color then
		f.BackgroundColor3 = color
	else
		f.BackgroundTransparency = 1
	end
	f.Parent = parent
	return f
end

local function label(parent: Instance, text: string, props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Font = Fonts.Serif
	l.TextColor3 = INK
	l.TextSize = UITheme.Sizes.BodyText
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Text = text
	for key, value in props do
		(l :: any)[key] = value
	end
	l.Parent = parent
	return l
end

local function setPanel(name: string)
	player:SetAttribute("ActivePanel", name)
	local events = ReplicatedStorage:FindFirstChild("MurimUIEvents")
	if events and events:IsA("BindableEvent") then
		events:Fire(name)
	end
end

-- Root ------------------------------------------------------------------------------------------------

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "RebirthUI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 6

-- Button ----------------------------------------------------------------------------------------------

local toggle = Instance.new("TextButton")
toggle.Name = "RebirthButton"
toggle.AnchorPoint = Vector2.new(1, 1)
toggle.Position = BUTTON_POSITION
toggle.Size = UDim2.fromOffset(BUTTON_SIZE, BUTTON_SIZE)
toggle.BackgroundColor3 = LACQUER
toggle.AutoButtonColor = false
toggle.Text = ""
toggle.Parent = screenGui
corner(toggle, 6)
local toggleStroke = stroke(toggle, GOLD, 0.35, 1.5)

local toggleInner = frame(toggle, UDim2.new(1, -10, 1, -10), UDim2.fromOffset(5, 5), PARCHMENT)
corner(toggleInner, 4)
stroke(toggleInner, GOLD, 0.4)
label(toggleInner, "道", {
	Size = UDim2.fromScale(1, 1),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextColor3 = LACQUER,
	TextSize = 22,
	Font = Fonts.Title,
})

local readyDot = frame(toggle, UDim2.fromOffset(12, 12), UDim2.new(1, -2, 0, 2), GOLD)
readyDot.AnchorPoint = Vector2.new(0.5, 0.5)
readyDot.Visible = false
corner(readyDot, 6)
stroke(readyDot, LACQUER, 0, 2)

local tooltip = frame(toggle, UDim2.fromOffset(110, 22), UDim2.new(0.5, 0, 0, -6), PARCHMENT)
tooltip.AnchorPoint = Vector2.new(0.5, 1)
tooltip.Visible = false
corner(tooltip, 4)
stroke(tooltip, GOLD, 0.3)
label(tooltip, "Sect Rebirth", {
	Size = UDim2.fromScale(1, 1),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 14,
})

toggle.MouseEnter:Connect(function()
	tooltip.Visible = not isOpen
	TweenService:Create(toggleStroke, FADE, { Transparency = 0 }):Play()
end)
toggle.MouseLeave:Connect(function()
	tooltip.Visible = false
	TweenService:Create(toggleStroke, FADE, { Transparency = 0.35 }):Play()
end)

-- Scroll ----------------------------------------------------------------------------------------------

local shade = Instance.new("TextButton")
shade.Name = "RebirthShade"
shade.Size = UDim2.fromScale(1, 1)
shade.BackgroundColor3 = LACQUER
shade.BackgroundTransparency = 1
shade.AutoButtonColor = false
shade.Text = ""
shade.Visible = false
shade.Parent = screenGui

local scroll = frame(shade, UDim2.fromOffset(SCROLL_SIZE.X, SCROLL_SIZE.Y), UDim2.fromScale(0.5, 0.5))
scroll.Name = "RebirthScroll"
scroll.AnchorPoint = Vector2.new(0.5, 0.5)
scroll.Active = true
local scrollScale = Instance.new("UIScale")
scrollScale.Parent = scroll

local function fitScale(): number
	local camera = Workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	return math.min(1, (viewport.Y - 32) / SCROLL_SIZE.Y, (viewport.X - 32) / SCROLL_SIZE.X)
end

local body = frame(scroll, UDim2.new(1, -20, 1, -20), UDim2.fromOffset(10, 10), PARCHMENT)
body.Active = true
stroke(body, GOLD, 0.2, 1.5)

local function roller(y: UDim)
	local bar = frame(scroll, UDim2.new(1, 0, 0, 20), UDim2.new(UDim.new(0, 0), y), LACQUER)
	bar.ZIndex = 3
	corner(bar, 6)
	stroke(bar, GOLD, 0.1, 1.5)
	local inlay = frame(bar, UDim2.new(1, -40, 0, 2), UDim2.new(0, 20, 0.5, -1), GOLD)
	inlay.BackgroundTransparency = 0.35
	inlay.ZIndex = 4
	for _, x in { 0, 1 } do
		local knob = frame(bar, UDim2.fromOffset(12, 28), UDim2.new(x, 0, 0.5, 0), GOLD)
		knob.AnchorPoint = Vector2.new(0.5, 0.5)
		knob.ZIndex = 4
		corner(knob, 4)
		stroke(knob, LACQUER, 0.2)
	end
end
roller(UDim.new(0, 0))
roller(UDim.new(1, -20))

label(body, "Sect Rebirth", {
	Position = UDim2.fromOffset(0, 16),
	Size = UDim2.new(1, 0, 0, 32),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextColor3 = LACQUER,
	TextSize = 30,
	Font = Fonts.Display,
})
local subtitle = label(body, "", {
	Position = UDim2.fromOffset(40, 48),
	Size = UDim2.new(1, -80, 0, 18),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextColor3 = INK_SOFT,
	TextSize = 14,
})

local closeButton = Instance.new("TextButton")
closeButton.Name = "Close"
closeButton.AutoButtonColor = false
closeButton.Size = UDim2.fromOffset(28, 28)
closeButton.Position = UDim2.new(1, -42, 0, 18)
closeButton.BackgroundColor3 = LACQUER
closeButton.Font = Fonts.Button
closeButton.TextSize = 14
closeButton.TextColor3 = PARCHMENT
closeButton.Text = UITheme.Glyphs.Close
closeButton.Parent = body
corner(closeButton, 6)
stroke(closeButton, GOLD, 0.2)

local rule = frame(body, UDim2.new(1, -32, 0, 1), UDim2.fromOffset(16, 74), GOLD)
rule.BackgroundTransparency = 0.3

-- Dao Seal ledger: a large seal stamp beside the current totals.
local ledger = frame(body, UDim2.new(1, -32, 0, 92), UDim2.fromOffset(16, 86), ROW_COLOR)
corner(ledger, 6)
stroke(ledger, GOLD, 0.45)

local stamp = frame(ledger, UDim2.fromOffset(68, 68), UDim2.new(0, 12, 0.5, -34), LACQUER)
corner(stamp, 6)
stroke(stamp, GOLD, 0.15, 1.5)
label(stamp, "道印", {
	Size = UDim2.fromScale(1, 1),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextColor3 = GOLD,
	TextSize = 26,
	Font = Fonts.Title,
})

local sealsLabel = label(ledger, "", {
	Position = UDim2.fromOffset(94, 10),
	Size = UDim2.new(1, -106, 0, 24),
	TextColor3 = LACQUER,
	TextSize = 22,
	Font = Fonts.Title,
})
local bonusLabel = label(ledger, "", {
	Position = UDim2.fromOffset(94, 38),
	Size = UDim2.new(1, -106, 0, 18),
	TextColor3 = INK,
	TextSize = 16,
	Font = Fonts.Body,
})
local countLabel = label(ledger, "", {
	Position = UDim2.fromOffset(94, 62),
	Size = UDim2.new(1, -106, 0, 16),
	TextColor3 = INK_SOFT,
	TextSize = 14,
})

-- Requirement track.
local stageLabel = label(body, "", {
	Position = UDim2.fromOffset(16, 190),
	Size = UDim2.new(1, -32, 0, 18),
	TextSize = 16,
	Font = Fonts.Body,
})
local track = frame(body, UDim2.new(1, -32, 0, 8), UDim2.fromOffset(16, 214), TRACK_COLOR)
corner(track, 4)
local trackFill = frame(track, UDim2.fromScale(0, 1), UDim2.new(), GOLD)
corner(trackFill, 4)
local grantLabel = label(body, "", {
	Position = UDim2.fromOffset(16, 230),
	Size = UDim2.new(1, -32, 0, 18),
	TextColor3 = CINNABAR,
	TextSize = 16,
})

-- Resets / Keeps columns.
local function listCard(x: UDim, title: string, lines: { string }, accent: Color3)
	local card = frame(body, UDim2.new(0.5, -22, 0, 150), UDim2.new(x, UDim.new(0, 260)), ROW_COLOR)
	corner(card, 6)
	stroke(card, accent, 0.4)
	label(card, title, {
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 22),
		TextColor3 = accent,
		TextSize = 18,
		Font = Fonts.Title,
	})
	for index, text in lines do
		label(card, `·  {text}`, {
			Position = UDim2.fromOffset(12, 10 + index * 24),
			Size = UDim2.new(1, -24, 0, 20),
			TextSize = 15,
		})
	end
end
listCard(UDim.new(0, 16), "Resets", {
	"Stage progress",
	"Squad level & XP",
	`Coins (to {Economy.STARTING_COINS})`,
	"Uncollected idle spoils",
}, CINNABAR)
listCard(UDim.new(0.5, 6), "Keeps", {
	"Heroes & stars",
	"Hero gear",
	"Gems",
	"Every Dao Seal earned",
}, JADE)

local rebirthButton = Instance.new("TextButton")
rebirthButton.Name = "RebirthConfirm"
rebirthButton.AutoButtonColor = false
rebirthButton.AnchorPoint = Vector2.new(0.5, 0)
rebirthButton.Size = UDim2.fromOffset(220, 40)
rebirthButton.Position = UDim2.new(0.5, 0, 0, 424)
rebirthButton.Font = Fonts.Button
rebirthButton.TextSize = 18
rebirthButton.Parent = body
corner(rebirthButton, 6)
local rebirthStroke = stroke(rebirthButton, GOLD, 0.2, 1.5)

local footnote = label(body, "Collect your idle spoils first; they are forfeited on rebirth.", {
	Position = UDim2.fromOffset(16, 470),
	Size = UDim2.new(1, -32, 0, 16),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextColor3 = INK_SOFT,
	TextSize = 13,
})
footnote.TextWrapped = true

-- Rendering -------------------------------------------------------------------------------------------

-- Server-set attribute, so the preview follows stage clears between syncs; the server re-checks on rebirth.
local function currentCleared(): number
	local live = player:GetAttribute(STAGE_ATTRIBUTE)
	if typeof(live) == "number" then
		return live
	end
	local s = snapshot
	return if s then s.highestCleared else 0
end

local function renderSubtitle()
	if noticeActive then
		return
	end
	subtitle.TextColor3 = INK_SOFT
	subtitle.Text = if snapshot then "輪迴  ·  Begin again, carrying the Dao" else "Unrolling the sect records…"
end

local function render()
	local s = snapshot
	local required = if s then s.requiredStage else RebirthConfig.REQUIRED_STAGE
	local cleared = currentCleared()
	local seals = if s then s.daoSeals else 0
	local gain = RebirthConfig.sealsForClear(cleared)
	local eligible = s ~= nil and gain > 0

	readyDot.Visible = eligible
	sealsLabel.Text = `Dao Seals  {seals}`
	bonusLabel.Text = `{RebirthConfig.formatBonus(seals)} Team Power & Idle Spoils`
	countLabel.Text = if s then `Rebirths completed: {s.count}` else ""
	stageLabel.Text = `Highest stage cleared   {math.min(cleared, 1e6)} / {required}`
	trackFill.Size = UDim2.fromScale(math.clamp(cleared / required, 0, 1), 1)
	grantLabel.Text = if eligible
		then `Rebirth now: +{gain} Dao Seal{if gain == 1 then "" else "s"}  ->  {RebirthConfig.formatBonus(
			math.min(seals + gain, RebirthConfig.MAX_DAO_SEALS)
		)} bonus`
		else `Clear Stage {required} to earn a Rebirth.`

	if not eligible then
		confirming = false
		rebirthButton.BackgroundColor3 = TRACK_COLOR
		rebirthButton.TextColor3 = INK_SOFT
		rebirthButton.Text = `Requires Stage {required}`
		rebirthStroke.Transparency = 0.6
	elseif confirming then
		rebirthButton.BackgroundColor3 = CINNABAR
		rebirthButton.TextColor3 = PARCHMENT
		rebirthButton.Text = "Confirm Rebirth"
		rebirthStroke.Transparency = 0
	else
		rebirthButton.BackgroundColor3 = LACQUER
		rebirthButton.TextColor3 = PARCHMENT
		rebirthButton.Text = "Rebirth"
		rebirthStroke.Transparency = 0.2
	end
	renderSubtitle()
end

local function showNotice(notice: RebirthRemotes.Notice)
	noticeToken += 1
	local token = noticeToken
	noticeActive = true
	subtitle.Text = notice.text
	subtitle.TextColor3 = if notice.ok then JADE else CINNABAR
	task.delay(NOTICE_SECONDS, function()
		if noticeToken == token then
			noticeActive = false
			renderSubtitle()
		end
	end)
end

rebirthButton.Activated:Connect(function()
	local s = snapshot
	if not s or RebirthConfig.sealsForClear(currentCleared()) <= 0 then
		return
	end
	if not confirming then
		confirming = true
		confirmToken += 1
		local token = confirmToken
		render()
		task.delay(CONFIRM_SECONDS, function()
			if confirmToken == token and confirming then
				confirming = false
				render()
			end
		end)
		return
	end
	confirming = false
	confirmToken += 1
	actionRemote:FireServer(Actions.Rebirth)
	render()
end)

local function setOpen(open: boolean)
	if open == isOpen then
		return
	end
	isOpen = open
	tooltip.Visible = false
	confirming = false
	if open then
		shade.Visible = true
		scrollScale.Scale = fitScale() * 0.96
		TweenService:Create(shade, FADE, { BackgroundTransparency = 0.45 }):Play()
		TweenService:Create(scrollScale, FADE, { Scale = fitScale() }):Play()
		actionRemote:FireServer(Actions.Sync)
		render()
	else
		local fade = TweenService:Create(shade, FADE, { BackgroundTransparency = 1 })
		fade.Completed:Connect(function()
			if not isOpen then
				shade.Visible = false
			end
		end)
		fade:Play()
	end
end

syncRemote.OnClientEvent:Connect(function(newSnapshot: Snapshot, notice: RebirthRemotes.Notice?)
	snapshot = newSnapshot
	render()
	if notice and isOpen then
		showNotice(notice)
	end
end)

player:GetAttributeChangedSignal(STAGE_ATTRIBUTE):Connect(render)

toggle.Activated:Connect(function()
	setPanel(if player:GetAttribute("ActivePanel") == PANEL_NAME then "Battle" else PANEL_NAME)
end)

local function closePanel()
	if player:GetAttribute("ActivePanel") == PANEL_NAME then
		setPanel("Battle")
	end
end
closeButton.Activated:Connect(closePanel)
shade.Activated:Connect(closePanel)

player:GetAttributeChangedSignal("ActivePanel"):Connect(function()
	setOpen(player:GetAttribute("ActivePanel") == PANEL_NAME)
end)

local function onViewportChanged()
	if isOpen then
		scrollScale.Scale = fitScale()
	end
end

local function watchViewport()
	onViewportChanged()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(onViewportChanged)
	end
end
watchViewport()
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchViewport)

screenGui.Parent = playerGui
render()
setOpen(player:GetAttribute("ActivePanel") == PANEL_NAME)
actionRemote:FireServer(Actions.Sync)
