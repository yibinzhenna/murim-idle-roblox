--!strict

-- Storyline Act III "Tang Clan Citadel": stages 16-20 (one episode), unlocked once Act II is cleared.
-- Pure data registered by StorylineConfig (appended to Acts / Episodes / stage specs); StorylineService grants
-- the first-clear rewards server-side (Coins/Gems via StoryEconomyBridge, Spirit Iron via GearService,
-- Edicts via SummoningBridge, Tang Lian shards via HeroLineupBridge).
-- Shapes mirror StorylineConfig's Act / Episode / StageSpec; this module cannot require StorylineConfig.

local BattleConfig = require(script.Parent.Parent.BattleConfig)

type Side = "ally" | "enemy" | "narrator"

export type Line = {
	speaker: string,
	sprite: string?,
	portrait: string?,
	faction: string?,
	side: Side,
	text: string,
}

export type Boss = {
	id: string,
	name: string,
	title: string,
	sprite: string,
	portrait: string?,
	hanzi: string?,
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
	coins: number?,
	gems: number?,
	spiritIron: number?,
}

export type StageSpec = {
	boss: Boss,
	name: string,
	minions: { string },
	intro: { string },
	reply: Line,
	scene: { Line }?,
	victory: Line,
	outro: { Line }?,
	defeat: string,
	rewards: Rewards,
	spiritIron: boolean?,
}

export type Episode = {
	id: string,
	actNumber: number,
	number: number,
	label: string?,
	title: string,
	synopsis: string,
	firstStage: number,
	lastStage: number,
	opening: { Line },
}

local StorylineActIII = {}

StorylineActIII.act = {
	number = 3,
	numeral = "III",
	title = "Tang Clan Citadel",
	glyph = "唐門",
	firstStage = 16,
	lastStage = 20,
}

local function lin(text: string): Line
	return { speaker = "Lin Mei", sprite = "lin_mei", side = "ally", text = text }
end
local function wei(text: string): Line
	return { speaker = "General Wei", sprite = "general_wei", side = "ally", text = text }
end
local function shen(text: string): Line
	return { speaker = "Elder Shen", sprite = "elder_shen", side = "ally", text = text }
end
local function citadel(text: string): Line
	return { speaker = "Tang Clan Citadel", side = "narrator", text = text }
end

