--!strict

-- Heroes / Lineup / Hero Detail / Archive: parchment-and-lacquer panels for the Murim hero roster.
-- Display only: every change is a HeroAction request; the server's HeroSync snapshot is the truth.
-- Opens when LocalPlayer.ActivePanel == "Heroes" (the Heroes medallion in MurimArenaUI's bottom nav).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local MurimFrame = require(ReplicatedStorage.Shared.MurimFrame)
local UITheme = require(ReplicatedStorage.Shared.UITheme)
local PanelRouter = require(ReplicatedStorage.Shared.PanelRouter)
local BondConfig = require(ReplicatedStorage.BondConfig)
local HeroLineupRemotes = require(ReplicatedStorage.HeroLineupRemotes)
local HeroRoster = require(ReplicatedStorage.HeroRoster)
local HeroSpriteAssets = require(ReplicatedStorage.HeroSpriteAssets)
local HeroUpgradeConfig = require(ReplicatedStorage.HeroUpgradeConfig)
local StoryEconomyNet = require(ReplicatedStorage.Shared.StoryEconomyNet)

script.Parent:WaitForChild("GearPanel") -- sibling modules may be cloned after this script starts
local GearPanel = require(script.Parent.GearPanel)

type Hero = HeroRoster.Hero
type Snapshot = HeroLineupRemotes.Snapshot
type Notice = HeroLineupRemotes.Notice

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Fetched in the background (see the end of the file): waiting here would block the whole panel, and the
-- Heroes medallion would light up over nothing, whenever the server is slow to create the remotes.
local actionRemote: RemoteEvent? = nil
local Actions = HeroLineupRemotes.Actions
local EMPTY = HeroLineupRemotes.EMPTY_SLOT
local PANEL_NAME = HeroLineupRemotes.PANEL_NAME

local rgb = Color3.fromRGB
local C = {
	Parchment = UITheme.Colors.Parchment,
	Tan = UITheme.Colors.ParchmentDeep,
	TanDeep = UITheme.Colors.ParchmentShade,
	Lacquer = UITheme.Colors.Lacquer,
	LacquerSoft = UITheme.Colors.LacquerLight,
	Maroon = UITheme.Colors.LacquerLight,
	Gold = UITheme.Colors.Gold,
	GoldPale = UITheme.Colors.GoldPale,
	Ink = UITheme.Colors.Ink,
	InkSoft = UITheme.Colors.InkSoft,
	Crimson = UITheme.Colors.CinnabarBright,
	JadeButton = UITheme.Colors.Jade,
	JadeDeep = UITheme.Colors.JadeDark,
	InTeam = UITheme.Colors.Jade,
	Indigo = rgb(30, 32, 62),
	IndigoDeep = rgb(14, 14, 32),
	Silhouette = rgb(30, 22, 20),
	White = UITheme.Colors.Text,
	ATK = rgb(178, 52, 40),
	HP = rgb(52, 138, 96),
	DEF = rgb(58, 104, 160),
	SPD = rgb(204, 144, 40),
}
local SERIF = UITheme.Faces.Serif
local SERIF_BOLD = UITheme.Faces.Title
local SANS = UITheme.Faces.Body
local SANS_BOLD = UITheme.Faces.Button

local PANEL_SIZE = Vector2.new(1000, 620)
local HEADER_HEIGHT = 52
local FADE = TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local BOB = TweenInfo.new(1.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
local SWAY = TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

local snapshot: Snapshot? = nil
local storyCoins: number? = nil
local isOpen = false
local view = "lineup"
local selectedHeroId: string? = nil
local selectedSkill = 0
local detailTab = "Upgrade"
local factionFilter = "All"
local searchText = ""
local archiveSearch = ""
local noticeToken = 0

-- Helpers ----------------------------------------------------------------------------------------

local function new(className: string, props: { [string]: any }?, parent: Instance?): any
	local instance = Instance.new(className) :: any
	if props then
		for key, value in props do
			instance[key] = value
		end
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function corner(parent: Instance, radius: number)
	new("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function round(parent: Instance)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, parent)
end

local function stroke(parent: Instance, color: Color3, thickness: number, transparency: number?): UIStroke
	return new("UIStroke", {
		Color = color,
		Thickness = thickness,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

local function gradient(parent: Instance, top: Color3, bottom: Color3)
	new("UIGradient", { Color = ColorSequence.new(top, bottom), Rotation = 90 }, parent)
end

local function frame(parent: Instance, props: { [string]: any }): any
	local f = new("Frame", { BorderSizePixel = 0 }, nil)
	for key, value in props do
		f[key] = value
	end
	f.Parent = parent
	return f
end

local function label(parent: Instance, text: string, props: { [string]: any }?): TextLabel
	local l = new("TextLabel", {
		BackgroundTransparency = 1,
		Text = text,
		FontFace = SANS,
		TextSize = 15,
		TextColor3 = C.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextWrapped = true,
		Size = UDim2.fromScale(1, 1),
	}, nil)
	if props then
		for key, value in props do
			(l :: any)[key] = value
		end
	end
	l.Parent = parent
	return l
end

local function button(
	parent: Instance,
	text: string,
	color: Color3,
	size: UDim2,
	position: UDim2,
	onClick: () -> ()
): TextButton
	local b = new("TextButton", {
		Text = text,
		FontFace = SANS_BOLD,
		TextSize = 15,
		TextColor3 = C.White,
		BackgroundColor3 = color,
		AutoButtonColor = true,
		BorderSizePixel = 0,
		Size = size,
		Position = position,
	}, parent)
	MurimFrame.button(b, { textStroke = true })
	b.Activated:Connect(onClick)
	return b
end

local function clear(parent: Instance)
	for _, child in parent:GetChildren() do
		if not child:IsA("UIListLayout") and not child:IsA("UIGridLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

local function formatNumber(value: number): string
	local text = tostring(math.floor(value))
	local formatted = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if formatted:sub(1, 1) == "," then
		formatted = formatted:sub(2)
	end
	return formatted
end

local function send(action: string, ...: any)
	if actionRemote then
		actionRemote:FireServer(action, ...)
	end
end

local function getHeroState(heroId: string): HeroLineupRemotes.HeroView?
	return if snapshot then snapshot.heroes[heroId] else nil
end

local function getActiveTeam(): { string }
	if not snapshot then
		return {}
	end
	return snapshot.teams[snapshot.activeTeam] or {}
end

local function isInTeam(heroId: string): boolean
	return table.find(getActiveTeam(), heroId) ~= nil
end

local function ownedCount(): number
	local count = 0
	if snapshot then
		for _ in snapshot.heroes do
			count += 1
		end
	end
	return count
end

local function totalGold(): number
	local reserve = if snapshot then snapshot.reserveGold else 0
	return (storyCoins or 0) + reserve
end

local function starRow(parent: Instance, stars: number, size: number, props: { [string]: any }?): Frame
	local row = frame(parent, { BackgroundTransparency = 1, Size = UDim2.fromOffset(size * 5 + 8, size) })
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 2),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)
	for index = 1, HeroRoster.MAX_STARS do
		label(row, "★", {
			Size = UDim2.fromOffset(size, size),
			TextSize = size,
			FontFace = SANS_BOLD,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = if index <= stars then C.Gold else rgb(90, 74, 60),
			TextTransparency = if index <= stars then 0 else 0.35,
			LayoutOrder = index,
		})
	end
	if props then
		for key, value in props do
			(row :: any)[key] = value
		end
	end
	return row
end

local function factionSeal(parent: Instance, factionId: string, diameter: number, dim: boolean?): Frame
	local faction = HeroRoster.Factions[factionId]
	local seal = frame(parent, {
		Size = UDim2.fromOffset(diameter, diameter),
		BackgroundColor3 = if dim then C.Silhouette else faction.color,
	})
	round(seal)
	stroke(seal, C.Gold, 1.5, if dim then 0.6 else 0.1)
	label(seal, faction.hanzi, {
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = C.White,
		TextTransparency = if dim then 0.5 else 0,
		FontFace = UITheme.Faces.Hanzi,
		TextSize = math.floor(diameter * 0.62),
		ZIndex = 2,
	})
	return seal
end

local function pill(parent: Instance, text: string, color: Color3, width: number, height: number): Frame
	local p = frame(parent, { Size = UDim2.fromOffset(width, height), BackgroundColor3 = color })
	round(p)
	label(p, text, {
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = C.White,
		FontFace = SANS_BOLD,
		TextSize = math.min(13, height - 6),
	})
	return p
end

-- Layered Murim figure ---------------------------------------------------------------------------
-- Every part is a Frame placed in the square figure's scale space (x, y = centre).

type FigureOptions = { silhouette: boolean?, animate: boolean? }

local function buildFigure(hero: Hero, options: FigureOptions?): Frame
	local opts: FigureOptions = options or {}
	local silhouette = opts.silhouette == true
	local v = hero.visual
	local function col(color: Color3): Color3
		return if silhouette then C.Silhouette else color
	end

	local root = frame(nil :: any, { Name = "Figure", BackgroundTransparency = 1, ClipsDescendants = false })
	new("UIAspectRatioConstraint", { AspectRatio = 1 }, root)

	local function rect(
		parent: Instance,
		cx: number,
		cy: number,
		w: number,
		h: number,
		color: Color3,
		z: number,
		radius: number?,
		transparency: number?
	): Frame
		local part = frame(parent, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(cx, cy),
			Size = UDim2.fromScale(w, h),
			BackgroundColor3 = color,
			BackgroundTransparency = transparency or 0,
			ZIndex = z,
		})
		if radius then
			new("UICorner", { CornerRadius = UDim.new(radius, 0) }, part)
		end
		return part
	end

	local function circle(
		parent: Instance,
		cx: number,
		cy: number,
		d: number,
		color: Color3,
		z: number,
		transparency: number?
	): Frame
		local part = rect(parent, cx, cy, d, d, color, z, nil, transparency)
		part.SizeConstraint = Enum.SizeConstraint.RelativeXX
		round(part)
		return part
	end

	local function bar(
		parent: Instance,
		x1: number,
		y1: number,
		x2: number,
		y2: number,
		thickness: number,
		color: Color3,
		z: number
	): Frame
		local dx, dy = x2 - x1, y2 - y1
		local part = rect(parent, (x1 + x2) / 2, (y1 + y2) / 2, math.sqrt(dx * dx + dy * dy), thickness, color, z, 1)
		part.Rotation = math.deg(math.atan2(dy, dx))
		return part
	end

	-- Uploaded pixel-art sprite: soft aura, ground shadow and a gentle idle bob.
	local sprite = HeroSpriteAssets.CreateSpriteLabel(hero.id, hero.faction, {
		locked = silhouette,
		size = UDim2.fromScale(0.94, 0.94),
		position = UDim2.fromScale(0.5, 0.95),
		zIndex = 2,
	})
	if sprite then
		local spriteAura = if silhouette then nil else circle(root, 0.5, 0.5, 0.78, v.aura, 1, 0.84)
		rect(root, 0.5, 0.94, 0.5, 0.06, C.Silhouette, 1, 1, 0.6)
		sprite.Parent = root
		if opts.animate and not silhouette then
			TweenService:Create(sprite, BOB, { Position = UDim2.fromScale(0.5, 0.935) }):Play()
			if spriteAura then
				TweenService
					:Create(spriteAura, BOB, { BackgroundTransparency = 0.74, Size = UDim2.fromScale(0.82, 0.82) })
					:Play()
			end
		end
		return root
	end

	-- Aura and ground (outside the bobbing body).
	local aura = circle(root, 0.5, 0.48, 0.8, col(v.aura), 1, if silhouette then 1 else 0.78)
	circle(aura, 0.5, 0.5, 0.72, col(v.aura), 1, if silhouette then 1 else 0.6)
	rect(root, 0.5, 0.94, 0.56, 0.07, C.Silhouette, 1, 1, 0.55)

	local body = frame(root, {
		Name = "Body",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
	})

	-- Flowing ribbon scarf behind the shoulders.
	local ribbons = frame(body, {
		Name = "Ribbons",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 1,
	})
	bar(ribbons, 0.38, 0.42, 0.2, 0.58, 0.028, col(v.ribbon), 1)
	bar(ribbons, 0.2, 0.58, 0.12, 0.8, 0.024, col(v.ribbon), 1)
	bar(ribbons, 0.62, 0.42, 0.8, 0.6, 0.028, col(v.ribbon), 1)
	bar(ribbons, 0.8, 0.6, 0.9, 0.78, 0.024, col(v.ribbon), 1)

	-- Hair / hood behind the head.
	if v.headgear == "LongHair" then
		rect(body, 0.5, 0.4, 0.2, 0.3, col(v.hair), 2, 0.4)
	elseif v.headgear == "Hood" then
		circle(body, 0.5, 0.26, 0.25, col(v.trim:Lerp(v.robe, 0.5)), 2)
		rect(body, 0.5, 0.37, 0.24, 0.12, col(v.trim:Lerp(v.robe, 0.5)), 2, 0.3)
	end
	circle(body, 0.5, 0.255, 0.2, col(v.hair), 3)

	-- Legs, skirt and hem.
	rect(body, 0.45, 0.86, 0.06, 0.12, col(v.trim:Lerp(C.Silhouette, 0.5)), 3, 0.3)
	rect(body, 0.55, 0.86, 0.06, 0.12, col(v.trim:Lerp(C.Silhouette, 0.5)), 3, 0.3)
	rect(body, 0.5, 0.71, 0.4, 0.3, col(v.robe), 4, 0.12)
	bar(body, 0.31, 0.84, 0.36, 0.6, 0.06, col(v.robe), 4)
	bar(body, 0.69, 0.84, 0.64, 0.6, 0.06, col(v.robe), 4)
	rect(body, 0.5, 0.855, 0.46, 0.035, col(v.trim), 5, 0.5)
	rect(body, 0.5, 0.7, 0.06, 0.3, col(v.trim), 5, 0.3)

	-- Torso, cross collar and sash.
	rect(body, 0.5, 0.47, 0.32, 0.24, col(v.robe), 5, 0.25)
	bar(body, 0.43, 0.37, 0.535, 0.52, 0.035, col(v.trim), 6)
	bar(body, 0.57, 0.37, 0.48, 0.49, 0.035, col(v.trim), 6)
	rect(body, 0.5, 0.565, 0.34, 0.05, col(v.sash), 7, 0.2)
	bar(body, 0.54, 0.58, 0.56, 0.7, 0.022, col(v.sash), 7)
	bar(body, 0.57, 0.58, 0.6, 0.68, 0.02, col(v.sash), 7)

	-- Wide sleeves, cuffs and hands.
	bar(body, 0.36, 0.4, 0.28, 0.6, 0.11, col(v.robe:Lerp(v.trim, 0.12)), 7)
	bar(body, 0.64, 0.4, 0.72, 0.58, 0.11, col(v.robe:Lerp(v.trim, 0.12)), 7)
	circle(body, 0.275, 0.62, 0.07, col(v.trim), 8)
	circle(body, 0.725, 0.6, 0.07, col(v.trim), 8)
	circle(body, 0.27, 0.645, 0.045, col(v.skin), 9)

	-- Neck, head, face and hair front.
	rect(body, 0.5, 0.345, 0.06, 0.05, col(v.skin:Lerp(C.Silhouette, 0.12)), 6, 0.3)
	circle(body, 0.5, 0.27, 0.165, col(v.skin), 7)
	if not silhouette then
		rect(body, 0.465, 0.28, 0.026, 0.008, C.Ink, 8, 1)
		rect(body, 0.535, 0.28, 0.026, 0.008, C.Ink, 8, 1)
		rect(body, 0.5, 0.315, 0.02, 0.006, v.trim:Lerp(C.Crimson, 0.5), 8, 1)
	end
	rect(body, 0.5, 0.215, 0.17, 0.055, col(v.hair), 8, 0.5)

	-- Headgear silhouettes.
	local gold = col(rgb(214, 176, 92))
	if v.headgear == "Topknot" then
		circle(body, 0.5, 0.165, 0.075, col(v.hair), 9)
		bar(body, 0.46, 0.165, 0.54, 0.165, 0.014, col(v.ribbon), 10)
		bar(body, 0.54, 0.165, 0.6, 0.22, 0.014, col(v.ribbon), 10)
	elseif v.headgear == "Bun" then
		circle(body, 0.42, 0.18, 0.07, col(v.hair), 9)
		circle(body, 0.58, 0.18, 0.07, col(v.hair), 9)
		bar(body, 0.36, 0.2, 0.47, 0.16, 0.012, gold, 10)
	elseif v.headgear == "Crown" then
		rect(body, 0.5, 0.17, 0.08, 0.055, gold, 9, 0.2)
		bar(body, 0.42, 0.175, 0.58, 0.175, 0.012, gold, 10)
		circle(body, 0.5, 0.165, 0.025, col(v.trim), 10)
	elseif v.headgear == "Hood" then
		rect(body, 0.5, 0.19, 0.2, 0.06, col(v.trim:Lerp(v.robe, 0.5)), 9, 0.5)
	elseif v.headgear == "Veil" then
		circle(body, 0.5, 0.175, 0.09, col(v.hair), 9)
		rect(body, 0.5, 0.305, 0.15, 0.05, col(v.trim), 9, 0.4, if silhouette then 0 else 0.35)
		bar(body, 0.45, 0.17, 0.55, 0.17, 0.012, gold, 10)
	elseif v.headgear == "BambooHat" then
		local straw = col(rgb(198, 168, 108))
		rect(body, 0.5, 0.2, 0.44, 0.04, straw, 9, 1)
		rect(body, 0.5, 0.17, 0.18, 0.06, straw, 9, 0.6)
		rect(body, 0.5, 0.2, 0.44, 0.01, col(v.trim), 10, 1)
	elseif v.headgear == "LongHair" then
		bar(body, 0.43, 0.2, 0.57, 0.2, 0.014, col(v.ribbon), 10)
	elseif v.headgear == "Helm" then
		rect(body, 0.5, 0.19, 0.21, 0.08, col(v.trim:Lerp(rgb(150, 150, 156), 0.5)), 9, 0.35)
		bar(body, 0.5, 0.15, 0.5, 0.07, 0.022, col(v.ribbon), 10)
		bar(body, 0.39, 0.2, 0.61, 0.2, 0.014, gold, 10)
	end

	-- Weapon held in the right hand.
	local weapon = col(v.weaponColor)
	local hilt = col(v.trim:Lerp(C.Silhouette, 0.4))
	local z = 10
	if v.weapon == "Jian" then
		bar(body, 0.74, 0.6, 0.9, 0.12, 0.02, weapon, z)
		bar(body, 0.7, 0.57, 0.79, 0.61, 0.02, gold, z)
		bar(body, 0.73, 0.63, 0.7, 0.71, 0.024, hilt, z)
		bar(body, 0.7, 0.71, 0.66, 0.8, 0.012, col(v.ribbon), z)
	elseif v.weapon == "Saber" then
		bar(body, 0.74, 0.6, 0.8, 0.4, 0.04, weapon, z)
		bar(body, 0.8, 0.4, 0.84, 0.2, 0.034, weapon, z)
		bar(body, 0.69, 0.58, 0.78, 0.62, 0.022, gold, z)
		bar(body, 0.72, 0.64, 0.7, 0.72, 0.026, hilt, z)
	elseif v.weapon == "Spear" or v.weapon == "Guandao" or v.weapon == "Staff" then
		local shaft = col(if v.weapon == "Staff" then v.weaponColor else rgb(110, 76, 50))
		bar(body, 0.78, 0.94, 0.8, 0.1, 0.022, shaft, z)
		if v.weapon == "Spear" then
			local tip = rect(body, 0.8, 0.09, 0.05, 0.05, weapon, z, 0.1)
			tip.SizeConstraint = Enum.SizeConstraint.RelativeXX
			tip.Rotation = 45
			circle(body, 0.8, 0.15, 0.04, col(v.ribbon), z)
		elseif v.weapon == "Guandao" then
			rect(body, 0.835, 0.12, 0.06, 0.16, weapon, z, 0.5)
			circle(body, 0.8, 0.22, 0.035, col(v.ribbon), z)
		else
			rect(body, 0.8, 0.1, 0.04, 0.03, gold, z, 0.4)
			rect(body, 0.78, 0.94, 0.04, 0.03, gold, z, 0.4)
		end
	elseif v.weapon == "Fan" then
		local px, py = 0.76, 0.58
		for i = 0, 6 do
			local angle = math.rad(-135 + i * 15)
			bar(body, px, py, px + math.cos(angle) * 0.16, py + math.sin(angle) * 0.16, 0.012, weapon, z)
		end
		local leaf = circle(body, px + 0.0, py - 0.09, 0.16, weapon, z - 1, if silhouette then 0 else 0.25)
		leaf.Rotation = 0
	elseif v.weapon == "Needles" then
		for i = 0, 2 do
			bar(body, 0.75, 0.6, 0.82 + i * 0.03, 0.46 - i * 0.02, 0.01, weapon, z)
		end
		for i = 0, 3 do
			bar(body, 0.78 + i * 0.03, 0.3 - i * 0.04, 0.82 + i * 0.03, 0.26 - i * 0.04, 0.008, weapon, z)
		end
	elseif v.weapon == "Claw" then
		for i = 0, 2 do
			bar(body, 0.73, 0.62, 0.78 + i * 0.025, 0.72 + i * 0.015, 0.014, weapon, z)
			bar(body, 0.27, 0.66, 0.22 - i * 0.025, 0.76 + i * 0.015, 0.014, weapon, z)
		end
	elseif v.weapon == "Chain" then
		for i = 0, 6 do
			local t = i / 6
			circle(body, 0.76 + t * 0.14, 0.6 - math.sin(t * math.pi) * 0.12 + t * 0.1, 0.03, weapon, z)
		end
		local dart = rect(body, 0.91, 0.72, 0.05, 0.05, col(v.ribbon), z, 0.1)
		dart.SizeConstraint = Enum.SizeConstraint.RelativeXX
		dart.Rotation = 45
	end
	circle(body, 0.73, 0.62, 0.045, col(v.skin), 11)

	if opts.animate and not silhouette then
		TweenService:Create(body, BOB, { Position = UDim2.fromScale(0.5, 0.485) }):Play()
		TweenService:Create(ribbons, SWAY, { Rotation = 3 }):Play()
		TweenService:Create(aura, BOB, { BackgroundTransparency = 0.66, Size = UDim2.fromScale(0.84, 0.84) }):Play()
	end
	return root
end

-- Root layout ------------------------------------------------------------------------------------

local screenGui = new("ScreenGui", {
	Name = "HeroesLineupUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 6,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

-- A plain Frame, not a CanvasGroup faded in from GroupTransparency = 1: the panel must be on screen the
-- moment PanelRouter shows it, even if the first render fails.
local panel = new("Frame", {
	Name = "Panel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(PANEL_SIZE.X, PANEL_SIZE.Y),
	BackgroundColor3 = C.Parchment,
	Active = true,
}, screenGui)
local backdrop = PanelRouter.backdrop(screenGui)
corner(panel, 4)
stroke(panel, C.Lacquer, 3, 0)
MurimFrame.dress(panel, { rollers = false })
local panelScale = new("UIScale", {}, panel)

local function updateScale()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local viewport = camera.ViewportSize
	panelScale.Scale = math.min(1, (viewport.X - 24) / PANEL_SIZE.X, (viewport.Y - 24) / PANEL_SIZE.Y)
end

local header = frame(panel, {
	Name = "Header",
	Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
	BackgroundColor3 = C.Lacquer,
	ZIndex = 5,
})
gradient(header, C.LacquerSoft, C.Lacquer)
frame(header, {
	Position = UDim2.new(0, 0, 1, -2),
	Size = UDim2.new(1, 0, 0, 2),
	BackgroundColor3 = C.Gold,
	ZIndex = 6,
})
local titleLabel = label(header, "GENERALS / HEROES", {
	Size = UDim2.new(1, 0, 1, 0),
	TextXAlignment = Enum.TextXAlignment.Center,
	FontFace = SERIF_BOLD,
	TextSize = 24,
	TextColor3 = C.GoldPale,
	ZIndex = 6,
})
local walletLabel = label(header, "", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -64, 0, 0),
	Size = UDim2.fromOffset(280, HEADER_HEIGHT),
	TextXAlignment = Enum.TextXAlignment.Right,
	FontFace = SANS_BOLD,
	TextSize = 15,
	TextColor3 = C.GoldPale,
	ZIndex = 6,
})

local body = frame(panel, {
	Name = "Body",
	Position = UDim2.fromOffset(0, HEADER_HEIGHT),
	Size = UDim2.new(1, 0, 1, -HEADER_HEIGHT),
	BackgroundTransparency = 1,
})

local lineupView = frame(body, { Name = "Lineup", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
local detailView =
	frame(body, { Name = "Detail", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
local archiveView =
	frame(body, { Name = "Archive", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })

local toast = new("TextLabel", {
	Name = "Toast",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, HEADER_HEIGHT + 8),
	Size = UDim2.fromOffset(520, 34),
	BackgroundColor3 = C.Lacquer,
	BackgroundTransparency = 1,
	TextTransparency = 1,
	FontFace = SANS_BOLD,
	TextSize = 15,
	TextColor3 = C.GoldPale,
	Text = "",
	ZIndex = 40,
}, panel)
corner(toast, 6)
local toastStroke = stroke(toast, C.Gold, 1.5, 1)

local function showNotice(notice: Notice)
	noticeToken += 1
	local token = noticeToken
	toast.Text = notice.text
	toast.TextColor3 = if notice.ok then C.GoldPale else rgb(255, 190, 170)
	toastStroke.Color = if notice.ok then C.Gold else C.Crimson
	TweenService:Create(toast, FADE, { BackgroundTransparency = 0.08, TextTransparency = 0 }):Play()
	TweenService:Create(toastStroke, FADE, { Transparency = 0.1 }):Play()
	task.delay(2.6, function()
		if token == noticeToken then
			TweenService:Create(toast, FADE, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			TweenService:Create(toastStroke, FADE, { Transparency = 1 }):Play()
		end
	end)
end

local render: () -> ()
local setOpen: (boolean) -> ()

local function setView(name: string)
	view = name
	render()
end

local backButton = button(
	header,
	"‹  Back",
	C.LacquerSoft,
	UDim2.fromOffset(96, 32),
	UDim2.fromOffset(12, 10),
	function()
		setView("lineup")
	end
)
backButton.ZIndex = 7
backButton.TextColor3 = C.GoldPale

local closeButton = button(header, "X", C.Crimson, UDim2.fromOffset(36, 36), UDim2.new(1, -48, 0, 8), function() end)
MurimFrame.closeSeal(closeButton)
MurimFrame.plaque(header)
closeButton.ZIndex = 7
closeButton.TextSize = 18

local function openDetail(heroId: string)
	selectedHeroId = heroId
	selectedSkill = 0
	detailTab = "Upgrade"
	setView("detail")
end

-- View 1: Lineup ---------------------------------------------------------------------------------

local SLOT_POSITIONS = {
	Vector2.new(0.32, 0.36),
	Vector2.new(0.68, 0.36),
	Vector2.new(0.17, 0.74),
	Vector2.new(0.5, 0.78),
	Vector2.new(0.83, 0.74),
}

local leftPanel = frame(lineupView, {
	Position = UDim2.fromOffset(14, 12),
	Size = UDim2.fromOffset(476, 544),
	BackgroundTransparency = 1,
})

local teamTabs = frame(leftPanel, { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1 })
new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, teamTabs)

local map = frame(leftPanel, {
	Name = "FormationMap",
	Position = UDim2.fromOffset(0, 38),
	Size = UDim2.fromOffset(476, 300),
	BackgroundColor3 = rgb(96, 142, 78),
	ClipsDescendants = true,
})
corner(map, 6)
stroke(map, C.Lacquer, 3, 0)
gradient(map, rgb(120, 162, 92), rgb(70, 116, 62))
do
	-- Courtyard scenery: stone path, low wall, pines and lanterns, kept muted under the bases.
	frame(map, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.6),
		Size = UDim2.fromScale(0.86, 0.62),
		BackgroundColor3 = rgb(196, 182, 148),
		BackgroundTransparency = 0.55,
	}).Name =
		"Courtyard"
	local wall = frame(map, { Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = rgb(130, 66, 52) })
	gradient(wall, rgb(150, 78, 60), rgb(96, 46, 36))
	frame(map, {
		Position = UDim2.fromOffset(0, 36),
		Size = UDim2.new(1, 0, 0, 6),
		BackgroundColor3 = rgb(64, 52, 44),
	})
	for i = 0, 7 do
		local tile = frame(wall, {
			Position = UDim2.fromOffset(i * 62 - 4, 0),
			Size = UDim2.fromOffset(58, 10),
			BackgroundColor3 = rgb(54, 64, 70),
		})
		corner(tile, 3)
	end
	for _, spot in { Vector2.new(0.05, 0.3), Vector2.new(0.95, 0.32), Vector2.new(0.08, 0.95), Vector2.new(0.93, 0.97) } do
		local tree = frame(map, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(spot.X, spot.Y),
			Size = UDim2.fromOffset(62, 62),
			BackgroundColor3 = rgb(48, 92, 58),
		})
		round(tree)
		local inner = frame(tree, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.42, 0.4),
			Size = UDim2.fromScale(0.6, 0.6),
			BackgroundColor3 = rgb(70, 120, 76),
		})
		round(inner)
	end
	for _, x in { 0.25, 0.75 } do
		local lantern = frame(map, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(x, 0, 0, 40),
			Size = UDim2.fromOffset(14, 20),
			BackgroundColor3 = C.Crimson,
		})
		corner(lantern, 5)
		stroke(lantern, C.Gold, 1, 0.3)
	end
