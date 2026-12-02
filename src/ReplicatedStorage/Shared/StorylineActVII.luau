--!strict

-- Storyline Act VII "The Crane Beyond the Passes": stages 36-40 across five episodes, unlocked once Act VI is
-- cleared.
--
-- The Regent waits for his trial (one short scene) and names Cold Crane Peak. West of the Ninth Pass the
-- maps go white: a frontier warden who takes his orders under a crane seal (stage 36), Bai Wuchen
-- "renegotiating" the rent the Blood Lotus has paid the mountain for sixty years (stage 37), the sword-mistress
-- who taught the Regent his second form, met by Elder Shen (stage 38), a fourth Mei Lan memory, where the
-- map ends, before the Abbot who sealed the letter (stage 39), and the hand that wrote it: Ximen Guhe,
-- Astronomer to three emperors (stage 40). He only kept accounts. The Blood Lotus is a bloom; the root is
-- black, and it arranged Tianyu's rebirth. Bai Wuchen leaves with the black lotus seal.
--
-- Pure data registered by StorylineConfig, like StorylineActVI. StorylineService grants the first-clear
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

local StorylineActVII = {}

StorylineActVII.act = {
	number = 7,
	numeral = "VII",
	title = "The Crane Beyond the Passes",
	glyph = "鶴唳",
	firstStage = 36,
	lastStage = 40,
}

local function yu(text: string): Line
	return { speaker = "Long Tianyu", portrait = "ah_yu", side = "ally", text = text }
end
local function lin(text: string): Line
	return { speaker = "Lin Mei", sprite = "lin_mei", side = "ally", text = text }
end
local function shen(text: string): Line
	return { speaker = "Elder Shen", sprite = "elder_shen", side = "ally", text = text }
end
-- Mei Lan only ever speaks from memory.
local function mei(text: string): Line
	return { speaker = "Mei Lan · a memory", portrait = "mei_lan", side = "ally", text = text }
end
local function bai(text: string): Line
	return { speaker = "Bai Wuchen", portrait = "bai_wuchen", faction = "blood", side = "ally", text = text }
end
-- The Regent, in his cell awaiting trial. One scene only.
local function regent(text: string): Line
	return {
		speaker = "Long Zhenhai",
		sprite = "regent_long_zhenhai",
		portrait = "regent_long_zhenhai",
		faction = "gold",
		side = "enemy",
		text = text,
	}
end
local function passes(text: string): Line
	return { speaker = "The Nine Passes", side = "narrator", text = text }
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
local HUO = boss(
	"warden_huo_tieshan",
	"Warden Huo Tieshan",
	"Warden of the Ninth Pass",
	"warden_huo_tieshan",
	"ink",
	"spear",
	"Pass-Sealing Spear",
	3400,
	96,
	31,
	108,
	"warden_huo_tieshan",
	"守關"
)
-- She collects what the Blood Lotus has owed the mountain every winter for sixty years.
local WU = boss(
	"collector_wu_shuang",
	"Collector Wu Shuang",
	"Tithe-Taker of the Mountain",
	"collector_wu_shuang",
	"ink",
	"saber",
	"Debt Across the Snow",
	3700,
	106,
	31,
	118,
	"collector_wu_shuang",
	"收債"
)
-- The Regent's teacher.
local LENG = boss(
	"first_sword_leng_qiushuang",
	"Leng Qiushuang",
	"First Sword of Cold Crane Peak",
	"first_sword_leng_qiushuang",
	"jade",
	"sword",
	"Crane Cries to Heaven",
	3500,
	100,
	31,
	110,
	"first_sword_leng_qiushuang",
	"寒鶴"
)
local ABBOT = boss(
	"abbot_xuanji",
	"Abbot Xuanji",
	"Keeper of the Crane Seal",
	"abbot_xuanji",
	"gold",
	"staff",
	"Still Pool Freezes",
	3600,
	100,
	33,
	104,
	"abbot_xuanji",
	"掌印"
)
-- The act boss: the hand that wrote the letter, and only the hand.
local GUHE = boss(
	"astronomer_ximen_guhe",
	"Ximen Guhe",
	"Astronomer to Three Emperors",
	"astronomer_ximen_guhe",
	"jade",
	"fan",
	"Stars Fall, Crane Rises",
	4400,
	106,
	37,
	116,
	"astronomer_ximen_guhe",
	"孤鶴"
)

