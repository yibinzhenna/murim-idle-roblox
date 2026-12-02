--!strict

-- Storyline Act XIV "The Hammer Falls": stages 71-75 across five episodes, unlocked once Act XIII is cleared.
-- It closes Arc II, "The Four Landlords".
--
-- The four summonses were written by first-life Tianyu the morning of his feast: his father had shown him the
-- account, every Long a payment, and at sixteen he thought that if nobody was a Long nobody was owed. The Blood
-- Lotus, a collection agency with no landlord left, runs the sale he called (stage 71). To bid against his own
-- will Ah Yu must post a deposit, and refuses to let it be Mei Lan (stage 72). Bai Wuchen, sitting as the
-- record, rules that a dead hand binds, but that "come and bid" is an invitation the seller may still answer
-- (stage 73). One short cell scene with the Regent, then the Guard's night log: Mei Lan read the letters, posted
-- them out of hope, and logged them out of duty, and the Regent read her line at one (stage 74). At the sale
-- Ah Yu says the name once more and sells the vacant house to its occupants, for a foundation already driven.
-- The Blood Lotus, the sealed bidder, claims a lien on the name. The name was heard below (stage 75).
--
-- Mei Lan speaks as herself throughout.
--
-- Pure data registered by StorylineConfig, like StorylineActXIII. StorylineService grants the first-clear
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

local StorylineActXIV = {}

StorylineActXIV.act = {
	number = 14,
	numeral = "XIV",
	title = "The Hammer Falls",
	glyph = "落槌",
	firstStage = 71,
	lastStage = 75,
}

local function ah(text: string): Line
	return { speaker = "Ah Yu", portrait = "ah_yu", side = "ally", text = text }
end
-- The name he gave back in Act X, spoken as the seller, once.
local function yu(text: string): Line
	return { speaker = "Long Tianyu", portrait = "ah_yu", side = "ally", text = text }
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
-- A Mount Hua elder who has sat through two sales of his own mountain.
local function yun(text: string): Line
	return { speaker = "Elder Yun", sprite = "elder_yun", side = "ally", text = text }
end
-- Herself.
local function captain(text: string): Line
	return { speaker = "Mei Lan", portrait = "mei_lan", side = "ally", text = text }
end
-- The Vermilion Bird's envoy from Act XI, back as an invited bidder.
local function dan(text: string): Line
	return {
		speaker = "Lady Dan Zhu",
		sprite = "vermilion_envoy_dan_zhu",
		portrait = "vermilion_envoy_dan_zhu",
		faction = "blood",
		side = "enemy",
		text = text,
	}
end
-- The Regent, in his cell awaiting his spring trial. One short scene only.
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
	return { speaker = "The Hollow", side = "narrator", text = text }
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
local LUO = boss(
	"crier_hong_luo",
	"Crier Hong Luo",
	"Crier to the Still Lotus Rooms",
	"crier_hong_luo",
	"blood",
	"staff",
	"First Call",
	3500,
	98,
	32,
	108,
	"crier_hong_luo",
	"紅鑼"
)
local YA = boss(
	"bondsman_jin_ya",
	"Bondsman Jin Ya",
	"Holder of Deposits",
	"bondsman_jin_ya",
	"gold",
	"fists",
	"Forfeit",
	3750,
	104,
	32,
	116,
	"bondsman_jin_ya",
	"押金"
)
local MING = boss(
	"executor_gu_ming",
	"Executor Gu Ming",
	"Executor of the First Will",
	"executor_gu_ming",
	"gold",
	"fan",
	"The Hand Still Binds",
	3780,
	105,
	33,
	110,
	"executor_gu_ming",
	"遺命"
)
local ZHAO = boss(
	"reader_zhao_ye",
	"Sister Zhao Ye",
	"Reader of the Night Log",
	"reader_zhao_ye",
	"blood",
	"sword",
	"Read Into the Record",
	3700,
	102,
	34,
	108,
	"reader_zhao_ye",
	"夜簿"
)
-- The act boss: the Blood Lotus's auctioneer, and the sealed bidder.
local LIAN = boss(
	"lotus_auctioneer_hong_lian",
	"Madam Hong Lian",
	"Auctioneer of the Blood Lotus",
	"lotus_auctioneer_hong_lian",
	"blood",
	"fan",
	"Going Once, Going Twice",
	4450,
	106,
	38,
	116,
	"lotus_auctioneer_hong_lian",
	"落槌"
)

