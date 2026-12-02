--!strict

-- Storyline Act V "The Regent's Seal": stages 26-30 across five episodes, unlocked once Act IV is cleared.
--
-- The seal from the Matriarch's sleeve opens the capital. A captain of the Imperial Guard carries Mei Lan's
-- old command tally (stage 26). Bai Wuchen duels Tianyu in front of the Regent's watchers so they will report
-- him lost, then walks on beside him (stage 27). The Lotus that escaped the lake now wears palace grey and
-- fights under the dragon seal (stage 28). A second Mei Lan memory, the night of the betrayal, opens the
-- feast hall (stage 29). The Regent's sworn blade, the man who struck her, guards the seal vault (stage 30),
-- and the act ends on the seal Long Zhenhai set on his nephew's past.
--
-- Pure data registered by StorylineConfig, like StorylineActIV. StorylineService grants the first-clear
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

local StorylineActV = {}

StorylineActV.act = {
	number = 5,
	numeral = "V",
	title = "The Regent's Seal",
	glyph = "龍印",
	firstStage = 26,
	lastStage = 30,
}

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
-- Bai Wuchen once the watchers have gone.
local function bai(text: string): Line
	return { speaker = "Bai Wuchen", portrait = "bai_wuchen", faction = "blood", side = "ally", text = text }
end
local function capital(text: string): Line
	return { speaker = "The Azure Capital", side = "narrator", text = text }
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
local HAN = boss(
	"captain_han_lie",
	"Captain Han Lie",
	"Imperial Guard of the Vermilion Gate",
	"captain_han_lie",
	"gold",
	"spear",
	"Vermilion Gate Volley",
	2900,
	90,
	28,
	108,
	"captain_han_lie",
	"禁軍"
)
-- The rival a third time: the same sprite and technique, fought for an audience.
local BAI_WUCHEN = boss(
	"bai_wuchen",
	"Bai Wuchen",
	"Young Master of the Blood Lotus Cult",
	"bai_wuchen",
	"blood",
	"sword",
	"Blood Lotus Palm, Ninth Form",
	3000,
	92,
	28,
	110,
	"bai_wuchen",
	"血蓮少主"
)
-- The Lotus that left the lake before it fell, in palace grey.
local SUHE = boss(
	"censor_yin_suhe",
	"Censor Yin Suhe",
	"The Lotus in Palace Grey",
	"censor_yin_suhe",
	"blood",
	"fan",
	"Lotus Under Dragon Seal",
	3000,
	94,
	28,
	112,
	"censor_yin_suhe",
	"蓮臣"
)
local GAO = boss(
	"chamberlain_gao",
	"Chamberlain Gao",
	"Cupbearer of the Azure Palace",
	"chamberlain_gao",
	"violet",
	"staff",
	"Sleeping Lotus Toast",
	3100,
	94,
	30,
	106,
	"chamberlain_gao",
	"奉盞"
)
-- The act boss: the blade from the night of the feast.
local CANGHAI = boss(
	"sworn_blade_gu_canghai",
	"Gu Canghai",
	"The Regent's Sworn Blade",
	"sworn_blade_gu_canghai",
	"ink",
	"saber",
	"Oath That Seals Heaven",
	3800,
	100,
	34,
	114,
	"sworn_blade_gu_canghai",
	"誓刃"
)

