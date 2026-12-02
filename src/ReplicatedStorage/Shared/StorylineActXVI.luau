--!strict

-- Storyline Act XVI "What the Well Forgets": stages 81-85 across five episodes, unlocked once Act XV is cleared.
-- Arc III, "The Lower Courts", continued.
--
-- Long Zhenhai was given one swallow of Mei Lan's refused bowl. It was poured for her, so it takes what she
-- would have put down: the prince. Pull that out of him and nothing else stays up (stage 81). Tang Lian assays
-- the dregs: the bowl held forty swallows, and the Blood Lotus is feeding the rest to the wells, so that a city
-- which forgets it bought itself is a vacant lot again (stage 82). Below, the queue has not moved because every
-- release wants a witness of record. Ah Yu signs as one to get Bai Wuchen off the shelf; a witness has no
-- interest, so he may never accuse his uncle (stage 83). He decides what can still reach a man who does not hold
-- his crimes: it will all be read, and the man will hear it (stage 84). At the river's head the Mother of the
-- Rooms says why: the court above has called for the Lotus's books. Mei Lan carries her own bowl home in a
-- kettle. Every well in the city goes bright: the Mirror is being uncovered (stage 85).
--
-- Mei Lan speaks as herself throughout.
--
-- Pure data registered by StorylineConfig, like StorylineActXV. StorylineService grants the first-clear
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

local StorylineActXVI = {}

StorylineActXVI.act = {
	number = 16,
	numeral = "XVI",
	title = "What the Well Forgets",
	glyph = "忘井",
	firstStage = 81,
	lastStage = 85,
}

local function ah(text: string): Line
	return { speaker = "Ah Yu", portrait = "ah_yu", side = "ally", text = text }
end
local function lin(text: string): Line
	return { speaker = "Lin Mei", sprite = "lin_mei", side = "ally", text = text }
end
local function wei(text: string): Line
	return { speaker = "General Wei", sprite = "general_wei", side = "ally", text = text }
end
local function bai(text: string): Line
	return { speaker = "Bai Wuchen", portrait = "bai_wuchen", faction = "blood", side = "ally", text = text }
end
-- Head of the Tang clan since Act III. Poison is a trade of exact measures.
local function tang(text: string): Line
	return { speaker = "Tang Lian", sprite = "tang_lian", side = "ally", text = text }
end
-- Herself.
local function captain(text: string): Line
	return { speaker = "Mei Lan", portrait = "mei_lan", side = "ally", text = text }
end
-- The Blood Lotus's auctioneer from Act XIV.
local function lotus(text: string): Line
	return {
		speaker = "Madam Hong Lian",
		sprite = "lotus_auctioneer_hong_lian",
		portrait = "lotus_auctioneer_hong_lian",
		faction = "blood",
		side = "enemy",
		text = text,
	}
end
-- The Regent, in his cell, after the soup. One short scene only.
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
	return { speaker = "The Lower Courts", side = "narrator", text = text }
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
local QING = boss(
	"cupbearer_qing_he",
	"Cupbearer Qing He",
	"Server of the Evening Rice",
	"cupbearer_qing_he",
	"blood",
	"fists",
	"One Swallow",
	3500,
	98,
	32,
	108,
	"cupbearer_qing_he",
	"青荷"
)
local JING = boss(
	"well_sister_jing_lian",
	"Sister Jing Lian",
	"Almoner of the Wells",
	"well_sister_jing_lian",
	"blood",
	"staff",
	"Thirty-Nine Swallows",
	3750,
	104,
	32,
	116,
	"well_sister_jing_lian",
	"井蓮"
)
local KU = boss(
	"registrar_ku_fang",
	"Registrar Ku Fang",
	"Keeper of Deposits",
	"registrar_ku_fang",
	"ink",
	"fan",
	"The Queue Does Not Move",
	3780,
	105,
	33,
	110,
	"registrar_ku_fang",
	"庫房"
)
local CHUAN = boss(
	"prior_wang_chuan",
	"Prior Wang Chuan",
	"Prior of the Still Lotus Rooms",
	"prior_wang_chuan",
	"blood",
	"sword",
	"No Case to Answer",
	3700,
	102,
	34,
	108,
	"prior_wang_chuan",
	"忘川"
)
-- The act boss: the head of the Still Lotus Rooms, above the auctioneer.
local YOU = boss(
	"mother_wu_you",
	"Mother Wu You",
	"Mother of the Still Lotus Rooms",
	"mother_wu_you",
	"blood",
	"staff",
	"Nothing to Ask About",
	4450,
	106,
	38,
	116,
	"mother_wu_you",
	"無憂"
)