StorylineActXIV.episodes = {
	{
		id = "hf_ep1",
		actNumber = 14,
		number = 1,
		title = "Viewing Day",
		synopsis = "Every pillar in the sunken palace is wearing a paper ticket. Lot 1 is a seat of yellow clay.",
		firstStage = 71,
		lastStage = 71,
		opening = {
			deep(
				"Dawn in the hollow. Overnight someone has hung red lanterns down the sunken palace, storey by storey."
			),
			deep(
				"Every pillar wears a paper ticket. Lot 9, one throne hall, subsided. Lot 31, one river, part-used. Lot 1, one seat, yellow clay."
			),
			ah(
				"My hand. I pressed too hard on the down-strokes. Tutor Pei said I wrote like a boy stamping. 'Come and bid.' Stamped."
			),
			captain(
				"I posted them. I will not pretend I did not. Ask me why when I can say it standing up. That is not today."
			),
			dan(
				"Good morning, tired boy. I withdrew a bid. I did not withdraw from bidding. This time I was invited. I have it in writing. Yours."
			),
			foe(
				LUO,
				"Hong Luo, crier to the Still Lotus Rooms. Viewing today. Sale on the fifth dawn. Kindly do not handle the lots. That includes the city."
			),
		},
	},
	{
		id = "hf_ep2",
		actNumber = 14,
		number = 2,
		title = "The Deposit",
		synopsis = "To bid, a party stakes what it would not get over. The south has staked a summer.",
		firstStage = 72,
		lastStage = 72,
		opening = {
			deep(
				"The Bondsman's table, three storeys down. Four deposits sit on it under glass. A river in a jar. A summer. A blade. A stone."
			),
			yun(
				"Yun, of Mount Hua. I came for my gate guard and found an auction. Our mountain was sold over our heads twice. I know how these go."
			),
			yun(
				"First rule. The room wants you frightened. Second rule. Never bid against yourself. I am told that is exactly what you must do."
			),
			bai(
				"He has it. The seller is first-life you. Only a bidder beats a seller's terms. So you bid. Against your own will. In both senses."
			),
			captain("And his deposit? He owns a staff and half a blanket. I have seen the blanket."),
			foe(
				YA,
				"Jin Ya, Bondsman. A deposit is the thing you would not get over. What have you got, boy, that is not already lost?"
			),
		},
	},
	{
		id = "hf_ep3",
		actNumber = 14,
		number = 3,
		title = "Whether a Dead Hand Binds",
		synopsis = "They have given Bai Wuchen a bench. He has never had a bench. He distrusts it.",
		firstStage = 73,
		lastStage = 73,
		opening = {
			deep(
				"The old audience hall, forty feet under where it was. The floor slopes. Someone has levelled the judge's bench with a brick."
			),
			foe(
				MING,
				"Gu Ming, executor of the first will of Long Tianyu, deceased. My client is dead. It has not made him less clear. Come and bid."
			),
			bai(
				"And I am to rule on it. Witness of record, sitting as the record. They gave me a bench. I have never had a bench. I distrust it."
			),
			ah("Rule that it does not bind. He died within the hour. A dead boy cannot sell a living city."),
			bai(
				"That is what you want. I have not yet looked at what is so. They are different. It is my whole trade not to confuse them."
			),
			captain(
				"Bai Wuchen. Whatever you find, I will not think less of you. I have stood where duty and wanting part. I know the place."
			),
		},
	},
	{
		id = "hf_ep4",
		actNumber = 14,
		number = 4,
		title = "The Night Log",
		synopsis = "Noon, the day of the feast. Four letters, heir's hand, yellow seal. Her writing. Very neat.",
		firstStage = 74,
		lastStage = 74,
		opening = {
			deep(
				"The cells. Long Zhenhai has been sent a copy of tomorrow's exhibit. He did not need to read it. He has it by heart."
			),
			regent(
				"The Guard's log, noon, the day of your feast. 'Four letters, heir's hand, yellow seal, posted.' Very neat. I read it at one."
			),
			regent(
				"By two I had sent for the wine. She wrote a line. I did the rest. I will not share that with a guard. Tell her. It is not kindness."
			),
			deep(
				"The reading room, five storeys down. A woman in red has the log open on a stand. Mei Lan is there already, at attention."
			),
			foe(ZHAO, "Sister Zhao Ye, Reader to the Rooms. Captain. This will take some time. You may sit."),
			captain("I will stand. I wrote it standing."),
		},
	},
	{
		id = "hf_ep5",
		actNumber = 14,
		number = 5,
		label = "Finale",
		title = "Lot One",
		synopsis = "Six stools before a seat of yellow clay, and four hundred thousand people on the rim, looking down.",
		firstStage = 75,
		lastStage = 75,
		opening = {
			deep(
				"Dawn. The throne hall, at the bottom of the hollow. Six stools before a seat of yellow clay. The whole city on the rim, looking down."
			),
			foe(
				LIAN,
				"Hong Lian, of the Still Lotus Rooms. I have the hammer. Lot 1. One vacant house, with land, as seen. Who will start me?"
			),
			dan(
				"One hundred summers, and no lien. And an orange for the guard, who has plainly not slept. I do like her."
			),
			deep(
				"The west bids the walls back up. The north bids the ground, returned. The east's clerk bids nothing, and writes everything down."
			),
			foe(
				LIAN,
				"Paddle five. The house bids. Nine hundred years of collection, never paid. We are tired of holding the hammer. We want the seat."
			),
			ah("Paddle six."),
		},
	},
} :: { Episode }

