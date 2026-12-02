--!strict

-- Storyline Act VIII "The Root Beneath the Mountains": stages 41-45 across five episodes, unlocked once Act
-- VII is cleared.
--
-- Bai Wuchen's footprints end at Saltdeep, a city cut out of salt under the mountains. The Hermitage's silent
-- servants are the root's tenants (stage 41). Bai tries to close his family's account with the black seal and
-- learns he is the principal (stage 42). In the Pledge Vault there is a jar with Tianyu's name on it (stage
-- 43). A fifth Mei Lan memory, about a purse she would not take, before the Notary who witnessed what she
-- signed (stage 44). Gui Yuan, the root's first voice, calls the loan: a stair under the floor that only a man
-- who has died and come back can walk, and something left at the bottom by the first Long Emperor (stage 45).
-- The root itself is never seen. Tang Yao joins as the party's physician.
--
-- Pure data registered by StorylineConfig, like StorylineActVII. StorylineService grants the first-clear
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

local StorylineActVIII = {}

StorylineActVIII.act = {
	number = 8,
	numeral = "VIII",
	title = "The Root Beneath the Mountains",
	glyph = "黑根",
	firstStage = 41,
	lastStage = 45,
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
-- The Tang clan's physician, sent west by Tang Lian.
local function yao(text: string): Line
	return { speaker = "Tang Yao", sprite = "tang_yao", side = "ally", text = text }
end
-- Mei Lan only ever speaks from memory.
local function mei(text: string): Line
	return { speaker = "Mei Lan · a memory", portrait = "mei_lan", side = "ally", text = text }
end
local function bai(text: string): Line
	return { speaker = "Bai Wuchen", portrait = "bai_wuchen", faction = "blood", side = "ally", text = text }
end
local function deep(text: string): Line
	return { speaker = "Saltdeep", side = "narrator", text = text }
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
local GE = boss(
	"reeve_ge_laosan",
	"Reeve Ge",
	"Keeper of the Lamp Rent",
	"reeve_ge_laosan",
	"ink",
	"staff",
	"Lamps Out",
	3500,
	98,
	32,
	108,
	"reeve_ge_laosan",
	"燈租"
)
local MU = boss(
	"registrar_mu_shouzhuo",
	"Registrar Mu",
	"Registrar of the Black Ledger",
	"registrar_mu_shouzhuo",
	"ink",
	"fan",
	"Struck From the Ledger",
	3700,
	104,
	32,
	118,
	"registrar_mu_shouzhuo",
	"黑簿"
)
local HEI = boss(
	"bailiff_hei_sang",
	"Bailiff Hei Sang",
	"Bailiff of the Pledge Vault",
	"bailiff_hei_sang",
	"ink",
	"saber",
	"Chains for the Debtor",
	3600,
	102,
	32,
	110,
	"bailiff_hei_sang",
	"押庫"
)
-- She held the brush the night Mei Lan signed.
local KUANG = boss(
	"notary_kuang_wen",
	"Notary Kuang",
	"Witness to Nine Hundred Pledges",
	"notary_kuang_wen",
	"jade",
	"staff",
	"Signed and Witnessed",
	3700,
	102,
	34,
	104,
	"notary_kuang_wen",
	"見證"
)
-- The act boss: the root's steward and first voice. Not the root.
local GUI = boss(
	"steward_gui_yuan",
	"Gui Yuan",
	"First Voice of the Root",
	"steward_gui_yuan",
	"ink",
	"fists",
	"Ten Thousand Roots Return",
	4500,
	108,
	38,
	116,
	"steward_gui_yuan",
	"根語"
)

StorylineActVIII.episodes = {
	{
		id = "rt_ep1",
		actNumber = 8,
		number = 1,
		title = "Where the Footprints End",
		synopsis = "One line of footprints, a hole in the mountain, and a lamp somebody keeps lit.",
		firstStage = 41,
		lastStage = 41,
		opening = {
			deep(
				"One line of footprints, nine days west and down. They end at a hole in the mountain with a lamp hung over it."
			),
			deep("Below: a city cut out of salt. White streets, white roofs, ten thousand lamps, and no sky."),
			shen(
				"Saltdeep. The Emperor's salt has come from here for three hundred years. Nobody ever asked to see the shop."
			),
			deep("A woman in Tang green is sitting on the first step with a medicine chest, eating a pear."),
			yao(
				"Tang Yao, physician. Tang Lian sent me. She said you would be somewhere stupid. Do not lick the walls."
			),
			lin("...Why would we lick the walls?"),
			yao("Everyone does, the first day. It is a city made of salt. I have stopped judging."),
		},
	},
	{
		id = "rt_ep2",
		actNumber = 8,
		number = 2,
		title = "The Counting House",
		synopsis = "Forty clerks, forty brushes, and a man in red silk who would like to close an account.",
		firstStage = 42,
		lastStage = 42,
		opening = {
			deep(
				"The Counting House. Black shelves under a white ceiling. Forty clerks, forty brushes. Nobody looks up."
			),
			deep(
				"At the long counter Bai Wuchen sets down a seal of black jade, the way a man sets down a winning tile."
			),
			bai(
				"The Lotus seat, Bai line. Sixty winters of rent, paid in full. I should like to close the account. Your landlord's own seal."
			),
			foe(MU, "One moment, Young Master. I shall need to look you up."),
			lin("He is buying his way out. With the thing he took from under our noses."),
		},
	},
	{
		id = "rt_ep3",
		actNumber = 8,
		number = 3,
		title = "The Pledge Vault",
		synopsis = "Shelves higher than the lamps reach. On every shelf a jar; in every jar a name.",
		firstStage = 43,
		lastStage = 43,
		opening = {
			deep(
				"The Tenth Gallery. Shelves cut in black rock, higher than the lamps reach. On every shelf, jars. In every jar, one petal."
			),
			yao(
				"Black lotus, dried. A name on each, in ink that is not ink. Do not ask. I am a physician and I would rather not know."
			),
			deep("On a low shelf, between two jars, sits Bai Wuchen. He has been labelled. His hands are folded."),
			bai("They have catalogued me. I am between a salt merchant and a minor poet. I have had worse dinners."),
			foe(HEI, "Do not handle the pledges. You break it, you owe it."),
		},
	},
	{
		id = "rt_ep4",
		actNumber = 8,
		number = 4,
		title = "What It Cost",
		synopsis = "Black water, one lamp, and a purse a guard once refused to take.",
		firstStage = 44,
		lastStage = 44,
		opening = {
			deep(
				"The Notary's Lake, under the vault. Still black water and one lamp. He stands on the shore with a jar in his hands."
			),
			mei(
				"You are fourteen. You went over the wall to the lantern market, and I am fined a month's pay for losing you."
			),
			yu("I brought you the month. In a purse. I had sold a jade belt hook to get it."),
			mei("And I gave it back. I said: I do not lend to you, Highness. Lending means I expect it returned."),
			yu("I asked what I owed you, then."),
			mei(
				"Nothing. I spend. I told you that is what makes it expensive. You did not understand, and I was glad."
			),
			yu(
				"Your name is on this, Mei Lan. Under mine. Someone came to you that night with a brush, and you signed."
			),
			mei("I do not lend to you, Highness."),
			deep(
				"That is all the memory has. It is only what she said once, about a purse. He closes his hand on the jar."
			),
		},
	},
	{
		id = "rt_ep5",
		actNumber = 8,
		number = 5,
		title = "The First Voice",
		synopsis = "One chair, one door in the floor, and a steward who has been expecting him for sixteen years.",
		firstStage = 45,
		lastStage = 45,
		opening = {
			deep(
				"The Root Hall. No shelves. One chair, one door set in the floor, and roots through the ceiling thick as temple pillars."
			),
			deep(
				"A man in plain grey is trimming a lamp. He might be forty. The tenants say he was forty when their grandfathers signed."
			),
			foe(
				GUI,
				"Highness. Sit, or stand. The root has no preference. I am Gui Yuan. I speak for it, since it does not trouble to."
			),
			yu("I have had enough of men who offer me chairs."),
			foe(
				GUI,
				"Then stand. We lent you a second life against a captain's pledge. Today the root calls the loan. Nothing more dramatic."
			),
		},
	},
} :: { Episode }

StorylineActVIII.specs = {
	{
		name = "Saltdeep Gate",
		boss = GE,
		minions = { "mountain_bandit", "rogue_cultivator", "mountain_bandit", "poison_disciple" },
		intro = {},
		reply = yu("Then I am not here to free you, Reeve. I am here to read the lease. Stand out of my light."),
		scene = {
			foe(
				GE,
				"Lamp rent is due at the gate. A copper a head, a day. Air is two. The dark is free. Have all you like."
			),
			foe(
				GE,
				"I know you. You broke the Astronomer's brush. My nephew washed his bowl for nine years. That rice is in arrears now."
			),
			shen("The Hermitage's servants. The silent ones at the door."),
			foe(
				GE,
				"Tenants, grandfather. We serve nobody. We rent. Our fathers' fathers signed, and the root has never once raised the rate."
			),
			yu("Then I am not here to free you, Reeve. I am here to read the lease. Stand out of my light."),
		},
		victory = yao(
			"Bruised, not broken. He will be collecting by noon. Hold still, Reeve. It stings; that is how you know it is honest."
		),
		outro = {
			foe(
				GE,
				"A man in red silk paid a month ahead, for five lamps. He said the other four would want to argue first."
			),
			foe(
				GE,
				"Down. Everything is down. The Counting House, foot of the Ninth Gallery. He went with a seal in his fist."
			),
			lin("Three hundred years of rent. To whom?"),
			foe(GE, "The landlord. Nobody has met him. You do not meet the ground, girl. You stand on it."),
			yao(
				"The Tang have bought salt here since my great-grandmother. Cheap. I begin to think we were paying something else as well."
			),
		},
		defeat = "The dark is free, Highness. Have all you like.",
		rewards = { edicts = 3, coins = 28000, gems = 880, shards = { heroId = "tang_yao", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "The Counting House",
		boss = MU,
		minions = { "shadow_assassin", "blood_acolyte", "shadow_assassin", "poison_disciple" },
		intro = {},
		reply = bai(
			"I am pointing out that your only guide down here is about to be filed. It is an arrangement. Be quick."
		),
		scene = {
			foe(
				MU,
				"Here. The Lotus seat, Bai line. Opened sixty winters ago. The winter payments were interest. The principal is untouched."
			),
			bai("And the principal is?"),
			foe(
				MU,
				"One heir of the line, deliverable on demand. Thank you for bringing yourself. And for returning our seal. It was missed."
			),
			bai("...Tianyu. I find I have been badly advised. By myself."),
			yu("You are asking for help."),
			bai(
				"I am pointing out that your only guide down here is about to be filed. It is an arrangement. Be quick."
			),
		},
		victory = bai(
			"Thank you. I shall dispute the entry in writing. Has anyone a brush that does not belong to them?"
		),
		outro = {
			foe(
				MU,
				"The entry stands, Young Master. A clerk can be knocked down. A ledger cannot. The bailiffs were sent for an hour ago."
			),
			deep(
				"The floor under the counter is a door. It opens. Red silk, one raised eyebrow, and Bai Wuchen is gone downward."
			),
			lin("He did not even shout."),
			shen("He would think it bad form. Girl, the seal went down with him."),
			yu("Then so do we. Registrar. Where do you keep what is pledged?"),
			foe(
				MU,
				"The Pledge Vault, Highness. Tenth Gallery. Yours is the fourth shelf from the door. We wondered when you would ask."
			),
		},
		defeat = "Filed, Highness. Under losses.",
		rewards = { edicts = 3, coins = 30000, gems = 930 },
		spiritIron = true,
	},
	{
		name = "The Pledge Vault",
		boss = HEI,
		minions = { "blood_acolyte", "shadow_assassin", "blood_acolyte", "rogue_cultivator" },
		intro = {},
		reply = lin("Then I will carry it. I am used to carrying what your kind writes down. Come and stop me."),
		scene = {
			foe(
				HEI,
				"Fourth shelf from the door, Highness. You may look. Looking is free. Everything after looking has a price."
			),
			yu("A jar. One petal. My name on it, and a date. The night I died."),
			foe(
				HEI,
				"A pledge given, a prince returned. Fair dealing. Put it back. It is not yours to carry. You are only what it bought."
			),
			lin("Then I will carry it. I am used to carrying what your kind writes down. Come and stop me."),
		},
		victory = lin("A tally and a jar. One is my sister's. I mean to find out about the other."),
		outro = {
			bai("I am obliged. Do not let it change anything. Which way is out?"),
			foe(
				HEI,
				"No out for you, Young Master. The pledge stands whether you sit on the shelf or not. The root is patient."
			),
			bai("So am I. I have simply never had occasion to show it."),
			yao("Tianyu. There is a second line on that petal, under the name. The pledger signs there."),
			lin("Give it here. ...I know that hand. She pressed too hard on the last stroke. Every time."),
		},
		defeat = "You break it, you owe it. And you are broken, Highness.",
		rewards = { edicts = 3, coins = 32500, gems = 980 },
		spiritIron = true,
	},
	{
		name = "The Notary's Lake",
		boss = KUANG,
		minions = { "poison_disciple", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = yu("You witnessed that. Good. Then you can witness this as well. Stand up, Notary."),
		scene = {
			foe(
				KUANG,
				"I witnessed it. A corridor, a guard captain on the floor, a great deal of blood. I had the brush ready. I always do."
			),
			foe(
				KUANG,
				"Nine hundred pledges, and every one of them haggles. She asked a single question: whether it would hurt you."
			),
			yu("What did she pledge?"),
			foe(
				KUANG,
				"Her own turn of the wheel. She does not come back, Highness. You did. That was the trade. She read it twice."
			),
			yu("You witnessed that. Good. Then you can witness this as well. Stand up, Notary."),
		},
		victory = lin("She read it twice. Of course she did. She read everything twice. She taught me to."),
		outro = {
			foe(
				KUANG,
				"What she gave is not kept on a shelf. It is kept below, with the rest of what the dead have deposited."
			),
			shen("Below. We are under a mountain, under a mine, under a vault. What is below this?"),
			foe(
				KUANG,
				"The Steward's door. He speaks for the root. He has set out a chair for you every day for sixteen years."
			),
			bai("A chair. For him they set out a chair. I was given a shelf."),
		},
		defeat = "Witnessed and sealed, Highness. Twice, now.",
		rewards = { edicts = 4, coins = 35500, gems = 1040 },
		spiritIron = true,
	},
	{
		name = "The Root Hall",
		boss = GUI,
		minions = { "shadow_assassin", "blood_acolyte", "rogue_cultivator", "blood_acolyte" },
		intro = {},
		reply = yu("I will go down that stair, Gui Yuan. Not for the root. And not until you are out of the doorway."),
		scene = {
			foe(
				GUI,
				"Under this floor is a stair. The living cannot go down it. The dead cannot come up. You, uniquely, have done both."
			),
			foe(
				GUI,
				"Something was left at the bottom, long ago, by the first of your name. The root would like it fetched."
			),
			yu("And if I will not?"),
			foe(
				GUI,
				"Then the pledge stays where it is. So does what she gave. We do not threaten, Highness. We hold. It is a quieter word."
			),
			lin("He is not your errand boy. And she is not your collateral."),
			foe(
				GUI,
				"The first form is the Steward's. The second is the root's own, and I apologise for it in advance."
			),
			yu("I will go down that stair, Gui Yuan. Not for the root. And not until you are out of the doorway."),
		},
		victory = yu("Tell the root I have read the lease. Every line. I am going down as a creditor."),
		outro = {
			foe(GUI, "...Well. It did say you would be difficult. It did not say how it knew."),
			shen("What did the first Long Emperor leave down there?"),
			foe(
				GUI,
				"I am the first voice, Elder. Not the first ear. It has never told me. It said only: he will know it. It has his name on."
			),
			deep(
				"He goes back into the roots like water into sand. The chair is empty. The door in the floor stands open."
			),
			bai(
				"Everyone was watching the door. Nobody was watching the shelf. One petal, Bai line. I shall dispute it at leisure."
			),
			yao("I have no antidote for a stair. For the record."),
			deep(
				"Cold air comes up. On the top step, in seal script no foot has worn: LONG. Under it, sixteen years newer: MEI LAN."
			),
			deep("And far below, the bell that answered rings again. Twice. The second stroke is nearer."),
		},
		defeat = "The loan is called, Highness. The root thanks you for your custom.",
		rewards = { edicts = 8, coins = 43000, gems = 1380 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActVIII.specs == StorylineActVIII.act.lastStage - StorylineActVIII.act.firstStage + 1,
	"StorylineActVIII: stage specs must cover the act's stage range"
)

return StorylineActVIII