end

local slotHolders: { Frame } = {}
for slot, spot in SLOT_POSITIONS do
	local holder = frame(map, {
		Name = `Slot{slot}`,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(spot.X, spot.Y),
		Size = UDim2.fromOffset(96, 112),
		BackgroundTransparency = 1,
		ZIndex = 3,
	})
	slotHolders[slot] = holder
end

local cpRow = frame(leftPanel, {
	Position = UDim2.fromOffset(0, 346),
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundTransparency = 1,
})
local cpBox = frame(cpRow, { Size = UDim2.fromOffset(222, 44), BackgroundColor3 = C.Lacquer })
corner(cpBox, 6)
stroke(cpBox, C.Gold, 1.5, 0.1)
label(cpBox, "Team Power", {
	Position = UDim2.fromOffset(12, 0),
	Size = UDim2.new(0, 90, 1, 0),
	TextColor3 = C.GoldPale,
	FontFace = SERIF_BOLD,
	TextSize = 15,
})
local cpValue = label(cpBox, "CP 0", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 0),
	Size = UDim2.new(0, 120, 1, 0),
	TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = C.Gold,
	FontFace = SANS_BOLD,
	TextSize = 18,
})
button(cpRow, "Auto", C.JadeButton, UDim2.fromOffset(110, 44), UDim2.fromOffset(232, 0), function()
	send(Actions.Auto)
end)
button(cpRow, "Remove all", C.Crimson, UDim2.fromOffset(124, 44), UDim2.fromOffset(352, 0), function()
	send(Actions.RemoveAll)
end)

