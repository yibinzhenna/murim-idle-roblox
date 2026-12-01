--!strict

-- Code-authored pixel-art sprites for story bosses that have no uploaded image yet (Act I "Hidden Dragon").
-- Each sprite is a 40x48 grid drawn facing right, like the uploaded hero sprites: one character per pixel,
-- "." is transparent and every other character is a key into that sprite's palette. `render` draws the grid
-- with plain Frames (runs of one colour are merged), so no asset id or EditableImage is needed.
-- An uploaded sprite can replace one later by registering the boss id in HeroSpriteAssets and dropping its
-- `portrait` key in the story data.

local BossSprites = {}

export type Sprite = {
	-- Faint glow drawn behind the figure.
	aura: Color3?,
	palette: { [string]: Color3 },
	rows: { string },
}

export type RenderOptions = {
	-- Mirror the sprite so it faces left.
	flipX: boolean?,
	zIndex: number?,
}

BossSprites.WIDTH = 40
BossSprites.HEIGHT = 48

BossSprites.Sprites = {
	steward_gou = {
		palette = {
			G = Color3.fromRGB(176, 132, 40),
			M = Color3.fromRGB(160, 116, 34),
			N = Color3.fromRGB(92, 60, 80),
			W = Color3.fromRGB(206, 192, 162),
			c = Color3.fromRGB(166, 52, 40),
			d = Color3.fromRGB(196, 146, 108),
			g = Color3.fromRGB(244, 214, 120),
			h = Color3.fromRGB(36, 28, 30),
			k = Color3.fromRGB(26, 18, 16),
			m = Color3.fromRGB(206, 160, 52),
			n = Color3.fromRGB(58, 40, 52),
			o = Color3.fromRGB(110, 70, 40),
			s = Color3.fromRGB(232, 190, 150),
			w = Color3.fromRGB(244, 236, 214),
			y = Color3.fromRGB(236, 200, 96),
		},
		rows = {
			".................kkkkkkk................",
			"................knnnnnnnk...............",
			"...............kkNNnnnnnkk..............",
			"............kkknnnnncnnnnnk.............",
			"...........knnnnnnnnnnnnnnk.............",
			"...........knnngggggggggggk.....k.......",
			"............kkkksssddssddk..kkkkckkkk...",
			"..............ksssdssssssdkkccccccccckk.",
			"..............ksshsssssssshcwWWWwwWWwcck",
			".............ksssshhhsshhhskwwWWwWWwwWcc",
			".............kddssssssdsssskwwWWwWWccWWw",
			".............kddscssssdsssckkwWWwWWccWww",
			".............kddssshhhshhhk.kwwWwWwwWWww",
			".............kddsshssssscshk.kwWwWwWWwwW",
			"..............kssshsscccssk..kwWwWwWwwWW",
			"...............kdddddddddk..kwkwwwWwWWWw",
			".........kkk..kkdddddddddkk..kwwwwwWWwww",
			"......kkkmmmkkmmmgwwwwwgmmmkkkssssWwkkkk",
			".....kmmmmmmmmmmmygwwwgmmmmmmgsssskk....",
			".....kmmmmmmmmyyyygwwwgmmmmmmmsssdk.....",
			"....kmmmmmmmmyyyyyygwgmmmmmmmmmmmmk.....",
			"....kmmmmmmmmyyyyyygwgmmmmmmmmmmmmk.....",
			"...kmmmmmmmmmyyyyyyygyymmmmMmmmmmmk.....",
			"...kmmmmmmmmmyyyyyyygymmmmmMmmmmMMk.....",
			"..kmmmmmmmmmmyyyyyyygymmmmmMmMMMMMk.....",
			"..kmmmMMmmmmmmyyyyyygmmmmmmMmMMMMMk.....",
			"..kmMMMMmmmmmmmmmymmgmmmmmMMmMMMMMk.....",
			"...kMMMMggggmmmmmmmmgmmmmmMMMMMMMk......",
			"..kgggggMmmmmmmmmmgggggmmmMMMMMMMk......",
			"..ksssskccccccccccgGGGgcccccccccck......",
			"..ksssskccccccccccgGGGgcccccccccck......",
			"..kssssknnnngnnnnngGGGgnnnnnnnnnnk......",
			".kwkwkwkkkMMgmmmmmgggggmmmMMMMMkk.......",
			".kwkwkwkkooogoooommmmmmmmmMMMMMk........",
			"..kkwkk.kocWcWcWommmmmmmmmmmMMMk........",
			"....k...konnnnnnommmMmmmmmmmMMMk........",
			"........koWcWcWcommmMmmmmmmmMMMk........",
			"........konnnnnnommmMmmmmmmmMMMMk.......",
			"........kocWWccWommmMmmmmmmmMMMMk.......",
			".......kMoooooooommmMmmmmmmmmMMMk.......",
			".......kMMMMmmmmmmmmMmmmmmmmmMMMMk......",
			".......kMMMMmmmmmmmmMmmmmmmmmMMMMk......",
			".......kgggggggggggggggggggggggggk......",
			".......kGGGGGGGGGGGGGGGGGGGGGGGGGk......",
			"........kkknnnnnnnnkknnnnnnnnnkkk.......",
			"..........knnnnnnnnkknnnnnnnnnk.........",
			"...........kkkkkkkk..kkkkkkkkk..........",
			"........................................",
		},
	},
	zhao_kun = {
		palette = {
			B = Color3.fromRGB(52, 36, 28),
			I = Color3.fromRGB(96, 98, 106),
			R = Color3.fromRGB(98, 82, 68),
			b = Color3.fromRGB(74, 52, 38),
			c = Color3.fromRGB(150, 60, 44),
			d = Color3.fromRGB(170, 118, 84),
			e = Color3.fromRGB(250, 240, 220),
			h = Color3.fromRGB(40, 30, 28),
			i = Color3.fromRGB(150, 152, 158),
			k = Color3.fromRGB(26, 18, 16),
			l = Color3.fromRGB(166, 148, 124),
			r = Color3.fromRGB(134, 116, 96),
			s = Color3.fromRGB(214, 164, 120),
			w = Color3.fromRGB(226, 214, 190),
		},
		rows = {
			"..................kkkkk.................",
			".................khhhhhk................",
			".................khhhhhk................",
			"................kkkccckkk...............",
			"...............ksssssssssk..............",
			"...............kdddddddddk..............",
			"...............ksssssssssk..............",
			"...............kshssssshhk..............",
			"..............kssshhshhsssk.............",
			"..............kdsseksskessk.............",
			"..............kddssssdssskk.............",
			"..............kddssssdsskk..............",
			"..............kddkwwkwkwwk..............",
			"..............kddsddddddk...............",
			"......kkkkkkk..kkdsssssdk..kkkkkkk......",
			".....krrrrrrrk..kdddddddk.krrrrrrrk.....",
			".....krrrrrrrkkkkdddddddkkkrrrrrrrk.....",
			"....ksrrrrrrRrrrsdddddddsrrsrrrrrrrkkk..",
			"....ksrrrrrrRlllsssssssssrssrrrrrwwiiik.",
			"...kssRsrrsssllllsssdsssrrssssrrrwwiiIIk",
			"...ksssssRsssllllsssdsssrrssssRsswwiiiii",
			"...kssssssssslllldddddddrrssssssswwiiIIi",
			"...kddssssssRlllllssdssrrrssssssswwiiiii",
			"...kddssssssRrrrrrssdssrrrrsssssswwiiIIk",
			"...kddssssRRRrrrrrssdssrrrRRsddddwwiiik.",
			"...kddssssRRRrrrrrssdssrrrRRRddddwwIIIk.",
			"...kddssssRRRrrrrrrsdsrrrrRRRRRrkkkkkk..",
			"...kddssssRRRrrrrrrsssrrrrRRRRRrk.......",
			"...kddssssRRRrrrrrrrrrrrrrRRRRRrk.......",
			"...kddsssscccccccccccccccccccccrk.......",
			"...kdiiiiscccccccccccccccccccccrk.......",
			"...kwwwwwwBBBBBBBBccccBBBBBBBBBrk.......",
			"...kwwwwwwRRRrrrrrccccrrrrRRRRRk........",
			"..kiiIiIiIiRRrrrrrccccrrrrRRRRRk........",
			"...kIIIIIIRRRrrrrrrcrcrrrrRRRRRk........",
			"...kiiiiiirrBrrrrBrrrrrBrrrBrrk.........",
			"....kiiiikkbrrbbrrBkrrBBrrbbrrk.........",
			".....kkkk.kbRbbbRBBkRBBBRbbbRbk.........",
			".........kbbbbbbBBBkkBBBbbbbbbbk........",
			".........kbbbbbbBBBkkBBBbbbbbbbk........",
			".........kbbbbbbBBBkkBBBbbbbbbbk........",
			".........kbbbbbbBBBkkBBBbbbbbbbk........",
			".........kbbbbbbBBBkkBBBbbbbbbbkk.......",
			"........kwwwwwwwwwwkkBwwwwwwwwwwBk......",
			"........kBBBBBBBBBBk.kBBBBBBBBBBBk......",
			"........kBBBBBBBBBBk.kBBBBBBBBBBBk......",
			".........kkkkkkkkkk...kkkkkkkkkkk.......",
			"........................................",
		},
	},
	tie_heng = {
		palette = {
			B = Color3.fromRGB(150, 156, 168),
			I = Color3.fromRGB(86, 90, 102),
			U = Color3.fromRGB(40, 40, 50),
			b = Color3.fromRGB(210, 214, 222),
			c = Color3.fromRGB(128, 40, 36),
			d = Color3.fromRGB(160, 114, 86),
			g = Color3.fromRGB(170, 136, 62),
			h = Color3.fromRGB(30, 26, 30),
			i = Color3.fromRGB(132, 136, 146),
			j = Color3.fromRGB(176, 180, 190),
			k = Color3.fromRGB(22, 18, 20),
			o = Color3.fromRGB(96, 66, 44),
			s = Color3.fromRGB(206, 160, 122),
			u = Color3.fromRGB(58, 58, 70),
			x = Color3.fromRGB(150, 50, 46),
		},
		rows = {
			"................khhhhk..........kkbbk...",
			"..............kkkhhhhkk........kbbbbbk..",
			".............khhhhhhhhhk.......kbbbbBbk.",
			".............khhhhhhhhhk.......kBbbbBBbk",
			".............kIIIIIjIIIk......kbbbbbBBBk",
			".............khhssssssxk.....kbkbbbbBBBk",
			".............khhhhhshxhk......kkbbbbBBBk",
			".............khhsksssxsk.......kbbbbBBBk",
			"..............kdssssxssk........kbbbBBBk",
			"..............kdssssxssk........kbbbBBBk",
			"..............kdsskxkksk........kbbbBBbk",
			"........kkk...kddssssdsk...kkk..kbbbBBk.",
			"......kkiiikk.kksssssskk.kkiiikkkbbbBk..",
			".....kijjjjiikcccccccccckiijjjjiggggbk..",
			".....kiiiiiiiicccccccccciiiiiiiiggggk...",
			"....kiiiiiiiiiiijiijiijiiiiiiiiiiook....",
			".....kIIIIIIIiiiiiiiiiiiiIIIIIIIkook....",
			".....kiiiiiiiIIIIIIIIIIIIiiiiiiikook....",
			".....kuuuuiIjiijiijiijiijiiiuuuukook....",
			".....kuuuuIIiiiiiiiiiiiiiiikuuuuuook....",
			".....kuuuuIIIIIIIIIIIIIIIIIkkuuuuook....",
			".....kuuuuIIijiijiijiijiijikkuiiiiiik...",
			".....kuuuuIIiiiiiiiiiiiiiiiikuiiiiiik...",
			".....kuuuuIIIIIIIIIIIIIIIIIikkIIIIIIk...",
			"....kiiiiiIIjiijiijiijiijiiikkiissssk...",
			"....kiiiiiIIiiiiiiiiiiiiiiiik.kkssssk...",
			"....kIIIIIIIIIIIIggggIIIIIIik..kssssk...",
			"....kiiiiicccccccggggccccccck..kddddk...",
			"....kiiiiicccccccggggccccccck...kook....",
			"....kiiiiiiiiiiiiggggiiiiiiiIk..kook....",
			".....kssssIiiIiiIikIiiIiiIiiIk..kook....",
			".....kssssIIIIIIIIkIIIIIIIIIIk..kook....",
			".....kdsssIiiIiiIikIiiIiiIiiIk..kook....",
			"......kkkiIiiIiiIikIiiIiiIiiIk..kook....",
			"........kIIIIIIIIIkIIIIIIIIIIk..kook....",
			"........kiIiiIiiIikIiiIiiIiiIk..kook....",
			".......kiiIiiIiiIikIiiIiiIiiIik.kook....",
			".......kiIIIIIIIIIkIIIIIIIIIIik.kook....",
			".......kiiIiiIiiIikIiiIiiIiiIik.kook....",
			"........kkkkuuuuUUkkUUuuuukkkk..kook....",
			"...........kuuuuUUkkUUuuuuk.....kook....",
			"...........kuuuuUUkkUUuuuuk.....kook....",
			"...........kuuuuUUkkUUuuuukk....kook....",
			"..........kIuuuuUUkkUUuuuuIUk...kook....",
			"..........kUUUUUUUkkUUUUUUUUk...kggk....",
			"..........kUUUUUUUkkUUUUUUUUk...kggk....",
			"...........kkkkkkk..kkkkkkkk....kggk....",
			".................................kk.....",
		},
	},
	bai_wuchen = {
		aura = Color3.fromRGB(176, 34, 44),
		palette = {
			B = Color3.fromRGB(160, 170, 186),
			C = Color3.fromRGB(118, 20, 34),
			H = Color3.fromRGB(62, 48, 66),
			W = Color3.fromRGB(208, 200, 200),
			b = Color3.fromRGB(226, 232, 240),
			c = Color3.fromRGB(176, 34, 44),
			d = Color3.fromRGB(214, 182, 166),
			g = Color3.fromRGB(214, 176, 96),
			h = Color3.fromRGB(28, 22, 30),
			k = Color3.fromRGB(30, 16, 20),
			p = Color3.fromRGB(226, 92, 100),
			s = Color3.fromRGB(244, 224, 206),
			v = Color3.fromRGB(168, 158, 166),
			w = Color3.fromRGB(246, 242, 234),
		},
		rows = {
			".................kkcgckk................",
			"................khhhhhhhk............k..",
			"...............khhhhhhhhhk..........kbk.",
			".............kkhhhhhhhhhhhk.........kbk.",
			"............khhhhhhshhhsshhk........kbBk",
			"...........khhhhhhssscssshhk........kbBk",
			"...........khhhhhsssssssshk........kbkBk",
			"...........khhhhhskksskkchk........kbkBk",
			"..........khhhhhhssssdssshk........kbBk.",
			".........khhhhhhhdsssssssk....p....kbBk.",
			".........khhhHhhhhdssCCsk....c.....kbBk.",
			".........khhhHhhhhhdsssk...........kbBk.",
			"...c.....khHhHhhhhhdddkkkk.........kbBk.",
			"....p....khHHhwwwcsdddscwwkk.......kbBk.",
			".........khwwwwwwwcssscwwwwwkk....kbkBk.",
			".........kHwwwwwwwcssscwwwwwwwk...kbBk..",
			"........khwwwwwwwwwcscwwwwwwwwwk..kbBk..",
			"........khwwwwwwwwwcwcwwwwwwwwwk..kbBk..",
			"........khwwwwwwwwwwWwwwwwwwwwwwk.kbBk..",
			"........kwwwwwwwwwwwWwwwwwwwwwwwwkkbBk..",
			"........kwwwwwwwwwwwWwwwwwwwwwwwwkkbBk..",
			"........kwwwwwwwwwwwWwwwwwwwwwwwwwkbBk..",
			"..p....kwWWWWwwwwwwwWwwwwwwwwwwwwwbBk...",
			".......kwWWWWwwwwwwgggwwwwwwwwwwWWbBk...",
			".......kWWWWWwwwcccgggccccckwWWWWWbBk...",
			".......kWWWWWwwccccgggccccckwWWWWWbBkk..",
			"......khWWWWwwCCCCCgggCCCCCkwWWWggggggk.",
			"......kWWWWWwwwcccwgggwwwwwkkWWcssskkk..",
			"......kcccWWwkkcccwwwwwwwwk.kccksssk....",
			".....khhhhcchkCcccwwwWwwwvwk.kkkssdk....",
			".....khhhhhhhkCccwvwwWwwwvwk....kCk.....",
			".....khhhhhhhkCccwvwwWwwwwvk...kCk......",
			"....khHhkhhhhWCccwvwwWwwwwvk...kCk......",
			"....khkkkhhhkCcccwvwwwWwwwvwk.kCk.......",
			".....k.khhhhwCccwvwwwwWwwwvwkkgk........",
			".......khhhkWCccwvwwwwpwwwvwk.k.........",
			".......khhkkWCccwvwpwpcpwpwvwk.....c....",
			".......khkkWWcWwwvwcpcCcpcwvwk......p...",
			"........k.kWWWWwwvpcCcCcCcpvwk..........",
			"..........kWWWWwwvwccCCCccwwvk..........",
			"....c....kWWWWwwwvwwwCgCwwwwvwk.........",
			".........kWWWWwwwvwwwwWwwwwwvwk.........",
			"........kWWWWcwwvwwwwwwWwwwpvwk..p......",
			"........kWWWpWwwvwwwwwwWwwwwvwk.........",
			".......kWcccccccccccccccccccccck........",
			".......kCCCCCCCCCCCCCCCCCCCCCCCk........",
			"........kkkkkkkkkkkkkkkkkkkkkkk.........",
			"........................................",
		},
	},
} :: { [string]: Sprite }

