--!strict

export type Character = {
	id: string,
	name: string,
	title: string,
	faction: string,
	rarity: string,
	emblem: string,
	accentColor: Color3,
	qiBonus: number,
	lore: string,
}

local Characters = {}

Characters.List = {
	{
		id = "elder_shen",
		name = "Elder Shen",
		title = "Strategist",
		faction = "Jade Lotus Sect",
		rarity = "rare",
		emblem = "蓮",
		accentColor = Color3.fromRGB(104, 168, 138),
		qiBonus = 0.05,
		lore = "Keeper of the Jade Lotus archives. He has read every war that came before this one.",
	},
	{
		id = "lin_mei",
		name = "Lin Mei",
		title = "Swift Blade",
		faction = "Azure Cloud Guard",
		rarity = "epic",
		emblem = "雲",
		accentColor = Color3.fromRGB(122, 156, 196),
		qiBonus = 0.08,
		lore = "Captain of the Azure Cloud Guard. Her blade is drawn and sheathed before the leaves stop falling.",
	},
	{
		id = "general_wei",
		name = "General Wei",
		title = "Iron Spear",
		faction = "Fallen Imperial Vanguard",
		rarity = "legendary",
		emblem = "槍",
		accentColor = Color3.fromRGB(196, 162, 92),
		qiBonus = 0.12,
		lore = "Thirty years the Emperor's spear, then cast out with his prince. He kept the oath anyway.",
	},
} :: { Character }

Characters.STORY_COMPANION_IDS = { "elder_shen", "lin_mei", "general_wei" }

function Characters.get(characterId: string): Character?
	for _, character in Characters.List do
		if character.id == characterId then
			return character
		end
	end
	return nil
end

function Characters.calculateQiBonus(ownedCharacters: { [string]: number }): number
	local bonus = 1.0
	for characterId, count in ownedCharacters do
		local character = Characters.get(characterId)
		if character and count > 0 then
			bonus += character.qiBonus
		end
	end
	return bonus
end

function Characters.countOwned(ownedCharacters: { [string]: number }): number
	local total = 0
	for characterId, count in ownedCharacters do
		if Characters.get(characterId) and count > 0 then
			total += 1
		end
	end
	return total
end

return Characters