local bondsBox = frame(leftPanel, {
	Position = UDim2.fromOffset(0, 398),
	Size = UDim2.fromOffset(476, 146),
	BackgroundColor3 = C.Tan,
})
corner(bondsBox, 6)
stroke(bondsBox, C.TanDeep, 2, 0)
label(bondsBox, "Active Bonds", {
	Position = UDim2.fromOffset(12, 6),
	Size = UDim2.fromOffset(200, 26),
	FontFace = SERIF_BOLD,
	TextSize = 17,
})
local bondsButtonHolder = frame(bondsBox, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 6),
	Size = UDim2.fromOffset(92, 28),
	BackgroundTransparency = 1,
})
local bondPills = frame(bondsBox, {
	Position = UDim2.fromOffset(10, 40),
	Size = UDim2.new(1, -20, 1, -48),
	BackgroundTransparency = 1,
})
new("UIGridLayout", {
	CellSize = UDim2.fromOffset(222, 44),
	CellPadding = UDim2.fromOffset(8, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, bondPills)

local rightPanel = frame(lineupView, {
	Position = UDim2.fromOffset(502, 12),
	Size = UDim2.fromOffset(484, 544),
	BackgroundColor3 = C.Tan,
})
corner(rightPanel, 6)
stroke(rightPanel, C.TanDeep, 2, 0)

local searchBox = new("TextBox", {
	Position = UDim2.fromOffset(10, 10),
	Size = UDim2.fromOffset(176, 32),
	BackgroundColor3 = C.Parchment,
	PlaceholderText = "Search heroes",
	PlaceholderColor3 = C.InkSoft,
	Text = "",
	FontFace = SANS,
	TextSize = 15,
	TextColor3 = C.Ink,
	ClearTextOnFocus = false,
	TextXAlignment = Enum.TextXAlignment.Left,
}, rightPanel)
corner(searchBox, 6)
stroke(searchBox, C.TanDeep, 1.5, 0)
new("UIPadding", { PaddingLeft = UDim.new(0, 10) }, searchBox)

local ownedPill = frame(rightPanel, {
	Position = UDim2.fromOffset(194, 10),
	Size = UDim2.fromOffset(98, 32),
	BackgroundColor3 = C.Lacquer,
})
corner(ownedPill, 6)
local ownedLabel = label(ownedPill, "Owned 0 / 16", {
	TextXAlignment = Enum.TextXAlignment.Center,
	TextColor3 = C.GoldPale,
	FontFace = SANS_BOLD,
	TextSize = 15,
})

button(rightPanel, "Archive", C.LacquerSoft, UDim2.fromOffset(86, 32), UDim2.fromOffset(300, 10), function()
	setView("archive")
end).TextColor3 =
	C.GoldPale
button(
	rightPanel,
	`Recruit {HeroRoster.RECRUIT_GOLD_COST}`,
	C.JadeButton,
	UDim2.fromOffset(84, 32),
	UDim2.fromOffset(392, 10),
	function()
		send(Actions.Recruit, "gold")
	end
).TextSize =
	12

local factionPills = frame(rightPanel, {
	Position = UDim2.fromOffset(10, 50),
	Size = UDim2.new(1, -20, 0, 28),
	BackgroundTransparency = 1,
})
new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, factionPills)

local grid = new("ScrollingFrame", {
	Position = UDim2.fromOffset(8, 86),
	Size = UDim2.new(1, -16, 1, -94),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	ScrollBarImageColor3 = C.Lacquer,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollingDirection = Enum.ScrollingDirection.Y,
}, rightPanel)
new("UIGridLayout", {
	CellSize = UDim2.fromOffset(148, 178),
	CellPadding = UDim2.fromOffset(6, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, grid)
new("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2) }, grid)

local FACTION_FILTERS = {
	{ id = "All", text = "All", width = 52 },
	{ id = "MountHua", text = "Mount Hua", width = 96 },
	{ id = "Wudang", text = "Wudang", width = 80 },
	{ id = "Tang", text = "Tang", width = 64 },
	{ id = "Blood", text = "Blood", width = 68 },
}

local function matchesSearch(hero: Hero, query: string): boolean
	if query == "" then
		return true
	end
	local lowered = query:lower()
	return hero.name:lower():find(lowered, 1, true) ~= nil
		or hero.chineseName:find(query, 1, true) ~= nil
		or hero.roles:lower():find(lowered, 1, true) ~= nil
end

local function heroCP(heroId: string): number
	local state = getHeroState(heroId)
	if not state then
		return 0
	end
	return HeroRoster.computeCP(HeroRoster.computeStats(heroId, state.level, state.stars, state.gear, state.ascension))
end

local function renderTeamTabs()
	clear(teamTabs)
	for index = 1, HeroRoster.TEAM_COUNT do
		local active = snapshot ~= nil and snapshot.activeTeam == index
		local tab = button(
			teamTabs,
			`Team {index}`,
			if active then C.Lacquer else C.TanDeep,
			UDim2.fromOffset(113, 30),
			UDim2.new(),
			function()
				send(Actions.SetActiveTeam, index)
			end
		)
		tab.LayoutOrder = index
		tab.TextColor3 = if active then C.Gold else C.Ink
	end
end

local function renderSlots()
	local team = getActiveTeam()
	for slot, holder in slotHolders do
		clear(holder)
		local base = frame(holder, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 1, -22),
			Size = UDim2.fromOffset(88, 28),
			BackgroundColor3 = rgb(150, 140, 120),
			ZIndex = 1,
		})
		round(base)
		stroke(base, rgb(90, 80, 66), 2, 0)
		gradient(base, rgb(190, 180, 156), rgb(120, 110, 92))
		local heroId = team[slot] or EMPTY
		local hero = if heroId ~= EMPTY then HeroRoster.getHero(heroId) else nil
		local state = if heroId ~= EMPTY then getHeroState(heroId) else nil
		if hero and state then
			local figure = buildFigure(hero, { animate = true })
			figure.AnchorPoint = Vector2.new(0.5, 1)
			figure.Position = UDim2.new(0.5, 0, 1, -16)
			figure.Size = UDim2.fromOffset(92, 92)
			figure.ZIndex = 2
			figure.Parent = holder
			local tag = frame(holder, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 1, -14),
				Size = UDim2.fromOffset(92, 18),
				BackgroundColor3 = HeroRoster.Factions[hero.faction].color,
				ZIndex = 4,
			})
			round(tag)
			stroke(tag, C.Gold, 1, 0.3)
			local tagText = label(tag, `{hero.name} Lv {state.level}`, {
				TextXAlignment = Enum.TextXAlignment.Center,
				TextColor3 = C.White,
				FontFace = SANS_BOLD,
				TextScaled = true,
				TextWrapped = false,
				ZIndex = 5,
			})
			new("UITextSizeConstraint", { MaxTextSize = 15 }, tagText)
			local open = new("TextButton", {
				BackgroundTransparency = 1,
				Text = "",
				Size = UDim2.fromScale(1, 1),
				ZIndex = 6,
			}, holder)
			open.Activated:Connect(function()
				openDetail(heroId)
			end)
			local remove = button(holder, "x", C.Crimson, UDim2.fromOffset(22, 22), UDim2.new(1, -18, 0, 4), function()
				send(Actions.RemoveSlot, slot)
			end)
			remove.ZIndex = 7
			remove.TextSize = 15
		else
			label(holder, "+", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 1, -24),
				Size = UDim2.fromOffset(30, 30),
				TextXAlignment = Enum.TextXAlignment.Center,
				TextColor3 = C.White,
				TextTransparency = 0.3,
				FontFace = SANS_BOLD,
				TextSize = 24,
				ZIndex = 2,
			})
		end
	end
