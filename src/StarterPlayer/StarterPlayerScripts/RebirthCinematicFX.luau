--!strict

--[[
	Sect Rebirth ceremony (輪迴), the drawing half. Shared/RebirthCinematic turns the server's rebirth summary
	into a timeline of beats; this module plays them on one full-screen ScreenGui: the screen sinks to ink,
	ink blooms spread, the wheel of reincarnation turns and slows while the Dao Seal count rises, then the 輪迴
	seal lands over a few plain lines (which life this is, the seals gained, a new record, where you wake).
	With ReduceMotion it is a calm fade of the still wheel, the seal and the final numbers only.

	Display only: RebirthUI calls `play(summary, restartStage)` when a RebirthSync carries a summary. Nothing
	is sent to the server, and skipping changes nothing that was granted.

	Every Instance is built once (on the first play) and reused; while idle the ScreenGui is disabled, so it
	blocks nothing. A tap anywhere after `skipAfter` seconds (1s) ends it, and it always ends by itself.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local CombatVFXConfig = require(ReplicatedStorage.CombatVFXConfig)
local Cinematic = require(ReplicatedStorage.Shared:WaitForChild("RebirthCinematic"))
local IntroGate = require(ReplicatedStorage.Shared.IntroGate)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local Viewport = require(ReplicatedStorage.Shared.Viewport)

local RebirthCinematicFX = {}

RebirthCinematicFX.GUI_NAME = "RebirthCinematic"
-- Above every panel and the breakthrough cinematic.
RebirthCinematicFX.DISPLAY_ORDER = 41

local player = Players.LocalPlayer
local Faces = UITheme.Faces
local rgb = Color3.fromRGB

local INK_SKY = rgb(16, 14, 16)
local INK_WASH = rgb(58, 54, 56)
local PAPER = rgb(246, 231, 200)
local GOLD = rgb(217, 169, 78)
local JADE = rgb(150, 206, 172)
local STROKE = rgb(18, 12, 10)

local SKY_TRANSPARENCY = 0.08
local SKIP_FADE_SECONDS = 0.2
local BLOOMS = 6
local SPOKES = 6
local BEADS = 12
local COUNT_STEP_SECONDS = 1 / 30

type Scene = {
	gui: ScreenGui,
	content: CanvasGroup,
	sky: Frame,
	blooms: { Frame },
	wheel: Frame,
	count: TextLabel,
	countCaption: TextLabel,
	seal: TextLabel,
	sealScale: UIScale,
	lines: { TextLabel },
	hint: TextLabel,
	flash: Frame,
}

local scene: Scene? = nil
-- Bumped by every play and every ending, so beats scheduled for an older run do nothing.
local runId = 0
local canSkip = false

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local instance = Instance.new(className)
	for key, value in props do
		(instance :: any)[key] = value
	end
	instance.Parent = parent
	return instance
end

local function frame(parent: Instance, name: string, color: Color3?, zIndex: number): Frame
	return make("Frame", {
		Name = name,
		BackgroundColor3 = color or PAPER,
		BackgroundTransparency = if color then 0 else 1,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = zIndex,
	}, parent)
end

local function round(target: Instance)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, target)
end

-- Light text with a dark outline, so it reads over the ink sky and over the wheel.
local function text(parent: Instance, name: string, face: Font, color: Color3, zIndex: number): TextLabel
	local label: TextLabel = make("TextLabel", {
		Name = name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = false,
		FontFace = face,
		TextColor3 = color,
		TextSize = Cinematic.MIN_TEXT_PIXELS,
		TextTransparency = 1,
		Text = "",
		ZIndex = zIndex,
	}, parent)
	make("UIStroke", { Color = STROKE, Thickness = 2, Transparency = 1 }, label)
	return label
end

local function tween(
	instance: Instance,
	seconds: number,
	goals: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
)
	TweenService:Create(
		instance,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Sine, direction or Enum.EasingDirection.Out),
		goals
	):Play()
end

local function showText(label: TextLabel, seconds: number)
	tween(label, seconds, { TextTransparency = 0 })
	local outline = label:FindFirstChildOfClass("UIStroke")
	if outline then
		tween(outline, seconds, { Transparency = 0.1 })
	end
end

local function hideText(label: TextLabel)
	label.TextTransparency = 1
	local outline = label:FindFirstChildOfClass("UIStroke")
	if outline then
		outline.Transparency = 1
	end
end

local function reducedMotion(): boolean
	if player:GetAttribute(CombatVFXConfig.REDUCE_MOTION_ATTRIBUTE) == true then
		return true
	end
	local ok, enabled = pcall(function(): boolean
		return GuiService.ReducedMotionEnabled
	end)
	return ok and enabled == true
end

