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
	* `Viewport.sheet(...)` hosts a panel near-fullscreen on phones: design-size text, a 44px close button in
	                        a header that shares the row with Roblox's buttons, and scrolling content.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local UITheme = require(script.Parent.UITheme)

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

-- Phone sheets ------------------------------------------------------------------------------------------

export type SheetOptions = {
	-- The panel as built for desktop; it is re-parented into the sheet on phones and put back otherwise.
	panel: GuiObject,
	-- Width and height the panel was drawn at.
	designSize: Vector2,
	-- For panels that re-arrange themselves: called with the scroll window's size on every layout (and once
	-- more when the sheet lets go of the panel); resizes the panel and returns the size it now has.
	measure: ((window: Vector2) -> Vector2)?,
	-- The panel's own UIScale: held at 1 while the sheet hosts it.
	scale: UIScale?,
	title: string?,
	onClose: () -> (),
	-- The object whose Visible the sheet follows (the panel itself unless it sits inside a routed root).
	visibleFrom: GuiObject?,
	-- Where the sheet is parented (default: the panel's parent). Use an unscaled ancestor.
	host: Instance?,
	-- Pieces of the desktop panel the sheet replaces (its small X button): hidden while hosted.
	hide: GuiObject?,
}

export type Sheet = {
	-- True while the phone sheet hosts the panel; the panel then skips its own fit-to-screen scaling.
	hosted: () -> boolean,
	refresh: () -> (),
}

-- Buttons drawn smaller than TOUCH_MIN for a mouse are grown about their centre while a sheet hosts them,
-- and put back when it lets go. Sizes given as a share of the parent are left alone.
type Grown = { size: UDim2, position: UDim2 }

local function growButton(button: GuiButton, grown: { [GuiButton]: Grown })
	if grown[button] then
		return
	end
	local size, position = button.Size, button.Position
	local width, height = size.X.Offset, size.Y.Offset
	local short = size.X.Scale == 0 and width > 0 and width < Viewport.TOUCH_MIN
	local low = size.Y.Scale == 0 and height > 0 and height < Viewport.TOUCH_MIN
	if not (short or low) then
		return
	end
	local newWidth = if short then Viewport.TOUCH_MIN else width
	local newHeight = if low then Viewport.TOUCH_MIN else height
	local parent = button.Parent
	local arranged = parent ~= nil
		and (parent:FindFirstChildOfClass("UIListLayout") ~= nil or parent:FindFirstChildOfClass("UIGridLayout") ~= nil)
	if parent and not arranged then
		-- Never grow into a neighbouring button: a tap meant for one must not land on the other. Such a pair
		-- stays as drawn (the phone smoke then reports it) and needs its own phone layout.
		local drawn = button.AbsolutePosition
		local corner = drawn - Vector2.new((newWidth - width) * 0.5, (newHeight - height) * 0.5)
		for _, sibling in parent:GetChildren() do
			if sibling ~= button and sibling:IsA("GuiButton") and sibling.Visible then
				local other, otherSize = sibling.AbsolutePosition, sibling.AbsoluteSize
				-- A button drawn on top of a larger one (the X on a lineup slot) is already an overlay.
				local overlay = other.X <= drawn.X
					and other.Y <= drawn.Y
					and other.X + otherSize.X >= drawn.X + width
					and other.Y + otherSize.Y >= drawn.Y + height
				if overlay then
					continue
				end
				local apart = corner.X + newWidth <= other.X
					or other.X + otherSize.X <= corner.X
					or corner.Y + newHeight <= other.Y
					or other.Y + otherSize.Y <= corner.Y
				if not apart then
					return
				end
			end
		end
	end
	grown[button] = { size = size, position = position }
	button.Size = UDim2.new(size.X.Scale, newWidth, size.Y.Scale, newHeight)
	if not arranged then
		local anchor = button.AnchorPoint
		button.Position = position
			- UDim2.fromOffset((newWidth - width) * (0.5 - anchor.X), (newHeight - height) * (0.5 - anchor.Y))
	end
end

