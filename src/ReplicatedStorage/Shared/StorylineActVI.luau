--!strict

-- Storyline Act VI "Bells Over the Azure Throne": stages 31-35 across five episodes, unlocked once Act V is
-- cleared.
--
-- The bells are ringing nine and nine. General Wei's forty guardsmen and Han Lie hold the vault stair against
-- the Regent's Oathsworn (stage 31). Bai Wuchen sells the Regent's watchmaster a stair, the wrong one, and
-- walks the eleven prisoners out (stage 32). Tianyu's old tutor tries to burn the late Emperor's decree and
-- Lin Mei carries it through the fire (stage 33). A third Mei Lan memory, what the bells are for, opens the
-- Bell Court (stage 34). Regent Long Zhenhai waits on the Dragon Stair (stage 35); he is beaten and held for
-- trial, not killed, and names the unsigned letter from beyond the Nine Passes that told him to hunt a boy.
--
-- Pure data registered by StorylineConfig, like StorylineActV. StorylineService grants the first-clear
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

local StorylineActVI = {}

StorylineActVI.act = {
	number = 6,
	numeral = "VI",
	title = "Bells Over the Azure Throne",
	glyph = "鐘鳴",
	firstStage = 31,
	lastStage = 35,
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
local function bai(text: string): Line
	return { speaker = "Bai Wuchen", portrait = "bai_wuchen", faction = "blood", side = "ally", text = text }
end
-- The gate captain beaten at stage 26, back under his old general.
local function han(text: string): Line
	return { speaker = "Captain Han Lie", portrait = "captain_han_lie", faction = "gold", side = "ally", text = text }
end
local function palace(text: string): Line
	return { speaker = "The Azure Palace", side = "narrator", text = text }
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
local TIE = boss(
	"commander_tie_heng",
	"Commander Tie Heng",
	"Iron Oath of the Dragon Stair",
	"commander_tie_heng",
	"ink",
	"guandao",
	"Oath-Line Cleaver",
	3300,
	94,
	30,
	108,
	"commander_tie_heng",
	"鐵誓"
)
-- The Regent's watchers from the lantern market, and the man who reads their reports.
local QIN = boss(
	"watchmaster_qin_wuyan",
	"Qin Wuyan",
	"Master of the Rooftop Watch",
	"watchmaster_qin_wuyan",
	"ink",
	"sword",
	"Rain From the Eaves",
	3350,
	96,
	30,
	118,
	"watchmaster_qin_wuyan",
	"檐上"
)
-- Tianyu's own tutor, who wrote the proclamation of his death.
local PEI = boss(
	"grand_tutor_pei",
	"Grand Tutor Pei Yuanzhi",
	"Tutor to the Late Heir",
	"grand_tutor_pei",
	"jade",
	"fan",
	"Ashes of the Edict",
	3400,
	98,
	30,
	108,
	"grand_tutor_pei",
	"太傅"
)
local LU = boss(
	"bellmaster_lu_chen",
	"Bellmaster Lu Chen",
	"Keeper of the Nine Bells",
	"bellmaster_lu_chen",
	"gold",
	"staff",
	"Soul-Stilling Peal",
	3500,
	98,
	32,
	104,
	"bellmaster_lu_chen",
	"司鐘"
)
-- The act boss, and the story's: the uncle who poured the cup.
local ZHENHAI = boss(
	"regent_long_zhenhai",
	"Long Zhenhai",
	"Regent of the Azure Throne",
	"regent_long_zhenhai",
	"gold",
	"sword",
	"Nine Dragons Bow",
	4300,
	104,
	36,
	116,
	"regent_long_zhenhai",
	"攝政"
)

StorylineActVI.episodes = {
	{
		id = "bz_ep1",
		actNumber = 6,
		number = 1,
		title = "The Ninety-Nine Steps",
		synopsis = "Every bell is ringing, and the stair out of the vault is not empty.",
		firstStage = 31,
		lastStage = 31,
		opening = {
			palace(
				"Every bell in the palace is ringing. On the stair above the vault, the voice has already gone back up."
			),
			shen("Nine and nine. That is the peal for an heir's return. He is ringing your own bells at you, boy."),
			yu("He kept my cup. He wants me to walk up and take it."),
			wei("You will. Not alone, and not at his pace. Listen. Under the bells."),
			palace(
				"Under the bells, boots. Forty pairs in step, coming down from the Vermilion Gate, and one voice calling time."
			),
			han("Old Guard, on me! General, the gate is yours. We closed it from the inside this time."),
		},
	},
	{
		id = "bz_ep2",
		actNumber = 6,
		number = 2,
		title = "An Arrangement",
		synopsis = "Eleven cells stand open, and the last Bai is keeping new company.",
		firstStage = 32,
		lastStage = 32,
		opening = {
			palace("The first vault stands open. Eleven cells, eleven doors off their hinges, and nobody in them."),
			lin("He took them. He took them and he left."),
			palace("On the landing above: red silk, a ring of keys, and beside Bai Wuchen a grey man with a ledger."),
			foe(
				QIN,
				"The Young Master has been reasonable. Eleven prisoners and the Lotus seat, for the name of one stair."
			),
			bai("I told him which stair you would climb. I was very precise. He wrote it down."),
		},
	},
	{
		id = "bz_ep3",
		actNumber = 6,
		number = 3,
		title = "What the Fire Wants",
		synopsis = "One sheet of paper can end a regency. Someone has brought a lamp.",
		firstStage = 33,
		lastStage = 33,
		opening = {
			palace(
				"The Hall of Records. Sixteen years of the Regent's edicts, shelved to the rafters. The far end is alight."
			),
			shen("The decree, girl. Paper does not care who is right. Keep it out of the smoke."),
			lin("It is inside my armour, against Mei Lan's tally. It burns after I do."),
			palace("An old man walks out of the smoke with a lamp, unhurried, as if between lessons."),
			yu("Tutor Pei."),
		},
	},
	{
		id = "bz_ep4",
		actNumber = 6,
		number = 4,
		title = "What the Bells Are For",
		synopsis = "Under nine silent bells, a boy on the bell frame and the guard sent to fetch him.",
		firstStage = 34,
		lastStage = 34,
		opening = {
			palace(
				"The Bell Court, below the Dragon Stair. Nine bronze bells, still swinging, silent. He stops under the largest."
			),
			mei(
				"You are nine years old and you have climbed the bell frame again. Come down, Highness. I will not ask twice."
			),
			yu(
				"I asked you what they were for. You said: one peal for dawn. Three for a death. Nine and nine for an heir."
			),
			mei("And you asked where I would stand, when they rang nine and nine for you."),
			yu("At the foot of the stair. Eyes front. A guard does not look up at a coronation."),
			mei(
				"So I said I would listen instead. I would count every stroke, and tell you after if they got it right."
			),
			yu("He rang them tonight, Mei Lan. To mock me. Eighty-one. I counted for you."),
			mei("Then they got it right, Highness. Whoever pulled the rope."),
			mei("Up you go. Eyes front. I will be listening."),
		},
	},
	{
		id = "bz_ep5",
		actNumber = 6,
		number = 5,
		title = "The Dragon Stair",
		synopsis = "Eighty-one steps of white jade, an empty throne, and an uncle with two cups.",
		firstStage = 35,
		lastStage = 35,
		opening = {
			palace(
				"The Dragon Stair. Eighty-one steps of white jade. On the highest, below an empty throne, a man is pouring wine."
			),
			foe(
				ZHENHAI,
				"Nephew. You are taller. Your father's shoulders, your mother's habit with doors. Sit. I kept your cup."
			),
			yu("I have had that vintage."),
			foe(ZHENHAI, "This one is only wine. I poisoned you once, Tianyu. I am not a man who repeats himself."),
			lin(
				"Stand up, Long Zhenhai. There is a decree and there is a tally, and I have carried both up every step."
			),
		},
	},
} :: { Episode }

StorylineActVI.specs = {
	{
		name = "The Ninety-Nine Steps",
		boss = TIE,
		minions = { "rogue_cultivator", "shadow_assassin", "rogue_cultivator", "mountain_bandit" },
		intro = {},
		reply = wei("Then you swore to a man, Tie Heng. I swore to a chair with a boy in it. Guard! Lock shields."),
		scene = {
			foe(
				TIE,
				"Forty gate sentries and a cashiered captain. The Regent's Oathsworn number three hundred, General."
			),
			foe(TIE, "We swore on his name, not the throne's. A decree binds the throne. It does not bind us."),
			han("Thirty-nine, Commander. One of mine is reading that decree aloud in your barracks."),
			wei("Then you swore to a man, Tie Heng. I swore to a chair with a boy in it. Guard! Lock shields."),
		},
		victory = wei("Thirty years, and tonight I looked up at that gate. Han Lie. You have earned back your tally."),
		outro = {
			han("The stair is held, General. Half the Oathsworn grounded their spears when they heard the decree."),
			wei("Read it again at every landing. Loudly. A palace is mostly ears."),
			lin("Bai Wuchen is gone. So are the keys to the first vault."),
			yu("Then he is where he said he would be, or he is not. We will know by the next landing."),
		},
		defeat = "Three hundred oaths, Highness. Yours was only ever a rumour.",
		rewards = { edicts = 3, coins = 15200, gems = 560 },
		spiritIron = true,
	},
	{
		name = "The Wrong Stair",
		boss = QIN,
		minions = { "shadow_assassin", "shadow_assassin", "blood_acolyte", "shadow_assassin" },
		intro = {},
		reply = bai("I sold you a stair. You never asked whether he was on it. Read your contracts, Master Qin."),
		scene = {
			foe(QIN, "East stair, third landing. My watchers are on every roof above it. All but the four I kept."),
			yu("This is the west stair."),
			bai("Is it? I have a poor head for directions. Grandmother despaired of me."),
			foe(QIN, "...You sold me the wrong stair."),
			bai("I sold you a stair. You never asked whether he was on it. Read your contracts, Master Qin."),
		},
		victory = bai(
			"Do not thank me. The eleven left by the east gate an hour ago. That was the price. This was the tip."
		),
		outro = {
			lin("You let us think you had sold him."),
			bai(
				"I did sell him. I hold the Regent's patent for the Lotus seat, sealed and witnessed. I delivered poorly."
			),
			yu("And if he had offered more?"),
			bai("Then you would be having a worse evening. Do not make me noble, Tianyu. It is an arrangement."),
			palace("He folds the patent into his sleeve. He does not give it back. Nobody asks him to."),
		},
		defeat = "East stair or west. In the end the Watch sees every roof.",
		rewards = { edicts = 3, coins = 16400, gems = 590 },
		spiritIron = true,
	},
	{
		name = "The Burning Archive",
		boss = PEI,
		minions = { "poison_disciple", "rogue_cultivator", "blood_acolyte", "rogue_cultivator" },
		intro = {},
		reply = lin("My sister died so this could be read aloud. Come and take it from me, old man."),
		scene = {
			foe(PEI, "Highness. You still stand with your weight on the left foot. I never could correct it."),
			foe(
				PEI,
				"I wrote the proclamation of your death. Good prose. The realm wept, and then for sixteen years it ate."
			),
			foe(
				PEI,
				"Try a regent and you try every minister who bowed. Give me the decree. Let a paper burn, not a court."
			),
			shen("You taught him a ruler reads everything twice, Yuanzhi. Even the pages that shame him."),
			lin("My sister died so this could be read aloud. Come and take it from me, old man."),
		},
		victory = lin("It is scorched at one corner. So was she. It still reads."),
		outro = {
			foe(PEI, "I told myself it was for the granaries. It is remarkable what a man can file under granaries."),
			yu("You will stand at the trial, Tutor. As a witness. You always said I should cite my sources."),
			shen("The records are saved. Mostly. History can spare a few of his birthday odes."),
			palace("Above them the bells stop, all at once. The silence is worse."),
		},
		defeat = "Ash keeps the peace, Highness. Go back to being mourned.",
		rewards = { edicts = 3, coins = 17800, gems = 620, shards = { heroId = "lin_mei", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "The Bell Court",
		boss = LU,
		minions = { "rogue_cultivator", "poison_disciple", "rogue_cultivator", "shadow_assassin" },
		intro = {},
		reply = yu("Then you owe me three strokes, Bellmaster. Stand aside. I will tell you when to ring them."),
		scene = {
			foe(LU, "I rang nine and nine because the Regent ordered it. Forty years I have rung what I was told."),
			foe(LU, "He left one more order. Three strokes, for a death, when you set foot on the Dragon Stair."),
			yu("You rang three for me once already."),
			foe(LU, "For an empty coffin. I knew by the bearers' steps. I rang them anyway."),
			yu("Then you owe me three strokes, Bellmaster. Stand aside. I will tell you when to ring them."),
		},
		victory = yu("Keep your rope, Lu Chen. The next peal you ring, you choose."),
		outro = {
			foe(
				LU,
				"He is at the top, Highness. On the last step, not the throne. In sixteen years he never once sat in it."
			),
			wei("Sixteen years of ruling from a step?"),
			shen("He has read the decree. A man can steal a chair and still be afraid of it."),
			mei("Eyes front, Highness."),
		},
		defeat = "Three strokes. As ordered.",
		rewards = { edicts = 4, coins = 19400, gems = 660 },
		spiritIron = true,
	},
	{
		name = "Bells Over the Azure Throne",
		boss = ZHENHAI,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "blood_acolyte" },
		intro = {},
		reply = yu("You asked me up for a drink, Uncle. I have come up for a trial."),
		scene = {
			foe(ZHENHAI, "I read it the night he wrote it. Tried, not crowned. My brother knew me rather well."),
			foe(
				ZHENHAI,
				"So I never took the crown. I took the work. Sixteen harvests and no war. Ask your granaries who ruled."
			),
			yu("You took a cup, a captain and a boy's name. You do not get to enter those under granaries."),
			foe(
				ZHENHAI,
				"The first form is the Regent's. The second I have not shown since your father and I were boys. Come."
			),
			yu("You asked me up for a drink, Uncle. I have come up for a trial."),
		},
		victory = yu("Tried, not crowned. Put the sword down, Uncle. Tonight that is the whole of the sentence."),
		outro = {
			foe(
				ZHENHAI,
				"You will not kill me. No. You are your father's son. That was always going to be the trouble with you."
			),
			yu(
				"The court sits at dawn. General Wei holds the gates and Tutor Pei will testify. You answer in daylight."
			),
			foe(ZHENHAI, "Then ask me now what they will not think to. How did I know to hunt a boy born that winter?"),
			shen("...He is right. The dead do not come back. Nobody searches forty sects for a thing that cannot be."),
			foe(
				ZHENHAI,
				"A letter came nine days after your funeral, unsigned. It named the hour you would be born again."
			),
			foe(
				ZHENHAI,
				"No dragon on it. A white crane in the wax, from west of the Nine Passes. I only ever held the knife."
			),
			palace(
				"The Bellmaster rings nine and nine, by his own choice. The capital wakes to it. Long Tianyu does not sit."
			),
			palace(
				"And from the west, beyond the passes, very faint, a bell that is not the palace's rings once in answer."
			),
		},
		defeat = "Sit, nephew. The cup has waited sixteen years. It can wait for the next of you.",
		rewards = { edicts = 8, coins = 24000, gems = 880 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActVI.specs == StorylineActVI.act.lastStage - StorylineActVI.act.firstStage + 1,
	"StorylineActVI: stage specs must cover the act's stage range"
)

return StorylineActVI