StorylineActV.episodes = {
	{
		id = "rs_ep1",
		actNumber = 5,
		number = 1,
		title = "The Vermilion Gate",
		synopsis = "A dead prince rides home under his uncle's own seal.",
		firstStage = 26,
		lastStage = 26,
		opening = {
			capital(
				"Nine days north. The capital's walls are the colour of old blood, and every gate flies the Regent's dragon."
			),
			wei("Thirty years I rode in through that gate. I never once looked up at it."),
			yu("I was carried out of it in a wine cart, under a dead guard's cloak. I would like to walk in."),
			lin(
				"The seal from the Matriarch's sleeve opens every door in the empire. For as long as nobody reads it twice."
			),
			shen("Then we are a tax inspection. Look bored, all of you. It is the one face a gate never questions."),
		},
	},
	{
		id = "rs_ep2",
		actNumber = 5,
		number = 2,
		title = "A Duel for the Rooftops",
		synopsis = "The rival is waiting in the lantern market, and he is not alone.",
		firstStage = 27,
		lastStage = 27,
		opening = {
			capital("The lantern market, after curfew. One man in red silk under ten thousand unlit lanterns."),
			foe(BAI_WUCHEN, "You are late. I have been standing here looking tragic for an hour."),
			yu("You left us at the lake without a word."),
			foe(
				BAI_WUCHEN,
				"The Regent sent for the last Bai. He offered me the Lotus, and my grandmother's seat. For your head."
			),
			foe(BAI_WUCHEN, "Do not look up. Four of his watchers are on the roofs. Draw, and make it ugly."),
		},
	},
	{
		id = "rs_ep3",
		actNumber = 5,
		number = 3,
		title = "Lotus in Palace Grey",
		synopsis = "The lake burned. Its gardeners had already moved indoors.",
		firstStage = 28,
		lastStage = 28,
		opening = {
			capital(
				"The Censorate, inside the second wall. Grey robes, ink-stained sleeves, and not one sound of a brush."
			),
			bai("That clerk. And that one. I know how they walk. I grew up being bowed to by those backs."),
			lin("Blood Lotus. In court dress."),
			bai("Grandmother kept a second ledger of people. I thought it burned with her. It was only promoted."),
		},
	},
	{
		id = "rs_ep4",
		actNumber = 5,
		number = 4,
		title = "The Night of the Feast",
		synopsis = "The hall where a prince came of age, sixteen years unlit.",
		firstStage = 29,
		lastStage = 29,
		opening = {
			capital(
				"The Hall of Ten Thousand Autumns. The feast tables are still laid. He sits where he sat, and it is that night."
			),
			mei("Your uncle is pouring for you himself. Smile, Highness. It is an honour."),
			yu("He had never poured for anyone. I was so pleased. I drank it like a boy."),
			mei("You stood to toast him and your knees went. I had you before the cup hit the floor."),
			mei("Seven of them came through the screen. I counted six. I am sorry. I only counted six."),
			yu("The seventh did not hurry. He walked. I remember his boots, Mei Lan. Never his face."),
			mei("I put my tally in your hand so the gate would open for the cart. You would not let go of my sleeve."),
			yu("You said: behind me, Tianyu. You had never used my name."),
			mei("I was off duty by then, Highness. Open your eyes. Someone is lighting the lamps."),
		},
	},
	{
		id = "rs_ep5",
		actNumber = 5,
		number = 5,
		title = "The Seal Vault",
		synopsis = "Beneath the throne, one blade keeps what the Regent sealed.",
		firstStage = 30,
		lastStage = 30,
		opening = {
			capital(
				"Ninety-nine steps down, under the throne. A bronze door cast with one dragon. One man kneels before it."
			),
			foe(
				CANGHAI,
				"Sixteen years I have knelt here. He said the dead prince would come for his name. I did not believe him."
			),
			yu("I know those boots."),
			foe(
				CANGHAI,
				"And I know that tally. Its captain put it in your hand herself. I let her. It was the only mercy I had."
			),
			lin("You. You are the seventh."),
		},
	},
} :: { Episode }

