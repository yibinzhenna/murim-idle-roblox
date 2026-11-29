--!strict

local UITheme = {
	Colors = {
		Ink = Color3.fromRGB(20, 20, 25),
		InkLight = Color3.fromRGB(35, 35, 45),
		Jade = Color3.fromRGB(85, 180, 140),
		JadeDark = Color3.fromRGB(50, 120, 90),
		Gold = Color3.fromRGB(220, 180, 70),
		Text = Color3.fromRGB(240, 240, 245),
		TextDim = Color3.fromRGB(180, 180, 190),
		Lacquer = Color3.fromRGB(24, 19, 17),
		LacquerLight = Color3.fromRGB(38, 30, 26),
		Parchment = Color3.fromRGB(228, 216, 190),
		ParchmentDim = Color3.fromRGB(168, 156, 134),
		GoldMuted = Color3.fromRGB(184, 154, 92),
		Cinnabar = Color3.fromRGB(150, 58, 48),
	},

	Fonts = {
		Title = Enum.Font.GothamBold,
		Body = Enum.Font.Gotham,
		Mono = Enum.Font.RobotoMono,
		Serif = Enum.Font.Garamond,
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
		CornerRadius = 8,
	},
}

return UITheme
