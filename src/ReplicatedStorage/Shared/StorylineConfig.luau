--!strict

-- Storyline Act I "Mountain Gate": 10 boss stages across 2 episodes, with VS intro dialogue.
-- Pure data + helpers shared by StorylineService (authoritative) and StorylineUI (display only).
-- Saved as the optional profile key `storyline` (see `sanitize`).

local BattleConfig = require(script.Parent.Parent.BattleConfig)

export type Side = "ally" | "enemy" | "narrator"

export type Line = {
	speaker: string,
	-- HeroSpriteAssets id or alias; when nil the speaker name / faction fallback is used.
	sprite: string?,
	faction: string?,
	side: Side,
	text: string,
}

export type Boss = {
	id: string,
	name: string,
	title: string,
	sprite: string,
	faction: string,
	weapon: BattleConfig.Weapon,
	skill: string,
	hp: number,
	atk: number,
	def: number,
	spd: number,
}

export type Rewards = {
	edicts: number,
	shards: { heroId: string, amount: number }?,
}

export type Stage = {
	index: number,
	episodeId: string,
	name: string,
	boss: Boss,
	minions: { string },
	scale: number,
	intro: { Line },
	victory: Line,
	defeat: Line,
	rewards: Rewards,
}

export type Episode = {
	id: string,
	number: number,
	title: string,
	synopsis: string,
	firstStage: number,
	lastStage: number,
	opening: { Line },
}

export type Progress = {
	highestStage: number,
	seenEpisodes: { [string]: boolean },
}

local StorylineConfig = {
	ACT_NUMBER = 1,
	ACT_TITLE = "Mountain Gate",
	ACT_GLYPH = "山門",
}

-- Ally speakers reuse the uploaded starter sprites.
local function lin(text: string): Line
	return { speaker = "Lin Mei", sprite = "lin_mei", side = "ally", text = text }
end
local function wei(text: string): Line
	return { speaker = "General Wei", sprite = "general_wei", side = "ally", text = text }
end
local function shen(text: string): Line
	return { speaker = "Elder Shen", sprite = "elder_shen", side = "ally", text = text }
end
local function narrate(text: string): Line
	return { speaker = "Mountain Gate", side = "narrator", text = text }
end

local function bossLine(boss: Boss, text: string): Line
	return { speaker = boss.name, sprite = boss.sprite, faction = boss.faction, side = "enemy", text = text }
end

StorylineConfig.Episodes = {
	{
		id = "mg_ep1",
		number = 1,
		title = "The Shuttered Gate",
		synopsis = "Bandits and turncoats hold the mountain road below the sect.",
		firstStage = 1,
		lastStage = 5,
		opening = {
			narrate(
				"Mist sits low on the mountain road. Somewhere above it, the old sect gate has been barred for a season."
			),
			shen("The road was never this quiet. Someone has paid the bandits to keep pilgrims away."),
			lin("Then we walk up it and ask them who."),
		},
	},
	{
		id = "mg_ep2",
		number = 2,
		title = "A Thousand Steps",
		synopsis = "Past the gate, the Blood Sect waits on the stair to the summit.",
		firstStage = 6,
		lastStage = 10,
		opening = {
			narrate(
				"Beyond the gate, a thousand stone steps climb toward the summit hall. Red banners hang where jade ones should."
			),
			wei("Blood Sect colours. I have seen them on a battlefield before. Stay in formation."),
			shen("Breathe with the mountain. Every step we take is one they did not expect."),
		},
	},
} :: { Episode }

local function boss(
	id: string,
	name: string,
	title: string,
	sprite: string,
	faction: string,
	weapon: BattleConfig.Weapon,
	skill: string,
	hp: number,
	atk: number,
	def: number,
	spd: number
): Boss
	return {
		id = id,
		name = name,
		title = title,
		sprite = sprite,
		faction = faction,
		weapon = weapon,
		skill = skill,
		hp = hp,
		atk = atk,
		def = def,
		spd = spd,
	}
end

type StageSpec = {
	boss: Boss,
	name: string,
	minions: { string },
	intro: { string },
	reply: Line,
	victory: Line,
	defeat: string,
	rewards: Rewards,
}