StorylineActV.specs = {
	{
		name = "The Vermilion Gate",
		boss = HAN,
		minions = { "rogue_cultivator", "rogue_cultivator", "mountain_bandit", "shadow_assassin" },
		intro = {},
		reply = wei("Azure Cloud issue. Han Lie, where did a gate captain get a dead woman's tally?"),
		scene = {
			foe(HAN, "Tax inspectors do not carry spears, old man. And that seal is three weeks reported stolen."),
			foe(HAN, "Close the gate. The Regent pays by the head for this one."),
			mei("Highness. On his belt. Jade, plum blossom, chipped at the corner. That is my command tally."),
			wei("Azure Cloud issue. Han Lie, where did a gate captain get a dead woman's tally?"),
		},
		victory = wei("He was my lieutenant once. I taught him that volley. I did not teach him who to aim it at."),
		outro = {
			foe(HAN, "It was handed out. Every captain who swore to the Regent got a piece of the old Guard to wear."),
			yu(
				"She chipped it opening a wine jar on my fourteenth birthday. She told the quartermaster it was a duel."
			),
			lin("Give it here. ...No. You hold it. She gave it to you first."),
			capital("Behind the fallen captain, forty guardsmen lower their spears. They remember who General Wei is."),
		},
		defeat = "Gate closed. Report: one inspection, concluded.",
		rewards = { edicts = 3, coins = 8600, gems = 320, shards = { heroId = "general_wei", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "Duel Under Dark Lanterns",
		boss = BAI_WUCHEN,
		minions = { "blood_acolyte", "shadow_assassin", "shadow_assassin", "blood_acolyte" },
		intro = {},
		reply = yu("Third time, Bai Wuchen. Try to look as though you mind."),
		scene = {
			foe(BAI_WUCHEN, "Ninth form. In front of an audience, for once. Do me the courtesy of bleeding a little."),
			lin("If this is a trick, Young Master, it is a very sharp one."),
			foe(BAI_WUCHEN, "It has to be. They were trained by my grandmother. They can tell."),
			yu("Third time, Bai Wuchen. Try to look as though you mind."),
		},
		victory = yu("Stay down until the roofs are empty. Then tell me what that was worth."),
		outro = {
			capital(
				"Four shadows leave the rooftops, north, toward the palace. The last Bai lies very still until they are gone."
			),
			bai("Now they will report that the Lotus heir met the prince and lost. Nobody watches the loser."),
			bai("He holds eleven of the prisoners we freed. That is the price of my seat. I intend to underpay."),
			yu("So. A truce."),
			bai("An arrangement. You open his doors. I take back what is mine. Do not call it loyalty in my hearing."),
		},
		defeat = "Convincing. A little too convincing. Get up.",
		rewards = { edicts = 3, coins = 9300, gems = 340 },
		spiritIron = true,
	},
	{
		name = "The Silent Censorate",
		boss = SUHE,
		minions = { "blood_acolyte", "poison_disciple", "blood_acolyte", "shadow_assassin" },
		intro = {},
		reply = bai("Then he will not mind my returning a little of it. Censor."),
		scene = {
			foe(SUHE, "Young Master. You are listed as deceased. I entered it myself this morning, in the good ink."),
			bai("Yin Suhe. You poured Grandmother's tea. You are wearing a censor's cap."),
			foe(
				SUHE,
				"The Matriarch was a lease. The Regent holds the deed. The Lotus did not fall, child. It reported for duty."
			),
			foe(
				SUHE,
				"By the dragon seal I am granted the Lotus entire. Watch closely. This takes a moment to gather."
			),
			bai("Then he will not mind my returning a little of it. Censor."),
		},
		victory = bai("You bowed to me for nineteen years, Suhe. I would have preferred one honest look."),
		outro = {
			capital(
				"Her sleeves are full of orders. Every one is stamped twice: a red lotus, and over it, the dragon and brush."
			),
			shen("Forty sects searched. Forty lists of boys. The Lotus was never his knife. It was his census."),
			lin("And the eleven prisoners?"),
			bai("Under the Hall of Ten Thousand Autumns. Where he keeps everything he would rather not look at."),
			yu("Then that is the way. I know that hall. I came of age in it, for about a minute."),
		},
		defeat = "Entered in the good ink. Deceased, all.",
		rewards = { edicts = 3, coins = 10100, gems = 360 },
		spiritIron = true,
	},
	{
		name = "Hall of Ten Thousand Autumns",
		boss = GAO,
		minions = { "poison_disciple", "poison_disciple", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = yu("Pour for yourself this time, Chamberlain. I have had enough of that vintage."),
		scene = {
			foe(GAO, "Nobody has sat in that chair for sixteen years. I dust it. I was told never to ask why."),
			foe(GAO, "I carried the jar that night. The Regent poured. I only held the tray. A tray is not a sin."),
			yu("You are still holding it."),
			foe(GAO, "...A last cup, then. For the look of the thing."),
			yu("Pour for yourself this time, Chamberlain. I have had enough of that vintage."),
		},
		victory = yu("Put the tray down, Gao. Sixteen years is long enough to hold anything."),
		outro = {
			foe(GAO, "Beneath the throne. Ninety-nine steps. He seals there what he cannot burn."),
			foe(
				GAO,
				"The prisoners are in the first vault. In the last one is a man who has not come up since that night."
			),
			wei("The cells are open. Eleven, all breathing. Bai Wuchen is counting them twice."),
			mei("Stand where I can see you, Highness. It is only stairs."),
		},
		defeat = "Drink, Highness. It is an honour.",
		rewards = { edicts = 4, coins = 11000, gems = 390 },
		spiritIron = true,
	},
	{
		name = "The Regent's Seal",
		boss = CANGHAI,
		minions = { "shadow_assassin", "blood_acolyte", "shadow_assassin", "poison_disciple" },
		intro = {},
		reply = yu("She said to stand where she could see me. Stand up, Gu Canghai. So can you."),
		scene = {
			foe(CANGHAI, "I swore one oath in my life, to the man upstairs. It cost me a captain I respected."),
			foe(
				CANGHAI,
				"She held seven of us for forty breaths with a bent hairpin. I have not drawn this saber since."
			),
			lin("Then draw it now. I want you to have it in your hand."),
			foe(
				CANGHAI,
				"The first form is the oath. The second is what the oath made of me. You will need to survive both."
			),
			yu("She said to stand where she could see me. Stand up, Gu Canghai. So can you."),
		},
		victory = yu("It is done, Mei Lan. He walked. I made him stop."),
		outro = {
			foe(
				CANGHAI,
				"The door only answers the tally. He sealed it with her jade so that no living hand could open it."
			),
			capital(
				"The bronze dragon turns. Inside: one lacquer box, and the Imperial Seal of the heir, Long Tianyu. Whole."
			),
			shen(
				"He never destroyed it. A regent rules in an heir's name. Without your seal, he is only a man in a chair."
			),
			capital(
				'Under it, a decree in the late Emperor\'s hand: "Should my son fall, my brother is to be tried, not crowned."'
			),
			yu(
				"Sixteen years he has sat on a throne he was forbidden. He did not seal my past. He sealed his own sentence."
			),
			capital(
				"Far above, every bell in the palace begins to ring. Then a voice on the stair, unhurried, almost fond."
			),
			capital('"Nephew. You have your mother\'s habit of opening doors. Come up. I have kept your cup."'),
		},
		defeat = "An oath is kept. Go back to being dead, Highness.",
		rewards = { edicts = 7, coins = 14000, gems = 520 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActV.specs == StorylineActV.act.lastStage - StorylineActV.act.firstStage + 1,
	"StorylineActV: stage specs must cover the act's stage range"
)

return StorylineActV