-- Build (once) -------------------------------------------------------------------------------------------

local function build(playerGui: Instance): Scene
	local gui: ScreenGui = make("ScreenGui", {
		Name = RebirthCinematicFX.GUI_NAME,
		ResetOnSpawn = false,
		-- Full-bleed on purpose: the ink sky must cover the whole screen, notch and top bar included.
		IgnoreGuiInset = true,
		ScreenInsets = Enum.ScreenInsets.None,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = RebirthCinematicFX.DISPLAY_ORDER,
		Enabled = false,
	})

	-- Takes every tap while the ceremony is up; skips once `canSkip` is set.
	local catcher: TextButton = make("TextButton", {
		Name = "Skip",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 1,
	}, gui)

	local content: CanvasGroup = make("CanvasGroup", {
		Name = "Content",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = 2,
	}, gui)

	local sky = frame(content, "Sky", INK_SKY, 1)
	sky.Size = UDim2.fromScale(1, 1)
	sky.BackgroundTransparency = 1

	local blooms: { Frame } = {}
	for index = 1, BLOOMS do
		local bloom = frame(content, "InkBloom", INK_WASH, 2)
		bloom.AnchorPoint = Vector2.new(0.5, 0.5)
		bloom.BackgroundTransparency = 1
		round(bloom)
		blooms[index] = bloom
	end

	-- The wheel: a gold rim, six spokes through the hub (twelve arms), beads on the rim, a jade hub.
	local wheel = frame(content, "Wheel", nil, 3)
	wheel.AnchorPoint = Vector2.new(0.5, 0.5)
	wheel.Position = UDim2.fromScale(0.5, 0.42)
	local rim = frame(wheel, "Rim", nil, 3)
	rim.Size = UDim2.fromScale(1, 1)
	round(rim)
	make("UIStroke", { Name = "RimStroke", Color = GOLD, Thickness = 5, Transparency = 1 }, rim)
	for index = 1, SPOKES do
		local spoke = frame(wheel, "Spoke", GOLD, 3)
		spoke.AnchorPoint = Vector2.new(0.5, 0.5)
		spoke.Position = UDim2.fromScale(0.5, 0.5)
		spoke.Size = UDim2.new(1, -10, 0, 3)
		spoke.Rotation = (index - 1) * (180 / SPOKES)
		spoke.BackgroundTransparency = 1
	end
	for index = 1, BEADS do
		local angle = (index - 1) / BEADS * math.pi * 2
		local bead = frame(wheel, "Bead", PAPER, 4)
		bead.AnchorPoint = Vector2.new(0.5, 0.5)
		bead.Position = UDim2.fromScale(0.5 + math.cos(angle) * 0.5, 0.5 + math.sin(angle) * 0.5)
		bead.Size = UDim2.fromScale(0.06, 0.06)
		bead.BackgroundTransparency = 1
		round(bead)
	end
	local hub = frame(wheel, "Hub", JADE, 4)
	hub.AnchorPoint = Vector2.new(0.5, 0.5)
	hub.Position = UDim2.fromScale(0.5, 0.5)
	hub.Size = UDim2.fromScale(0.16, 0.16)
	hub.BackgroundTransparency = 1
	round(hub)

	local seal = text(content, "SealHanzi", Faces.Hanzi, PAPER, 6)
	seal.AnchorPoint = Vector2.new(0.5, 0.5)
	seal.Position = UDim2.fromScale(0.5, 0.42)
	UITheme.applyHanzi(seal, Cinematic.MIN_HANZI_PIXELS)
	seal.TextTransparency = 1
	local sealScale: UIScale = make("UIScale", {}, seal)

	local countCaption = text(content, "CountCaption", Faces.Title, PAPER, 6)
	countCaption.AnchorPoint = Vector2.new(0.5, 0)
	countCaption.Text = "Dao Seals"
	local count = text(content, "SealCount", Faces.Numbers, GOLD, 6)
	count.AnchorPoint = Vector2.new(0.5, 0)

	local lines: { TextLabel } = {}
	for index = 1, Cinematic.MAX_LINES do
		local line = text(content, "Line", if index == 1 then Faces.Title else Faces.Serif, PAPER, 6)
		line.AnchorPoint = Vector2.new(0.5, 0)
		lines[index] = line
	end

	local hint = text(content, "SkipHint", Faces.Serif, PAPER, 6)
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Position = UDim2.new(0.5, 0, 1, -8)
	hint.Size = UDim2.new(1, 0, 0, Cinematic.HINT_BAND - 12)
	hint.Text = "Tap to continue"

	local flash = frame(content, "Flash", PAPER, 9)
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundTransparency = 1

	local built: Scene = {
		gui = gui,
		content = content,
		sky = sky,
		blooms = blooms,
		wheel = wheel,
		count = count,
		countCaption = countCaption,
		seal = seal,
		sealScale = sealScale,
		lines = lines,
		hint = hint,
		flash = flash,
	}
	catcher.Activated:Connect(function()
		if canSkip and gui.Enabled then
			RebirthCinematicFX.stop(SKIP_FADE_SECONDS)
		end
	end)
	gui.Parent = playerGui
	return built