StorylineActXVI.episodes = {
	{
		id = "wf_ep1",
		actNumber = 16,
		number = 1,
		title = "Whose City",
		synopsis = "His door is open. He has not run. He has made the bed, and he is very pleased to have visitors.",
		firstStage = 81,
		lastStage = 81,
		opening = {
			deep(
				"The cells. The door is open. Long Zhenhai has made the bed and is standing at the grating, looking at the piles with real interest."
			),
			regent(
				"Good morning. Forgive me. Whose city is this? It is very well propped. Somebody has gone to a great deal of trouble."
			),
			regent(
				"They say I am kept for a trial. I do hope the fellow did something. It would be a pity to hold a room this long for nothing."
			),
			deep(
				"Ah Yu does not answer. He has had sixteen years of things to say to this face. None of them is addressed to it now."
			),
			captain(
				"He stood at that grating and I told him he would live to hear it read. He is alive. He will hear it. I did not think to say: and know."
			),
			foe(
				QING,
				"Qing He, of the Rooms. I bring the evening rice. Last night there was soup with it. He was not forced. He was thirsty. That is all."
			),
		},
	},
	{
		id = "wf_ep2",
		actNumber = 16,
		number = 2,
		title = "Thirty-Nine",
		synopsis = "The Tang weigh everything. One swallow is gone from the bowl. It held forty.",
		firstStage = 82,
		lastStage = 82,
		opening = {
			deep(
				"A woman in Tang green has the Regent's rice bowl upside down on a square of white silk. She has not looked up in some time."
			),
			tang(
				"Tang Lian. I speak for the Tang. Lin Mei wrote: soup, and a man gone blank. Poison is my trade. This is not poison. It is exact."
			),
			tang("One swallow, by the dregs. A bowl of that pour holds forty. So. Where are the other thirty-nine?"),
			deep(
				"The Lantern Market. The well they dug by hand. A sister in red is lowering the bucket. Around her people stand at their own doors, lost."
			),
			captain(
				"I know that face. I wear it when I reach for the name. They are reaching for something and there is only the shape of it."
			),
			foe(
				JING,
				"Jing Lian, almoner. It is charity. One drop to a bucket. They wake lighter. They do not ask whose city it is. They never bought one."
			),
		},
	},
	{
		id = "wf_ep3",
		actNumber = 16,
		number = 3,
		title = "The Queue",
		synopsis = "Four thousand and eleven. He has had time to count. The man at the front is waiting for a signature.",
		firstStage = 83,
		lastStage = 83,
		opening = {
			deep(
				"Below. The Hall of Deposits. Shelves with no far wall, and the queue down the middle of them, patient, exactly where it was."
			),
			deep(
				"On a shelf at eye height, between a jar of somebody's winter and a child's first word, sits Bai Wuchen, cross-legged, very clean."
			),
			bai(
				"They dusted. Mei Lan said count something. I counted the queue. Four thousand and eleven. Then I asked the man at the front why."
			),
			bai(
				"Every release wants a witness of record to say the debt is done. The court's own went on a year ago. There has been one since. Me."
			),
			captain("And you struck yourself. For him. So nothing leaves these shelves. Not a winter. Not you."),
			foe(
				KU,
				"Ku Fang, Registrar of Deposits. The queue does not move without a witness. I do not make witnesses. I am told one came in by the stair."
			),
		},
	},
	{
		id = "wf_ep4",
		actNumber = 16,
		number = 4,
		title = "No Case to Answer",
		synopsis = "No accused who remembers. No complainant. And the nephew has signed away the right to ask.",
		firstStage = 84,
		lastStage = 84,
		opening = {
			deep(
				"The Bell Court, propped on beams. The spring trial was to be held here. Someone has set out benches. A prior in red is sitting on one."
			),
			foe(
				CHUAN,
				"Wang Chuan, Prior of the Rooms. I have come to save you a morning. There is no trial. Count the parties with me."
			),
			foe(
				CHUAN,
				"The accused does not hold the act. The injured boy drank and went on. And the nephew is a witness now. A witness may not accuse."
			),
			bai("She has counted correctly. I hate it when they count correctly."),
			captain(
				"Ah Yu. I promised that man a reading. I will keep it or break it on your word. Not as your guard. Because it was your cup."
			),
			ah(
				"Give me a moment. I have wanted this since I was sixteen, and I have just found out what I wanted was him knowing."
			),
		},
	},
	{
		id = "wf_ep5",
		actNumber = 16,
		number = 5,
		label = "Finale",
		title = "The River's Head",
		synopsis = "The Dragon left the rivers running one year. The year is nearly up. Someone is waiting at the spring with a bowl.",
		firstStage = 85,
		lastStage = 85,
		opening = {
			deep(
				"The river's head, above the city. The Dragon left it running one year, as a courtesy. The year is nearly up. The water is low and clear."
			),
			deep(
				"On the stone lip of the spring sits an old woman in plain white, a red lotus pinned at the collar, a bowl in her lap. Thirty-eight swallows."
			),
			foe(
				YOU,
				"Wu You. The Rooms call me Mother. Hong Lian holds a hammer for me. The Abbess kept a lake for me. You have been meeting my hands."
			),
			tang(
				"One bowl in a river that every well drinks from. By my measure the whole city has reached for a name by tomorrow noon."
			),
			captain(
				"That bowl was poured for me, Mother. I set it down. I did not give it away. I should like it back."
			),
			foe(YOU, "You refused a mercy, child. I only mean to share it out."),
		},
	},
} :: { Episode }

