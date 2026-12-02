--!strict

-- Storyline Act XIX "The Tenth Room": stages 96-100 across five episodes, unlocked once Act XVIII is cleared.
-- It closes Arc III, "The Lower Courts".
--
-- Rooms are counted from the bottom: the Tenth Room is behind Saltdeep's Tenth Gallery. Mei Lan's pledged turn
-- of the wheel came loose when Ah Yu attested that the debt was done (Act XVI), so it is hers again, unspent,
-- and the Room has chalked the boy who drank beside it (stage 96). The nursery holds the first Emperor's
-- standing order, "an heir of the name of Long, renew on death" (stage 97). With the name gone the Room means
-- to cut the boy by description, and the best description is Mei Lan's log; she will neither lend it nor burn
-- it (stage 98). A gift of a turn must be countersigned by whoever holds the giver, and Lin Mei, who wrote
-- "spoken for", will not sign (stage 99). At the hub Mei Lan gives the turn, Lin Mei signs, and the price of
-- the signature is the kettle: thirty-eight swallows poured into the Wheel, which forgets every order. The boy
-- is born nobody knows where, and the buyers who paid in advance will come for delivery (stage 100).
--
-- Mei Lan speaks as herself throughout. Ah Yu is a witness of record: he does not lie and does not accuse.
-- Long Zhenhai has no line; he is reported once, unnamed.
--
-- Pure data registered by StorylineConfig, like StorylineActXVIII. StorylineService grants the first-clear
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

local StorylineActXIX = {}

