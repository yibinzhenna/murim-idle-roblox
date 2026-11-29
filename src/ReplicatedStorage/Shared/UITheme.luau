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
	},

	Fonts = {
		Title = Enum.Font.GothamBold,
		Body = Enum.Font.Gotham,
		Mono = Enum.Font.RobotoMono,
	},

	Sizes = {
		TitleText = 24,
		BodyText = 16,
		SmallText = 14,
		Padding = 12,
		CornerRadius = 8,
	},
}

return UITheme