function Viewport.sheet(options: SheetOptions): Sheet
	local panel = options.panel
	local home = panel.Parent
	local host = options.host or home
	local follow = options.visibleFrom or panel
	local homeAnchor, homePosition = panel.AnchorPoint, panel.Position
	local hosted = false
	local grown: { [GuiButton]: Grown } = {}
	local frame: Frame? = nil
	local header: Frame? = nil
	local title: TextLabel? = nil
	local scroll: ScrollingFrame? = nil
	local holder: Frame? = nil

	local function build(): Frame
		local sheet = Instance.new("Frame")
		sheet.Name = "PhoneSheet"
		sheet.BackgroundColor3 = UITheme.Colors.Lacquer
		sheet.BorderSizePixel = 0
		sheet.Active = true
		sheet.ZIndex = panel.ZIndex
		sheet:SetAttribute("PhoneSheet", true)

		local bar = Instance.new("Frame")
		bar.Name = "Header"
		bar.BackgroundColor3 = UITheme.Colors.LacquerLight
		bar.BorderSizePixel = 0
		bar.ZIndex = panel.ZIndex + 2
		bar.Parent = sheet

		local caption = Instance.new("TextLabel")
		caption.Name = "Title"
		caption.BackgroundTransparency = 1
		caption.Text = options.title or ""
		caption.TextSize = UITheme.TextSize.Heading
		caption.FontFace = UITheme.Faces.Title
		caption.TextColor3 = UITheme.textOn("dark", "accent")
		caption.TextXAlignment = Enum.TextXAlignment.Left
		caption.TextTruncate = Enum.TextTruncate.AtEnd
		caption.ZIndex = panel.ZIndex + 3
		caption.Parent = bar

		local close = Instance.new("TextButton")
		close.Name = "SheetClose"
		close.AnchorPoint = Vector2.new(1, 0.5)
		close.Position = UDim2.new(1, -Viewport.GAP_MIN, 0.5, 0)
		close.Size = UDim2.fromOffset(Viewport.TOUCH_MIN, Viewport.TOUCH_MIN)
		close.BackgroundColor3 = UITheme.Colors.Cinnabar
		close.Text = UITheme.Glyphs.Close
		close.TextSize = UITheme.TextSize.Heading
		close.FontFace = UITheme.Faces.Button
		close.TextColor3 = UITheme.textOn("dark")
		close.ZIndex = panel.ZIndex + 3
		close.Parent = bar
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = close
		local edge = Instance.new("UIStroke")
		edge.Color = UITheme.Colors.GoldMuted
		edge.Thickness = 2
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Parent = close
		close.Activated:Connect(options.onClose)

		local body = Instance.new("ScrollingFrame")
		body.Name = "Scroll"
		body.BackgroundTransparency = 1
		body.BorderSizePixel = 0
		body.ScrollBarThickness = 6
		body.ScrollBarImageColor3 = UITheme.Colors.GoldMuted
		body.ScrollingDirection = Enum.ScrollingDirection.XY
		body.ZIndex = panel.ZIndex + 1
		body.Parent = sheet

		local slot = Instance.new("Frame")
		slot.Name = "Holder"
		slot.BackgroundTransparency = 1
		slot.ZIndex = panel.ZIndex + 1
		slot.Parent = body

		header, title, scroll, holder = bar, caption, body, slot
		frame = sheet
		return sheet
	end

	local function layout()
		local sheet, bar, caption, body, slot = frame, header, title, scroll, holder
		if not (sheet and bar and caption and body and slot) then
			return
		end
		local gui = sheet:FindFirstAncestorWhichIsA("ScreenGui")
		local insets = Viewport.insets()
		local origin = Vector2.zero
		if gui and gui.ScreenInsets == Enum.ScreenInsets.None then
			-- Full-bleed ScreenGui: keep the sheet inside the safe area ourselves.
			origin = Vector2.new(insets.left, insets.top)
		end
		local safe = Viewport.safeSize()
		sheet.Position = UDim2.fromOffset(origin.X, origin.Y)
		sheet.Size = UDim2.fromOffset(safe.X, safe.Y)

		local topbar = Viewport.topbar()
		local headerHeight = math.max(Viewport.SHEET_HEADER, topbar.Height - insets.top)
		-- Roblox's menu buttons sit over the header's left end; the title starts to their right.
		local left = math.max(Viewport.GAP_MIN * 2, topbar.Min.X - insets.left + Viewport.GAP_MIN)
		bar.Size = UDim2.new(1, 0, 0, headerHeight)
		caption.Position = UDim2.fromOffset(left, 0)
		caption.Size = UDim2.new(1, -(left + Viewport.TOUCH_MIN + Viewport.GAP_MIN * 2), 1, 0)

		local window = Vector2.new(safe.X, safe.Y - headerHeight)
		body.Position = UDim2.fromOffset(0, headerHeight)
		body.Size = UDim2.fromOffset(window.X, window.Y)
		local design = if options.measure then options.measure(window) else options.designSize
		local canvas = Vector2.new(design.X + Viewport.GAP_MIN * 2, design.Y + Viewport.GAP_MIN * 2)
		body.CanvasSize = UDim2.fromOffset(canvas.X, canvas.Y)
		slot.Size = UDim2.fromOffset(math.max(canvas.X, window.X), math.max(canvas.Y, window.Y))
	end

	local function refresh()
		local phone = Viewport.isPhone()
		if phone and not hosted then
			hosted = true
			local sheet = frame or build()
			sheet.Visible = follow.Visible
			sheet.Parent = host
			panel.AnchorPoint = Vector2.new(0.5, 0.5)
			panel.Position = UDim2.fromScale(0.5, 0.5)
			panel.Parent = holder
			if options.hide then
				options.hide.Visible = false
			end
			for _, descendant in panel:GetDescendants() do
				if descendant:IsA("GuiButton") then
					growButton(descendant, grown)
				end
			end
		elseif not phone and hosted then
			hosted = false
			panel.Parent = home
			panel.AnchorPoint = homeAnchor
			panel.Position = homePosition
			if options.hide then
				options.hide.Visible = true
			end
			for button, original in grown do
				button.Size = original.size
				button.Position = original.position
			end
			table.clear(grown)
			if options.measure then
				options.measure(Viewport.size())
			end
			if frame then
				frame.Parent = nil
			end
		end
		if hosted then
			if options.scale then
				options.scale.Scale = 1
			end
			layout()
		end
	end

	-- Panels rebuild their rows on every render; deferred so the builder has set Size and Position first.
	panel.DescendantAdded:Connect(function(descendant: Instance)
		if hosted and descendant:IsA("GuiButton") then
			task.defer(function()
				if hosted and descendant:IsDescendantOf(panel) then
					growButton(descendant, grown)
				end
			end)
		end
	end)
	panel.DescendantRemoving:Connect(function(descendant: Instance)
		if descendant:IsA("GuiButton") then
			grown[descendant] = nil
		end
	end)
	follow:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame then
			frame.Visible = follow.Visible
		end
	end)
	Viewport.onChanged(refresh)
	refresh()

	return {
		hosted = function(): boolean
			return hosted
		end,
		refresh = refresh,
	}
end

watch()

return Viewport