-- Enemy stats are base values; `scale` grows them stage by stage.
local SPECS: { StageSpec } = {
	{
		name = "Foot of the Mountain",
		boss = boss(
			"scout_hu",
			"Scout Hu",
			"Bandit Lookout",
			"general_wei",
			"bandit",
			"saber",
			"Ambush Cry",
			900,
			40,
			10,
			92
		),
		minions = { "mountain_bandit" },
		intro = { "Turn around. The mountain is closed to pilgrims." },
		reply = lin("We are not pilgrims."),
		victory = lin("One lookout down. Someone will hear him fall."),
		defeat = "Told you. Closed.",
		rewards = { edicts = 2 },
	},
	{
		name = "Pine Root Trail",
		boss = boss(
			"twin_saber_lu",
			"Twin Saber Lu",
			"Road Captain",
			"general_wei",
			"bandit",
			"saber",
			"Crossing Cuts",
			1050,
			44,
			12,
			98
		),
		minions = { "mountain_bandit", "rogue_cultivator" },
		intro = { "Hu was a fool. I am paid better than he was.", "Paid by whom is none of your business." },
		reply = wei("Then we will make it ours."),
		victory = wei("He talks less now. Keep climbing."),
		defeat = "Business is good today.",
		rewards = { edicts = 2 },
	},
	{
		name = "Broken Shrine",
		boss = boss(
			"hermit_gu",
			"Hermit Gu",
			"Ink Robe Recluse",
			"tang_yu",
			"ink",
			"sword",
			"Spilled Ink Slash",
			1150,
			50,
			12,
			108
		),
		minions = { "rogue_cultivator", "rogue_cultivator" },
		intro = { "This shrine was abandoned. Like the sect that built it." },
		reply = shen("Abandoned is not the same as forgotten."),
		victory = shen("Light the incense. The shrine has its keepers again."),
		defeat = "Forgotten, then.",
		rewards = { edicts = 2 },
	},
	{
		name = "Mist Bridge",
		boss = boss(
			"widow_pan",
			"Widow Pan",
			"Mist Poisoner",
			"tang_yu",
			"violet",
			"fan",
			"Veil of Mist",
			1100,
			56,
			10,
			116
		),
		minions = { "poison_disciple", "poison_disciple" },
		intro = { "Breathe deeply, little sparrows. The mist is my gift." },
		reply = lin("Hold your breath. Cross on my signal."),
		victory = lin("The mist is thinning. The gate is close."),
		defeat = "Sleep. The bridge is long.",
		rewards = { edicts = 2 },
	},
	{
		name = "The Shuttered Gate",
		boss = boss(
			"gatekeeper_bao",
			"Gatekeeper Bao",
			"Warden of the Barred Gate",
			"general_wei",
			"gold",
			"guandao",
			"Iron Bar Sweep",
			1500,
			58,
			20,
			86
		),
		minions = { "mountain_bandit", "blood_acolyte", "rogue_cultivator" },
		intro = {
			"Twenty years I kept this gate for the sect. Now I keep it for whoever pays.",
			"The Blood Sect pays in gold. What do you pay in?",
		},
		reply = wei("Steel, old man. Open the gate."),
		victory = shen("The bar is lifted. The gate remembers us."),
		defeat = "The gate stays shut.",
		rewards = { edicts = 5, shards = { heroId = "lin_mei", amount = 10 } },
	},
	{
		name = "First Hundred Steps",
		boss = boss(
			"acolyte_chen",
			"Acolyte Chen",
			"Blood Sect Herald",
			"sovereign_xuan",
			"blood",
			"spear",
			"Crimson Oath",
			1550,
			60,
			18,
			94
		),
		minions = { "blood_acolyte", "blood_acolyte" },
		intro = { "The gate opened? Then the Herald greets you. With a spear." },
		reply = wei("Front line, hold. Let him come to us."),
		victory = wei("A hundred steps. Nine hundred to go."),
		defeat = "The stair drinks deep.",
		rewards = { edicts = 3 },
	},
	{
		name = "Lantern Terrace",
		boss = boss(
			"shadow_ruo",
			"Shadow Blade Ruo",
			"Lantern Assassin",
			"tang_yu",
			"ink",
			"saber",
			"Snuffed Lantern",
			1500,
			68,
			14,
			124
		),
		minions = { "shadow_assassin", "shadow_assassin" },
		intro = { "Every lantern I put out is one more step you climb blind." },
		reply = lin("Then I will fight by the light of your blade."),
		victory = lin("Relight the lanterns. Let the summit see us coming."),
		defeat = "Dark again.",
		rewards = { edicts = 3 },
	},
	{
		name = "Hall of Fallen Banners",
		boss = boss(
			"abbot_kun",
			"Iron Abbot Kun",
			"Keeper of Fallen Banners",
			"general_wei",
			"gold",
			"staff",
			"Banner Toll",
			1800,
			62,
			24,
			84
		),
		minions = { "blood_acolyte", "rogue_cultivator", "mountain_bandit" },
		intro = { "These banners belonged to your sect. I took them down myself." },
		reply = shen("And we will raise every one of them again."),
		victory = shen("Fold them gently. We carry them to the summit."),
		defeat = "Another banner for the pile.",
		rewards = { edicts = 3 },
	},
	{
		name = "Bell Tower Ridge",
		boss = boss(
			"crimson_fan_yan",
			"Crimson Fan Yan",
			"Bell Tower Sentinel",
			"tang_yu",
			"violet",
			"fan",
			"Tolling Petals",
			1700,
			72,
			16,
			118
		),
		minions = { "poison_disciple", "shadow_assassin", "blood_acolyte" },
		intro = { "When the bell rings, the Sovereign knows you have come.", "Shall I ring it for you?" },
		reply = lin("Ring it. We want him to know."),
		victory = lin("The bell is ringing. He knows."),
		defeat = "The bell rings for you instead.",
		rewards = { edicts = 3 },
	},
	{
		name = "The Mountain Gate",
		boss = boss(
			"xue_mo",
			"Blood Demon Xue Mo",
			"Sovereign of the Blood Sect",
			"xue_mo",
			"blood",
			"guandao",
			"Blood Moon Reaping",
			2300,
			76,
			24,
			100
		),
		minions = { "blood_acolyte", "shadow_assassin", "poison_disciple", "blood_acolyte" },
		intro = {
			"So the old sect still has children. I had hoped the mist would keep you.",
			"This mountain is mine now. Its gate, its steps, its silence.",
		},
		reply = wei("Then we have come to return all three."),
		victory = shen("The summit is ours again. The gate stands open, as it should."),
		defeat = "The mountain does not remember you.",
		rewards = { edicts = 8, shards = { heroId = "general_wei", amount = 10 } },
	},
}