type Run = { x: number, y: number, w: number, h: number, color: Color3 }

local runCache: { [string]: { Run } } = {}

-- Horizontal runs of one colour, merged downwards while the next row repeats the same run.
local function runsOf(key: string, sprite: Sprite): { Run }
	local cached = runCache[key]
	if cached then
		return cached
	end
	local runs: { Run } = {}
	local open: { [string]: Run } = {}
	for y, row in sprite.rows do
		local seen: { [string]: Run } = {}
		local x = 1
		while x <= #row do
			local char = string.sub(row, x, x)
			local stop = x
			while string.sub(row, stop + 1, stop + 1) == char do
				stop += 1
			end
			local color = sprite.palette[char]
			if color then
				local id = `{x}:{stop}:{char}`
				local run = open[id] or { x = x - 1, y = y - 1, w = stop - x + 1, h = 0, color = color }
				if run.h == 0 then
					table.insert(runs, run)
				end
				run.h += 1
				seen[id] = run
			end
			x = stop + 1
		end
		open = seen
	end
	runCache[key] = runs
	return runs
end

function BossSprites.has(key: string?): boolean
	return key ~= nil and BossSprites.Sprites[key] ~= nil
end

-- Draws the sprite standing on the bottom edge of `parent`, as large as fits. Returns nil for unknown keys.
function BossSprites.render(key: string, parent: Instance, options: RenderOptions?): Frame?
	local sprite = BossSprites.Sprites[key]
	if not sprite then
		return nil
	end
	local width, height = BossSprites.WIDTH, BossSprites.HEIGHT
	local zIndex = if options and options.zIndex then options.zIndex else 1
	local flip = options ~= nil and options.flipX == true

	local figure = Instance.new("Frame")
	figure.Name = "BossSprite"
	figure.AnchorPoint = Vector2.new(0.5, 1)
	figure.Position = UDim2.fromScale(0.5, 1)
	figure.Size = UDim2.fromScale(1, 1)
	figure.BackgroundTransparency = 1
	figure.BorderSizePixel = 0
	figure.ZIndex = zIndex
	figure:SetAttribute("SpriteKey", key)
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = width / height
	ratio.Parent = figure

	if sprite.aura then
		for ring = 1, 3 do
			local glow = Instance.new("Frame")
			glow.Name = "Aura"
			glow.AnchorPoint = Vector2.new(0.5, 0.5)
			glow.Position = UDim2.fromScale(0.5, 0.55)
			glow.Size = UDim2.fromScale(1.3 - ring * 0.22, (1.3 - ring * 0.22) * width / height)
			glow.BackgroundColor3 = sprite.aura
			glow.BackgroundTransparency = 0.9
			glow.BorderSizePixel = 0
			glow.ZIndex = zIndex
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0.5, 0)
			round.Parent = glow
			glow.Parent = figure
		end
	end

	for _, run in runsOf(key, sprite) do
		local pixel = Instance.new("Frame")
		local x = if flip then width - run.x - run.w else run.x
		pixel.Position = UDim2.fromScale(x / width, run.y / height)
		-- One extra screen pixel hides the seams that rounding leaves between neighbouring runs.
		pixel.Size = UDim2.new(run.w / width, 1, run.h / height, 1)
		pixel.BackgroundColor3 = run.color
		pixel.BorderSizePixel = 0
		pixel.ZIndex = zIndex
		pixel.Parent = figure
	end

	figure.Parent = parent
	return figure
end

return BossSprites