StorylineActVII.episodes = {
	{
		id = "cp_ep1",
		actNumber = 7,
		number = 1,
		title = "Where the Road Stops",
		synopsis = "A cell under the Hall of Law, and nine days west of it, a gate under the wrong banner.",
		firstStage = 36,
		lastStage = 36,
		opening = {
			passes(
				"Before dawn, the cell under the Hall of Law. One lamp. The trial is waiting on a witness nobody has found."
			),
			regent(
				"Cold Crane Peak. Three winters there as a boy. They taught me the form you broke, and never once their names."
			),
			regent("Go and be surprised, nephew. I shall be here. It appears I have the time."),
			yu("General Wei keeps your door, Uncle. I have asked him to be very dull about it."),
			passes(
				"Nine days west the road stops pretending. Snow to the stirrup. Above it, Ironsnow Fort, shut across the Ninth Pass."
			),
			shen("Past that gate the Emperor's maps go white. I had always assumed the mapmakers were simply cold."),
			lin("There is a banner over the gate. It is not a dragon."),
		},
	},
	{
		id = "cp_ep2",
		actNumber = 7,
		number = 2,
		title = "A Landlord",
		synopsis = "A salt caravan stopped in the snow, a collector with a scale, and a debtor in red silk.",
		firstStage = 37,
		lastStage = 37,
		opening = {
			passes(
				"The Tithe Road, a day past the fort. Forty sledges of a salt caravan stand in the snow. Nobody is unloading salt."
			),
			passes(
				"At the lead sledge a woman in white fox fur is weighing a chest. Facing her, hands in his sleeves: Bai Wuchen."
			),
			foe(WU, "Sixty winters the Blood Lotus has paid the mountain. Your grandmother never once sent it light."),
			bai("Grandmother never once mentioned a landlord. I found you in her ledgers, entered under incense."),
			lin("He is paying them. He walked nine days into the snow to pay them."),
		},
	},
	{
		id = "cp_ep3",
		actNumber = 7,
		number = 3,
		title = "Hilt First",
		synopsis = "Four thousand steps cut in ice. At the top, the sword the Regent learned from.",
		firstStage = 38,
		lastStage = 38,
		opening = {
			passes(
				"Cold Crane Peak. Four thousand steps cut in blue ice. At the top, a gate with no wall, and a woman sweeping it."
			),
			shen(
				"Leng Qiushuang. Forty years ago, at the Wudang assembly, she took my sword from my hand and gave it back hilt first."
			),
			lin("You lost?"),
			shen("I learned. It is the same thing with better manners. Stay behind me, girl. This once."),
			foe(
				LENG,
				"Shen. You got old. And you have brought me Zhenhai's nephew, standing exactly as Zhenhai stood."
			),
		},
	},
	{
		id = "cp_ep4",
		actNumber = 7,
		number = 4,
		title = "Where the Map Ends",
		synopsis = "Black ice under the Observatory, and a night watch on a palace wall, long ago.",
		firstStage = 39,
		lastStage = 39,
		opening = {
			passes(
				"The Mirror Tarn, below the Observatory. Black ice with the stars lying in it. He stops where the path ends."
			),
			mei(
				"It is the night watch. You are twelve, and you should be asleep. Instead you have brought a map up onto my wall."
			),
			yu("I asked you what was west of the Nine Passes. The map only showed white."),
			mei(
				"I said: that is where the mapmaker's courage ran out, Highness. The world keeps going. It is only the ink that stops."
			),
			yu("I asked if you would go there."),
			mei(
				"A guard goes where her charge goes. So I told you to mind where you went. You laughed. You were twelve."
			),
			yu("I am past the white now, Mei Lan. Nine days past it. The ink stopped at the fort."),
			mei("Then you are the map, Highness. Walk carefully. Somebody is going to have to follow it."),
			mei("And look behind you, once. I never could. A guard walks in front."),
			passes(
				"He looks back. Lin Mei is three paces behind him, one hand on the tally, pretending she was not watching."
			),
		},
	},
	{
		id = "cp_ep5",
		actNumber = 7,
		number = 5,
		title = "The Hand That Wrote",
		synopsis = "A hall open to the sky, a bell no wind can reach, and an old man finishing a line.",
		firstStage = 40,
		lastStage = 40,
		opening = {
			passes(
				"The Observatory. A hall open to the sky, a bronze sphere ringed in frost, one bell hung where no wind can reach."
			),
			passes("A very old man is writing at a low desk. He does not look up. He finishes the line first."),
			foe(
				GUHE,
				"Long Tianyu. Born in the hour of the ox, the second winter after your death. You are four minutes later than I wrote."
			),
			yu("You wrote the letter."),
			foe(
				GUHE,
				"I wrote several. One to an uncle. One to a cult. And one, earlier, to a girl in the Guard. It arrived a day late."
			),
			lin("...Say that again."),
		},
	},
} :: { Episode }

