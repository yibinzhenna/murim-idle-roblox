--!strict

-- Storyline Act XI "A Bid in Vermilion": stages 56-60 across five episodes, unlocked once Act X is cleared.
-- It opens Arc II, "The Four Landlords".
--
-- The Azure Dragon has gone and the capital's land has no name on it. Lady Dan Zhu, envoy of the Vermilion Bird,
-- comes to bid: Ah Yu emperor in name, no debt. Her assessor values the city as it stands, and she sees that
-- Mei Lan casts no shadow (stage 56). Tang Gang rides up from the south with what "no debt" means: the Bird is
-- paid in advance, in years (stage 57). Bai Wuchen, witness of record, is called to attest the vacancy and
-- cannot be clever without unwitnessing the sale that keeps Ah Yu alive (stage 58). One short cell scene with
-- the Regent, then the offer: one line in the Red Register writes Mei Lan back into the books, for the city.
-- She refuses for herself (stage 59). The bid is read, the city answers, and the envoy burns (stage 60). By
-- firelight Mei Lan has a shadow. It points west, where the White Tiger does not bid.
--
-- Mei Lan speaks as herself throughout: present, in no book and on no wheel.
--
-- Pure data registered by StorylineConfig, like StorylineActX. StorylineService grants the first-clear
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

local StorylineActXI = {}

StorylineActXI.act = {
	number = 11,
	numeral = "XI",
	title = "A Bid in Vermilion",
	glyph = "朱標",
	firstStage = 56,
	lastStage = 60,
}

-- He gave the name back at the end of Act X.
local function ah(text: string): Line
	return { speaker = "Ah Yu", portrait = "ah_yu", side = "ally", text = text }
end
local function lin(text: string): Line
	return { speaker = "Lin Mei", sprite = "lin_mei", side = "ally", text = text }
end
local function shen(text: string): Line
	return { speaker = "Elder Shen", sprite = "elder_shen", side = "ally", text = text }
end
local function wei(text: string): Line
	return { speaker = "General Wei", sprite = "general_wei", side = "ally", text = text }
end
local function bai(text: string): Line
	return { speaker = "Bai Wuchen", portrait = "bai_wuchen", faction = "blood", side = "ally", text = text }
end
-- The Tang Clan's chain warden, up from the south.
local function gang(text: string): Line
	return { speaker = "Tang Gang", sprite = "tang_gang", side = "ally", text = text }
end
-- Herself: no shadow, sore feet.
local function captain(text: string): Line
	return { speaker = "Mei Lan", portrait = "mei_lan", side = "ally", text = text }
end
-- The Regent, in his cell awaiting trial. One short scene only.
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
local function deep(text: string): Line
	return { speaker = "The Vacant City", side = "narrator", text = text }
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
local SUI = boss(
	"assessor_chi_sui",
	"Assessor Chi Sui",
	"Assessor of the Southern Court",
	"assessor_chi_sui",
	"gold",
	"spear",
	"Valued As It Stands",
	3500,
	98,
	32,
	108,
	"assessor_chi_sui",
	"估價"
)
local LIAN = boss(
	"bursar_huo_lian",
	"Bursar Huo Lian",
	"Paymaster of Ash",
	"bursar_huo_lian",
	"blood",
	"fists",
	"Paid in Advance",
	3750,
	104,
	32,
	116,
	"bursar_huo_lian",
	"預支"
)
local ZHUO = boss(
	"counsel_yan_zhuo",
	"Counsel Yan Zhuo",
	"Advocate for the South",
	"counsel_yan_zhuo",
	"gold",
	"fan",
	"Leading the Witness",
	3650,
	102,
	33,
	110,
	"counsel_yan_zhuo",
	"訟師"
)
local BI = boss(
	"scribe_zhu_bi",
	"Scribe Zhu Bi",
	"Brush of the Red Register",
	"scribe_zhu_bi",
	"blood",
	"staff",
	"Entered in Red",
	3700,
	102,
	34,
	108,
	"scribe_zhu_bi",
	"朱筆"
)
-- The act boss. She speaks from the first stage; she fights in the last.
local ENVOY = boss(
	"vermilion_envoy_dan_zhu",
	"Lady Dan Zhu",
	"Envoy of the Vermilion Bird",
	"vermilion_envoy_dan_zhu",
	"blood",
	"fan",
	"Nine Hundred Summers",
	4400,
	105,
	38,
	116,
	"vermilion_envoy_dan_zhu",
	"朱雀"
)

