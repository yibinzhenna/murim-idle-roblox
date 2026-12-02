--!strict

-- 悟道 Dao Tree scroll: the nodes of DaoTreeConfig on parchment, joined by ink brushstrokes. Tap a node to
-- read it, then "Comprehend" to spend Insight on its next rank; "Clear the scroll" refunds every rank once per
-- rebirth. Display only: RebirthService validates every purchase and sends back the ranks it accepted.
-- Opens when LocalPlayer.ActivePanel == "DaoTree" (the Rebirth scroll has the button).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local DaoTreeConfig = require(ReplicatedStorage:WaitForChild("DaoTreeConfig"))
local RebirthRemotes = require(ReplicatedStorage.RebirthRemotes)
local InfoTip = require(ReplicatedStorage.Shared.InfoTip)
local MurimFrame = require(ReplicatedStorage.Shared.MurimFrame)
local PhoneSheet = require(ReplicatedStorage.Shared.PhoneSheet)
local Viewport = require(ReplicatedStorage.Shared.Viewport)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local PanelRouter = require(ReplicatedStorage.Shared.PanelRouter)

type Snapshot = RebirthRemotes.Snapshot
type Node = DaoTreeConfig.Node

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local actionRemote = RebirthRemotes.getRemote(RebirthRemotes.ACTION)
local syncRemote = RebirthRemotes.getRemote(RebirthRemotes.SYNC)

local Faces = UITheme.Faces
local Actions = RebirthRemotes.Actions
local rgb = Color3.fromRGB

local PARCHMENT = rgb(246, 231, 200)
local LACQUER = rgb(74, 24, 18)
local GOLD = rgb(217, 169, 78)
local JADE_WASH = rgb(203, 224, 196)
local INK = UITheme.Colors.Ink
local INK_SOFT = UITheme.Colors.InkSoft
local CINNABAR = UITheme.Colors.Cinnabar
local JADE = UITheme.Colors.JadeDark
local SHADE = UITheme.Colors.ParchmentShade
local ROW_COLOR = PARCHMENT:Lerp(SHADE, 0.35)

local PANEL_NAME = "DaoTree"
local REBIRTH_PANEL = "Rebirth"
local SCROLL_SIZE = Vector2.new(620, 600)
local TREE_SIZE = Vector2.new(568, 336)
local NODE_SIZE = Vector2.new(148, 64)
local NOTICE_SECONDS = 3
local CONFIRM_SECONDS = 5

local snapshot: Snapshot? = nil
local selected: string = DaoTreeConfig.NODES[1].id
local noticeToken = 0
local confirmingRespec = false
local confirmToken = 0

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
	l.FontFace = Faces.Serif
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

local function textButton(parent: Instance, name: string, size: Vector2, position: UDim2): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.AutoButtonColor = false
	Viewport.adapt(
		button,
		{ Size = UDim2.fromOffset(size.X, size.Y) },
		{ Size = UDim2.fromOffset(size.X, math.max(size.Y, Viewport.TOUCH_MIN)) }
	)
	button.Position = position
	button.BackgroundColor3 = LACQUER
	button.TextColor3 = PARCHMENT
	button.FontFace = Faces.Button
	button.TextSize = 17
	button.Parent = parent
	corner(button, 4)
	stroke(button, GOLD, 0.2, 1.5)
	MurimFrame.button(button, { textStroke = true })
	return button
end

-- Root ------------------------------------------------------------------------------------------------

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "DaoTreeUI"
screenGui.ResetOnSpawn = false
screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 7

local shade = PanelRouter.backdrop(screenGui)
shade.Name = "DaoTreeShade"
PanelRouter.hide(shade)

local scroll = frame(shade, UDim2.fromOffset(SCROLL_SIZE.X, SCROLL_SIZE.Y), UDim2.fromScale(0.5, 0.5))
scroll.Name = "DaoTreeScroll"
scroll.AnchorPoint = Vector2.new(0.5, 0.5)
scroll.Active = true
local scrollScale = Instance.new("UIScale")
scrollScale.Parent = scroll

local function fitScale(): number
	if Viewport.isPhone() then
		return 1
	end
	local camera = Workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	return math.min(1, (viewport.Y - 32) / SCROLL_SIZE.Y, (viewport.X - 32) / SCROLL_SIZE.X)
end