StorylineActVII.specs = {
	{
		name = "Ironsnow Fort",
		boss = HUO,
		minions = { "mountain_bandit", "rogue_cultivator", "mountain_bandit", "shadow_assassin" },
		intro = {},
		reply = lin("Then count us out and count us back, Warden. You like numbers. I carry a tally myself."),
		scene = {
			foe(
				HUO,
				"Ironsnow answers to the throne. The throne's last order was to let nothing west. It came under a crane seal."
			),
			yu("I am the throne's next order, Warden. Open the pass."),
			foe(
				HUO,
				"You are a boy with a decree and two swords behind him. I have held this gate against better paperwork."
			),
			foe(
				HUO,
				"Thirty winters. Eleven thousand have gone west past me, Highness. I have counted four come back."
			),
			lin("Then count us out and count us back, Warden. You like numbers. I carry a tally myself."),
		},
		victory = yu(
			"Keep your fort, Huo Tieshan. Keep your count. Open the gate, and put three more in the first column."
		),
		outro = {
			foe(
				HUO,
				"The crane orders come twice a year, sealed, with the salt caravan. I never asked who mixes the wax."
			),
			shen("A soldier who does not ask. Thirty winters of that, and a man becomes a gate."),
			foe(
				HUO,
				"One went through ahead of you. Yesterday. Red silk, no escort. Paid the toll twice and said to keep the change."
			),
			lin("Of course he did."),
		},
		defeat = "Four came back, Highness. You will not make it five.",
		rewards = { edicts = 3, coins = 20800, gems = 700 },
		spiritIron = true,
	},
	{
		name = "The Tithe Road",
		boss = WU,
		minions = { "mountain_bandit", "shadow_assassin", "mountain_bandit", "blood_acolyte" },
		intro = {},
		reply = bai("I led you to her. She keeps the only map of the road up. It is an arrangement. Mind the sledges."),
		scene = {
			foe(WU, "The chest is empty, Young Master."),
			bai("Is it? I did wonder why it was so easy to carry."),
			foe(WU, "The mountain takes what is owed. In silver, or out of the debtor. I am not particular."),
			bai("Then collect from the estate. Tianyu, you are standing on it. Do be useful."),
			yu("You led her to us."),
			bai("I led you to her. She keeps the only map of the road up. It is an arrangement. Mind the sledges."),
		},
		victory = bai(
			"There. The debt is disputed, the collector is indisposed, and I hold her map. I call that renegotiated."
		),
		outro = {
			lin("You used us as your sword arm."),
			bai("I hired you. The fee is the map, and you may read it over my shoulder. Do not breathe on it."),
			yu("Why are you here, Wuchen? Not the map. You."),
			bai(
				"I inherited a seat. Now I learn the seat pays rent. I should like to see who collects before I decide to sit."
			),
			foe(WU, "He will not see you, Young Master. He has never seen any of you. He sends a crane, and you pay."),
		},
		defeat = "The mountain is patient. Its collectors are not.",
		rewards = { edicts = 3, coins = 22400, gems = 740 },
		spiritIron = true,
	},
	{
		name = "Cold Crane Peak",
		boss = LENG,
		minions = { "rogue_cultivator", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = shen("Forty years I have practised that disarm, Qiushuang. Hilt first. Do try to be gracious."),
		scene = {
			foe(
				LENG,
				"I taught your uncle the second form. He was eleven and furious and the best I ever had. I hear you broke it."
			),
			yu("I did. He is alive, and he stands trial. I have come about a letter sealed in your wax."),
			foe(
				LENG,
				"The Hermitage teaches the sword and lends its seal. It does not ask what the sword cuts or what the seal closes."
			),
			shen("That is not a rule. That is a way of sleeping at night."),
			foe(LENG, "Then come and wake me, old man."),
			shen("Forty years I have practised that disarm, Qiushuang. Hilt first. Do try to be gracious."),
		},
		victory = shen("Hilt first. There. I have waited forty years to be insufferable about that."),
		outro = {
			foe(
				LENG,
				"...The wax is the Abbot's. The hand is not. Letters come down from the Observatory already folded. We only seal."
			),
			yu("Who is in the Observatory?"),
			foe(
				LENG,
				"The one who taught my teacher. We leave rice at the door. The bowl comes back washed. Nobody here has seen a face."
			),
			lin("Sixty winters of rent and thirty of orders, and nobody has ever seen a face."),
			shen("Then it is past time somebody was rude enough to knock."),
		},
		defeat = "Zhenhai lasted longer. Go back down the mountain, boy.",
		rewards = { edicts = 3, coins = 24200, gems = 780, shards = { heroId = "elder_shen", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "The Mirror Tarn",
		boss = ABBOT,
		minions = { "rogue_cultivator", "poison_disciple", "rogue_cultivator", "shadow_assassin" },
		intro = {},
		reply = yu("Stand aside, Abbot. You closed that letter. I am going up to meet the hand that opened it."),
		scene = {
			foe(
				ABBOT,
				"I am Abbot of this house. I have sealed every letter that came down that stair, and read none of them."
			),
			foe(
				ABBOT,
				"But one. Nine days after a prince's funeral. It named a winter, a province and an hour. I sealed it anyway."
			),
			lin("You sealed a hunting licence for a child."),
			foe(
				ABBOT,
				"I sealed a prophecy. I told myself it could not come true and so could do no harm. Then it came true."
			),
			yu("Stand aside, Abbot. You closed that letter. I am going up to meet the hand that opened it."),
		},
		victory = yu(
			"Break the wax, Abbot. Then come down to the capital at the thaw and say all of that again in daylight."
		),
		outro = {
			foe(
				ABBOT,
				"He was Astronomer to three emperors. The court buried him sixty years ago. He came up here to go on counting."
			),
			shen(
				"Ximen Guhe. The Lone Crane. I read his star tables as a novice. They were never wrong. We took him for a committee."
			),
			bai("Sixty years. That is the very winter Grandmother's ledgers begin. How tidy."),
			lin("Where did you come from?"),
			bai("Up the other stair. There is always another stair. After you, Tianyu. I insist."),
		},
		defeat = "That stair is not for the living, Highness. Go down while the ice holds.",
		rewards = { edicts = 4, coins = 26400, gems = 830 },
		spiritIron = true,
	},
	{
		name = "The Hall of No Echo",
		boss = GUHE,
		minions = { "shadow_assassin", "rogue_cultivator", "blood_acolyte", "rogue_cultivator" },
		intro = {},
		reply = yu("Write her name down, Astronomer. Mei Lan. Then stand up. You are four minutes late yourself."),
		scene = {
			foe(
				GUHE,
				"A warning. Which cup, which hour. I sent it by the slow road, to learn whether heaven would hurry it. It did not."
			),
			lin("You could have saved her. You ran a test."),
			foe(
				GUHE,
				"I measure, child. A prince dies, a prince returns, and I learn how the wheel turns. Your sister was a decimal."
			),
			lin("Her name was Mei Lan. She was not a decimal. Put down the brush."),
			foe(
				GUHE,
				"The first form is observation. The second I have not needed in sixty years. The bell will tell you when."
			),
			yu("Write her name down, Astronomer. Mei Lan. Then stand up. You are four minutes late yourself."),
		},
		victory = yu("That is your brush, broken. You wrote the hour I was born, old man. You did not write this one."),
		outro = {
			yu("No star table says a dead man will be born again. Who told you I would be?"),
			foe(
				GUHE,
				"None does. I did not predict your return, Highness. I was informed of it, in advance, by the party who arranged it."
			),
			shen("Arranged. A rebirth."),
			foe(
				GUHE,
				"The Blood Lotus is only the bloom. Sixty years I have kept accounts for the root. Black, not red. Older than your dynasty."
			),
			foe(
				GUHE,
				"You were not sent back for a throne. You were sent back because the root wants something only a dead prince can fetch."
			),
			passes(
				"He lays a seal on the desk: a lotus cut in black jade. The lamp gutters. The desk is empty. One white feather."
			),
			bai("Black, not red. So that is the landlord."),
			passes(
				"When they turn, the seal is gone. So is Bai Wuchen. On the other stair, one line of footprints, going west."
			),
			passes(
				"And the bell no wind can reach rings once, by itself. Far to the west, under the mountains, something answers."
			),
		},
		defeat = "As written, Highness. To the minute.",
		rewards = { edicts = 8, coins = 32000, gems = 1100 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActVII.specs == StorylineActVII.act.lastStage - StorylineActVII.act.firstStage + 1,
	"StorylineActVII: stage specs must cover the act's stage range"
)

return StorylineActVII