end

local function renderActiveBonds()
	clear(bondPills)
	local ids: { string } = {}
	for _, heroId in getActiveTeam() do
		if heroId ~= EMPTY then
			table.insert(ids, heroId)
		end
	end
	local active = BondConfig.evaluate(ids)
	if #active == 0 then
		label(bondPills, "No bonds yet. Field 2 heroes of one faction or style.", {
			TextColor3 = C.InkSoft,
			FontFace = SANS,
			TextSize = 15,
		})
		return
	end
	for order, bond in active do
		local p = frame(bondPills, { BackgroundColor3 = C.Parchment, LayoutOrder = order })
		corner(p, 6)
		stroke(p, bond.color, 2, 0)
		local seal = frame(p, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 5, 0.5, 0),
			Size = UDim2.fromOffset(38, 38),
			BackgroundColor3 = bond.color,
		})
		round(seal)
		label(seal, bond.hanzi, {
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = C.White,
			FontFace = UITheme.Faces.Hanzi,
			TextSize = UITheme.TextSize.HanziMin,
		})
		label(p, `{bond.name} ({bond.tierCount})`, {
			Position = UDim2.fromOffset(46, 3),
			Size = UDim2.new(1, -52, 0, 20),
			FontFace = SANS_BOLD,
			TextSize = 15,
		})
		label(p, BondConfig.describeBonus(bond.bonus), {
			Position = UDim2.fromOffset(46, 21),
			Size = UDim2.new(1, -52, 0, 18),
			FontFace = SANS,
			TextSize = 15,
			TextColor3 = C.JadeDeep,
		})
	end
end

local function buildHeroCard(parent: Instance, hero: Hero, order: number)
	local state = getHeroState(hero.id)
	local owned = state ~= nil
	local inTeam = owned and isInTeam(hero.id)
	local faction = HeroRoster.Factions[hero.faction]
	local rarity = HeroRoster.Rarities[hero.rarity]

	local card = new("TextButton", {
		Name = hero.id,
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = C.Parchment,
		BorderSizePixel = 0,
		LayoutOrder = order,
	}, parent)
	corner(card, 6)
	stroke(card, if inTeam then C.InTeam else C.TanDeep, if inTeam then 3 else 1.5, 0)

	local stage = frame(card, {
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 0, 112),
		BackgroundColor3 = faction.color,
		ClipsDescendants = true,
	})
	corner(stage, 6)
	gradient(stage, faction.color:Lerp(C.White, 0.25), faction.color:Lerp(C.IndigoDeep, 0.55))
	local figure = buildFigure(hero, { silhouette = not owned })
	figure.AnchorPoint = Vector2.new(0.5, 1)
	figure.Position = UDim2.new(0.5, 0, 1, 6)
	figure.Size = UDim2.fromOffset(118, 118)
	figure.Parent = stage
	local seal = factionSeal(stage, hero.faction, 24, not owned)
	seal.Position = UDim2.fromOffset(4, 4)
	seal.ZIndex = 5
	local rarityTag = pill(stage, rarity.label, rarity.color, 64, 18)
	rarityTag.AnchorPoint = Vector2.new(1, 0)
	rarityTag.Position = UDim2.new(1, -4, 0, 6)
	rarityTag.ZIndex = 5

	label(card, hero.name, {
		Position = UDim2.fromOffset(8, 118),
		Size = UDim2.new(1, -16, 0, 20),
		FontFace = SERIF_BOLD,
		TextSize = 15,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextWrapped = false,
	})
	label(card, if state then `Lv {state.level} · {hero.roles}` else hero.roles, {
		Position = UDim2.fromOffset(8, 137),
		Size = UDim2.new(1, -16, 0, 16),
		FontFace = SANS,
		TextSize = 15,
		TextColor3 = C.InkSoft,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextWrapped = false,
	})
	local stars = starRow(card, if state then state.stars else 0, 12)
	stars.Position = UDim2.fromOffset(4, 156)

	if inTeam then
		local tag = pill(card, "IN TEAM", C.InTeam, 66, 18)
		tag.AnchorPoint = Vector2.new(0.5, 0)
		tag.Position = UDim2.new(0.5, 0, 0, 92)
		tag.ZIndex = 6
	end

	if owned then
		local action = button(
			card,
			if inTeam then "−" else "+",
			if inTeam then C.Crimson else C.JadeButton,
			UDim2.fromOffset(26, 26),
			UDim2.new(1, -32, 1, -32),
			function()
				if inTeam then
					local slot = table.find(getActiveTeam(), hero.id)
					if slot then
						send(Actions.RemoveSlot, slot)
					end
				else
					send(Actions.Deploy, hero.id)
				end
			end
		)
		action.ZIndex = 6
		action.TextSize = 18
	else
		local need = rarity.unlockShards
		local have = if snapshot then snapshot.shards[hero.id] or 0 else 0
		local overlay = frame(card, {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = C.Lacquer,
			BackgroundTransparency = 0.45,
			ZIndex = 7,
		})
		corner(overlay, 6)
		label(overlay, "LOCKED", {
			Position = UDim2.fromOffset(0, 40),
			Size = UDim2.new(1, 0, 0, 24),
			TextXAlignment = Enum.TextXAlignment.Center,
			FontFace = SANS_BOLD,
			TextSize = 16,
			TextColor3 = C.GoldPale,
			ZIndex = 8,
		})
		label(overlay, `({have} / {need} shards)`, {
			Position = UDim2.fromOffset(0, 64),
			Size = UDim2.new(1, 0, 0, 18),
			TextXAlignment = Enum.TextXAlignment.Center,
			FontFace = SANS,
			TextSize = 15,
			TextColor3 = C.Parchment,
			ZIndex = 8,
		})
	end

	card.Activated:Connect(function()
		openDetail(hero.id)
	end)
