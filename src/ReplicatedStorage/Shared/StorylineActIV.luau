--!strict

-- Storyline Act IV "Blood Lotus Rising": stages 21-25 across four episodes, unlocked once Act III is cleared.
--
-- The Tang ledgers lead to the Blood Lotus Cult's lake temple. Its red ledger shows that Regent Long Zhenhai
-- bought the poison that killed Mei Lan (stage 22). Bai Wuchen duels Tianyu on the lotus bridge (stage 23),
-- then walks in beside him. A Mei Lan memory opens the last episode, before the Matriarch (stage 25), and
-- the act ends on the Regent's own seal in her sleeve.
--
-- Pure data registered by StorylineConfig, like StorylineActIII. StorylineService grants the first-clear
-- rewards server-side through the same bridges. Nothing new is saved: `highestStage` only reaches further.
-- Shapes mirror StorylineConfig's; this module cannot require StorylineConfig.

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

export type Portrait = {
	glyph: string,
	tint: Color3,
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

local StorylineActIV = {}

StorylineActIV.act = {
	number = 4,
	numeral = "IV",
	title = "Blood Lotus Rising",
	glyph = "血蓮",
	firstStage = 21,
	lastStage = 25,
}

-- Sprite gaps: these bosses have no pixel sprite in Shared/BossSprites yet, so they speak under the ink
-- silhouette. Bai Wuchen keeps his Act I sprite.
StorylineActIV.portraits = {
	ferryman_hei = { glyph = "渡", tint = Color3.fromRGB(70, 92, 104) },
	ledger_keeper_qiu = { glyph = "帳", tint = Color3.fromRGB(96, 84, 110) },
	jailer_sha = { glyph = "牢", tint = Color3.fromRGB(104, 72, 62) },
	matriarch_yin_furong = { glyph = "蓮", tint = Color3.fromRGB(150, 40, 52) },
} :: { [string]: Portrait }

local function yu(text: string): Line
	return { speaker = "Long Tianyu", portrait = "ah_yu", side = "ally", text = text }
end
local function lin(text: string): Line
	return { speaker = "Lin Mei", sprite = "lin_mei", side = "ally", text = text }
end
local function wei(text: string): Line
	return { speaker = "General Wei", sprite = "general_wei", side = "ally", text = text }
end
local function shen(text: string): Line
	return { speaker = "Elder Shen", sprite = "elder_shen", side = "ally", text = text }
end
-- Mei Lan only ever speaks from memory.
local function mei(text: string): Line
	return { speaker = "Mei Lan · a memory", portrait = "mei_lan", side = "ally", text = text }
end
-- Bai Wuchen after the bridge, walking in the same direction.
local function bai(text: string): Line
	return { speaker = "Bai Wuchen", portrait = "bai_wuchen", faction = "blood", side = "ally", text = text }
end
local function lake(text: string): Line
	return { speaker = "Still Lotus Lake", side = "narrator", text = text }
end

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

local function foe(who: Boss, text: string): Line
	return {
		speaker = who.name,
		sprite = who.sprite,
		portrait = who.portrait,
		faction = who.faction,
		side = "enemy",
		text = text,
	}
end

-- Base enemy stats; StorylineConfig scales them by global stage index.
local HEI = boss(
	"ferryman_hei",
	"Ferryman Hei",
	"Oarsman of the Red Water",
	"ferryman_hei",
	"blood",
	"staff",
	"Sinking Oar",
	2700,
	86,
	24,
	118,
	"ferryman_hei",
	"擺渡"
)
local QIU = boss(
	"ledger_keeper_qiu",
	"Ledger-Keeper Qiu",
	"Bookkeeper of the Red Ledger",
	"ledger_keeper_qiu",
	"ink",
	"fan",
	"Red Ink Verdict",
	2500,
	92,
	20,
	126,
	"ledger_keeper_qiu",
	"帳房"
)
-- The rival again: his Act I sprite and technique, a harder man.
local BAI_WUCHEN = boss(
	"bai_wuchen",
	"Bai Wuchen",
	"Young Master of the Blood Lotus Cult",
	"bai_wuchen",
	"blood",
	"sword",
	"Blood Lotus Palm, Ninth Form",
	2900,
	90,
	28,
	108,
	"bai_wuchen",
	"血蓮少主"
)
local SHA = boss(
	"jailer_sha",
	"Jailer Sha",
	"Keeper of the Lotus Cells",
	"jailer_sha",
	"blood",
	"guandao",
	"Iron Lotus Chain",
	3100,
	90,
	30,
	104,
	"jailer_sha",
	"牢頭"
)
-- The act boss.
local FURONG = boss(
	"matriarch_yin_furong",
	"Yin Furong",
	"Matriarch of the Blood Lotus",
	"matriarch_yin_furong",
	"blood",
	"fan",
	"Blood Lotus in Full Bloom",
	3700,
	98,
	32,
	116,
	"matriarch_yin_furong",
	"血蓮聖母"
)

StorylineActIV.episodes = {
	{
		id = "bl_ep1",
		actNumber = 4,
		number = 1,
		title = "The Lake Without Wind",
		synopsis = "The Tang ledgers end at a temple no map admits to.",
		firstStage = 21,
		lastStage = 22,
		opening = {
			lake(
				"Three days south of the Tang gates, the road ends at a lake. No wind. No birds. Red lotus, shore to shore."
			),
			lin("Every buyer in Tang Ruo's books signed with the same flower. This is where the flower grows."),
			yu(
				"Sixteen years ago someone carried a vial out of this water and into my cup. I would like to meet the gardener."
			),
			wei("Then we cross quietly, Highness. A lake this still hears everything."),
		},
	},
	{
		id = "bl_ep2",
		actNumber = 4,
		number = 2,
		title = "The Lotus Bridge",
		synopsis = "One bridge to the temple, and a rival standing on it.",
		firstStage = 23,
		lastStage = 23,
		opening = {
			lake("One bridge crosses to the temple, low on the water. A man in red silk waits at its middle."),
			foe(BAI_WUCHEN, "No palanquin this time. I sent it away. It turns out I can walk."),
			foe(BAI_WUCHEN, "You spared me in front of three hundred people. Grandmother has not said my name since."),
			yu("Then step aside. My quarrel is behind you."),
			foe(BAI_WUCHEN, "Everything I have left is behind me. Draw."),
		},
	},
	{
		id = "bl_ep3",
		actNumber = 4,
		number = 3,
		title = "Beneath the Prayer Hall",
		synopsis = "Where the Lotus tests what it sells.",
		firstStage = 24,
		lastStage = 24,
		opening = {
			bai("The cells are under the prayer hall. We were told the screaming was the wind."),
			lin("There is no wind on this lake."),
			bai("No. I noticed that when I was nine. I decided not to."),
		},
	},
	{
		id = "bl_ep4",
		actNumber = 4,
		number = 4,
		title = "Plum Blossom, Bent on the Left",
		synopsis = "Before the last door, a night sixteen years gone.",
		firstStage = 25,
		lastStage = 25,
		opening = {
			lake("The last door is red lacquer. He lays his palm on the wood, and it is another door, another night."),
			mei("You are fidgeting, Highness. A prince does not fidget at his own feast."),
			yu("The collar itched. I asked you to stand closer. I said it was for the look of the thing."),
			mei("It was not for the look of the thing."),
			yu("No."),
			mei(
				"The blade was nothing. I had worse from you in the practice yard. It was the cold after. Then I knew."
			),
			mei("Do not make me your reason to burn the world. I was a guard. Make me the reason you guard something."),
			yu("Mei Lan. I am going to open this door now."),
			mei("I know. Stand where I can see you."),
		},
	},
} :: { Episode }

StorylineActIV.specs = {
	{
		name = "The Red Water Ferry",
		boss = HEI,
		minions = { "blood_acolyte", "blood_acolyte", "mountain_bandit", "shadow_assassin" },
		intro = {},
		reply = wei("An oar is a spear with bad manners. Formation."),
		scene = {
			foe(HEI, "One coin to cross. Two if you mean to come back. Nobody has ever paid two."),
			yu("I have died once already, Ferryman. I did not care for the crossing."),
			wei("An oar is a spear with bad manners. Formation."),
		},
		victory = wei("Thirty years rowing the Lotus's dead across. He never once asked who sent them."),
		defeat = "The lake keeps what it is given.",
		rewards = { edicts = 2, coins = 4400, gems = 130 },
		spiritIron = true,
	},
	{
		name = "The Red Ledger",
		boss = QIU,
		minions = { "poison_disciple", "poison_disciple", "rogue_cultivator", "shadow_assassin" },
		intro = {},
		reply = shen("Good. We had no plans to leave without it."),
		scene = {
			foe(
				QIU,
				"Every death the Lotus ever sold is in these books. Buyer, dose, price. I have never misplaced a figure."
			),
			yu("Then find me one entry. The Azure Palace. The night a prince came of age."),
			foe(QIU, "...That page is sealed in red. Nobody asks for that page and leaves."),
			shen("Good. We had no plans to leave without it."),
		},
		victory = shen("Hold the lamp steady. He kept his books better than his guard."),
		outro = {
			lake(
				'"Sleeping Lotus, two measures. One for the prince\'s cup. One to coat the blades, should his guard stand in the way."'
			),
			lake('"Paid in palace gold. Buyer: Long Zhenhai."'),
			lin("Should his guard stand in the way. They knew she would. They wrote my sister into the price."),
			yu("He did not kill her in anger. He budgeted for her."),
		},
		defeat = "Entered, and closed.",
		rewards = { edicts = 2, coins = 4900, gems = 140 },
		spiritIron = true,
	},
	{
		name = "Duel at the Lotus Bridge",
		boss = BAI_WUCHEN,
		minions = { "blood_acolyte", "shadow_assassin", "blood_acolyte", "poison_disciple" },
		intro = {},
		reply = lin("Then we knock, Young Master. Loudly."),
		scene = {
			foe(BAI_WUCHEN, "Ninth form again. Since the summit I have done nothing but mean it."),
			yu("You are guarding the house that taught you nothing was ever enough."),
			foe(BAI_WUCHEN, "It is still my house."),
			lin("Then we knock, Young Master. Loudly."),
		},
		victory = yu("Twice now. Get up, Bai Wuchen. Then read this page before you choose a side."),
		outro = {
			lake(
				'The ledger\'s last line, the ink still fresh. "Sleeping Lotus, one measure. For Bai Wuchen, should he be spared again."'
			),
			bai("...That is Grandmother's hand. She hooks the tail of every nine."),
			bai("I am not joining you. I am walking the same way with my sword out. Do not make it a friendship."),
			yu("I would not dream of it."),
		},
		defeat = "Adequate. I finally understand the word.",
		rewards = { edicts = 3, coins = 5500, gems = 160 },
		spiritIron = true,
	},
	{
		name = "The Lotus Cells",
		boss = SHA,
		minions = { "blood_acolyte", "blood_acolyte", "poison_disciple", "shadow_assassin" },
		intro = {},
		reply = wei("So was my regiment, to the men who spent it. Break the locks."),
		scene = {
			foe(
				SHA,
				"Young Master. The Matriarch said you would come down here one day. She said to lock the door behind you."
			),
			bai("Open the cells, Sha."),
			foe(SHA, "They are inventory."),
			wei("So was my regiment, to the men who spent it. Break the locks."),
		},
		victory = wei("Cells open. Those who can walk, walk. Those who cannot, we carry."),
		outro = {
			lake(
				"One prisoner stands without help: Xue Ying, a Blood Sect saber, a year in the dark. She asks one thing. Which way."
			),
		},
		defeat = "Back in your cell.",
		rewards = { edicts = 3, coins = 6200, gems = 180, shards = { heroId = "xue_ying", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "Blood Lotus Rising",
		boss = FURONG,
		minions = { "blood_acolyte", "shadow_assassin", "poison_disciple", "blood_acolyte" },
		intro = {},
		reply = yu("You sold two measures that night, Matriarch. I am here about the second."),
		scene = {
			foe(
				FURONG,
				"So this is the cup that would not stay empty. Zhenhai paid for a dead prince. I dislike refunds."
			),
			foe(FURONG, "And my grandson beside him. Wuchen, child. You were always adequate. Never more."),
			bai("I counted on you saying that, Grandmother. It makes this easier."),
			yu("You sold two measures that night, Matriarch. I am here about the second."),
		},
		victory = yu("It is done, Mei Lan. I did not burn the world. Only one garden."),
		outro = {
			foe(FURONG, "You think I took the Regent's coin? Look in my sleeve, little dragon."),
			lake(
				"A jade seal, still warm from her hand. A dragon coiled around a regent's brush. Not an order. The seal itself."
			),
			wei("No buyer carries that. It is the Regent's own authority. Whoever holds it speaks with his mouth."),
			bai("Then the Lotus was never hired. We were owned."),
			yu("Sixteen years I hunted the hand that paid. It was the hand that poured. To the capital, then."),
		},
		defeat = "The lotus blooms on what it drowns.",
		rewards = { edicts = 6, coins = 8000, gems = 300 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActIV.specs == StorylineActIV.act.lastStage - StorylineActIV.act.firstStage + 1,
	"StorylineActIV: stage specs must cover the act's stage range"
)

return StorylineActIV