StorylineActIII.episodes = {
	{
		id = "tcc_ep1",
		actNumber = 3,
		number = 1,
		title = "The Tang Clan Citadel",
		synopsis = "Whoever sold the mist to the Blood Sect sits behind the Tang walls.",
		firstStage = 16,
		lastStage = 20,
		opening = {
			citadel(
				"West of the valley, lacquered gates rise from the cliffs. Every hinge is oiled. Every eave is watched."
			),
			lin("Tang Hui said the clan sells to anyone. Someone inside chose the buyer."),
			shen("Then we ask politely at the gate. Once."),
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
	spd: number,
	portrait: string,
	hanzi: string
): Boss
	return {
		id = id,
		name = name,
		title = title,
		sprite = sprite,
		portrait = portrait,
		hanzi = hanzi,
		faction = faction,
		weapon = weapon,
		skill = skill,
		hp = hp,
		atk = atk,
		def = def,
		spd = spd,
	}
end

-- Base enemy stats; StorylineConfig scales them by global stage index.
StorylineActIII.specs = {
	{
		name = "Lacquer Gate",
		boss = boss(
			"gate_warden_tang_su",
			"Tang Su",
			"Lacquer Gate Warden",
			"gate_warden_tang_su",
			"violet",
			"fan",
			"Folded Needle Screen",
			2500,
			82,
			22,
			118,
			"gate_warden_tang_su",
			"鐵扇"
		),
		minions = { "poison_disciple", "poison_disciple", "rogue_cultivator", "shadow_assassin" },
		intro = { "The Tang Clan receives no guests today.", "Leave your names. We will send them to your families." },
		reply = shen("We came to ask one question. Who bought the mist?"),
		victory = shen("The gate is open. Mind the needles in the hinges."),
		defeat = "Your names are noted.",
		rewards = { edicts = 2, coins = 2200, gems = 80 },
		spiritIron = true,
	},
	{
		name = "Hall of Hidden Needles",
		boss = boss(
			"needle_master_tang_ji",
			"Tang Ji",
			"Master of Hidden Needles",
			"needle_master_tang_ji",
			"ink",
			"fists",
			"Rain of Silent Needles",
			2300,
			88,
			18,
			128,
			"needle_master_tang_ji",
			"暗器"
		),
		minions = { "shadow_assassin", "poison_disciple", "shadow_assassin", "rogue_cultivator" },
		intro = { "Every pillar here hides a mechanism.", "You will not see the one that finds you." },
		reply = lin("Then I will listen for it."),
		victory = lin("Springs and wire. Clever, and now quiet."),
		defeat = "You never saw it.",
		rewards = { edicts = 2, coins = 2500, gems = 90 },
		spiritIron = true,
	},
	{
		name = "Lotus Pond Pavilion",
		boss = boss(
			"lotus_alchemist_tang_wan",
			"Tang Wan",
			"Lotus Pond Alchemist",
			"lotus_alchemist_tang_wan",
			"violet",
			"fan",
			"Withering Lotus",
			2600,
			84,
			24,
			114,
			"lotus_alchemist_tang_wan",
			"毒蓮"
		),
		minions = { "poison_disciple", "poison_disciple", "blood_acolyte", "rogue_cultivator" },
		intro = { "The lotus is beautiful because the water beneath it is poison." },
		reply = shen("Breathe slowly. Fight from the dantian, as in the valley."),
		victory = shen("Her pond is still. The lotus will bloom clean next spring."),
		defeat = "Rest among the lilies.",
		rewards = { edicts = 2, coins = 2800, gems = 100 },
		spiritIron = true,
	},
	{
		name = "Blood Sect Envoy",
		boss = boss(
			"envoy_xue_ling",
			"Envoy Xue Ling",
			"Blood Sect Purchaser",
			"envoy_xue_ling",
			"blood",
			"spear",
			"Crimson Bargain",
			2900,
			86,
			28,
			100,
			"envoy_xue_ling",
			"血使"
		),
		minions = { "blood_acolyte", "blood_acolyte", "shadow_assassin", "poison_disciple" },
		intro = { "The mist was paid for in full.", "The Tang keep their bargains. So do we." },
		reply = wei("Then your bargain ends here. Formation, hold."),
		victory = wei("The buyer is broken. The seller is next."),
		defeat = "Paid in full.",
		rewards = { edicts = 3, coins = 3200, gems = 120 },
		spiritIron = true,
	},
	{
		name = "The Venom Matriarch",
		boss = boss(
			"matriarch_tang_ruo",
			"Tang Ruo",
			"Venom Matriarch of the Tang",
			"matriarch_tang_ruo",
			"violet",
			"fan",
			"Thousand Lotus Requiem",
			3400,
			92,
			30,
			116,
			"matriarch_tang_ruo",
			"唐門毒母"
		),
		minions = { "poison_disciple", "shadow_assassin", "blood_acolyte", "poison_disciple" },
		intro = {
			"The clan was starving under my brother's rules. I fed it.",
			"Blood Sect silver keeps these lanterns lit.",
		},
		reply = lin("Lanterns lit by poison. Put them out."),
		victory = lin("The Tang gates are ours to open now. Tang Lian will speak for her clan."),
		defeat = "The Tang always collect.",
		rewards = { edicts = 5, coins = 4000, gems = 200, shards = { heroId = "tang_lian", amount = 15 } },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActIII.specs == StorylineActIII.act.lastStage - StorylineActIII.act.firstStage + 1,
	"StorylineActIII: stage specs must cover the act's stage range"
)

return StorylineActIII