end

-- Per play ---------------------------------------------------------------------------------------------

local function setWheelShown(view: Scene, seconds: number, shown: boolean)
	local rimStroke = view.wheel:FindFirstChild("RimStroke", true)
	if rimStroke then
		tween(rimStroke, seconds, { Transparency = if shown then 0.1 else 1 })
	end
	for _, part in view.wheel:GetChildren() do
		if part:IsA("Frame") and part.Name ~= "Rim" then
			local target = if not shown then 1 elseif part.Name == "Spoke" then 0.35 else 0.05
			tween(part, seconds, { BackgroundTransparency = target })
		end
	end
end

-- Everything back to its start, sized for this screen.
local function layout(view: Scene, spec: Cinematic.Spec, phone: boolean)
	local box = if phone then Cinematic.LAYOUT.phone else Cinematic.LAYOUT.desktop
	local wheelSize = box.wheel
	view.content.GroupTransparency = 0
	view.sky.BackgroundTransparency = 1
	view.flash.BackgroundTransparency = 1

	view.wheel.Size = UDim2.fromOffset(wheelSize, wheelSize)
	view.wheel.Position = UDim2.fromScale(0.5, box.centerY)
	view.seal.Position = UDim2.fromScale(0.5, box.centerY)
	view.wheel.Rotation = 0
	setWheelShown(view, 0, false)

	for index, bloom in view.blooms do
		local angle = (index - 1) / BLOOMS * math.pi * 2
		bloom.Position = UDim2.fromScale(0.5 + math.cos(angle) * 0.3, box.centerY + math.sin(angle) * 0.28)
		bloom.Size = UDim2.fromOffset(wheelSize * 0.3, wheelSize * 0.3)
		bloom.BackgroundTransparency = 1
	end

	view.seal.Text = spec.seal.hanzi
	view.seal.TextSize = math.max(spec.seal.size, Cinematic.MIN_HANZI_PIXELS)
	view.seal.Size = UDim2.fromOffset(spec.seal.size * 3, spec.seal.size * 1.4)
	view.sealScale.Scale = 1
	hideText(view.seal)

	local screenHeight = view.gui.AbsoluteSize.Y
	local at = Cinematic.textLayout(phone, screenHeight, #spec.lines)
	view.countCaption.TextSize = math.max(spec.text.line, Cinematic.MIN_TEXT_PIXELS)
	view.countCaption.Position = UDim2.new(0.5, 0, 0, at.caption)
	view.countCaption.Size = UDim2.new(1, 0, 0, at.lineHeight)
	hideText(view.countCaption)
	view.count.TextSize = math.max(spec.text.count, Cinematic.MIN_TEXT_PIXELS)
	view.count.Position = UDim2.new(0.5, 0, 0, at.count)
	view.count.Size = UDim2.new(1, 0, 0, spec.text.count + 6)
	view.count.Text = tostring(Cinematic.countAt(spec, 0))
	hideText(view.count)

	for index, line in view.lines do
		local content = spec.lines[index]
		line.Visible = content ~= nil
		line.Text = content or ""
		line.TextSize = math.max(spec.text.line, Cinematic.MIN_TEXT_PIXELS)
		line.Position = UDim2.new(0.5, 0, 0, at.lines + (index - 1) * at.lineHeight)
		line.Size = UDim2.new(1, -24, 0, at.lineHeight)
		hideText(line)
	end
	hideText(view.hint)
end

local BEATS: { [string]: (view: Scene, params: { [string]: any }, spec: Cinematic.Spec, id: number) -> () } = {}

function BEATS.darken(view, params)
	tween(view.sky, params.seconds, { BackgroundTransparency = SKY_TRANSPARENCY })
	if params.seconds >= 0.8 then
		-- ReduceMotion: the wheel is shown still.
		setWheelShown(view, params.seconds, true)
	end
end

function BEATS.ink(view, params)
	for index, bloom in view.blooms do
		local size = bloom.Size.X.Offset * (3 + index % 3)
		tween(bloom, params.seconds, {
			Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = 0.55 + (index % 3) * 0.1,
		}, Enum.EasingStyle.Quad)
	end
end

function BEATS.wheel(view, params)
	setWheelShown(view, 0.4, true)
	tween(view.wheel, params.seconds, { Rotation = 360 * params.turns }, Enum.EasingStyle.Quart)
end

function BEATS.count(view, params, spec, id)
	showText(view.countCaption, 0.3)
	showText(view.count, 0.3)
	if params.seconds <= 0 then
		view.count.Text = tostring(params.to)
		return
	end
	local started = os.clock()
	local at = 0
	for _, entry in spec.beats do
		if entry.kind == "count" then
			at = entry.t
		end
	end
	task.spawn(function()
		while runId == id do
			local elapsed = os.clock() - started
			view.count.Text = tostring(Cinematic.countAt(spec, at + elapsed))
			if elapsed >= params.seconds then
				break
			end
			task.wait(COUNT_STEP_SECONDS)
		end
		if runId == id then
			view.count.Text = tostring(params.to)
		end
	end)
end

function BEATS.flash(view, params)
	view.flash.BackgroundTransparency = 1 - math.min(params.alpha, Cinematic.MAX_FLASH_ALPHA)
	tween(view.flash, params.seconds, { BackgroundTransparency = 1 })
end

function BEATS.record(view, params)
	view.count.TextColor3 = JADE
	tween(view.count, params.seconds, { TextColor3 = GOLD })
end

function BEATS.seal(view, params)
	if params.slam then
		view.sealScale.Scale = 1.8
		tween(view.sealScale, params.seconds, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	showText(view.seal, params.seconds)
end

function BEATS.plaque(view, params, spec)
	-- The final numbers, whatever the count beat was doing.
	view.count.Text = tostring(spec.seals.to)
	showText(view.countCaption, params.seconds)
	showText(view.count, params.seconds)
	for index, line in view.lines do
		if spec.lines[index] then
			showText(line, params.seconds)
		end
	end
end

function BEATS.fade(view, params)
	tween(view.content, params.seconds, { GroupTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
end

-- Public -----------------------------------------------------------------------------------------------

-- Builds the ScreenGui if it is not there yet. Safe to call more than once.
function RebirthCinematicFX.mount(): boolean
	if scene and scene.gui.Parent then
		return true
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return false
	end
	scene = build(playerGui)
	return true
end

function RebirthCinematicFX.isPlaying(): boolean
	return scene ~= nil and scene.gui.Enabled
end

-- Fades out over `seconds` and disables the ScreenGui; the timer, not the tween, takes it down.
function RebirthCinematicFX.stop(seconds: number?)
	local view = scene
	if not view or not view.gui.Enabled then
		return
	end
	runId += 1
	local id = runId
	canSkip = false
	local fade = seconds or 0
	tween(view.content, fade, { GroupTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
	task.delay(fade, function()
		if runId == id then
			view.gui.Enabled = false
		end
	end)
end

export type Summary = {
	sealsGained: number,
	recordSeals: number,
	fromStage: number,
	newRecord: boolean,
	count: number,
	daoSeals: number,
}

--[[
	Plays the ceremony for a rebirth the server has already granted. `restartStage` is the `highestCleared`
	the new life starts with. Returns true when it started (or was withheld because the intro gate is
	closed), false when it could not run.
]]
function RebirthCinematicFX.play(summary: Summary, restartStage: number): boolean
	if type(summary) ~= "table" then
		return false
	end
	if not IntroGate.isOpen(player) then
		return true
	end
	local ok = pcall(function()
		assert(RebirthCinematicFX.mount(), "no PlayerGui")
		local view = scene :: Scene
		local phone = Viewport.isPhone()
		local spec = Cinematic.build({
			sealsGained = summary.sealsGained,
			recordSeals = summary.recordSeals,
			daoSeals = summary.daoSeals,
			count = summary.count,
			fromStage = summary.fromStage,
			newRecord = summary.newRecord,
			restartStage = restartStage,
			reduceMotion = reducedMotion(),
			phone = phone,
		})
		runId += 1
		local id = runId
		canSkip = false
		layout(view, spec, phone)
		view.gui:SetAttribute("ReduceMotion", spec.reduceMotion)
		view.gui.Enabled = true
		for _, beat in spec.beats do
			task.delay(beat.t, function()
				local run = BEATS[beat.kind]
				if runId == id and run then
					run(view, beat.params, spec, id)
				end
			end)
		end
		task.delay(spec.skipAfter, function()
			if runId == id then
				canSkip = true
				showText(view.hint, 0.3)
			end
		end)
		-- Failsafe: gone shortly after the timeline's end even if a beat errored.
		task.delay(spec.duration + 0.5, function()
			if runId == id then
				RebirthCinematicFX.stop(0)
			end
		end)
	end)
	if not ok then
		RebirthCinematicFX.stop(0)
	end
	return ok
end

return RebirthCinematicFX
