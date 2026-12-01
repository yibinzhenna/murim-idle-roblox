--!strict
--[[
	Viewport: the one place that knows what kind of screen the game is on (client only).

	`Viewport.class()` is "phone", "tablet" or "desktop", worked out from the camera's ViewportSize. It is
	mirrored on the LocalPlayer as the "ViewportClass" attribute, and `Viewport.onChanged` fires whenever the
	class, the size or the safe insets change (rotation, window resize, Studio's device emulator).

	The UI is drawn for 1280x720 and scaled down with UIScale. On a phone that scale is about 0.55, which
	would take 17px body text to 9px, so phone layouts are re-arranged instead of shrunk:

	* `Viewport.insets()`   device safe area (notch, home bar) in screen pixels, for full-bleed ScreenGuis.
	* `Viewport.topbar()`   the strip Roblox leaves free beside its own top-left menu buttons.

	Phone panels are hosted by Shared/PhoneSheet, which builds on this module and MurimFrame.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Viewport = {}

export type Class = "phone" | "tablet" | "desktop"
export type Insets = { left: number, top: number, right: number, bottom: number }

Viewport.ATTRIBUTE = "ViewportClass"
-- Smallest tappable size and the smallest gap between two tappable things, in rendered pixels.
Viewport.TOUCH_MIN = 44
Viewport.GAP_MIN = 8
-- A phone is any screen whose short side is at most this (landscape 667x375 ... 932x430).
Viewport.PHONE_MAX_SHORT_SIDE = 500
-- Anything wider than a phone but narrower than this is a tablet (1024x768, 1180x820).
Viewport.TABLET_MAX_WIDTH = 1200
Viewport.SHEET_HEADER = 48
-- Height the phone bottom bar takes above the bottom safe inset; the dock fan-out opens above it.
Viewport.PHONE_BAR = 64
Viewport.FALLBACK_SIZE = Vector2.new(1280, 720)

local player = Players.LocalPlayer :: Player

function Viewport.classify(size: Vector2): Class
	if math.min(size.X, size.Y) <= Viewport.PHONE_MAX_SHORT_SIDE then
		return "phone"
	elseif size.X < Viewport.TABLET_MAX_WIDTH then
		return "tablet"
	end
	return "desktop"
end

-- Two empty ScreenGuis measure the screen: one full bleed, one that Roblox lays out inside the device safe
-- area. Their difference is the notch / home-bar insets, which no API reports directly. (The camera's
-- ViewportSize is not used for this: on a notched device it describes the safe area, not the whole screen.)
local fullProbe: ScreenGui? = nil
local safeProbe: ScreenGui? = nil

local function ensureProbes(): (ScreenGui?, ScreenGui?)
	if fullProbe and safeProbe then
		return fullProbe, safeProbe
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return nil, nil
	end
	local full = Instance.new("ScreenGui")
	full.Name = "MurimFullScreen"
	-- Full bleed on purpose: this empty probe only measures the whole screen.
	full.ScreenInsets = Enum.ScreenInsets.None
	full.ResetOnSpawn = false
	full.DisplayOrder = -1
	full.Parent = playerGui
	local safe = Instance.new("ScreenGui")
	safe.Name = "MurimSafeArea"
	safe.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	safe.ResetOnSpawn = false
	safe.DisplayOrder = -1
	safe.Parent = playerGui
	fullProbe, safeProbe = full, safe
	return full, safe
end

-- The whole screen in pixels, notch and home bar included.
function Viewport.size(): Vector2
	local full = ensureProbes()
	local size = if full then full.AbsoluteSize else Vector2.zero
	if size.X < 1 or size.Y < 1 then
		local camera = Workspace.CurrentCamera
		size = if camera then camera.ViewportSize else Viewport.FALLBACK_SIZE
	end
	if size.X < 1 or size.Y < 1 then
		return Viewport.FALLBACK_SIZE
	end
	return size
end

function Viewport.class(): Class
	return Viewport.classify(Viewport.size())
end

function Viewport.isPhone(): boolean
	return Viewport.class() == "phone"
end

-- Safe area ---------------------------------------------------------------------------------------------

function Viewport.insets(): Insets
	local full, safe = ensureProbes()
	local none = { left = 0, top = 0, right = 0, bottom = 0 }
	if not (full and safe) then
		return none
	end
	local outer, inner = full.AbsoluteSize, safe.AbsoluteSize
	if outer.X < 1 or outer.Y < 1 or inner.X < 1 or inner.Y < 1 then
		return none
	end
	-- Both positions are in the same space, so their difference is the leading inset.
	local origin = safe.AbsolutePosition - full.AbsolutePosition
	local function clamp(value: number, limit: number): number
		return math.clamp(math.round(value), 0, limit)
	end
	return {
		left = clamp(origin.X, outer.X * 0.2),
		top = clamp(origin.Y, outer.Y * 0.2),
		right = clamp(outer.X - origin.X - inner.X, outer.X * 0.2),
		bottom = clamp(outer.Y - origin.Y - inner.Y, outer.Y * 0.2),
	}
end

-- The viewport minus the device insets.
function Viewport.safeSize(): Vector2
	local size = Viewport.size()
	local insets = Viewport.insets()
	return Vector2.new(size.X - insets.left - insets.right, size.Y - insets.top - insets.bottom)
end

-- Screen-pixel strip of the top bar that Roblox's own buttons leave free: `Min.X` is the right edge of the
-- top-left menu / chat buttons, `Height` the bar's height.
function Viewport.topbar(): Rect
	return GuiService.TopbarInset
end

-- Change signal -----------------------------------------------------------------------------------------

local listeners: { (Class) -> () } = {}
local watching = false
local lastClass: Class? = nil
local cameraConnection: RBXScriptConnection? = nil

local function publish()
	local class: Class = Viewport.class()
	if class ~= lastClass then
		lastClass = class
		player:SetAttribute(Viewport.ATTRIBUTE, class)
	end
	for _, listener in listeners do
		task.spawn(listener, class)
	end
end

local function bindCamera()
	if cameraConnection then
		cameraConnection:Disconnect()
		cameraConnection = nil
	end
	local camera = Workspace.CurrentCamera
	if camera then
		cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(publish)
	end
	publish()
end

local function watch()
	if watching then
		return
	end
	watching = true
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(publish)
	task.spawn(function()
		player:WaitForChild("PlayerGui")
		local full, safe = ensureProbes()
		if full and safe then
			for _, gui in { full, safe } do
				gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(publish)
				gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(publish)
			end
		end
		publish()
	end)
	bindCamera()
end

-- Calls `listener(class)` after every viewport change (size, class or insets); lay out once yourself first.
function Viewport.onChanged(listener: (Class) -> ())
	table.insert(listeners, listener)
end

-- Gives `object` one set of properties on phones and another everywhere else, and keeps it that way when the
-- screen class changes. This is how panels size their touch targets: explicitly, per button.
function Viewport.adapt(object: Instance, desktop: { [string]: any }, phone: { [string]: any })
	local function apply()
		local properties: { [string]: any } = if Viewport.isPhone() then phone else desktop
		for property, value in properties do
			(object :: any)[property] = value
		end
	end
	Viewport.onChanged(apply)
	apply()
end

-- Keeps a row of buttons (tabs sized as a share of the row) `desktopHeight` tall on desktop and tablet and
-- TOUCH_MIN tall on a phone.
function Viewport.touchRow(row: GuiObject, desktopHeight: number)
	local function fit()
		local height = if Viewport.isPhone() then math.max(desktopHeight, Viewport.TOUCH_MIN) else desktopHeight
		row.Size = UDim2.new(row.Size.X.Scale, row.Size.X.Offset, 0, height)
	end
	Viewport.onChanged(fit)
	fit()
end

watch()

return Viewport