local body = frame(scroll, UDim2.new(1, -20, 1, -20), UDim2.fromOffset(10, 10), PARCHMENT)
body.Active = true
stroke(body, GOLD, 0.2, 1.5)
MurimFrame.roller(scroll, UDim2.new(), nil, 3)
MurimFrame.roller(scroll, UDim2.fromScale(0, 1), Vector2.new(0, 1), 3)
MurimFrame.dress(body, { rollers = false })

local titleHanzi = label(body, "悟道", {
	Name = "TitleHanzi",
	Position = UDim2.fromOffset(0, 14),
	Size = UDim2.new(0.5, -8, 0, 34),
	TextXAlignment = Enum.TextXAlignment.Right,
})
UITheme.applyHanzi(titleHanzi, 30, true)
label(body, "Dao Tree", {
	Position = UDim2.new(0.5, 8, 0, 14),
	Size = UDim2.new(0.5, -60, 0, 34),
	TextColor3 = LACQUER,
	TextSize = 28,
	FontFace = Faces.Display,
})
local insightLabel = label(body, "", {
	Name = "Insight",
	Position = UDim2.fromOffset(40, 50),
	Size = UDim2.new(1, -80, 0, 20),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextColor3 = INK_SOFT,
	TextSize = 16,
	FontFace = Faces.Body,
})

local closeButton = Instance.new("TextButton")
closeButton.Name = "Close"
closeButton.AutoButtonColor = false
closeButton.Size = UDim2.fromOffset(28, 28)
closeButton.Position = UDim2.new(1, -42, 0, 18)
closeButton.BackgroundColor3 = LACQUER
closeButton.FontFace = Faces.Button
closeButton.TextSize = 15
closeButton.TextColor3 = PARCHMENT
closeButton.Text = UITheme.Glyphs.Close
closeButton.Parent = body
MurimFrame.closeSeal(closeButton)
InfoTip.attachBeside(closeButton, "DaoTree")

local rule = frame(body, UDim2.new(1, -32, 0, 1), UDim2.fromOffset(16, 76), GOLD)
rule.BackgroundTransparency = 0.3

-- Tree ------------------------------------------------------------------------------------------------

local tree = frame(body, UDim2.fromOffset(TREE_SIZE.X, TREE_SIZE.Y), UDim2.new(0.5, 0, 0, 86))
tree.Name = "Tree"
tree.AnchorPoint = Vector2.new(0.5, 0)

local function centre(node: Node): Vector2
	local half = NODE_SIZE / 2
	return Vector2.new(half.X + node.x * (TREE_SIZE.X - NODE_SIZE.X), half.Y + node.y * (TREE_SIZE.Y - NODE_SIZE.Y))
end

type Link = { node: Node, strokes: { Frame } }
local links: { Link } = {}

-- One brushstroke: a heavy pass and a thinner, longer dry pass beside it, so the line reads as ink, not a rule.
local function brush(from: Vector2, to: Vector2): { Frame }
	local delta = to - from
	local length = delta.Magnitude
	local angle = math.deg(math.atan2(delta.Y, delta.X))
	local middle = (from + to) / 2
	local strokes = {}
	for index, pass in { { 5, 1, 0 }, { 2, 0.86, 4 } } do
		local line = frame(tree, UDim2.fromOffset(length * pass[2], pass[1]), UDim2.fromOffset(middle.X, middle.Y), INK)
		line.Name = `Brush{index}`
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Rotation = angle
		line.ZIndex = 1
		corner(line, 3)
		-- The dry pass sits a few pixels off the stroke, across its direction.
		if pass[3] ~= 0 and length > 0 then
			local normal = Vector2.new(-delta.Y, delta.X) / length * pass[3]
			line.Position = UDim2.fromOffset(middle.X + normal.X, middle.Y + normal.Y)
		end
		table.insert(strokes, line)
	end
	return strokes
end

for _, node in DaoTreeConfig.NODES do
	local parent = if node.requires then DaoTreeConfig.get(node.requires) else nil
	if parent then
		table.insert(links, { node = node, strokes = brush(centre(parent), centre(node)) })
	end
end

type NodeView = { node: Node, button: TextButton, border: UIStroke, rank: TextLabel, hanzi: TextLabel, name: TextLabel }
local views: { [string]: NodeView } = {}

local detailTitle: TextLabel
local render: () -> ()

