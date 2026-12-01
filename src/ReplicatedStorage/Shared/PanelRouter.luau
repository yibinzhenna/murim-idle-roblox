--!strict
--[[
	PanelRouter: the one place that opens and closes full panels (client only).

	State is the LocalPlayer's "ActivePanel" attribute; "Battle" (or unset) means no panel. Every panel calls
	`PanelRouter.register` with its root instances, and the router alone flips their Visible / Enabled, so at
	most one panel is ever on screen: opening one closes the rest, pressing the same button again closes it,
	and the X and the backdrop close it.

	A root is shown BEFORE the panel's `onOpen` runs and `onOpen` is protected, so a panel whose render
	throws still appears (with the error in the output) instead of silently staying hidden.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MurimFrame = require(ReplicatedStorage.Shared.MurimFrame)

local PanelRouter = {}

PanelRouter.ATTRIBUTE = "ActivePanel"
PanelRouter.NONE = "Battle"
-- Tag on every registered root: comma-separated names of the panels it belongs to (read by the verifier).
PanelRouter.ROOT_ATTRIBUTE = "MurimPanel"

export type Root = Instance

export type Options = {
	roots: { Root },
	-- Dock plaque / nav button: toggles the panel and is lit while it is open.
	button: TextButton?,
	-- X button, backdrop: close the panel.
	close: { TextButton }?,
	-- Seconds the roots stay visible after closing, for a fade-out.
	closeDelay: number?,
	onOpen: (() -> ())?,
	onClose: (() -> ())?,
}

type Panel = Options & { name: string }

local player = Players.LocalPlayer :: Player

local panels: { [string]: Panel } = {}
local rootOwners: { [Root]: { string } } = {}
local rootTokens: { [Root]: number } = {}
local listeners: { (string) -> () } = {}
local shown: string = PanelRouter.NONE
-- Every button that opens a panel, so a click that lands on a backdrop can still reach the button under it.
local openers: { [Instance]: string } = {}
local closerOwners: { [Instance]: { string } } = {}

local function readAttribute(): string
	local value = player:GetAttribute(PanelRouter.ATTRIBUTE)
	if type(value) == "string" and value ~= "" then
		return value
	end
	return PanelRouter.NONE
end

local function setRootShown(root: Root, visible: boolean)
	if root:IsA("LayerCollector") then
		root.Enabled = visible
	elseif root:IsA("GuiObject") then
		root.Visible = visible
	end
end

local function light(button: TextButton?, active: boolean)
	if button and button:GetAttribute("MurimDock") then
		MurimFrame.setDockActive(button, active)
	end
end

local function protected(name: string, phase: string, callback: (() -> ())?)
	if not callback then
		return
	end
	local ok, message = pcall(function(): any
		(callback :: () -> ())()
		return nil
	end)
	if not ok then
		warn(`[PanelRouter] {name} {phase} failed: {message}`)
	end
end

local function ownsRoot(name: string, root: Root): boolean
	local panel = panels[name]
	return panel ~= nil and table.find(panel.roots, root) ~= nil
end

local function hide(panel: Panel)
	for _, root in panel.roots do
		local token = (rootTokens[root] or 0) + 1
		rootTokens[root] = token
		local delaySeconds = panel.closeDelay or 0
		if delaySeconds <= 0 then
			if not ownsRoot(shown, root) then
				setRootShown(root, false)
			end
		else
			task.delay(delaySeconds, function()
				if rootTokens[root] == token and not ownsRoot(shown, root) then
					setRootShown(root, false)
				end
			end)
		end
	end
end

local function show(panel: Panel)
	for _, root in panel.roots do
		rootTokens[root] = (rootTokens[root] or 0) + 1
		setRootShown(root, true)
	end
end

local function apply()
	local target = readAttribute()
	if target == shown then
		return
	end
	local previous = panels[shown]
	shown = target
	if previous then
		light(previous.button, false)
		protected(previous.name, "onClose", previous.onClose)
		hide(previous)
	end
	local nextPanel = panels[target]
	if nextPanel then
		show(nextPanel)
		light(nextPanel.button, true)
		protected(nextPanel.name, "onOpen", nextPanel.onOpen)
	end
	for _, listener in listeners do
		task.spawn(listener, target)
	end
end

player:GetAttributeChangedSignal(PanelRouter.ATTRIBUTE):Connect(apply)

function PanelRouter.current(): string
	return readAttribute()
end

function PanelRouter.isOpen(name: string): boolean
	return readAttribute() == name
end

function PanelRouter.open(name: string)
	player:SetAttribute(PanelRouter.ATTRIBUTE, name)
	apply()
end

-- Closes `name` if it is the open panel; with no name, closes whatever is open.
function PanelRouter.close(name: string?)
	if name == nil or readAttribute() == name then
		PanelRouter.open(PanelRouter.NONE)
	end
end

function PanelRouter.toggle(name: string)
	PanelRouter.open(if readAttribute() == name then PanelRouter.NONE else name)
end

-- Fires with the new panel name ("Battle" when none) after every change.
function PanelRouter.onChanged(listener: (string) -> ())
	table.insert(listeners, listener)
end

-- Hides a root as soon as it is built, for scripts that yield before they can register it.
function PanelRouter.hide(root: Root)
	setRootShown(root, false)
end

-- Full-screen dim behind a panel; pass it as a root and a closer so a click outside the panel closes it.
function PanelRouter.backdrop(parent: Instance, transparency: number?): TextButton
	local shade = Instance.new("TextButton")
	shade.Name = "Backdrop"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.fromRGB(18, 12, 10)
	shade.BackgroundTransparency = transparency or 0.45
	shade.BorderSizePixel = 0
	shade.AutoButtonColor = false
	shade.Text = ""
	shade.ZIndex = 0
	shade.Parent = parent
	return shade
end

-- Makes `button` toggle the panel `name` (the panel may register later, from another script).
function PanelRouter.opener(button: TextButton, name: string)
	openers[button] = name
	button.Activated:Connect(function()
		PanelRouter.toggle(name)
	end)
end

-- The panel whose opener button sits under a click, if any. Backdrops cover the whole screen, including the
-- dock and the bottom nav, so without this a click on another panel's button would only close the open one.
local function openerUnder(input: InputObject?): string?
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if not input or not playerGui then
		return nil
	end
	local ok, objects = pcall(function(): { GuiObject }
		return playerGui:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y)
	end)
	if not ok then
		return nil
	end
	for _, object in objects do
		local current: Instance? = object
		while current and current ~= playerGui do
			local name = openers[current]
			if name then
				return name
			end
			current = current.Parent
		end
	end
	return nil
end

function PanelRouter.register(name: string, options: Options)
	assert(panels[name] == nil, `panel {name} registered twice`)
	local panel: Panel = {
		name = name,
		roots = options.roots,
		button = options.button,
		close = options.close,
		closeDelay = options.closeDelay,
		onOpen = options.onOpen,
		onClose = options.onClose,
	}
	panels[name] = panel

	for _, root in panel.roots do
		local owners = rootOwners[root]
		if not owners then
			owners = {}
			rootOwners[root] = owners
		end
		table.insert(owners, name)
		root:SetAttribute(PanelRouter.ROOT_ATTRIBUTE, table.concat(owners, ","))
		if not ownsRoot(shown, root) then
			setRootShown(root, false)
		end
	end

	local button = panel.button
	if button then
		PanelRouter.opener(button, name)
	end
	local closers: { TextButton } = panel.close or {}
	for _, closer in closers do
		-- Panels can share a closer (Gear and Shop share one backdrop), so each closer gets one handler that
		-- acts for whichever of its panels is open; a handler per panel would undo the other's switch.
		local owners = closerOwners[closer]
		if owners then
			table.insert(owners, name)
			continue
		end
		local names = { name }
		closerOwners[closer] = names
		closer.Activated:Connect(function(input: InputObject?)
			local open = readAttribute()
			if not table.find(names, open) then
				return
			end
			-- Only a full-screen backdrop passes the click through; an X always just closes.
			local fullScreen = closer.Size.X.Scale >= 1 and closer.Size.Y.Scale >= 1
			local target = if fullScreen then openerUnder(input) else nil
			if target and target ~= open then
				PanelRouter.open(target)
			else
				PanelRouter.close(open)
			end
		end)
	end

	-- A panel requested before its script finished loading opens now.
	if readAttribute() == name then
		shown = name
		show(panel)
		light(button, true)
		protected(name, "onOpen", panel.onOpen)
	end
end

return PanelRouter