end

local function sortedHeroes(filter: (Hero) -> boolean): { Hero }
	local list: { Hero } = {}
	for _, hero in HeroRoster.Heroes do
		if filter(hero) then
			table.insert(list, hero)
		end
	end
	table.sort(list, function(a, b)
		local aOwned, bOwned = getHeroState(a.id) ~= nil, getHeroState(b.id) ~= nil
		if aOwned ~= bOwned then
			return aOwned
		end
		local aTeam, bTeam = isInTeam(a.id), isInTeam(b.id)
		if aTeam ~= bTeam then
			return aTeam
		end
		local aCP, bCP = heroCP(a.id), heroCP(b.id)
		if aCP ~= bCP then
			return aCP > bCP
		end
		local aRank, bRank = HeroRoster.Rarities[a.rarity].order, HeroRoster.Rarities[b.rarity].order
		if aRank ~= bRank then
			return aRank > bRank
		end
		return a.id < b.id
	end)
	return list
end

local function renderGrid()
	clear(grid)
	local list = sortedHeroes(function(hero)
		return (factionFilter == "All" or hero.faction == factionFilter) and matchesSearch(hero, searchText)
	end)
	for order, hero in list do
		buildHeroCard(grid, hero, order)
	end
end

local function renderFactionPills()
	clear(factionPills)
	for order, filter in FACTION_FILTERS do
		local active = factionFilter == filter.id
		local color = if filter.id == "All" then C.Lacquer else HeroRoster.Factions[filter.id].color
		local b = button(
			factionPills,
			filter.text,
			if active then color else C.Parchment,
			UDim2.fromOffset(filter.width, 28),
			UDim2.new(),
			function()
				factionFilter = filter.id
				render()
			end
		)
		b.LayoutOrder = order
		b.TextSize = 15
		b.TextColor3 = if active then C.White else C.Ink
		round(b)
	end
end

local function renderLineup()
	renderTeamTabs()
	renderSlots()
	renderActiveBonds()
	renderFactionPills()
	renderGrid()
	cpValue.Text = `CP {formatNumber(player:GetAttribute(HeroLineupRemotes.Attributes.CP) or 0)}`
	ownedLabel.Text = `Owned {ownedCount()} / {#HeroRoster.Heroes}`
end

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	searchText = searchBox.Text
	if view == "lineup" then
		renderGrid()
	end
end)

-- Bonds popup ------------------------------------------------------------------------------------

local bondsOverlay = frame(panel, {
	Name = "BondsOverlay",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = C.Lacquer,
	BackgroundTransparency = 0.45,
	Visible = false,
	ZIndex = 30,
})
local bondsModal = frame(bondsOverlay, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromOffset(660, 500),
	BackgroundColor3 = C.Parchment,
	ZIndex = 31,
})
corner(bondsModal, 6)
stroke(bondsModal, C.Gold, 3, 0)
local bondsHeader = frame(bondsModal, {
	Size = UDim2.new(1, 0, 0, 46),
	BackgroundColor3 = C.Lacquer,
	ZIndex = 32,
})
corner(bondsHeader, 6)
label(bondsHeader, "BONDS", {
	TextXAlignment = Enum.TextXAlignment.Center,
	FontFace = SERIF_BOLD,
	TextSize = 22,
	TextColor3 = C.GoldPale,
	ZIndex = 33,
})
local bondsClose = button(bondsHeader, "X", C.Crimson, UDim2.fromOffset(32, 32), UDim2.new(1, -40, 0, 7), function()
	bondsOverlay.Visible = false
end)
bondsClose.ZIndex = 34
local bondsList = new("ScrollingFrame", {
	Position = UDim2.fromOffset(12, 56),
	Size = UDim2.new(1, -24, 1, -68),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	ScrollBarImageColor3 = C.Lacquer,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 32,
}, bondsModal)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, bondsList)

local function renderBondsPopup()
	clear(bondsList)
	local ids: { string } = {}
	for _, heroId in getActiveTeam() do
		if heroId ~= EMPTY then
			table.insert(ids, heroId)
		end
	end
	for order, entry in BondConfig.getProgress(ids) do
		local bond = entry.bond
		local row = frame(bondsList, {
			Size = UDim2.new(1, -8, 0, 52),
			BackgroundColor3 = if entry.activeTier then C.Tan else C.Parchment:Lerp(C.Tan, 0.4),
			LayoutOrder = order,
			ZIndex = 33,
		})
		corner(row, 6)
		stroke(row, if entry.activeTier then bond.color else C.TanDeep, if entry.activeTier then 2 else 1, 0)
		local seal = frame(row, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 8, 0.5, 0),
			Size = UDim2.fromOffset(40, 40),
			BackgroundColor3 = bond.color,
			BackgroundTransparency = if entry.activeTier then 0 else 0.45,
			ZIndex = 34,
		})
		round(seal)
		label(seal, bond.hanzi, {
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = C.White,
			FontFace = UITheme.Faces.Hanzi,
			TextSize = UITheme.TextSize.HanziMin,
			ZIndex = 35,
		})
		local maxCount = bond.tiers[#bond.tiers].count
		label(row, `{bond.name}  ·  {bond.kind}`, {
			Position = UDim2.fromOffset(56, 4),
			Size = UDim2.fromOffset(250, 22),
			FontFace = SERIF_BOLD,
			TextSize = 16,
			ZIndex = 34,
		})
		label(row, `{entry.count} / {maxCount} in lineup`, {
			Position = UDim2.fromOffset(56, 26),
			Size = UDim2.fromOffset(250, 20),
			FontFace = SANS,
			TextSize = 15,
			TextColor3 = C.InkSoft,
			ZIndex = 34,
		})
		for index, tier in bond.tiers do
			local reached = entry.count >= tier.count
			label(row, `({tier.count}) {BondConfig.describeBonus(tier.bonus)}`, {
				Position = UDim2.fromOffset(300, 4 + (index - 1) * 22),
				Size = UDim2.fromOffset(330, 22),
				FontFace = if reached then SANS_BOLD else SANS,
				TextSize = 15,
				TextColor3 = if reached then C.JadeDeep else C.InkSoft,
				ZIndex = 34,
			})
		end
	end
end

local bondsButton = button(bondsButtonHolder, "Bonds", C.JadeButton, UDim2.fromScale(1, 1), UDim2.new(), function()
	renderBondsPopup()
	bondsOverlay.Visible = true
end)
bondsButton.TextSize = 15

-- View 2: Hero detail ----------------------------------------------------------------------------

local STAT_COLORS = { ATK = C.ATK, HP = C.HP, DEF = C.DEF, SPD = C.SPD }
local DETAIL_TABS = { "Upgrade", "Gear", "Star Up", "Ascend" }

local function buildStage(parent: Instance, hero: Hero, owned: boolean, stars: number)
	local faction = HeroRoster.Factions[hero.faction]
	local stage = frame(parent, {
		Name = "Stage",
		Position = UDim2.fromOffset(14, 12),
		Size = UDim2.fromOffset(330, 544),
		BackgroundColor3 = C.Indigo,
		ClipsDescendants = true,
	})
	corner(stage, 6)
	stroke(stage, C.Gold, 2.5, 0)
	gradient(stage, C.Indigo:Lerp(faction.color, 0.18), C.IndigoDeep)

	local moon = frame(stage, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(232, 120),
		Size = UDim2.fromOffset(120, 120),
		BackgroundColor3 = C.GoldPale,
		BackgroundTransparency = 0.82,
	})
	round(moon)
	for index, peak in { { 40, 150, 0.7 }, { 170, 190, 0.6 }, { 290, 160, 0.72 } } do
		local mountain = frame(stage, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(peak[1], 430),
			Size = UDim2.fromOffset(peak[2], peak[2]),
			Rotation = 45,
			BackgroundColor3 = C.IndigoDeep:Lerp(faction.color, 0.12 * index),
			BackgroundTransparency = peak[3] - 0.4,
		})
		corner(mountain, 6)
	end

	local chars = {}
	for _, codepoint in utf8.codes(hero.chineseName) do
		table.insert(chars, utf8.char(codepoint))
	end
	label(stage, table.concat(chars, "\n"), {
		Position = UDim2.fromOffset(16, 18),
		Size = UDim2.fromOffset(60, 200),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Top,
		FontFace = SERIF_BOLD,
		TextSize = 46,
		TextColor3 = C.GoldPale,
		TextTransparency = 0.05,
		ZIndex = 3,
	})

	local factionTag = pill(stage, `{faction.hanzi}  {faction.name}`, faction.color, 124, 26)
	factionTag.AnchorPoint = Vector2.new(1, 0)
	factionTag.Position = UDim2.new(1, -14, 0, 16)
	factionTag.ZIndex = 3
	stroke(factionTag, C.Gold, 1, 0.3)
	local starsRow = starRow(stage, stars, 18)
	starsRow.AnchorPoint = Vector2.new(1, 0)
	starsRow.Position = UDim2.new(1, -14, 0, 50)
	starsRow.ZIndex = 3

	local ground = frame(stage, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(165, 478),
		Size = UDim2.fromOffset(230, 46),
		BackgroundColor3 = faction.color,
		BackgroundTransparency = 0.55,
	})
	round(ground)
	local figure = buildFigure(hero, { silhouette = not owned, animate = owned })
	figure.AnchorPoint = Vector2.new(0.5, 1)
	figure.Position = UDim2.fromOffset(165, 500)
	figure.Size = UDim2.fromOffset(320, 320)
	figure.ZIndex = 2
	figure.Parent = stage

	label(stage, hero.title, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.new(1, -20, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = SERIF,
		TextSize = 17,
		TextColor3 = C.Parchment,
		ZIndex = 3,
	})
end

local function statBox(parent: Instance, stat: string, value: number, x: number)
	local color = STAT_COLORS[stat]
	local box = frame(parent, {
		Position = UDim2.fromOffset(x, 108),
		Size = UDim2.fromOffset(146, 58),
		BackgroundColor3 = color,
	})
	corner(box, 6)
	stroke(box, color:Lerp(C.Lacquer, 0.5), 1.5, 0)
	gradient(box, Color3.new(1, 1, 1), Color3.new(0.8, 0.8, 0.8))
	label(box, stat, {
		Position = UDim2.fromOffset(10, 4),
		Size = UDim2.new(1, -20, 0, 18),
		FontFace = SANS_BOLD,
		TextSize = 15,
		TextColor3 = C.White,
		TextTransparency = 0.15,
	})
	label(box, formatNumber(value), {
		Position = UDim2.fromOffset(10, 22),
		Size = UDim2.new(1, -20, 0, 32),
		FontFace = SANS_BOLD,
		TextSize = 24,
		TextColor3 = C.White,
	})