local episodeByStage: { [number]: Episode } = {}
local episodeById: { [string]: Episode } = {}
for _, episode in StorylineConfig.Episodes do
	episodeById[episode.id] = episode
	for index = episode.firstStage, episode.lastStage do
		episodeByStage[index] = episode
	end
end

local STAGE_GROWTH = 1.18

local stages: { Stage } = {}
for index, spec in SPECS do
	local intro = {}
	for _, text in spec.intro do
		table.insert(intro, bossLine(spec.boss, text))
	end
	table.insert(intro, spec.reply)
	table.insert(stages, {
		index = index,
		episodeId = episodeByStage[index].id,
		name = spec.name,
		boss = spec.boss,
		minions = spec.minions,
		scale = STAGE_GROWTH ^ (index - 1),
		intro = intro,
		victory = spec.victory,
		defeat = bossLine(spec.boss, spec.defeat),
		rewards = spec.rewards,
	})
end
StorylineConfig.Stages = stages
StorylineConfig.STAGE_COUNT = #stages

function StorylineConfig.getStage(index: number): Stage?
	return stages[index]
end

function StorylineConfig.getEpisode(episodeId: string): Episode?
	return episodeById[episodeId]
end

function StorylineConfig.getEpisodeForStage(index: number): Episode?
	return episodeByStage[index]
end

function StorylineConfig.isStageUnlocked(progress: Progress, index: number): boolean
	return index >= 1 and index <= StorylineConfig.STAGE_COUNT and index <= progress.highestStage + 1
end

-- Scaled enemy squad in formation order; the boss is always slot 1.
function StorylineConfig.buildEnemyTemplates(index: number): { BattleConfig.UnitTemplate }
	local stage = stages[index]
	local function scaled(template: BattleConfig.UnitTemplate): BattleConfig.UnitTemplate
		return {
			id = template.id,
			name = template.name,
			faction = template.faction,
			weapon = template.weapon,
			role = template.role,
			hp = math.floor(template.hp * stage.scale),
			atk = math.floor(template.atk * stage.scale),
			def = math.floor(template.def * stage.scale),
			spd = template.spd,
		}
	end
	local b = stage.boss
	local templates = {
		scaled({
			id = b.id,
			name = b.name,
			faction = b.faction,
			weapon = b.weapon,
			role = "boss",
			hp = b.hp,
			atk = b.atk,
			def = b.def,
			spd = b.spd,
		}),
	}
	for _, mobId in stage.minions do
		table.insert(templates, scaled(BattleConfig.Mobs[mobId]))
	end
	return templates
end

function StorylineConfig.recommendedPower(index: number): number
	local total = 0
	for _, template in StorylineConfig.buildEnemyTemplates(index) do
		total += BattleConfig.unitPower(template)
	end
	return total
end

function StorylineConfig.createDefault(): Progress
	return { highestStage = 0, seenEpisodes = {} }
end

function StorylineConfig.sanitize(raw: unknown): Progress
	local progress = StorylineConfig.createDefault()
	if typeof(raw) ~= "table" then
		return progress
	end
	local data = raw :: any
	local highest = data.highestStage
	if typeof(highest) == "number" and highest == highest then
		progress.highestStage = math.clamp(math.floor(highest), 0, StorylineConfig.STAGE_COUNT)
	end
	if typeof(data.seenEpisodes) == "table" then
		for episodeId, seen in data.seenEpisodes do
			if typeof(episodeId) == "string" and seen == true and episodeById[episodeId] then
				progress.seenEpisodes[episodeId] = true
			end
		end
	end
	return progress
end

return StorylineConfig
