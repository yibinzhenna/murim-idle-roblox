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
	CHAPTER_SUBTITLE = "The Boy Who Sweeps Like a King",
	TUTORIAL_ACTION_TEXT = "Channel the Array  ·  Free 10x Summon",
}

local NARRATOR: Speaker = {
	id = "narrator",
	name = "Jade Lotus Peak",
	emblem = "龍",
	accentColor = Color3.fromRGB(150, 70, 60),
}

-- Plays straight after the PrologueCinematic: sixteen years on, Elder Shen finds the reborn prince.
StoryPrologue.Prologue = {
	{
		speakerId = "narrator",
		text = "Jade Lotus Peak: a sect so minor the tax collectors forget it. You are its lowest servant. "
			.. "No family name, no Qi, one bad leg, and dreams of a palace you have never seen.",
	},
	{
		speakerId = "elder_shen",
		text = "Boy. You hold that broom the way a general holds a map. "
			.. "Do not look so startled. I am old, not blind.",
	},
	{
		speakerId = "elder_shen",
		text = "Your meridians are not crippled. They are sealed, and by a finer hand than any on this mountain. "
			.. "Someone went to great trouble to hide you.",
	},
	{
		speakerId = "narrator",
		text = 'A woman\'s voice, from a life ago: "Behind me, Tianyu." You do not know the name. '
			.. "Your hands remember it anyway.",
	},
	{
		speakerId = "elder_shen",
		text = "Whoever you were, the courtyard still needs sweeping. But a dragon should not sweep alone. "
			.. "Come. The old array owes this sect one favour.",
	},
} :: { Beat }

StoryPrologue.TutorialPrompt = {
	speakerId = "elder_shen",
	text = "Our ancestral summoning array still holds a single charge. Channel it, child, and see who answers a servant's call.",
} :: Beat

StoryPrologue.PostSummon = {
	{
		speakerId = "general_wei",
		text = "The array called and an old spear answered. I buried a prince with eyes like yours. "
			.. "I will not ask. Not yet. My spear is yours.",
	},
	{
		speakerId = "lin_mei",
		text = "My sister Mei Lan died guarding someone. I mean to learn if he was worth it. "
			.. "Until then, my blade walks ahead of you.",
	},
	{
		speakerId = "elder_shen",
		text = "Loyalty before the crown is even found. Remember how that feels. "
			.. "The summoning horn by the courtyard holds Recruitment Edicts. "
			.. "Make your first call there a tenfold one, and ten different heroes will answer. "
			.. "Now cultivate your Qi and break through. Act I awaits.",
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
