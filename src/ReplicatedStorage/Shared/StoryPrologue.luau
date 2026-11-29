--!strict

export type Speaker = {
	id: string,
	name: string,
	title: string?,
	faction: string?,
	rarity: string?,
	emblem: string,
	accentColor: Color3,
}

export type Beat = {
	speakerId: string,
	text: string,
}

local Characters = require(script.Parent.Characters)

local StoryPrologue = {
	CHAPTER_GLYPH = "序",
	CHAPTER_TITLE = "Prologue",
	CHAPTER_SUBTITLE = "The Siege of Jade Lotus Peak",
	TUTORIAL_ACTION_TEXT = "Channel the Array  ·  Free 10x Summon",
}

local NARRATOR: Speaker = {
	id = "narrator",
	name = "Jade Lotus Peak",
	emblem = "戰",
	accentColor = Color3.fromRGB(150, 70, 60),
}

StoryPrologue.Prologue = {
	{
		speakerId = "narrator",
		text = "The Blood Moon has hung over Jade Lotus Peak for three nights. Below, the Alliance's fires stretch to the edge of the valley.",
	},
	{
		speakerId = "elder_shen",
		text = "You are awake, Your Highness. Good. The outer wall fell at dusk, and your father's banners fell with it. "
			.. "We do not have long.",
	},
	{
		speakerId = "lin_mei",
		text = "Three hundred blades of the Azure Cloud Guard still hold the eastern stair. "
			.. "Give the word and we hold until the last of us. I would rather we did not have to.",
	},
	{
		speakerId = "general_wei",
		text = "I carried the Emperor's spear for thirty years before the court cast us out. "
			.. "Exiled or not, the dragon's blood is in you. The Vanguard will follow.",
	},
	{
		speakerId = "elder_shen",
		text = "But steel will not break this siege. Your meridians are still sealed. "
			.. "We must gather every ally and manual the sect has left.",
	},
} :: { Beat }

StoryPrologue.TutorialPrompt = {
	speakerId = "elder_shen",
	text = "Our ancestral summoning array still holds a single charge. Channel it, Highness, and call whoever will answer.",
} :: Beat

StoryPrologue.PostSummon = {
	{
		speakerId = "general_wei",
		text = "The array has answered. My spear is yours, Highness, until the Blood Moon sets.",
	},
	{
		speakerId = "lin_mei",
		text = "The Azure Cloud Guard swears the same. Where you walk, our blades go before you.",
	},
	{
		speakerId = "elder_shen",
		text = "Then we begin. Cultivate your Qi and break through your realms. "
			.. "When your foundation holds, we march. Act I awaits.",
	},
} :: { Beat }

function StoryPrologue.getSpeaker(speakerId: string): Speaker
	local character = Characters.get(speakerId)
	if character then
		return {
			id = character.id,
			name = character.name,
			title = character.title,
			faction = character.faction,
			rarity = character.rarity,
			emblem = character.emblem,
			accentColor = character.accentColor,
		}
	end
	return NARRATOR
end

return StoryPrologue