StorylineActXI.episodes = {
	{
		id = "vb_ep1",
		actNumber = 11,
		number = 1,
		title = "About the Vacancy",
		synopsis = "A woman in vermilion is sitting on the gate-keeper's stool, eating his oranges.",
		firstStage = 56,
		lastStage = 56,
		opening = {
			deep(
				"Noon at the south gate. The dragons are gone from the lintel. The stone where they were is paler, like skin under a ring."
			),
			deep(
				"She has not waited to be let in. She is sitting on the gate-keeper's stool, in vermilion, eating his oranges."
			),
			foe(
				ENVOY,
				"Dan Zhu, envoy of the Vermilion Bird. I have come about the vacancy. You are the boy who evicted the landlord. You look tired."
			),
			ah("The city is not vacant. There are four hundred thousand people in it."),
			foe(
				ENVOY,
				"Fixtures. I meant the land. No name on it since yesterday. Behind me a man is measuring your wall. Do not mind him."
			),
			bai(
				"She has an assessor. I have always wanted an assessor. Ah Yu, whatever she offers, do not say yes, no, or 'perhaps'."
			),
		},
	},
	{
		id = "vb_ep2",
		actNumber = 11,
		number = 2,
		title = "Paid in Advance",
		synopsis = "Every lantern in the southern quarter has turned red. Nobody remembers buying oil.",
		firstStage = 57,
		lastStage = 57,
		opening = {
			deep(
				"The Lantern Market, the southern quarter. Overnight every lantern has turned red, and nobody remembers buying oil."
			),
			deep(
				"A man built like a gatepost is waiting by the well, a chain over his shoulder and six days of road on him."
			),
			gang(
				"Tang Gang, of the Tang Clan. From the south. I rode six days to say one thing. Do not take the lady's oranges."
			),
			ah("We know your clan's needles and your physician. What happened in the south?"),
			gang(
				"Nothing happened. Best harvest in sixty years. Forges never cold. Nobody owes anybody. And my uncle is forty and looks eighty."
			),
			gang(
				"She does not lend. She is paid in advance. You get it all at once, very bright. Then you are ash, and the ash is hers."
			),
		},
	},
	{
		id = "vb_ep3",
		actNumber = 11,
		number = 3,
		title = "Standing",
		synopsis = "A summons on red paper, addressed to the Witness of Record. He reads it standing up.",
		firstStage = 58,
		lastStage = 58,
		opening = {
			deep(
				"A summons comes to the old Bai counting-house, on red paper, addressed to the Witness of Record. He reads it standing up."
			),
			bai(
				"It appears I have standing. In landlord law. A witness of record may be called by any of the four, to attest the land is vacant."
			),
			bai(
				"If I attest, her bid is lawful. If I refuse, I am in contempt of a bird. I have been in contempt of most things. Never a bird."
			),
			shen("And if you simply lie?"),
			bai(
				"Elder, I have lied to magistrates, creditors and my grandmother. A witness of record cannot. I tried this morning. Nothing came out."
			),
			deep(
				"The hearing is in the Hall of Petitions. The Dragon Throne has been carried out. A red perch stands where it was."
			),
		},
	},
	{
		id = "vb_ep4",
		actNumber = 11,
		number = 4,
		title = "The Red Register",
		synopsis = "One line in a small red book: a name, a year of birth, a shadow. For a city.",
		firstStage = 59,
		lastStage = 59,
		opening = {
			deep(
				"The cells, the night before the bid. He has brought no guard. Long Zhenhai has been allowed a lamp and the evidence against him."
			),
			regent(
				"A lady will make you Emperor for nothing, they say. And put your dead guard back among the living. For a city you do not own."
			),
			ah("You sold everything for a chair once. I came to ask what it is like. Afterwards."),
			regent(
				"You see how well I look. Take it, nephew. I did. I am told my trial is in the spring. I am reading ahead."
			),
			deep(
				"The Bell Court, dawn. Dan Zhu has set a small red book on the rim of the bell. Mei Lan is on watch. She casts nothing on the wall."
			),
			foe(
				ENVOY,
				"One line, Captain. A name, a year of birth, a shadow, a turn on the wheel. He need only say the land is my lady's."
			),
		},
	},
	{
		id = "vb_ep5",
		actNumber = 11,
		number = 5,
		label = "Finale",
		title = "The Bid",
		synopsis = "The whole city has come to the south gate, because nobody told it not to.",
		firstStage = 60,
		lastStage = 60,
		opening = {
			deep(
				"The third day. The whole city has come to the south gate, because nobody told it not to. Dan Zhu stands on the gate tower."
			),
			foe(
				ENVOY,
				"The bid of the Vermilion Bird for the vacant land. An emperor, no debt, summers without end. Witness, is it lawfully made?"
			),
			bai(
				"Lawfully made. For the record, the occupants are present. All of them. It took arranging. I sent Mo Gu round with a gong."
			),
			ah(
				"You heard her. You saw the lanterns. I am nobody's emperor and I own nothing here. It is yours to answer. Not mine."
			),
			deep(
				"Four hundred thousand people do not shout. A grandmother in a borrowed cloak says 'No', quite quietly. Then the rest."
			),
			foe(
				ENVOY,
				"...Occupants. Answering. In nine hundred years of conveyancing. Very well. Then my lady does not buy. She nests."
			),
		},
	},
} :: { Episode }