StorylineActXVI.specs = {
	{
		name = "The Open Door",
		boss = QING,
		minions = { "mountain_bandit", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah("Then you gave a guilty man the one thing I could not take from him. Put down the tray, Cupbearer."),
		scene = {
			foe(
				QING,
				"One swallow. The bowl was poured for the Captain, so it takes what she would have put down. The palace. The prince. That night."
			),
			lin("He does not know what city he is in. That is more than a prince."),
			foe(
				QING,
				"Is it? Take the boy and the feast out of that man and see what stands. The regency. The chair. Every day after. It was all built on one cup."
			),
			wei("Sir. He asked me to thank whoever drove the piles. I did not know where to look."),
			ah("He is happy. I walked in ready for anything he could say, and he asked if I had eaten."),
			captain("Do not go near the grating again today. Not for his sake. I watched your face. Once is enough."),
			ah("Then you gave a guilty man the one thing I could not take from him. Put down the tray, Cupbearer."),
		},
		victory = wei(
			"I have guarded that man and wished him dead most mornings. He said good night to me. I said it back. God help me."
		),
		outro = {
			foe(
				QING,
				"You cannot try him. Ask your clever friend. Oh. He is on a shelf. Ask anyone. A man answers for what he holds."
			),
			lin("Then give it back to him. There must be a way. Granny Meng warmed a cup after sixteen years."),
			foe(
				QING,
				"Warmed. Not unpoured. Nobody has ever been handed a memory back. The Rooms asked. We like to know what a thing costs."
			),
			ah("He took one swallow. Where is the rest of the bowl?"),
			foe(QING, "With the Rooms. Abandoned goods, lawfully claimed. Not my table. I only carry."),
			captain(
				"It was mine. I can feel where the name was, and now I know where it went. Into him. He is carrying my forgetting and he likes it."
			),
		},
		defeat = "One swallow, Highness. He was only thirsty.",
		rewards = { edicts = 3, coins = 1285000, gems = 42400 },
		spiritIron = true,
	},
	{
		name = "The Lantern Market Well",
		boss = JING,
		minions = { "shadow_assassin", "mountain_bandit", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"They dug that well with their hands. You do not get to tell them it was always there. Step back from the rope."
		),
		scene = {
			foe(JING, "Ask her what she paid for her house. Go on."),
			deep(
				"An old woman with a kettle stands at the fourth door of a street that left. She looks at Mei Lan politely. She does not know her."
			),
			captain(
				"...I carried you out on my back. You gave me that kettle's sister. You said the house had never let you down."
			),
			tang(
				"A drop is not a swallow. It takes the top off what she would have put down. The last of it. The piles. The sale. Her."
			),
			lin("Bai would say it better. So they forget the sale. And a thing nobody remembers buying..."),
			ah(
				"They dug that well with their hands. You do not get to tell them it was always there. Step back from the rope."
			),
		},
		victory = tang(
			"Cap this well. Nobody drinks from it for nine days. I will mark the others. I shall want chalk, and a boy who can run."
		),
		outro = {
			foe(
				JING,
				"One well. There are two hundred. And we are not pouring into wells any more. Mother has thought of something with fewer buckets."
			),
			lin("Why? What does a cult want with a city that cannot remember buying itself?"),
			tang("That one is not chemistry. But a house the owners forget they own is a house nobody owns."),
			wei(
				"A vacant lot. Sold to the occupants, and the occupants do not know it. Sir, they could call the auction again by the week's end."
			),
			captain(
				"She did not know me. It is a small thing. I had one person in this city who gave me something, and she looked at me like a stranger."
			),
			tang(
				"I can measure it. I cannot argue what it means in a court. You had a man for that. Go and get him. I will hold the wells."
			),
		},
		defeat = "Charity, Highness. You will wake lighter.",
		rewards = { edicts = 3, coins = 1386000, gems = 44700, shards = { heroId = "tang_lian", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "The Hall of Deposits",
		boss = KU,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"I have read it. Give me the brush, Registrar. Then stand away from his shelf. The queue is about to move."
		),
		scene = {
			foe(
				KU,
				"The bench found you a witness to yourself. That is of record. Sign here and you are the court's. Every release in this hall is yours to attest."
			),
			foe(
				KU,
				"Read the clause first. A witness has no interest. He does not accuse. He does not judge. He says what was so, and he may not lie."
			),
			bai(
				"Do not. I wrote that clause. You sign, and you can never stand up in spring and say: this man killed me. Only: I saw a cup."
			),
			ah("He cannot be tried anyway."),
			bai(
				"Not today. Things change. I am a Bai, we live on things changing. Leave me here. I am dusted weekly. I mean it. Do not pay that."
			),
			captain(
				"He will pay it. He was always going to. I only want it said aloud what it is. It is the accusation. It is the last thing he had of that night."
			),
			ah(
				"I have read it. Give me the brush, Registrar. Then stand away from his shelf. The queue is about to move."
			),
		},
		victory = bai(
			"You absolute fool. ...I am going to be insufferable about this for the rest of my life. I wanted you to have notice."
		),
		outro = {
			deep(
				"Ah Yu signs. He says: the debt is done. The man at the front of the queue takes one step. Then the next. Four thousand and eleven."
			),
			deep(
				"All down the hall, shelves empty. A winter goes out of its jar. A first word goes home. Bai Wuchen climbs down, stiff, and bows."
			),
			foe(
				KU,
				"A year. I had forgotten the sound of feet. ...Witness. The court above will have heard that. It listens for queues."
			),
			bai(
				"I am not of record now. I have an interest and I can lie. Do you know what that makes me? Counsel. God help every bench in the land."
			),
			captain("Ah Yu. Say something that is not so. Anything. Say it is raining."),
			ah("...I cannot. I opened my mouth for it and it would not come. It is not raining, Mei Lan."),
		},
		defeat = "No witness. The queue does not move.",
		rewards = { edicts = 3, coins = 1490000, gems = 47200 },
		spiritIron = true,
	},
	{
		name = "The Bell Court",
		boss = CHUAN,
		minions = { "rogue_cultivator", "shadow_assassin", "mountain_bandit", "shadow_assassin" },
		intro = {},
		reply = ah(
			"There is a reading, Prior. In this court, in spring, every line. Get off that bench. It is for the city."
		),
		scene = {
			ah(
				"I cannot punish him. I looked for the man who poured, and there is a stranger in his coat who asks if I have eaten."
			),
			ah(
				"And I will not let him go. The city he took is outside that grating. He does not hold it. It still happened. They hold it."
			),
			ah(
				"So it is read. All of it. I say what I saw, because that is all I may do now. Bai asks the questions. The city sits as the bench."
			),
			bai("For the occupants, against the record. I accept. My fee is that nobody stops me talking."),
			foe(CHUAN, "And the old man? He will sit there smiling."),
			ah(
				"He will sit there and hear it. At the end he will ask whose crimes they were. And I cannot lie. That is the sentence. It is the only one left."
			),
			captain(
				"Then my promise stands as I made it. He lives to hear it read. I see to it. I never said it would be kind. I am glad I did not."
			),
			ah(
				"There is a reading, Prior. In this court, in spring, every line. Get off that bench. It is for the city."
			),
		},
		victory = bai(
			"First appearance as counsel and opposing counsel was carried out. I should like that entered. Somebody is of record. Enter it."
		),
		outro = {
			foe(
				CHUAN,
				"Read to whom? Tomorrow nobody on those benches will know there was a prince. Mother is at the river's head. One bowl. Every well."
			),
			tang("She is right. I have capped nine wells. They all draw from the one spring. I cannot cap a river."),
			deep(
				"That night a lamp burns in the guardroom until dawn. Mei Lan is writing. The log of the Guard, a new book, a small neat hand."
			),
			captain(
				"Everything I have of him. The night post. The bad order. That he hit with his shoulder. I am writing round the hole where the name was."
			),
			captain(
				"Soup takes what is in a head. It does not take ink. If she gets the river, somebody will find this, and know there was a boy."
			),
			ah("Read me a line."),
			captain(
				"'He was nine and would not go to bed, and the duty officer did not mind as much as she said.' Entered. It is the truth. I write it down."
			),
		},
		defeat = "No accused. No complainant. No case.",
		rewards = { edicts = 4, coins = 1605000, gems = 50000 },
		spiritIron = true,
	},
	{
		name = "The River's Head",
		boss = YOU,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "mountain_bandit" },
		intro = {},
		reply = ah(
			"I saw what you did, Mother. I will say so wherever I am asked. That is all I am now. Mei Lan. Go and get your bowl."
		),
		scene = {
			foe(
				YOU,
				"Nine hundred years we collected for the Dragon. Every Long, by cup or fever. We kept books. We were proud of the books."
			),
			foe(
				YOU,
				"Then your queue moved. The court above heard feet. It has called for the accounts of every collector under its roof. All of ours."
			),
			foe(
				YOU,
				"A killing nobody remembers has no complainant. A city that never had a prince was never robbed of one. There would be nothing to ask about."
			),
			bai(
				"She is not hiding a crime. She is abolishing the victim. As counsel, I find that obscene. As a Bai, I am taking notes."
			),
			foe(YOU, "And it is kind. Look at Zhenhai. He sleeps. When did you last sleep, Captain? Either of you?"),
			captain(
				"Not well. I would not trade it. The nights I do not sleep, I am remembering someone. That is not a sickness, Mother. Give me the bowl."
			),
			foe(
				YOU,
				"The first form is the Mother's. The second is what the Rooms forgot on purpose. Do not look at it too long."
			),
			ah(
				"I saw what you did, Mother. I will say so wherever I am asked. That is all I am now. Mei Lan. Go and get your bowl."
			),
		},
		victory = captain(
			"Not a drop gone. I had steadier hands at a door, but not by much. Somebody hand me the kettle."
		),
		outro = {
			deep(
				"Mei Lan pours thirty-eight swallows into an old woman's kettle and ties the lid down with a bootlace. It is hers. She will carry it."
			),
			captain(
				"It was poured for me. Nobody else is to have it, and I am not having it either. I carry things now. This is one more."
			),
			foe(
				YOU,
				"You stopped a kindness. You did not stop the court. It has our books or it has not. It does not need them. It has the Mirror."
			),
			foe(
				YOU,
				"The Mirror Terrace does not ask what a man remembers. It shows what he did. To him. To everyone standing near. It is being uncovered."
			),
			lotus(
				"Mother. I had the books brought up for the court. All of them. I held a hammer nine hundred years. I am tired of holding things."
			),
			wei(
				"Sir. The wells. All two hundred. They have gone still and very bright. People are looking down and not seeing their faces."
			),
			captain("Do not look, Ah Yu. ...I looked. Noon. Four letters. It shows it very neatly."),
			deep(
				"In the cells a man with no name for himself looks down into his water cup. For the first time since the soup, he has stopped smiling."
			),
		},
		defeat = "Nothing to ask about. Sleep, child.",
		rewards = { edicts = 8, coins = 1940000, gems = 65900 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActXVI.specs == StorylineActXVI.act.lastStage - StorylineActXVI.act.firstStage + 1,
	"StorylineActXVI: stage specs must cover the act's stage range"
)

return StorylineActXVI
