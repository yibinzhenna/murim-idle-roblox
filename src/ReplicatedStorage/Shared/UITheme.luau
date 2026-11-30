--!strict

-- One Murim scroll language for every client UI: rice-paper parchment panels framed in redwood lacquer,
-- antique bronze/gold trim, cinnabar seal accents, sumi ink text and a muted imperial jade.
local rgb = Color3.fromRGB

local UITheme = {
	Colors = {
		-- Rice-paper parchment surfaces.
		Parchment = rgb(239, 227, 200), -- #EFE3C8
		ParchmentDeep = rgb(228, 212, 176), -- #E4D4B0
		ParchmentShade = rgb(210, 192, 152),
		ParchmentDim = rgb(170, 150, 118),

		-- Redwood / rosewood lacquer frames.
		Lacquer = rgb(42, 20, 18), -- #2A1412
		LacquerLight = rgb(62, 27, 22), -- #3E1B16
		LacquerHover = rgb(84, 38, 30),

		-- Antique bronze and gold trim.
		GoldMuted = rgb(184, 146, 74), -- #B8924A
		Gold = rgb(212, 175, 90), -- #D4AF5A
		GoldPale = rgb(236, 214, 160),

		-- Cinnabar wax-seal crimson.
		Cinnabar = rgb(158, 47, 38), -- #9E2F26
		CinnabarBright = rgb(182, 59, 48), -- #B63B30

		-- Sumi ink text on parchment, paper-white text on lacquer.
		Ink = rgb(38, 24, 18), -- #261812
		InkLight = rgb(62, 27, 22),
		InkSoft = rgb(104, 78, 58),
		Text = rgb(245, 234, 212), -- #F5EAD4
		TextDim = rgb(200, 182, 150),

		-- Muted imperial jade (celadon), never neon.
		Jade = rgb(75, 122, 99), -- #4B7A63
		JadeDark = rgb(52, 90, 72),
		JadePale = rgb(150, 182, 160),

		-- Temple courtyard stone for the arena floor.
		StoneLight = rgb(196, 180, 150),
		StoneDark = rgb(180, 164, 134),
		StoneGrout = rgb(150, 132, 104),
	},

	Fonts = {
		Title = Enum.Font.Antique, -- headers, seals, banners
		Display = Enum.Font.Fondamento, -- large calligraphic titles
		Button = Enum.Font.Antique, -- buttons and close "X"
		Body = Enum.Font.Merriweather, -- dialogue, descriptions
		Serif = Enum.Font.Garamond, -- literary prose and quotes
		Numbers = Enum.Font.Merriweather, -- stats, badges, counters
	},

	-- Plain ASCII so no modal ever shows a missing-glyph box.
	Glyphs = {
		Close = "X",
	},

	-- Single-glyph seals for each rarity tier, stamped on summon reveals and manual cards.
	RarityMarks = {
		common = "凡",
		rare = "珍",
		epic = "玄",
		legendary = "皇",
		heavenly = "天",
	} :: { [string]: string },

	Sizes = {
		TitleText = 24,
		BodyText = 16,
		SmallText = 14,
		Padding = 12,
		CornerRadius = 6,
		CornerRadiusSmall = 4,
	},
}

return UITheme