StorylineActXI.specs = {
	{
		name = "The South Gate",
		boss = SUI,
		minions = { "mountain_bandit", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"Take your cord off my gate, Assessor. Nothing here is 'as it stands'. We are still standing it up."
		),
		scene = {
			foe(
				SUI,
				"Wall, nine li, sound. Wells, four hundred. Bells, one, no tongue. Persons, assorted. I value as it stands. Do stand still."
			),
			foe(
				ENVOY,
				"My lady's terms. You, Emperor. In name, with the hat. No deed under any mountain, no clause, no debt. She does not lend."
			),
			captain("He gave a name back yesterday. He has barely had time to miss it."),
			foe(
				ENVOY,
				"...Oh. How untidy. Your guard stands in full noon and the ground has not noticed. Assessor, do not list her. She is not there."
			),
			deep(
				"Everyone looks down. Lin Mei's shadow. Shen's. The stool's. Where Mei Lan stands the paving is simply bright."
			),
			captain("I had noticed. I was hoping to mention it myself. At a better time. Possibly never."),
			foe(
				SUI,
				"One guard, unlisted. One prince, no name. I shall put red cord round the lot and value it by weight."
			),
			ah("Take your cord off my gate, Assessor. Nothing here is 'as it stands'. We are still standing it up."),
		},
		victory = lin(
			"He valued me at two strings of cash. I have broken his measuring rod. I should like that listed."
		),
		outro = {
			foe(
				ENVOY,
				"Keep him, he is only arithmetic. I lodge at the Lantern Market. In three days my lady's bid is read at this gate. Think."
			),
			wei(
				"Sir. The gauge at the east sluice is down a hand since yesterday. The Dragon said a year of river. It did not say a full one."
			),
			shen(
				"A year of river, running out like a cracked jar. And a lady with oranges. I preferred the debt collectors. They were plain."
			),
			captain(
				"Do not look at the ground, little one. It is only a shadow. I did without a whole wheel for sixteen years."
			),
			lin("I am not looking at the ground. I am looking at you. I am checking you are warm. ...You are warm."),
		},
		defeat = "Valued, as it stands. Two strings of cash.",
		rewards = { edicts = 3, coins = 121000, gems = 3900 },
		spiritIron = true,
	},
	{
		name = "The Lantern Market",
		boss = LIAN,
		minions = { "blood_acolyte", "poison_disciple", "blood_acolyte", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"She was not told the price. Nobody in this market was. Lid on, Bursar, or Tang Gang puts it on with you inside."
		),
		scene = {
			foe(
				LIAN,
				"Free oil. Free rice. Free charcoal, with the Southern Court's compliments. No ledger, see? Not a brush in the building."
			),
			bai(
				"No ledger. In sixty winters of owing, my family never once feared a thing with a ledger. You can read a ledger."
			),
			foe(
				LIAN,
				"The young master understands. Debt is so slow. My lady takes her share off the far end, where you were not using it."
			),
			deep(
				"An old woman is warming her hands at the Bursar's brazier. She was not an old woman when she sat down."
			),
			gang("That. That is my uncle's face. Step back from the fire, Grandmother. Bursar. Put the lid on it."),
			foe(
				LIAN,
				"She is warm for the first time this winter. Ask her if she wants it back. They never do. That is the beauty of it."
			),
			ah(
				"She was not told the price. Nobody in this market was. Lid on, Bursar, or Tang Gang puts it on with you inside."
			),
		},
		victory = gang(
			"Chains hold a furnace door shut. That is all they were ever for. Somebody give the grandmother my cloak."
		),
		outro = {
			deep(
				"The lanterns go back to yellow, one street at a time. The old woman does not get the years back. Ash does not go back in."
			),
			gang(
				"I will stay. The Tang forges are hers already. I should like to stand somewhere that is still deciding."
			),
			foe(
				LIAN,
				"A gift refused. That is noted. Oh, we do keep one book. The Red Register. It is not for debts. It is for who exists."
			),
			captain("...Who exists."),
			foe(LIAN, "The envoy saw you at the gate, Captain. She has been sharpening a brush ever since. Good day."),
		},
		defeat = "Warm, at last. No charge. That was earlier.",
		rewards = { edicts = 3, coins = 130000, gems = 4110, shards = { heroId = "tang_gang", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "The Hall of Petitions",
		boss = ZHUO,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah("Then be accurate. You are good at that too. Counsel. He has answered. Stop leading my witness."),
		scene = {
			foe(
				ZHUO,
				"Witness. You saw the clause struck. You saw the Dragon rise. Is there a name on this land today? Yes or no."
			),
			bai(
				"No name. There are, however, four hundred thousand occupants, and in the Bai family's long experience, occupancy is..."
			),
			foe(
				ZHUO,
				"Strike that. The witness will say what he saw, not what he thinks. A witness who argues can be struck from the record."
			),
			bai("Struck. And what I witnessed?"),
			foe(
				ZHUO,
				"Unwitnessed. The sale you swore to becomes a loan again. Loans are called. I believe the young man behind you is breathing one."
			),
			deep("Bai Wuchen says nothing. His fan is open. It is not moving. Nobody here has ever seen it not move."),
			bai(
				"...Ah Yu. I cannot be clever in here. If I am clever, you die. I have not got anything else. I am only clever."
			),
			ah("Then be accurate. You are good at that too. Counsel. He has answered. Stop leading my witness."),
		},
		victory = bai(
			"For the record: my hands are shaking. Entered as seen. Nobody is to mention it. Elder Shen, you are smiling."
		),
		outro = {
			bai(
				"For the record. No name on the land: attested. Four hundred thousand occupants, none consulted: also attested. Write both."
			),
			foe(
				ZHUO,
				"...Entered. Both. You have made the vacancy lawful and the bid awkward. My lady will find that very like you."
			),
			shen(
				"You were frightened, and you stood there and counted, correctly, out loud. Boy, that is the only courage I ever trusted."
			),
			captain("I stood behind you with a hand on my sword. It would not have helped. I did it anyway. Habit."),
			bai("I was terrified. I should like it noted that I was terrified in a very good coat."),
			foe(
				ZHUO,
				"One thing, witness. You are on all four rolls now. The south asks. The west does not send red paper. Look in your sleeve."
			),
			deep(
				"In his sleeve, a strip of white silk he did not put there. One word on it, cut, not written: ATTEND."
			),
		},
		defeat = "Struck from the record. And everything he saw.",
		rewards = { edicts = 3, coins = 140000, gems = 4340 },
		spiritIron = true,
	},
	{
		name = "One Line in Red",
		boss = BI,
		minions = { "blood_acolyte", "shadow_assassin", "blood_acolyte", "poison_disciple" },
		intro = {},
		reply = ah(
			"She said no. That was the word you wanted. Scribe, put the brush down. Nobody is written anywhere today."
		),
		scene = {
			foe(
				BI,
				"The brush is wet. Mei Lan, captain of the guard, born the year of the long rains. The line is ready. I only want the word."
			),
			ah(
				"She stood sixteen years at a door for me. She has feet that hurt and no shadow. And I can mend it with one word."
			),
			lin("Then say it. I am sorry. I know what it costs. Say it anyway. I have had her back for four days."),
			captain("Little one. No."),
			captain(
				"Ah Yu. Look at me, not the book. You gave back a name to keep these people. You do not then spend them on me."
			),
			ah("You spent a turn of the wheel on me. Nobody asked me either."),
			captain(
				"I spent what was mine. That is the whole difference, and you know it. That is an order. My first. I find I like giving them."
			),
			foe(
				BI,
				"Touching. But the envoy said 'on approval'. I enter her now, and you may return her if unsatisfied. Hold still, Captain."
			),
			ah(
				"She said no. That was the word you wanted. Scribe, put the brush down. Nobody is written anywhere today."
			),
		},
		victory = captain(
			"He tried to write my name. I caught the brush. Sixteen years at a door. I do know how to stop a thing coming through."
		),
		outro = {
			deep(
				"The red book lies shut on the bell's rim. Lin Mei has not spoken. She is holding Mei Lan's sleeve, the way she did at six."
			),
			lin(
				"I would have sold the city. Just then. I want that known. I am not sorry, and I am glad you are both better than me."
			),
			captain(
				"You are not worse. You are younger. I am not in a book. I am here. Pinch me. There. It hurts. That will do me."
			),
			ah(
				"I wanted to say yes. I still do. I will want to tomorrow. Somebody stand near me when the bid is read."
			),
			bai(
				"I shall. As witness. If you say yes I shall attest, accurately, that you did not mean it. It is a new skill. I dislike it."
			),
			foe(
				BI,
				"Refused. Twice. Then it is no longer a purchase. The envoy has a second set of instructions. They are shorter."
			),
		},
		defeat = "Entered. In red. On approval.",
		rewards = { edicts = 4, coins = 151000, gems = 4600 },
		spiritIron = true,
	},
	{
		name = "The South Gate Tower",
		boss = ENVOY,
		minions = { "blood_acolyte", "shadow_assassin", "blood_acolyte", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"Beside you. I am done being stood in front of. Lady Dan Zhu. The answer was no. Come down off the gate and hear it closer."
		),
		scene = {
			foe(
				ENVOY,
				"A city is only kindling that has not been asked. I was sent with oranges and with fire. You have declined the oranges."
			),
			gang("I told them. Six days' ride. Nobody listens to the big one."),
			foe(
				ENVOY,
				"The first form is the envoy. Burn her, and see what stands up out of the ash. My lady is fond of that part."
			),
			captain(
				"She will go for him first. They always do. Behind me, Ah Yu. That is not an order. It is only where you stand."
			),
			ah(
				"Beside you. I am done being stood in front of. Lady Dan Zhu. The answer was no. Come down off the gate and hear it closer."
			),
		},
		victory = ah(
			"The fire is out. Count the roofs. Then count the people. Count, I said. Nobody here is to be valued again."
		),
		outro = {
			deep(
				"She burns down to ash on the gate tower and stands up out of it, twice. The third time she stays sitting, and laughs."
			),
			foe(
				ENVOY,
				"Withdrawn. The south bid politely and was refused politely, by occupants. My lady will dine out on it for a century."
			),
			foe(ENVOY, "One thing. It is not a gift. I only noticed it. By firelight, Captain. Look down."),
			deep(
				"Mei Lan looks down. In the light of the burning tower there is a shadow at her feet. Thin as a brush-stroke. Nobody wrote it."
			),
			captain("...Oh. That is. Hm. Little one, do not cry. You will set me off, and I am on duty."),
			lin("You are not on duty. You have not been on duty for four days. Sit down."),
			foe(
				ENVOY,
				"Do not thank me. Watch it. It does not point away from the fire. It points west. Everything will, shortly."
			),
			foe(
				ENVOY,
				"I came with terms. The White Tiger has never bid for anything. It takes possession. Your witness has his summons already."
			),
			bai("ATTEND. Yes. I had hoped it was from a tailor."),
			wei(
				"Sir. The armoury. Every blade is out of its rack and lying on the floor. Nobody touched them. They all point the same way."
			),
			deep(
				"In his cell a man looks up from his reading. The bars of the grating have begun, very faintly, to ring."
			),
		},
		defeat = "Then she nests. It is a fine city. It will burn for years.",
		rewards = { edicts = 8, coins = 183000, gems = 6060 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActXI.specs == StorylineActXI.act.lastStage - StorylineActXI.act.firstStage + 1,
	"StorylineActXI: stage specs must cover the act's stage range"
)

return StorylineActXI