StorylineActXIX.act = {
	number = 19,
	numeral = "XIX",
	title = "The Tenth Room",
	glyph = "轉輪",
	firstStage = 96,
	lastStage = 100,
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
-- Counsel for the occupants since Act XVI.
local function bai(text: string): Line
	return { speaker = "Bai Wuchen", portrait = "bai_wuchen", faction = "blood", side = "ally", text = text }
end
-- The Tang physician who met them on Saltdeep's first step in Act VIII.
local function yao(text: string): Line
	return { speaker = "Tang Yao", sprite = "tang_yao", side = "ally", text = text }
end
-- Herself.
local function captain(text: string): Line
	return { speaker = "Mei Lan", portrait = "mei_lan", side = "ally", text = text }
end
-- The judge of the bench above (Act XVIII).
local function judge(text: string): Line
	return {
		speaker = "Judge Yin Furong",
		sprite = "judge_yin_furong",
		portrait = "judge_yin_furong",
		faction = "blood",
		side = "enemy",
		text = text,
	}
end
-- Granny Meng (Acts IX and XV), who pours for everyone who goes on the Wheel.
local function granny(text: string): Line
	return {
		speaker = "Granny Meng",
		sprite = "granny_meng",
		portrait = "granny_meng",
		faction = "jade",
		side = "enemy",
		text = text,
	}
end
local function deep(text: string): Line
	return { speaker = "The Wheel", side = "narrator", text = text }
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
local JI = boss(
	"registrar_sheng_ji",
	"Registrar Sheng Ji",
	"Registrar of Births",
	"registrar_sheng_ji",
	"ink",
	"fan",
	"Born When Told",
	3500,
	98,
	32,
	108,
	"registrar_sheng_ji",
	"生籍"
)
local RU = boss(
	"nurse_ru_niang",
	"Nurse Ru Niang",
	"Nurse of the Standing Orders",
	"nurse_ru_niang",
	"blood",
	"fists",
	"Renew on Death",
	3750,
	104,
	32,
	116,
	"nurse_ru_niang",
	"乳娘"
)
local NI = boss(
	"modeller_ni_ren",
	"Modeller Ni Ren",
	"Modeller to the Tenth Room",
	"modeller_ni_ren",
	"jade",
	"staff",
	"Near Enough to Owe",
	4160,
	115,
	33,
	110,
	"modeller_ni_ren",
	"泥人"
)
local SHI = boss(
	"hour_keeper_shi_chen",
	"Hour-Keeper Shi Chen",
	"Keeper of the Hours",
	"hour_keeper_shi_chen",
	"gold",
	"sword",
	"The Hour Is Written",
	3700,
	102,
	34,
	108,
	"hour_keeper_shi_chen",
	"時辰"
)
-- The act boss, at stage 100: the head of the Tenth Room. The nine Rooms of the Blood Lotus were his spokes.
local LUN = boss(
	"keeper_zhuan_lun",
	"Lord Zhuan Lun",
	"Keeper of the Wheel",
	"keeper_zhuan_lun",
	"blood",
	"staff",
	"Where the Next One Lands",
	4450,
	106,
	38,
	116,
	"keeper_zhuan_lun",
	"轉輪"
)

StorylineActXIX.episodes = {
	{
		id = "tr_ep1",
		actNumber = 19,
		number = 1,
		title = "Counted From the Bottom",
		synopsis = "Past the last shelf of jars in the Tenth Gallery, where the rock was, there is now a door. It is round.",
		firstStage = 96,
		lastStage = 96,
		opening = {
			judge(
				"I have the entry on my desk. The turn is in the Tenth Room. Rooms are counted from the bottom, child. You sat on a shelf in its gallery."
			),
			bai(
				"The Tenth Gallery. Saltdeep. I sat between a salt merchant and a minor poet, and never once asked why the gallery had a number."
			),
			deep(
				"Nine days west, and down. The city of salt has its lamps lit again. Past the last shelf of jars, where the rock was, there is a door. It is round."
			),
			foe(
				JI,
				"Sheng Ji, registrar of births. You are early. Nobody is early here. They are born when they are told."
			),
			captain(
				"You have something of mine. A turn of the wheel. I signed it away in a corridor. I am told it has come loose."
			),
			foe(
				JI,
				"Loose is the word. It was a deposit, below. Somebody attested that the debt was done, and every shelf emptied. Yours with the rest."
			),
		},
	},
	{
		id = "tr_ep2",
		actNumber = 19,
		number = 2,
		title = "To Order",
		synopsis = "A long warm room. Cradles, hundreds, all empty, all rocking very slightly. Each has a tag.",
		firstStage = 97,
		lastStage = 97,
		opening = {
			deep(
				"Through the round door. A long warm room, lamplit. Cradles, hundreds, in rows. All empty. All rocking, very slightly. Each has a tag."
			),
			yao(
				"Tang Yao, physician. I came back for the salt lungs. A year of them. I heard rocking through the wall and told myself it was water."
			),
			deep(
				"The tags are orders. 'A second son, for a house in the west.' 'A girl who will not ask questions.' 'An heir. Standing. Renew on death.'"
			),
			foe(
				RU,
				"Ru Niang. I am the nurse. Hush. You will wake nobody, but it is the principle. Which one have you come about?"
			),
			wei(
				"Children. To order. Sir, I have seen men paid for by the head, and I thought that was the bottom of it."
			),
			captain("The one at the end. Yellow silk. It has no tag."),
		},
	},
	{
		id = "tr_ep3",
		actNumber = 19,
		number = 3,
		title = "By Description",
		synopsis = "A workroom of wet clay. Shelves of small figures, each a child asleep, each with a paper slip in its mouth.",
		firstStage = 98,
		lastStage = 98,
		opening = {
			deep(
				"A workroom of wet clay. Shelves of small figures, hundreds. Each is a child asleep. Each has a paper slip in its mouth."
			),
			foe(
				NI,
				"Ni Ren, modeller. A name is only the handle. Lose the handle and you can still make the cup, if someone has drawn it well. Someone has."
			),
			foe(
				NI,
				"'He was nine and would not go to bed.' I can work from that. Give me forty lines like it and I give you the boy. Near enough to owe."
			),
			captain(
				"It is my log. I wrote it round a hole, so that he would not be lost. You want to pour him back into the hole."
			),
			lin("Burn it. Mei Lan. Burn the book and he cannot be cut. I will hold the lamp."),
			captain(
				"And three thousand and four soldiers go with it. And the only place he was ever nine. No. Do not ask me to forget him on purpose."
			),
		},
	},
	{
		id = "tr_ep4",
		actNumber = 19,
		number = 4,
		title = "The Hour",
		synopsis = "Water drips into brass. A man writes an hour on a slip, blots it, and writes the next.",
		firstStage = 99,
		lastStage = 99,
		opening = {
			deep(
				"A narrow room, the inside of a clock nobody built. Water drips into brass. A man writes an hour on a slip, blots it, and writes the next."
			),
			foe(
				SHI,
				"Shi Chen. I keep the hours. Every birth has one. Most I write once. One I wrote into a letter, unsigned, and posted to a palace."
			),
			bai("'It named the hour you would be born again.' Counsel has wanted to meet the postman for some time."),
			foe(
				SHI,
				"The buyer paid for the hour. Not the boy. Only to know when. Then he used it. I do not judge what a buyer does with the time."
			),
			captain("You have written an hour for my turn. I should like to read it."),
			foe(
				SHI,
				"Dawn, the day after tomorrow. The Wheel turns then. Claim it, give it, or lose it. I have written all three slips. I wait to see which I blot."
			),
		},
	},
	{
		id = "tr_ep5",
		actNumber = 19,
		number = 5,
		label = "Finale",
		title = "The Hub",
		synopsis = "A wheel of black wood the size of a city gate, turning so slowly that it seems to be thinking. No one is pushing it.",
		firstStage = 100,
		lastStage = 100,
		opening = {
			deep(
				"The hub. A wheel of black wood the size of a city gate, on its side, turning so slowly that it seems to be thinking. No one is pushing it."
			),
			deep(
				"At the rim an old woman has parked a soup cart. She has set out one bowl, and for once she has not filled it."
			),
			foe(
				LUN,
				"I am Zhuan Lun. I keep the Wheel. The Lotus had nine Rooms. They were my spokes. They sold the endings. I have always sold the beginnings."
			),
			foe(
				LUN,
				"It was built to turn blind. I gave it eyes. A dynasty wants an heir on a day. A creditor wants a debtor born. I say where the next one lands."
			),
			bai(
				"For the Captain. She disposes of her own turn, by gift, to the one chalked beside it. No tag, no house, no hour, no buyer. Countersigned."
			),
			lin(
				"...Countersigned. Lin Mei, sister. I cut my thumb for it. If she is going to do a thing in blood again, she is not doing it alone."
			),
		},
	},
} :: { Episode }

StorylineActXIX.specs = {
	{
		name = "The Tenth Gallery",
		boss = JI,
		minions = { "mountain_bandit", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"I have read the petal she signed, Registrar. Blood, pressed hard on the last stroke. Nothing in it says lying about. Rub out your chalk."
		),
		scene = {
			ah(
				"I said that. In the Hall of Deposits, to get Bai off a shelf. I said the debt is done. I freed her turn and did not know it. That is so."
			),
			bai(
				"Released to the depositor. Then it is hers. Not the root's. Not the Room's. Counsel wants that minuted before anyone says another word."
			),
			foe(
				JI,
				"Hers, yes. Unspent. Unclaimed. So the Room has chalked in a use. One birth. The name beside it is the one none of you can say."
			),
			lin("The boy. The one who drank. He is to be born on my sister's turn."),
			foe(
				JI,
				"He has none of his own. It was used. That one is standing on it. There was one turn between two boys, and the Captain's was lying about."
			),
			captain("Lying about. Sixteen years at a door, and what I paid with was lying about."),
			ah(
				"I have read the petal she signed, Registrar. Blood, pressed hard on the last stroke. Nothing in it says lying about. Rub out your chalk."
			),
		},
		victory = lin("It is chalk. I checked with my thumb. I have never been so glad of a cheap hand in my life."),
		outro = {
			foe(
				JI,
				"Rub it out and it is still unclaimed. An unclaimed turn lapses to the Wheel at the next turning. Five days. Then it is ink, and ours."
			),
			captain("And if I claim it?"),
			foe(
				JI,
				"Then one day, after you die, you are born again, like anyone. And the boy who drank stays where he is. Nowhere. With no name to call him by."
			),
			captain("...And if I give it to him."),
			foe(
				JI,
				"Then he is born, and you are not. Ever. That is what a turn is. There is only the one. I did not make it so. I keep the register."
			),
			ah("Mei Lan."),
			captain(
				"Do not. Not yet. I have five days and I mean to use every one. I never had five days before. I had a corridor."
			),
		},
		defeat = "Born when told. Not before.",
		rewards = { edicts = 3, coins = 5264000, gems = 173600 },
		spiritIron = true,
	},
	{
		name = "The Nursery",
		boss = RU,
		minions = { "shadow_assassin", "mountain_bandit", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = captain(
			"I stood at that boy's door for sixteen years, Nurse. This is a door. Step away from the cradle."
		),
		scene = {
			foe(
				RU,
				"It had a tag for three hundred years. 'An heir of the name of Long. Standing. Renew on death.' The first Emperor placed it. Paid in advance."
			),
			bai(
				"Taizu. He mortgaged the house, and then made sure there would always be a house to collect from. Every Long was born to fill that cradle."
			),
			foe(
				RU,
				"Every one. The last was ordered back specially, at a set hour. A rush. Then the name went into a bowl, and I had a cradle with no tag."
			),
			ah("Then I lay in that one. Twice. I cannot attest it. I was not looking."),
			foe(
				RU,
				"So the Room fills it by description. The same boy, as near as can be cut. A Long in everything but the word. And then the order renews."
			),
			captain("On my turn. Back in that cradle, with the debt on him, on my turn."),
			captain("I stood at that boy's door for sixteen years, Nurse. This is a door. Step away from the cradle."),
		},
		victory = yao(
			"Bruised, not broken. I should like it noted that I have now treated a nurse. Nobody tell the Tang."
		),
		outro = {
			foe(
				RU,
				"You cannot break an empty cradle. You cannot stop the order. It is standing. Only the one who placed it can cancel, and he is not taking callers."
			),
			bai(
				"Or his heir. Who is nobody. He sold the house and drank the name. I arranged half of that myself. I am very thorough."
			),
			yao(
				"By description. Whose? You cannot cut a child from 'prince, sixteen, poisoned'. I have written better notes on a sprain."
			),
			foe(
				RU,
				"There is a good one. A guard wrote it. What he ate. How he hit. That he would not go to bed. In ink. The Modeller has asked for it."
			),
			deep(
				"Ah Yu looks down. He is still carrying the log. He has carried it since the stair. He holds it a little differently now."
			),
			captain(
				"I wrote it so there would be a boy. I wrote them the pattern. ...Give it here, Ah Yu. No. Keep it. I do not trust my hands with it tonight."
			),
		},
		defeat = "Hush. Renew on death.",
		rewards = { edicts = 3, coins = 5678000, gems = 183000 },
		spiritIron = true,
	},
	{
		name = "The Clay Room",
		boss = NI,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = captain(
			"A guard reads everything that leaves the rooms. This does not leave. It stays with me. I learned that from a worse man. Come and take it."
		),
		scene = {
			foe(
				NI,
				"Then lend it. One hour. I copy quickly. You keep your book, and the boy is born himself and not a blank. Is that not what you want?"
			),
			captain("...It is exactly what I want. That is how I know to be afraid of it. I wanted the soup, too."),
			ah(
				"I have the book. I am a witness. I may not decide this and I may not hide it. If I am asked whether I hold it, I say yes."
			),
			foe(NI, "Do you hold it?"),
			ah("Yes."),
			bai(
				"Counsel objects to the question, the answer, and the witness's entire constitution. Ah Yu, stand behind the large general."
			),
			captain(
				"He said yes because it is so. I would not have him otherwise. Modeller. It is a log of the Guard."
			),
			captain(
				"A guard reads everything that leaves the rooms. This does not leave. It stays with me. I learned that from a worse man. Come and take it."
			),
		},
		victory = wei(
			"The clay ones on the shelves, sir. I counted. I will not say the number. I have said enough numbers this month."
		),
		outro = {
			foe(
				NI,
				"Then he is cut blank. A child. Any child. Tagged for the yellow cradle all the same. You kept your book and lost his face. Was that the trade?"
			),
			captain(
				"It was never his face in there. It was what he was like. You could copy every line and make a stranger who would not go to bed."
			),
			ah(
				"That is so. I have read it. It is a book about a boy, by someone who was watching him. The watching is not in the clay."
			),
			bai(
				"Which leaves the law. The turn is hers by release. The order is Taizu's, and stands. In three days it lapses. I want whoever writes the hours."
			),
			foe(NI, "The Hour-Keeper. Up the spoke. He wrote a famous letter once. He is rather proud of the hand."),
			lin(
				"Mei Lan. Whatever you do with it. You are spoken for. I wrote that. I am not being told afterwards this time."
			),
		},
		defeat = "Near enough. Near enough to owe.",
		rewards = { edicts = 3, coins = 6102000, gems = 193300 },
		spiritIron = true,
	},
	{
		name = "The Water Clock",
		boss = SHI,
		minions = { "rogue_cultivator", "shadow_assassin", "mountain_bandit", "shadow_assassin" },
		intro = {},
		reply = bai(
			"Counsel asks for an adjournment until the sisters have spoken. The Hour-Keeper refuses. Then counsel adjourns him by hand."
		),
		scene = {
			bai(
				"May it please the Room. The turn is the Captain's by release. She may dispose of it. I want it minuted that a gift is not an order."
			),
			foe(
				SHI,
				"A gift of a turn is countersigned by whoever holds the giver. Old form. Usually a husband, or a temple. Who holds her?"
			),
			lin("I do. 'Spoken for. Lin Mei, sister.' Good ink, on the bench above. And I will not sign."),
			captain("Lin Mei."),
			lin(
				"No. You walked back up a corridor without asking anyone. You signed in blood without asking anyone. I got a tally, and sixteen years of incense."
			),
			lin(
				"You do not come back. That is what it says. I would never see you again, in any life, and you want my name under it. Ask someone else."
			),
			ah(
				"I am asked nothing here. I will say one thing I have seen. They are both right. I looked for the place where one is wrong. I did not find it."
			),
			bai(
				"Counsel asks for an adjournment until the sisters have spoken. The Hour-Keeper refuses. Then counsel adjourns him by hand."
			),
		},
		victory = lin("I have not said yes. I want that understood. I knocked him down. I have not said yes."),
		outro = {
			foe(
				SHI,
				"One day left. I shall keep all three slips dry. The Keeper sits at the hub. He will want it said to his face, whichever it is."
			),
			captain(
				"Lin Mei. Sit with me. I am not going to argue. I will tell you what I want, and then it is yours to sign or not. That is what spoken for is."
			),
			captain(
				"I want him born. Not a Long. Not in that cradle. Somewhere I never find, to someone I never thank. And I want to be here when I am old."
			),
			lin("And then you stop."),
			captain(
				"And then I stop. I have had a shadow one year and it is the best year I ever had. I should like forty more, and then to stop. Is that so little?"
			),
			lin(
				"It is not little. It is everything you have. That is always the trouble with you. ...I will tell you at dawn. Do not look at me till then."
			),
		},
		defeat = "The hour is written. Blotted. Filed.",
		rewards = { edicts = 4, coins = 6574000, gems = 204800 },
		spiritIron = true,
	},
	{
		name = "The Wheel",
		boss = LUN,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "mountain_bandit" },
		intro = {},
		reply = captain(
			"Then that will do. Keeper. You gave it eyes. I have brought it something to drink. Stand away from the hub."
		),
		scene = {
			foe(
				LUN,
				"A gift. Then hear what you buy, Captain. He will not be yours. You will not know the street. He will never hear there was a guard. And you stop."
			),
			captain("My sister told me already, and she said it worse. Yes."),
			foe(
				LUN,
				"And it changes nothing. The cradle is standing. He lands in it wherever you throw him. The Wheel remembers every order ever placed. I gave it that."
			),
			granny(
				"Remembers. Yes. I have sat by this wheel nine hundred years and poured for everyone who goes on it. Nobody ever thought to pour for the wheel."
			),
			deep(
				"Mei Lan unties a bootlace. She takes the kettle off her belt. Thirty-eight swallows. She looks at it for some time."
			),
			captain(
				"My way out. I carried it so I could not use it. Lin Mei asked one thing for her name. That I wear no door on my hip. Ah Yu. Is it a good trade?"
			),
			ah(
				"I do not know. I looked for a way that costs you nothing. There is not one. I will not say it is good. I will say I am here. That is so."
			),
			captain(
				"Then that will do. Keeper. You gave it eyes. I have brought it something to drink. Stand away from the hub."
			),
		},
		victory = captain(
			"Not a drop on the floor. I was always good with a full cup. It was only ever my own I could not manage."
		),
		outro = {
			deep(
				"She pours thirty-eight swallows into the hub. The Wheel turns once, properly, the way a blind thing turns. Every tag in the nursery goes blank."
			),
			foe(
				LUN,
				"...I cannot see where he lands. I cannot see where anyone lands. Three hundred years of standing order, and I do not know what a Long is."
			),
			deep(
				"On the rim a chalk mark with no name beside it goes over the top, and down, and is gone. Somewhere, this morning, a child. Nobody knows the street."
			),
			captain(
				"He is born. I felt it go. Like setting down a thing carried so long I thought it was my arm. ...Lin Mei. I am still here. Look. Shadow."
			),
			lin("Forty years. You said forty. I am going to count."),
			bai(
				"Counsel notes a difficulty. The orders are forgotten. The buyers are not. They paid in advance. Four landlords. A dozen thrones. They want delivery."
			),
			foe(
				LUN,
				"Every child born from this morning lands unordered, and any one might be what was paid for. They cannot tell which. So they will come for all."
			),
			wei(
				"Sir. Up top. Every temple bell from Saltdeep to the sea. They ring a bell for a birth out here. I have never heard them all at once."
			),
		},
		defeat = "Landed, as ordered. The Wheel remembers.",
		rewards = { edicts = 8, coins = 7946000, gems = 269800 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActXIX.specs == StorylineActXIX.act.lastStage - StorylineActXIX.act.firstStage + 1,
	"StorylineActXIX: stage specs must cover the act's stage range"
)

return StorylineActXIX