StorylineActXIV.specs = {
	{
		name = "Viewing Day",
		boss = LUO,
		minions = { "mountain_bandit", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"Viewing is over, Crier. Look at my city from outside it. Nobody hangs a ticket on a street with people in it."
		),
		scene = {
			foe(
				LUO,
				"The Blood Lotus collected for one landlord for nine hundred years. The landlord has left. We find ourselves between engagements."
			),
			bai(
				"An agency with no principal. So you run the sale and take your cut from whoever wins. I would be offended if it were not so sound."
			),
			foe(
				LUO,
				"Four were summoned. Four sent paddles. The east sent a clerk. The Dragon does not want the land. It wants to see what it fetches."
			),
			ah(
				"I was sixteen. That morning my father showed me the account. Every Long who ever lived, a payment. Him next. Then me."
			),
			ah(
				"I thought: if nobody is a Long, nobody is owed. Sell the house. Let the best landlord have it. I thought it was clever, and kind."
			),
			lin("And the people in the house?"),
			ah(
				"...I had them down as fixtures. The envoy's word. It was mine first. I did not know it was mine until I read this."
			),
			ah(
				"Viewing is over, Crier. Look at my city from outside it. Nobody hangs a ticket on a street with people in it."
			),
		},
		victory = wei(
			"Lot 14 was the barracks well. I have taken the ticket off. I should like it noted that I took it off politely."
		),
		outro = {
			foe(
				LUO,
				"Tear down tickets as you please. The sale is not ours. A prince of the blood called it, under seal. We only hold the hammer."
			),
			bai(
				"He is right, and I dislike it. A summons under seal, answered in good faith by four parties. That is not a prank. That is a sale."
			),
			captain(
				"He meant it kindly. I was there. He had ink to the elbow and he was happy. I had not seen him happy in a year."
			),
			ah("Do not defend him to me. He is me."),
			captain(
				"Then somebody should. You were sixteen, and the only one in that palace trying to stop the dying. Badly. But the only one."
			),
			foe(
				LUO,
				"To bid, a party posts a deposit. The Bondsman holds them. You will want to bid, I think. It is your own sale."
			),
		},
		defeat = "Kindly do not handle the lots.",
		rewards = { edicts = 3, coins = 502000, gems = 16570 },
		spiritIron = true,
	},
	{
		name = "The Bondsman's Table",
		boss = YA,
		minions = { "shadow_assassin", "mountain_bandit", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"Take it or refuse it, Bondsman. But the glass stays shut. Reach for her again and you will count with the other hand."
		),
		scene = {
			foe(
				YA,
				"Not coin. Not the city, it is the lot. Not your life. It was sold once already and the paper is a mess. Stake a person. It is done."
			),
			deep(
				"The Bondsman looks along the line of them. Lin Mei. The General. The old men. He stops at Mei Lan, and lifts the glass."
			),
			captain(
				"No. I have been collateral. Sixteen years in a jar is enough. I will stand next to him. I will not be put on a table for him."
			),
			ah(
				"Nobody goes on the table. Here is my deposit. If I lose, I am the one who tells them. Street by street. Four hundred thousand doors."
			),
			foe(YA, "...That is not an object."),
			yun(
				"It is what he would not get over. I have watched a hundred bidders, Bondsman. That one is good. I would take it."
			),
			ah(
				"Take it or refuse it, Bondsman. But the glass stays shut. Reach for her again and you will count with the other hand."
			),
		},
		victory = yun(
			"He bids like a man with nothing. They are the worst to sit against. Mount Hua could have used him. Both times."
		),
		outro = {
			foe(
				YA,
				"Entered. One promise to tell them. It weighs more than the summer. I did not expect that. You have a paddle. Number six."
			),
			lin("Six. There are four landlords, and him."),
			foe(YA, "Number five was taken up yesterday. A sealed bidder. The house does not disclose."),
			bai(
				"A sealed bidder, at a sale the Blood Lotus is running. I have a guess. I shall keep it, and be unbearable about it later."
			),
			yun("I will stay for the sale. Someone should sit beside him who has lost one of these and lived."),
			captain(
				"Ah Yu. Thank you, for the glass. Do not thank me for anything yet. Tomorrow they argue his hand. After that, mine."
			),
		},
		defeat = "Forfeit. The deposit is kept.",
		rewards = { edicts = 3, coins = 541000, gems = 17460, shards = { heroId = "elder_yun", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "The Sloping Court",
		boss = MING,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"You heard the bench. The hand binds, and the seller may still speak. Executor, stop smiling. I have a paddle."
		),
		scene = {
			foe(
				MING,
				"Sealed, sent, received, answered. Four parties crossed the world on it. If a dead hand does not bind, burn every will in the empire."
			),
			shen("He has a point. My will leaves my tea to Lin Mei. I should be annoyed to learn it had lapsed."),
			bai(
				"Then I rule. Ah Yu, you will not like the first half. The hand binds. A man may bind what is his, past his death. That is a will."
			),
			ah("...Bai."),
			bai(
				"Second half. Read it. 'Come and bid.' It does not say sold. It invites. Until the hammer falls, the seller may still speak to his lot."
			),
			foe(MING, "The seller is dead."),
			bai(
				"Is he? That is not a point of law. It is a question for the boy with the staff, and I will not answer it for him. So ruled."
			),
			ah(
				"You heard the bench. The hand binds, and the seller may still speak. Executor, stop smiling. I have a paddle."
			),
		},
		victory = bai(
			"I ruled against my friend on the first half. My hands are shaking. Nobody look. ...I forgot. I can see you all looking."
		),
		outro = {
			foe(
				MING,
				"So the seller may speak. Is there such a person? Stand up and say the name, and the house of Long is not vacant. It is you."
			),
			wei("And if the house is not vacant, he is Emperor. Tonight. With everything that sits on that chair."),
			ah(
				"And if I stay Ah Yu, I have no say, and it sells. He left me one door. It is the one he was trying to shut."
			),
			lin("Why did he not just tell someone? That morning. Anyone."),
			captain(
				"He did. He put four letters in my hand and said they were for his tutors. And I knew they were not."
			),
			foe(
				MING,
				"The house holds the Guard's night log for that date. It is read into the record tomorrow. The Captain may wish to attend."
			),
		},
		defeat = "The hand still binds. Sold as written.",
		rewards = { edicts = 3, coins = 582000, gems = 18430 },
		spiritIron = true,
	},
	{
		name = "The Reading Room",
		boss = ZHAO,
		minions = { "rogue_cultivator", "shadow_assassin", "mountain_bandit", "shadow_assassin" },
		intro = {},
		reply = ah(
			"You wrote one true line. He poured. I will not have those weighed on one scale. Reader. Close that book."
		),
		scene = {
			foe(
				ZHAO,
				"'Noon. Four letters, heir's hand, yellow seal. Read by the duty officer. Posted by the duty officer.' Read, Captain."
			),
			captain(
				"A guard reads everything that leaves those rooms. I read them. He was giving it all away. The chair. The name. He would be only a boy."
			),
			captain(
				"I wanted that. Not for the realm. I wanted him to live to be thirty. And once, to call him something that was not Highness."
			),
			captain(
				"So I posted them. Then I logged it. That night I was still on his father's orders. The technicality. I was so glad of it."
			),
			ah("...The log went up to the Regent's office."),
			captain(
				"Every noon. I knew that. I told myself: four letters to tutors, who would look? And I wrote the truth. A guard writes it down."
			),
			captain(
				"He read my line and you were dead by midnight. That is why I walked back up the corridor. That is what the pledge was. Not only love."
			),
			deep(
				"Nobody speaks. Ah Yu crosses the room. He does not look at the log. He takes her hand off the hilt it is gripping, and holds it."
			),
			ah(
				"You wrote one true line. He poured. I will not have those weighed on one scale. Reader. Close that book."
			),
		},
		victory = captain(
			"It is said. Sixteen years at a door so that I would not have to say it. And I am still standing. How strange."
		),
		outro = {
			lin(
				"Do not ask to be forgiven. There is nothing to forgive, and I am so angry I could bite someone. Not you. Sit down."
			),
			captain("Ah Yu. Say one unkind thing. One. I cannot carry it if you are only gentle."),
			ah(
				"You should have told me at the Bell Court, when the helmet came off. That one is yours. The cup is not. You do not get the cup."
			),
			captain("...Yes. That one is mine. Thank you. I can hold that one."),
			foe(
				ZHAO,
				"Read and entered. The house thanks the Captain. The sale is at dawn. Lot 1. Six paddles. Do come rested."
			),
			bai(
				"She said six and smiled at five. I am now certain, and no longer enjoying it. The house means to bid at its own sale."
			),
		},
		defeat = "Read into the record. Entered against the Captain.",
		rewards = { edicts = 4, coins = 627000, gems = 19530 },
		spiritIron = true,
	},
	{
		name = "Lot One",
		boss = LIAN,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "mountain_bandit" },
		intro = {},
		reply = ah(
			"Beside me, Mei Lan. That is the better order. You said you would know it. Madam. Put the hammer down."
		),
		scene = {
			foe(LIAN, "With what? You have a staff, and a promise in a jar."),
			ah(
				"With the seller's word. The bench ruled the seller may speak until the hammer falls. So he will. Once, and never again."
			),
			yu(
				"I am Long Tianyu. I wrote 'come and bid'. I do not withdraw the lot. The house of Long is vacant. He was right about that."
			),
			yu(
				"He was wrong about who was in it. The sale is made. To the occupants. For value already received: one foundation, driven by hand."
			),
			bai(
				"Witnessed. Bai Wuchen, of record, eyes open. Consideration given the night of the piles. I felt it through my boots. It is a sale."
			),
			dan(
				"...Oh, that is pretty. Outbid by the fixtures. My lady will laugh for a year. I withdraw. She may keep the orange."
			),
			foe(
				LIAN,
				"The hammer has not fallen. I hold it. And the house has a lien on that name. A fee, for every Long collected. You just said it aloud."
			),
			captain("Behind me, Tianyu."),
			ah("Beside me, Mei Lan. That is the better order. You said you would know it. Madam. Put the hammer down."),
		},
		victory = captain(
			"Beside. Yes. I knew it when I heard it. Sixteen years, and it was one step along from where I was standing."
		),
		outro = {
			deep(
				"The hammer drops from her hand and strikes the yellow clay seat. It cracks across. It is hollow. It was only ever a lot."
			),
			bai(
				"Sold. To the occupants, in common. I shall need four hundred thousand signatures. I withdraw that. I shall take it as read."
			),
			foe(
				LIAN,
				"You said the name before a witness of record, in open court. Did you think only we kept books? It was heard, Long Tianyu. Below."
			),
			foe(
				LIAN,
				"A man of that name died sixteen years ago and is so entered. Now he has answered to it. The lower courts do not bid. They correct."
			),
			captain("Ah Yu. Look down. You have two shadows. One of them is wearing feast robes."),
			wei(
				"Sir. The south gate. An old woman with a soup cart, no escort. She has set out two bowls. She says she will wait."
			),
			deep(
				"Under the cracked seat a stair goes down that was not there. From the bottom, faintly: plates, and music, and someone laughing."
			),
		},
		defeat = "Going once. Going twice. Sold to the house.",
		rewards = { edicts = 8, coins = 758000, gems = 25740 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActXIV.specs == StorylineActXIV.act.lastStage - StorylineActXIV.act.firstStage + 1,
	"StorylineActXIV: stage specs must cover the act's stage range"
)

return StorylineActXIV