end

local function skillMedallions(parent: Instance, hero: Hero, level: number)
	local skills = {
		{ name = hero.active.name, description = hero.active.description, unlock = 0, tag = "Active" },
	}
	for _, passive in hero.passives do
		table.insert(skills, {
			name = passive.name,
			description = passive.description,
			unlock = passive.unlockLevel,
			tag = `Lv {passive.unlockLevel}`,
		})
	end
	for index, skill in skills do
		local unlocked = level >= skill.unlock
		local x = 20 + (index - 1) * 150
		local medallion = new("TextButton", {
			Position = UDim2.fromOffset(x + 38, 176),
			Size = UDim2.fromOffset(66, 66),
			BackgroundColor3 = if index == 1 then C.Crimson else HeroRoster.Factions[hero.faction].color,
			Text = "",
			AutoButtonColor = true,
			BorderSizePixel = 0,
		}, parent)
		round(medallion)
		stroke(
			medallion,
			if selectedSkill == index - 1 then C.GoldPale else C.Gold,
			if selectedSkill == index - 1 then 4 else 2,
			0
		)
		gradient(medallion, Color3.new(1, 1, 1), Color3.new(0.65, 0.65, 0.65))
		local styleGlyph = label(medallion, if index == 1 then "技" else HeroRoster.Styles[hero.style].hanzi, {
			TextXAlignment = Enum.TextXAlignment.Center,
			TextSize = 30,
		})
		UITheme.applyHanzi(styleGlyph, 30)
		if not unlocked then
			local lock = frame(medallion, {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = C.Lacquer,
				BackgroundTransparency = 0.3,
				ZIndex = 3,
			})
			round(lock)
			label(lock, `LOCKED\n{skill.tag}`, {
				TextXAlignment = Enum.TextXAlignment.Center,
				FontFace = SANS_BOLD,
				TextSize = 15,
				TextColor3 = C.GoldPale,
				ZIndex = 4,
			})
		end
		label(parent, skill.name, {
			Position = UDim2.fromOffset(x, 244),
			Size = UDim2.fromOffset(142, 18),
			TextXAlignment = Enum.TextXAlignment.Center,
			FontFace = SANS_BOLD,
			TextSize = 15,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextWrapped = false,
		})
		label(parent, if index == 1 then "Active" else `Passive · {skill.tag}`, {
			Position = UDim2.fromOffset(x, 260),
			Size = UDim2.fromOffset(142, 14),
			TextXAlignment = Enum.TextXAlignment.Center,
			FontFace = SANS,
			TextSize = 15,
			TextColor3 = C.InkSoft,
		})
		medallion.Activated:Connect(function()
			selectedSkill = index - 1
			render()
		end)
	end
	local chosen = skills[selectedSkill + 1]
	local descBox = frame(parent, {
		Position = UDim2.fromOffset(0, 280),
		Size = UDim2.fromOffset(630, 48),
		BackgroundColor3 = C.Tan,
	})
	corner(descBox, 6)
	label(descBox, `{chosen.name}: {chosen.description}`, {
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -24, 1, 0),
		FontFace = SANS,
		TextSize = 15,
	})
end

local function renderUpgradeTab(content: Frame, hero: Hero, state: HeroLineupRemotes.HeroView)
	local cap = HeroRoster.getLevelCap(state.stars, state.ascension)
	local headroom = cap - state.level
	local nextCost = if headroom > 0 then HeroRoster.getLevelCost(state.level) else 0
	local tenCost = HeroRoster.getLevelRangeCost(state.level, math.min(10, headroom))
	local maxCost = HeroRoster.getLevelRangeCost(state.level, headroom)
	label(
		content,
		if headroom > 0
			then `Lv {state.level} → {state.level + 1} costs {formatNumber(nextCost)} Coins. Coins on hand: {formatNumber(
				totalGold()
			)}.`
			else `{hero.name} is at the Lv {cap} cap. Ascend to raise it.`,
		{
			Position = UDim2.fromOffset(14, 10),
			Size = UDim2.new(1, -28, 0, 40),
			TextSize = 15,
		}
	)
	button(
		content,
		`Level +1\n{formatNumber(nextCost)} Coins`,
		C.JadeButton,
		UDim2.fromOffset(124, 52),
		UDim2.fromOffset(14, 60),
		function()
			send(Actions.Level, hero.id, 1)
		end
	).TextSize =
		13
	button(
		content,
		`Level +10\n{formatNumber(tenCost)} Coins`,
		C.JadeButton,
		UDim2.fromOffset(124, 52),
		UDim2.fromOffset(146, 60),
		function()
			send(Actions.Level, hero.id, 10)
		end
	).TextSize =
		13
	button(
		content,
		`Level Max\n{formatNumber(maxCost)} Coins`,
		C.JadeDeep,
		UDim2.fromOffset(124, 52),
		UDim2.fromOffset(278, 60),
		function()
			send(Actions.Level, hero.id, "max")
		end
	).TextSize =
		13
	label(content, "Level Max buys as many levels as your Coins allow. Passives unlock at Lv 25, 100 and 200.", {
		Position = UDim2.fromOffset(14, 120),
		Size = UDim2.new(1, -28, 0, 40),
		TextSize = 15,
		TextColor3 = C.InkSoft,
	})
end