for _, node in DaoTreeConfig.NODES do
	local at = centre(node)
	local button = Instance.new("TextButton")
	button.Name = `Node_{node.id}`
	button.AutoButtonColor = false
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Size = UDim2.fromOffset(NODE_SIZE.X, NODE_SIZE.Y)
	button.Position = UDim2.fromOffset(at.X, at.Y)
	button.BackgroundColor3 = ROW_COLOR
	button.Text = ""
	button.ZIndex = 2
	button.Parent = tree
	corner(button, 6)
	local border = stroke(button, GOLD, 0.3, 1.5)
	local hanzi = label(button, node.hanzi, {
		Name = "Hanzi",
		Position = UDim2.fromOffset(6, 4),
		Size = UDim2.new(0, 62, 0, 32),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
	})
	UITheme.applyHanzi(hanzi, 26, true)
	local rank = label(button, "", {
		Name = "Rank",
		Position = UDim2.fromOffset(70, 8),
		Size = UDim2.new(1, -78, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextSize = 18,
		FontFace = Faces.Title,
		ZIndex = 3,
	})
	local name = label(button, node.name, {
		Name = "NodeName",
		Position = UDim2.fromOffset(6, 38),
		Size = UDim2.new(1, -12, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 15,
		ZIndex = 3,
	})
	views[node.id] = { node = node, button = button, border = border, rank = rank, hanzi = hanzi, name = name }
	button.Activated:Connect(function()
		selected = node.id
		render()
	end)
end

-- Detail ----------------------------------------------------------------------------------------------

local detail = frame(body, UDim2.new(1, -32, 0, 84), UDim2.fromOffset(16, 430), ROW_COLOR)
detail.Name = "Detail"
corner(detail, 6)
stroke(detail, GOLD, 0.45)
detailTitle = label(detail, "", {
	Name = "DetailTitle",
	Position = UDim2.fromOffset(12, 8),
	Size = UDim2.new(1, -24, 0, 22),
	TextColor3 = LACQUER,
	TextSize = 18,
	FontFace = Faces.Title,
})
local detailNow = label(detail, "", {
	Name = "DetailNow",
	Position = UDim2.fromOffset(12, 32),
	Size = UDim2.new(1, -24, 0, 20),
	TextSize = 16,
	FontFace = Faces.Body,
})
local detailNext = label(detail, "", {
	Name = "DetailNext",
	Position = UDim2.fromOffset(12, 56),
	Size = UDim2.new(1, -24, 0, 20),
	TextColor3 = INK_SOFT,
	TextSize = 15,
})

local buyButton = textButton(body, "Comprehend", Vector2.new(230, 40), UDim2.fromOffset(16, 524))
local respecButton = textButton(body, "Respec", Vector2.new(180, 40), UDim2.new(1, -196, 0, 524))
local backButton = textButton(body, "BackToRebirth", Vector2.new(120, 40), UDim2.new(0.5, -54, 0, 524))
backButton.Text = "Rebirth"

-- Rendering -------------------------------------------------------------------------------------------

local function ranksNow(): DaoTreeConfig.Ranks
	local s = snapshot
	return if s then s.ranks else {}
end

local function showNotice(notice: RebirthRemotes.Notice)
	noticeToken += 1
	local token = noticeToken
	insightLabel.Text = notice.text
	insightLabel.TextColor3 = if notice.ok then JADE else CINNABAR
	task.delay(NOTICE_SECONDS, function()
		if noticeToken == token then
			noticeToken += 1
			render()
		end
	end)
end

local noticeShownAt = -1

render = function()
	local s = snapshot
	local ranks = ranksNow()
	local seals = if s then s.daoSeals else 0
	local insight = if s then s.insight else 0

	if noticeShownAt ~= noticeToken then
		noticeShownAt = noticeToken
		insightLabel.TextColor3 = INK_SOFT
		insightLabel.Text = if s
			then `Insight {insight}  ·  {seals} Dao Seal{if seals == 1 then "" else "s"} earned`
			else "Unrolling the sect records…"
	end

	for id, view in views do
		local node = view.node
		local rank = DaoTreeConfig.rank(ranks, id)
		local top = DaoTreeConfig.maxRank(node)
		local parentOwned = not node.requires or DaoTreeConfig.rank(ranks, node.requires) >= 1
		view.rank.Text = `{rank}/{top}`
		view.button.BackgroundColor3 = if rank > 0 then JADE_WASH elseif parentOwned then ROW_COLOR else SHADE
		view.rank.TextColor3 = if rank >= top then JADE elseif parentOwned then INK else INK_SOFT
		view.name.TextColor3 = if parentOwned then INK else INK_SOFT
		view.border.Color = if id == selected then CINNABAR else GOLD
		view.border.Thickness = if id == selected then 2.5 else 1.5
		view.border.Transparency = if id == selected then 0 else 0.3
	end
	for _, link in links do
		local owned = DaoTreeConfig.rank(ranks, link.node.id) >= 1
		for index, line in link.strokes do
			line.BackgroundTransparency = if owned
				then (if index == 1 then 0.1 else 0.45)
				else (if index == 1 then 0.6 else 0.8)
		end
	end

	local node = DaoTreeConfig.get(selected) or DaoTreeConfig.NODES[1]
	local rank = DaoTreeConfig.rank(ranks, node.id)
	local top = DaoTreeConfig.maxRank(node)
	detailTitle.Text = `{node.name}  ·  rank {rank} of {top}`
	detailNow.Text = if rank > 0 then `Now: {DaoTreeConfig.describe(node, rank)}` else "Not yet comprehended."
	detailNext.Text = if rank < top
		then `Next: {DaoTreeConfig.describe(node, rank + 1)}  ·  costs {node.costs[rank + 1]} Insight`
		else "Fully comprehended."

	local cost, reason = DaoTreeConfig.canBuy(ranks, seals, node.id)
	if s and cost then
		buyButton.BackgroundColor3 = LACQUER
		buyButton.TextColor3 = PARCHMENT
		buyButton.Text = `Comprehend  ({cost} Insight)`
	else
		buyButton.BackgroundColor3 = SHADE
		buyButton.TextColor3 = INK_SOFT
		buyButton.Text = if rank >= top
			then "Fully comprehended"
			elseif reason and string.find(reason, "first", 1, true) then "Path not open"
			else "Not enough Insight"
	end

	local canRespec = s ~= nil and s.canRespec
	if not canRespec then
		confirmingRespec = false
		respecButton.BackgroundColor3 = SHADE
		respecButton.TextColor3 = INK_SOFT
		respecButton.Text = if next(ranks) == nil then "Clear the scroll" else "Cleared this life"
	elseif confirmingRespec then
		respecButton.BackgroundColor3 = CINNABAR
		respecButton.TextColor3 = PARCHMENT
		respecButton.Text = "Confirm: refund all"
	else
		respecButton.BackgroundColor3 = LACQUER
		respecButton.TextColor3 = PARCHMENT
		respecButton.Text = "Clear the scroll"
	end
end

buyButton.Activated:Connect(function()
	local s = snapshot
	if s and DaoTreeConfig.canBuy(s.ranks, s.daoSeals, selected) then
		actionRemote:FireServer(Actions.BuyNode, selected)
	end
end)

respecButton.Activated:Connect(function()
	local s = snapshot
	if not (s and s.canRespec) then
		return
	end
	if not confirmingRespec then
		confirmingRespec = true
		confirmToken += 1
		local token = confirmToken
		render()
		task.delay(CONFIRM_SECONDS, function()
			if confirmToken == token and confirmingRespec then
				confirmingRespec = false
				render()
			end
		end)
		return
	end
	confirmingRespec = false
	confirmToken += 1
	actionRemote:FireServer(Actions.Respec)
	render()
end)

backButton.Activated:Connect(function()
	PanelRouter.open(REBIRTH_PANEL)
end)

syncRemote.OnClientEvent:Connect(function(newSnapshot: Snapshot, notice: RebirthRemotes.Notice?)
	snapshot = newSnapshot
	if notice and PanelRouter.isOpen(PANEL_NAME) then
		showNotice(notice)
	end
	render()
end)

local function onViewportChanged()
	scrollScale.Scale = fitScale()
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
PhoneSheet.attach({
	panel = scroll,
	designSize = SCROLL_SIZE,
	scale = scrollScale,
	title = "Dao Tree",
	visibleFrom = shade,
	hide = closeButton,
	onClose = function()
		PanelRouter.close(PANEL_NAME)
	end,
})
render()
PanelRouter.register(PANEL_NAME, {
	roots = { shade },
	close = { closeButton, shade },
	onOpen = function()
		confirmingRespec = false
		scrollScale.Scale = fitScale()
		actionRemote:FireServer(Actions.Sync)
		render()
	end,
})
