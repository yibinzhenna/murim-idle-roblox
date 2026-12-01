--!strict
--[[
	FocusHighlight: a soft gold glow that hugs another GuiObject, wherever that object lives (client only).

	  local focus = FocusHighlight.new(screenGui)
	  focus.setTarget(button, { pointer = true })
	  focus.setTarget(nil)

	The ring is laid out from the target's AbsolutePosition and AbsoluteSize, measured against the ring's own
	layer, so it lands on the same pixels whatever ScreenInsets, GuiInset or UIScale either side uses. It is
	re-measured every rendered frame while a target is set, which covers window resizes, rotation and targets
	that move. Both strokes sit outside the target's border and nothing is drawn over it. The optional pointer
	sits outside the glow on the side facing the middle of the screen. Under ReduceMotion the glow is still.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UITheme = require(script.Parent.UITheme)

local FocusHighlight = {}

export type Options = {
	-- A small brush pointer outside the glow. Leave it off when the target sits among text.
	pointer: boolean?,
}

export type Handle = {
	setTarget: (target: GuiObject?, options: Options?) -> (),
	destroy: () -> (),
}

FocusHighlight.LAYER_NAME = "FocusHighlight"
-- Gap between the target's edge and the gold line, and the width of the halo outside that line.
FocusHighlight.PAD = 3
FocusHighlight.HALO = 5
local LINE = 2
local POINTER = Vector2.new(16, 26)
local POINTER_GAP = 6
local REDUCE_MOTION_ATTRIBUTE = "ReduceMotion"

local Colors = UITheme.Colors
local player = Players.LocalPlayer :: Player

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local instance = Instance.new(className) :: any
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function reducedMotion(): boolean
	if player:GetAttribute(REDUCE_MOTION_ATTRIBUTE) == true then
		return true
	end
	local ok, enabled = pcall(function(): boolean
		return GuiService.ReducedMotionEnabled
	end)
	return ok and enabled == true
end

-- The target's own corner radius in pixels, so the glow follows its shape.
local function cornerOf(target: GuiObject, size: Vector2): number
	local corner = target:FindFirstChildOfClass("UICorner")
	if not corner then
		return 0
	end
	local radius = corner.CornerRadius
	return math.min(radius.Scale * math.min(size.X, size.Y) + radius.Offset, math.min(size.X, size.Y) / 2)
end

function FocusHighlight.new(gui: ScreenGui): Handle
	local layer: Frame = make("Frame", {
		Name = FocusHighlight.LAYER_NAME,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = 50,
	}, gui)

	local function outline(name: string, color: Color3, thickness: number): (Frame, UICorner, UIStroke)
		local frame: Frame = make("Frame", {
			Name = name,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Active = false,
			Visible = false,
			ZIndex = 50,
		}, layer)
		local corner: UICorner = make("UICorner", {}, frame)
		local stroke: UIStroke = make("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = color,
			Thickness = thickness,
		}, frame)
		return frame, corner, stroke
	end

	-- Halo first (underneath): a wide, faint band that fades from pale gold at the top to deep gold below.
	local halo, haloCorner, haloStroke = outline("Halo", Color3.new(1, 1, 1), FocusHighlight.HALO)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Colors.GoldPale, Colors.Gold),
	}, haloStroke)
	local ring, ringCorner, ringStroke = outline("Ring", Color3.new(1, 1, 1), LINE)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Colors.GoldPale, Colors.Gold),
	}, ringStroke)

	-- Brush pointer, drawn pointing down: a tapered stroke ending in a half-diamond tip.
	local pointer: Frame = make("Frame", {
		Name = "Pointer",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(POINTER.X, POINTER.Y),
		Active = false,
		Visible = false,
		ZIndex = 51,
	}, layer)
	local brush: Frame = make("Frame", {
		Name = "Brush",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 51,
	}, pointer)
	local shaft: Frame = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(4, POINTER.Y - 8),
		BackgroundColor3 = Colors.Gold,
		BorderSizePixel = 0,
		ZIndex = 51,
	}, brush)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, shaft)
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.8, 0) }, shaft)
	local tip: Frame = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.fromOffset(11, 11),
		Rotation = 45,
		BackgroundColor3 = Colors.GoldPale,
		BorderSizePixel = 0,
		ZIndex = 51,
	}, brush)
	-- Only the lower half of the diamond is drawn, which leaves a downward tip.
	make("UIGradient", {
		Rotation = 45,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 1),
			NumberSequenceKeypoint.new(0.501, 0),
			NumberSequenceKeypoint.new(1, 0),
		}),
	}, tip)

	local target: GuiObject? = nil
	local wantsPointer = false
	local tweens: { Tween } = {}
	local follow: RBXScriptConnection? = nil

	local function breathe()
		for _, tween in tweens do
			tween:Cancel()
		end
		table.clear(tweens)
		ringStroke.Transparency = 0.05
		haloStroke.Transparency = 0.62
		haloStroke.Thickness = FocusHighlight.HALO
		brush.Position = UDim2.new()
		if not target or reducedMotion() then
			return
		end
		local info = TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		local goals: { { any } } = {
			{ ringStroke, { Transparency = 0.4 } },
			{ haloStroke, { Transparency = 0.86, Thickness = FocusHighlight.HALO + 3 } },
			{ brush, { Position = UDim2.fromOffset(0, -4) } },
		}
		for _, goal in goals do
			local tween = TweenService:Create(goal[1], info, goal[2])
			tween:Play()
			table.insert(tweens, tween)
		end
	end

	local function hide()
		ring.Visible = false
		halo.Visible = false
		pointer.Visible = false
	end

	local function place()
		local object = target
		if not (object and object:IsDescendantOf(game)) then
			hide()
			return
		end
		local size = object.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			hide()
			return
		end
		-- Both positions are in the same screen space, so their difference is the offset inside the layer.
		local origin = object.AbsolutePosition - layer.AbsolutePosition
		local pad = FocusHighlight.PAD
		local radius = cornerOf(object, size)
		local function fit(frame: Frame, corner: UICorner, grow: number)
			frame.Position = UDim2.fromOffset(origin.X - grow, origin.Y - grow)
			frame.Size = UDim2.fromOffset(size.X + grow * 2, size.Y + grow * 2)
			corner.CornerRadius = UDim.new(0, radius + grow)
			frame.Visible = true
		end
		fit(ring, ringCorner, pad)
		fit(halo, haloCorner, pad + LINE)

		if not wantsPointer then
			pointer.Visible = false
			return
		end
		-- The pointer stands on the side that faces the middle of the screen, clear of the halo.
		local reach = pad + LINE + FocusHighlight.HALO + 3 + POINTER_GAP
		local below = origin.Y + size.Y / 2 < layer.AbsoluteSize.Y / 2
		pointer.AnchorPoint = if below then Vector2.new(0.5, 0) else Vector2.new(0.5, 1)
		pointer.Rotation = if below then 180 else 0
		pointer.Position =
			UDim2.fromOffset(origin.X + size.X / 2, if below then origin.Y + size.Y + reach else origin.Y - reach)
		pointer.Visible = true
	end

	local motionChanged = player:GetAttributeChangedSignal(REDUCE_MOTION_ATTRIBUTE):Connect(breathe)

	local function setTarget(object: GuiObject?, options: Options?)
		wantsPointer = options ~= nil and options.pointer == true
		if object ~= target then
			target = object
			breathe()
		end
		if object and not follow then
			follow = RunService.RenderStepped:Connect(place)
		elseif not object and follow then
			follow:Disconnect()
			follow = nil
		end
		place()
	end

	local function destroy()
		setTarget(nil)
		motionChanged:Disconnect()
		layer:Destroy()
	end

	return { setTarget = setTarget, destroy = destroy }
end

return FocusHighlight