local function renderGearTab(content: Frame, hero: Hero, state: HeroLineupRemotes.HeroView)
	for index, slot in HeroRoster.GearSlots do
		local level = (state.gear :: any)[slot.id] :: number
		local cost = HeroRoster.getGearCost(level)
		local y = 8 + (index - 1) * 54
		local seal = frame(content, {
			Position = UDim2.fromOffset(12, y + 4),
			Size = UDim2.fromOffset(40, 40),
			BackgroundColor3 = C.Lacquer,
		})
		round(seal)
		stroke(seal, C.Gold, 1.5, 0.1)
		label(seal, slot.hanzi, {
			TextXAlignment = Enum.TextXAlignment.Center,
			FontFace = UITheme.Faces.Hanzi,
			TextSize = UITheme.TextSize.HanziMin,
			TextColor3 = C.GoldPale,
		})
		label(content, `{slot.name}  +{level} / {HeroRoster.MAX_GEAR_LEVEL}`, {
			Position = UDim2.fromOffset(62, y),
			Size = UDim2.fromOffset(140, 18),
			FontFace = SANS_BOLD,
			TextSize = 15,
		})
		label(content, `{BondConfig.describeBonus(slot.bonus)} per level`, {
			Position = UDim2.fromOffset(62, y + 18),
			Size = UDim2.fromOffset(140, 16),
			TextSize = 15,
			TextColor3 = C.InkSoft,
		})
		label(content, GearPanel.getEquippedName(hero.id, slot.id), {
			Position = UDim2.fromOffset(62, y + 34),
			Size = UDim2.fromOffset(140, 16),
			TextSize = 15,
			TextColor3 = C.Maroon,
			TextWrapped = false,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		button(content, "Armory", C.Lacquer, UDim2.fromOffset(62, 38), UDim2.fromOffset(204, y + 5), function()
			GearPanel.open(hero.id, slot.id)
		end).TextSize =
			12
		button(
			content,
			if cost then `Upgrade {formatNumber(cost)}` else "MAX",
			if cost then C.JadeButton else C.TanDeep,
			UDim2.fromOffset(130, 38),
			UDim2.fromOffset(272, y + 5),
			function()
				send(Actions.Gear, hero.id, slot.id)
			end
		).TextSize =
			13
	end
end

local function renderStarTab(content: Frame, hero: Hero, state: HeroLineupRemotes.HeroView)
	local shardCost, goldCost = HeroRoster.getStarUpCost(state.stars)
	local current = HeroRoster.computeStats(hero.id, state.level, state.stars, state.gear, state.ascension)
	if not shardCost or not goldCost then
		label(content, `{hero.name} has reached {HeroRoster.MAX_STARS} stars.`, {
			Position = UDim2.fromOffset(14, 10),
			Size = UDim2.new(1, -28, 0, 30),
			FontFace = SERIF_BOLD,
			TextSize = 16,
		})
		return
	end
	local nextStats = HeroRoster.computeStats(hero.id, state.level, state.stars + 1, state.gear, state.ascension)
	label(
		content,
		`{state.stars}★ → {state.stars + 1}★   ·   Level cap {HeroRoster.getLevelCap(
			state.stars,
			state.ascension
		)} → {HeroRoster.getLevelCap(state.stars + 1, state.ascension)}`,
		{
			Position = UDim2.fromOffset(14, 8),
			Size = UDim2.new(1, -28, 0, 26),
			FontFace = SERIF_BOLD,
			TextSize = 16,
		}
	)
	for index, stat in HeroRoster.STAT_ORDER do
		label(content, `{stat}  {formatNumber(current[stat])} → {formatNumber(nextStats[stat])}`, {
			Position = UDim2.fromOffset(14 + ((index - 1) % 2) * 200, 40 + math.floor((index - 1) / 2) * 24),
			Size = UDim2.fromOffset(196, 22),
			FontFace = SANS_BOLD,
			TextSize = 15,
			TextColor3 = STAT_COLORS[stat],
		})
	end
	label(
		content,
		`Needs {shardCost} {hero.name} shards and {formatNumber(goldCost)} Coins. Recruit or claim Archive chests for shards.`,
		{
			Position = UDim2.fromOffset(14, 96),
			Size = UDim2.new(1, -28, 0, 36),
			TextSize = 15,
			TextColor3 = C.InkSoft,
		}
	)
end

local function renderAscendTab(content: Frame, hero: Hero, state: HeroLineupRemotes.HeroView)
	local tier = HeroUpgradeConfig.clampAscension(state.ascension)
	local pips = frame(content, {
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.fromOffset(150, 22),
		BackgroundTransparency = 1,
	})
	for index = 1, HeroUpgradeConfig.MAX_ASCENSION do
		local pip = frame(pips, {
			Position = UDim2.fromOffset((index - 1) * 26, 3),
			Size = UDim2.fromOffset(16, 16),
			Rotation = 45,
			BackgroundColor3 = if index <= tier then C.Gold else C.TanDeep,
		})
		stroke(pip, C.Lacquer, 1.5, 0)
	end
	label(content, HeroUpgradeConfig.getTierName(tier), {
		Position = UDim2.fromOffset(170, 8),
		Size = UDim2.new(1, -184, 0, 26),
		FontFace = SERIF_BOLD,
		TextSize = 16,
	})

	local cost = HeroUpgradeConfig.getAscendCost(tier)
	if not cost then
		label(content, `{hero.name} has walked every gate. Level cap {HeroRoster.getLevelCap(state.stars, tier)}.`, {
			Position = UDim2.fromOffset(14, 44),
			Size = UDim2.new(1, -28, 0, 40),
			TextSize = 15,
		})
		return
	end

	local cap = HeroRoster.getLevelCap(state.stars, tier)
	local current = HeroRoster.computeStats(hero.id, state.level, state.stars, state.gear, tier)
	local nextStats = HeroRoster.computeStats(hero.id, state.level, state.stars, state.gear, tier + 1)
	label(content, `Level cap {cap} → {HeroRoster.getLevelCap(state.stars, tier + 1)}`, {
		Position = UDim2.fromOffset(14, 38),
		Size = UDim2.fromOffset(200, 20),
		FontFace = SANS_BOLD,
		TextSize = 15,
	})
	for index, stat in { "ATK", "HP", "DEF" } do
		label(content, `{stat}  {formatNumber(current[stat])} → {formatNumber(nextStats[stat])}`, {
			Position = UDim2.fromOffset(14 + ((index - 1) % 2) * 200, 60 + math.floor((index - 1) / 2) * 20),
			Size = UDim2.fromOffset(196, 20),
			FontFace = SANS_BOLD,
			TextSize = 15,
			TextColor3 = STAT_COLORS[stat],
		})
	end

	local needStars = HeroUpgradeConfig.getRequiredStars(tier)
	local atCap = state.level >= cap
	local hasStars = state.stars >= needStars
	local requirement = if not atCap
		then `Reach Lv {cap} first (now Lv {state.level}).`
		elseif not hasStars then `Needs {needStars}★. Star Up first.`
		else `Ready. Coins on hand: {formatNumber(totalGold())}.`
	label(content, requirement, {
		Position = UDim2.fromOffset(14, 104),
		Size = UDim2.fromOffset(250, 36),
		TextSize = 15,
		TextColor3 = if atCap and hasStars then C.JadeDeep else C.InkSoft,
	})
	button(
		content,
		`Ascend\n{formatNumber(cost)} Coins`,
		if atCap and hasStars then C.Crimson else C.TanDeep,
		UDim2.fromOffset(130, 52),
		UDim2.fromOffset(276, 104),
		function()
			send(Actions.Ascend, hero.id)
		end
	).TextSize =
		13
end

local function renderAscendPanel(parent: Instance, hero: Hero, state: HeroLineupRemotes.HeroView?)
	local ascend = frame(parent, {
		Position = UDim2.fromOffset(432, 336),
		Size = UDim2.fromOffset(198, 208),
		BackgroundColor3 = C.Lacquer,
	})
	corner(ascend, 6)
	stroke(ascend, C.Gold, 2, 0)
	gradient(ascend, C.LacquerSoft, C.Lacquer)
	label(ascend, if state then "STAR UP" else "UNLOCK", {
		Position = UDim2.fromOffset(0, 8),
		Size = UDim2.new(1, 0, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = SERIF_BOLD,
		TextSize = 20,
		TextColor3 = C.Gold,
	})
	local have = if snapshot then snapshot.shards[hero.id] or 0 else 0
	local need: number?
	local goldCost: number?
	if state then
		need, goldCost = HeroRoster.getStarUpCost(state.stars)
	else
		need = HeroRoster.Rarities[hero.rarity].unlockShards
	end
	local stars = starRow(ascend, if state then state.stars else 0, 16)
	stars.AnchorPoint = Vector2.new(0.5, 0)
	stars.Position = UDim2.new(0.5, 0, 0, 38)

	local track = frame(ascend, {
		Position = UDim2.fromOffset(14, 66),
		Size = UDim2.new(1, -28, 0, 14),
		BackgroundColor3 = C.IndigoDeep,
	})
	round(track)
	local fill = frame(track, {
		Size = UDim2.fromScale(if need then math.clamp(have / need, 0, 1) else 1, 1),
		BackgroundColor3 = C.Gold,
	})
	round(fill)
	label(ascend, if need then `Shards {have} / {need}` else `Shards {have}`, {
		Position = UDim2.fromOffset(0, 84),
		Size = UDim2.new(1, 0, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = SANS_BOLD,
		TextSize = 15,
		TextColor3 = C.Parchment,
	})
	label(
		ascend,
		if goldCost then `{formatNumber(goldCost)} Coins` elseif state and not need then "Max stars" else "",
		{
			Position = UDim2.fromOffset(0, 104),
			Size = UDim2.new(1, 0, 0, 20),
			TextXAlignment = Enum.TextXAlignment.Center,
			FontFace = SANS,
			TextSize = 15,
			TextColor3 = C.GoldPale,
		}
	)
	if state then
		button(ascend, "STAR UP", C.Crimson, UDim2.new(1, -28, 0, 44), UDim2.fromOffset(14, 132), function()
			send(Actions.StarUp, hero.id)
		end).TextSize =
			17
	else
		button(ascend, "UNLOCK", C.JadeButton, UDim2.new(1, -28, 0, 30), UDim2.fromOffset(14, 128), function()
			send(Actions.Unlock, hero.id)
		end)
		button(
			ascend,
			`Recruit · {HeroRoster.RECRUIT_GOLD_COST} Coins`,
			C.LacquerSoft,
			UDim2.new(1, -28, 0, 26),
			UDim2.fromOffset(14, 164),
			function()
				send(Actions.Recruit, "gold")
			end
		).TextSize =
			12
	end
end

local function renderDetail()
	clear(detailView)
	local heroId = selectedHeroId
	local hero = if heroId then HeroRoster.getHero(heroId) else nil
	if not hero then
		return
	end
	local state = getHeroState(hero.id)
	local rarity = HeroRoster.Rarities[hero.rarity]
	buildStage(detailView, hero, state ~= nil, if state then state.stars else 0)

	local info = frame(detailView, {
		Position = UDim2.fromOffset(356, 12),
		Size = UDim2.fromOffset(630, 544),
		BackgroundTransparency = 1,
	})
	label(info, hero.name, {
		Size = UDim2.fromOffset(400, 36),
		FontFace = SERIF_BOLD,
		TextSize = 30,
		TextWrapped = false,
	})
	local nameWidth = math.min(380, #hero.name * 15 + 10)
	local badge = pill(info, rarity.label, rarity.color, 92, 26)
	badge.Position = UDim2.fromOffset(nameWidth, 6)
	stroke(badge, C.Gold, 1, 0.3)
	local rolePill = pill(info, hero.roles, C.Lacquer, 190, 24)
	rolePill.Position = UDim2.fromOffset(0, 42)
	local style = HeroRoster.Styles[hero.style]
	local stylePill = pill(info, `{style.hanzi}  {style.name}`, C.LacquerSoft, 100, 24)
	stylePill.Position = UDim2.fromOffset(198, 42)

	local level = if state then state.level else 0
	local stats = HeroRoster.computeStats(
		hero.id,
		math.max(level, 1),
		if state then state.stars else 1,
		if state then state.gear else nil,
		if state then state.ascension else nil
	)
	local shards = if snapshot then snapshot.shards[hero.id] or 0 else 0
	local cap = HeroRoster.getLevelCap(if state then state.stars else 1, if state then state.ascension else nil)
	label(
		info,
		if state
			then `Lv. {level} / {cap}     CP {formatNumber(HeroRoster.computeCP(stats))}     Shards {shards}`
			else `Locked     Base CP {formatNumber(HeroRoster.computeCP(stats))}     Shards {shards} / {rarity.unlockShards}`,
		{
			Position = UDim2.fromOffset(0, 72),
			Size = UDim2.fromOffset(470, 28),
			FontFace = SANS_BOLD,
			TextSize = 15,
		}
	)
	if state then
		local inTeam = isInTeam(hero.id)
		button(
			info,
			if inTeam then "Remove from team" else "Deploy",
			if inTeam then C.Crimson else C.JadeButton,
			UDim2.fromOffset(150, 32),
			UDim2.fromOffset(480, 66),
			function()
				if inTeam then
					local slot = table.find(getActiveTeam(), hero.id)
					if slot then
						send(Actions.RemoveSlot, slot)
					end
				else
					send(Actions.Deploy, hero.id)
				end
			end
		)
	end

	for index, stat in HeroRoster.STAT_ORDER do
		statBox(info, stat, stats[stat], (index - 1) * 161)
	end
	skillMedallions(info, hero, level)

	local tabs = frame(info, {
		Position = UDim2.fromOffset(0, 336),
		Size = UDim2.fromOffset(420, 30),
		BackgroundTransparency = 1,
	})
	local content = frame(info, {
		Position = UDim2.fromOffset(0, 372),
		Size = UDim2.fromOffset(420, 172),
		BackgroundColor3 = C.Tan,
	})
	corner(content, 6)
	stroke(content, C.TanDeep, 2, 0)
	if state then
		for index, tabName in DETAIL_TABS do
			local active = detailTab == tabName
			local tab = button(
				tabs,
				tabName,
				if active then C.Lacquer else C.TanDeep,
				UDim2.fromOffset(99, 30),
				UDim2.fromOffset((index - 1) * 107, 0),
				function()
					detailTab = tabName
					render()
				end
			)
			tab.TextColor3 = if active then C.Gold else C.Ink
		end
		if detailTab == "Gear" then
			renderGearTab(content, hero, state)
		elseif detailTab == "Star Up" then
			renderStarTab(content, hero, state)
		elseif detailTab == "Ascend" then
			renderAscendTab(content, hero, state)
		else
			renderUpgradeTab(content, hero, state)
		end
	else
		label(
			content,
			`{hero.name} is locked. Collect {rarity.unlockShards} shards through Recruit or Archive chests, then Unlock.`,
			{
				Position = UDim2.fromOffset(14, 10),
				Size = UDim2.new(1, -28, 0, 60),
				TextSize = 15,
			}
		)
	end
	renderAscendPanel(info, hero, state)
end

-- View 3: Archive --------------------------------------------------------------------------------

local archiveFrame = frame(archiveView, {
	Position = UDim2.fromOffset(14, 12),
	Size = UDim2.fromOffset(972, 544),
	BackgroundColor3 = C.Maroon,
})
corner(archiveFrame, 6)
stroke(archiveFrame, C.Gold, 2.5, 0)
gradient(archiveFrame, C.Maroon, C.Lacquer)
local archiveInner = frame(archiveFrame, {
	Position = UDim2.fromOffset(8, 8),
	Size = UDim2.new(1, -16, 1, -16),
	BackgroundTransparency = 1,
})
stroke(archiveInner, C.Gold, 1, 0.55)
corner(archiveInner, 6)

label(archiveInner, "Hero Archive  名冊", {
	Position = UDim2.fromOffset(14, 10),
	Size = UDim2.fromOffset(210, 32),
	FontFace = SERIF_BOLD,
	TextSize = 20,
	TextColor3 = C.GoldPale,
})
local archiveSearchBox = new("TextBox", {
	Position = UDim2.fromOffset(226, 12),
	Size = UDim2.fromOffset(170, 30),
	BackgroundColor3 = C.Parchment,
	PlaceholderText = "Search archive",
	PlaceholderColor3 = C.InkSoft,
	Text = "",
	FontFace = SANS,
	TextSize = 15,
	TextColor3 = C.Ink,
	ClearTextOnFocus = false,
	TextXAlignment = Enum.TextXAlignment.Left,
}, archiveInner)
corner(archiveSearchBox, 6)
new("UIPadding", { PaddingLeft = UDim.new(0, 10) }, archiveSearchBox)

local archiveCounter = label(archiveInner, "0 / 16", {
	Position = UDim2.fromOffset(408, 12),
	Size = UDim2.fromOffset(70, 30),
	TextXAlignment = Enum.TextXAlignment.Center,
	FontFace = SANS_BOLD,
	TextSize = 18,
	TextColor3 = C.Gold,
})
local archiveTrack = frame(archiveInner, {
	Position = UDim2.fromOffset(486, 20),
	Size = UDim2.fromOffset(270, 14),
	BackgroundColor3 = C.IndigoDeep,
})
round(archiveTrack)
stroke(archiveTrack, C.Gold, 1, 0.4)
local archiveFill = frame(archiveTrack, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.Gold })
round(archiveFill)
for _, milestone in HeroRoster.ArchiveMilestones do
	local tick = frame(archiveTrack, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(milestone.owned / #HeroRoster.Heroes, 0.5),
		Size = UDim2.fromOffset(4, 20),
		BackgroundColor3 = C.GoldPale,
		ZIndex = 3,
	})
	corner(tick, 2)
end

local chestButton = new("TextButton", {
	Position = UDim2.fromOffset(772, 6),
	Size = UDim2.fromOffset(176, 44),
	BackgroundColor3 = C.Crimson,
	AutoButtonColor = true,
	BorderSizePixel = 0,
	Text = "",
}, archiveInner)
corner(chestButton, 6)
stroke(chestButton, C.Gold, 2, 0)
gradient(chestButton, Color3.new(1, 1, 1), Color3.new(0.75, 0.75, 0.75))
do
	local chest = frame(chestButton, {
		Position = UDim2.fromOffset(10, 9),
		Size = UDim2.fromOffset(34, 26),
		BackgroundColor3 = rgb(120, 70, 36),
	})
	corner(chest, 4)
	stroke(chest, C.Gold, 1.5, 0)
	frame(chest, { Position = UDim2.fromOffset(0, 9), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = C.Gold })
	frame(chest, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 7),
		Size = UDim2.fromOffset(7, 9),
		BackgroundColor3 = C.GoldPale,
	})
end
local chestLabel = label(chestButton, "Claim reward", {
	Position = UDim2.fromOffset(52, 0),
	Size = UDim2.new(1, -58, 1, 0),
	FontFace = SANS_BOLD,
	TextSize = 15,
	TextColor3 = C.White,
})
chestButton.Activated:Connect(function()
	send(Actions.ClaimArchive)
end)

local archiveGrid = frame(archiveInner, {
	Position = UDim2.fromOffset(14, 60),
	Size = UDim2.new(1, -28, 0, 380),
	BackgroundTransparency = 1,
})
new("UIGridLayout", {
	CellSize = UDim2.fromOffset(108, 184),
	CellPadding = UDim2.fromOffset(7, 10),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, archiveGrid)

local archiveFooter = frame(archiveInner, {
	Position = UDim2.new(0, 14, 1, -82),
	Size = UDim2.new(1, -28, 0, 72),
	BackgroundTransparency = 1,
})

local function renderArchive()
	clear(archiveGrid)
	clear(archiveFooter)
	local owned = ownedCount()
	local total = #HeroRoster.Heroes
	archiveCounter.Text = `{owned} / {total}`
	archiveFill.Size = UDim2.fromScale(owned / total, 1)

	local nextMilestone: typeof(HeroRoster.ArchiveMilestones[1])? = nil
	local claimable = false
	for index, milestone in HeroRoster.ArchiveMilestones do
		local claimed = snapshot ~= nil and snapshot.archiveClaimed[index] == true
		if not claimed then
			if owned >= milestone.owned then
				claimable = true
			end
			if not nextMilestone then
				nextMilestone = milestone
			end
		end
	end
	chestLabel.Text = if claimable
		then "Claim reward"
		elseif nextMilestone then `Next at {nextMilestone.owned}`
		else "All claimed"
	chestButton.BackgroundColor3 = if claimable then C.Crimson else C.LacquerSoft

	for order, hero in HeroRoster.Heroes do
		local state = getHeroState(hero.id)
		local visible = archiveSearch == "" or (state ~= nil and matchesSearch(hero, archiveSearch))
		if visible then
			local faction = HeroRoster.Factions[hero.faction]
			local cell = new("TextButton", {
				Text = "",
				AutoButtonColor = false,
				BackgroundColor3 = if state then C.Parchment else C.LacquerSoft,
				BorderSizePixel = 0,
				LayoutOrder = order,
			}, archiveGrid)
			corner(cell, 6)
			stroke(cell, if state then C.Gold else C.Gold:Lerp(C.Lacquer, 0.6), 1.5, 0)
			local stage = frame(cell, {
				Position = UDim2.fromOffset(4, 4),
				Size = UDim2.new(1, -8, 0, 124),
				BackgroundColor3 = if state then faction.color else C.Lacquer,
				ClipsDescendants = true,
			})
			corner(stage, 6)
			if state then
				gradient(stage, faction.color:Lerp(C.White, 0.2), faction.color:Lerp(C.IndigoDeep, 0.6))
			end
			local figure = buildFigure(hero, { silhouette = state == nil })
			figure.AnchorPoint = Vector2.new(0.5, 1)
			figure.Position = UDim2.new(0.5, 0, 1, 6)
			figure.Size = UDim2.fromOffset(116, 116)
			figure.Parent = stage
			label(cell, if state then hero.name else "???", {
				Position = UDim2.fromOffset(4, 130),
				Size = UDim2.new(1, -8, 0, 20),
				TextXAlignment = Enum.TextXAlignment.Center,
				FontFace = SERIF_BOLD,
				TextSize = 15,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextWrapped = false,
				TextColor3 = if state then C.Ink else C.TanDeep,
			})
			local seal = factionSeal(cell, hero.faction, 24, state == nil)
			seal.AnchorPoint = Vector2.new(0.5, 0)
			seal.Position = UDim2.new(0.5, 0, 0, 154)
			cell.Activated:Connect(function()
				openDetail(hero.id)
			end)
		end
	end

	for index, factionId in HeroRoster.FactionOrder do
		local faction = HeroRoster.Factions[factionId]
		local have, count = 0, 0
		for _, hero in HeroRoster.Heroes do
			if hero.faction == factionId then
				count += 1
				if getHeroState(hero.id) then
					have += 1
				end
			end
		end
		local chip = frame(archiveFooter, {
			Position = UDim2.fromOffset((index - 1) * 160, 10),
			Size = UDim2.fromOffset(150, 40),
			BackgroundColor3 = C.Lacquer,
		})
		corner(chip, 6)
		stroke(chip, faction.color, 2, 0)
		local seal = factionSeal(chip, factionId, 30)
		seal.Position = UDim2.fromOffset(5, 5)
		label(chip, `{faction.short}  {have}/{count}`, {
			Position = UDim2.fromOffset(42, 0),
			Size = UDim2.new(1, -46, 1, 0),
			FontFace = SANS_BOLD,
			TextSize = 15,
			TextColor3 = C.GoldPale,
		})
	end
	local reward = if nextMilestone
		then `Next chest at {nextMilestone.owned} heroes: {formatNumber(nextMilestone.gold)} Coins, {nextMilestone.gems} Jade Gems, {nextMilestone.shards} shards`
		else "Every Archive chest claimed."
	label(archiveFooter, reward, {
		Position = UDim2.fromOffset(650, 4),
		Size = UDim2.new(1, -650, 1, -8),
		TextColor3 = C.Parchment,
		TextSize = 15,
	})
end

archiveSearchBox:GetPropertyChangedSignal("Text"):Connect(function()
	archiveSearch = archiveSearchBox.Text
	if view == "archive" then
		renderArchive()
	end
end)

-- Rendering and open/close -----------------------------------------------------------------------

local TITLES = { lineup = "GENERALS / HEROES", detail = "HERO DETAIL", archive = "ARCHIVE" }

render = function()
	if not isOpen then
		return
	end
	titleLabel.Text = TITLES[view] or TITLES.lineup
	backButton.Visible = view ~= "lineup"
	lineupView.Visible = view == "lineup"
	detailView.Visible = view == "detail"
	archiveView.Visible = view == "archive"
	local gems = if snapshot then snapshot.reserveGems else 0
	walletLabel.Text = `Coins {formatNumber(totalGold())}   ·   Jade Gems {formatNumber(gems)}`
	if view == "detail" then
		renderDetail()
	elseif view == "archive" then
		renderArchive()
	else
		renderLineup()
	end
	if bondsOverlay.Visible then
		renderBondsPopup()
	end
end

setOpen = function(open: boolean)
	if open == isOpen then
		return
	end
	isOpen = open
	if open then
		updateScale()
		view = "lineup"
		send(Actions.Sync)
		render()
	else
		bondsOverlay.Visible = false
	end
end

local camera = Workspace.CurrentCamera
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

local function onSync(nextSnapshot: Snapshot, notice: Notice?)
	snapshot = nextSnapshot
	if selectedHeroId and view == "detail" and not HeroRoster.getHero(selectedHeroId) then
		view = "lineup"
	end
	render()
	if notice and isOpen then
		showNotice(notice)
	end
end

GearPanel.onChanged(function()
	if isOpen and view == "detail" and detailTab == "Gear" then
		render()
	end
end)

player:GetAttributeChangedSignal(HeroLineupRemotes.Attributes.CP):Connect(function()
	if isOpen and view == "lineup" then
		cpValue.Text = `CP {formatNumber(player:GetAttribute(HeroLineupRemotes.Attributes.CP) or 0)}`
	end
end)

task.spawn(function()
	local folder = ReplicatedStorage:WaitForChild(StoryEconomyNet.FOLDER_NAME, 30)
	if not folder then
		return
	end
	local economySync = folder:WaitForChild(StoryEconomyNet.StoryEconomySync, 10) :: RemoteEvent?
	if not economySync then
		return
	end
	economySync.OnClientEvent:Connect(function(economy: StoryEconomyNet.Snapshot)
		storyCoins = economy.coins
		if isOpen then
			walletLabel.Text = `Coins {formatNumber(totalGold())}   ·   Jade Gems {formatNumber(
				if snapshot then snapshot.reserveGems else 0
			)}`
		end
	end)
	task.wait(2)
	economySync:FireServer()
end)

PanelRouter.register(PANEL_NAME, {
	roots = { backdrop, panel },
	close = { closeButton, backdrop },
	onOpen = function()
		setOpen(true)
	end,
	onClose = function()
		setOpen(false)
	end,
})

task.spawn(function()
	local syncRemote = HeroLineupRemotes.getRemote(HeroLineupRemotes.SYNC)
	syncRemote.OnClientEvent:Connect(onSync)
	actionRemote = HeroLineupRemotes.getRemote(HeroLineupRemotes.ACTION)
	send(Actions.Sync)
end)
