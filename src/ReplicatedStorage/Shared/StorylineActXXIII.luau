--!strict

-- Storyline Act XXIII "Bought and Held": stages 116-120 across five episodes, unlocked once Act XXII is cleared.
-- Arc IV, "The Buyers", continued.
--
-- The twelve fleets have their judgment against the debtor who said "Sue me", and a page two: forty-one
-- infants as security (stage 116). The law Ah Yu attested in the hall, what is held is owned, goes aboard
-- with him: a throne that locks a cradle holds nothing, because the child has hold of somebody (stage 117).
-- So the thrones' claims are worth only what a sealed man fetches, and the south buys them at three in ten.
-- The Vermilion Bird lends nothing and steals nothing. It buys (stage 118). The three fleets that will not
-- sell chain the harbour mouth; the chain's other end is fast to the city's wall (stage 119). Lady Dan Zhu
-- holds all twelve claims and comes to collect the debtor. Bai Wuchen holds out his sleeve: whoever holds
-- the debt and the debtor is owed nothing. The children are free of it, and he is the Bird's (stage 120).
--
-- Mei Lan speaks as herself throughout. Ah Yu is a witness of record: he does not lie and does not accuse.
-- Bai Wuchen is sealed and has no line: he writes on a tablet. Long Zhenhai has no line; he is reported once.
--
-- Pure data registered by StorylineConfig, like StorylineActXXII. StorylineService grants the first-clear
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

local StorylineActXXIII = {}

StorylineActXXIII.act = {
	number = 23,
	numeral = "XXIII",
	title = "Bought and Held",
	glyph = "朱契",
	firstStage = 116,
	lastStage = 120,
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
local function tang(text: string): Line
	return { speaker = "Tang Lian", sprite = "tang_lian", side = "ally", text = text }
end
local function brute(text: string): Line
	return { speaker = "Mo Gu", sprite = "mo_gu", side = "ally", text = text }
end
-- Herself, on days sixteen to twenty of forty years.
local function captain(text: string): Line
	return { speaker = "Mei Lan", portrait = "mei_lan", side = "ally", text = text }
end
-- The narrator also carries Bai Wuchen's chalk tablet: he is sealed and has no line in this act.
local function deep(text: string): Line
	return { speaker = "The Capital", side = "narrator", text = text }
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
local NA = boss(
	"bailiff_na_ren",
	"Bailiff Na Ren",
	"Taker of Persons for the Twelve",
	"bailiff_na_ren",
	"gold",
	"staff",
	"Taken in Execution",
	3700,
	102,
	32,
	108,
	"bailiff_na_ren",
	"拿人"
)
local SHOU = boss(
	"keeper_shou_cang",
	"Keeper Shou Cang",
	"Holder of a Throne's Spare Heir",
	"keeper_shou_cang",
	"gold",
	"fan",
	"Under Lock",
	3750,
	104,
	32,
	116,
	"keeper_shou_cang",
	"守藏"
)
local ZHE = boss(
	"broker_zhe_jia",
	"Broker Zhe Jia",
	"Buyer of Bad Debts for the South",
	"broker_zhe_jia",
	"blood",
	"fan",
	"Three in Ten",
	4160,
	115,
	33,
	110,
	"broker_zhe_jia",
	"折價"
)
local LIAN = boss(
	"admiral_lian_huan",
	"Admiral Lian Huan",
	"Admiral of the Chained Fleet",
	"admiral_lian_huan",
	"gold",
	"sword",
	"Ship to Ship",
	3700,
	102,
	34,
	108,
	"admiral_lian_huan",
	"連環"
)
-- The act boss: the envoy of Acts XI, XIV and XX, come back as the south's purse. A new entry with its own
-- sprite; Act XI's `vermilion_envoy_dan_zhu` is untouched.
local DAN = boss(
	"dan_zhu_holder_of_the_debt",
	"Lady Dan Zhu",
	"Purse of the Vermilion Bird",
	"dan_zhu_holder_of_the_debt",
	"blood",
	"fan",
	"Bought and Held",
	4340,
	116,
	38,
	118,
	"dan_zhu_holder_of_the_debt",
	"朱契"
)

StorylineActXXIII.episodes = {
	{
		id = "bh_ep1",
		actNumber = 23,
		number = 1,
		title = "Taken in Execution",
		synopsis = "Twelve fleets lie off the east wall. A longboat has put in at the fish steps with a man, a staff and a pair of irons.",
		firstStage = 116,
		lastStage = 116,
		opening = {
			deep(
				"Twelve fleets lie off the east wall in twelve colours. A longboat has put in at the fish steps with a man, a staff and a pair of irons."
			),
			foe(
				NA,
				"Na Ren, bailiff to the twelve. One debtor, Bai Wuchen, the Blood Lotus entire. Judgment was had at sea. He said: sue me. We did. I take the person."
			),
			deep(
				"Bai Wuchen puts down his chalk. He holds out both wrists, politely, as a man offers to carry something."
			),
			lin("Day sixteen. No. Put your hands down. You do not get to be noble before breakfast."),
			foe(
				NA,
				"And for the costs, security. Forty-one infants of this city, to be held aboard until the principal is paid. It is in the judgment. Page two."
			),
			captain(
				"Day sixteen. There is always a page two. Bailiff. You may have asked for a man. You will not have asked me for a nursery and lived."
			),
		},
	},
	{
		id = "bh_ep2",
		actNumber = 23,
		number = 2,
		title = "What Is Held",
		synopsis = "The flagship of the Third Throne. In the stern cabin there is a locked cradle, and a nurse who has not been paid.",
		firstStage = 117,
		lastStage = 117,
		opening = {
			deep(
				"The flagship of the Third Throne, at anchor. In the stern cabin there is a cradle with a lock on it, and a nurse who has not been paid."
			),
			foe(
				SHOU,
				"Shou Cang, keeper. My throne's heir went blank. We kept the child. A blank may be written on again. Until then it is stores. I hold stores."
			),
			tang(
				"I rowed us out under his stern in the fog. I have a tide table now. It says that we have until the ebb, and it has not been wrong yet."
			),
			lin("Day seventeen. Child two of eleven. He has put a lock on a cradle."),
			ah(
				"The Tiger said a law in our hall, and I attested it. What is held is owned. I am of record. It is so wherever I stand. Keeper. I am standing here."
			),
			captain(
				"Then look at what is holding what, Ah Yu. As you did before. I will keep him busy. I find I am in the mood."
			),
		},
	},
	{
		id = "bh_ep3",
		actNumber = 23,
		number = 3,
		title = "Three in Ten",
		synopsis = "A single junk with red sails has come up from the south against the wind. It is going from flagship to flagship.",
		firstStage = 118,
		lastStage = 118,
		opening = {
			deep(
				"A single junk with red sails has come up from the south, against the wind. It goes from flagship to flagship. At each it stays one cup of tea."
			),
			foe(
				ZHE,
				"Zhe Jia, broker for the south. I buy bad debts. Yours is very bad. The thrones paid ten and will never see one. I offer three. They are taking it."
			),
			wei("Sir. The air. It is the eleventh month and my armour is warm. There are swallows on the east wall."),
			lin("Day eighteen. Somebody is buying up everything Bai owes. That is not better. Why is that not better?"),
			deep(
				"The tablet: 'ELEVEN CREDITORS QUARREL. ONE DOES NOT.' Then, smaller: 'THE BIRD LENDS NOTHING AND STEALS NOTHING. IT BUYS. I KNOW WHAT IT WANTS.'"
			),
			captain(
				"So do I. It offered us summers once, and an orange. I kept the orange. Broker. Who is your lady buying him for?"
			),
		},
	},
	{
		id = "bh_ep4",
		actNumber = 23,
		number = 4,
		title = "The Chain",
		synopsis = "The fleets that would not sell have chained themselves hull to hull across the harbour mouth.",
		firstStage = 119,
		lastStage = 119,
		opening = {
			deep(
				"Nine fleets sold. Three would not. They have chained themselves hull to hull across the harbour mouth, a wall of ships with one man on it."
			),
			foe(
				LIAN,
				"Lian Huan, admiral. My thrones do not take three in ten. We hold this water. Your witness made it law: what is held is owned. So. We hold your sea."
			),
			ah(
				"That is what was said, and I attested it. I see ships across the mouth. I do not yet see what holds what. I am looking."
			),
			lin("Day nineteen. He has used our own law on us. I knew somebody would. I thought we would get a week."),
			deep(
				"On the Ninth ship, in the chain, a man in a good coat is kept in a cabin with the shutters closed on the seaward side. He asks, daily, why."
			),
			captain(
				"Do not look at that ship, Ah Yu. Not today. Look at the chain. A chain is held at both ends. Tang Lian. What is the other end made fast to?"
			),
		},
	},
	{
		id = "bh_ep5",
		actNumber = 23,
		number = 5,
		label = "Finale",
		title = "The Purse of the South",
		synopsis = "The lantern market, day twenty. It is midwinter and the plum trees are in leaf. Somebody is sitting on the debtor's stool, eating an orange.",
		firstStage = 120,
		lastStage = 120,
		opening = {
			deep(
				"The lantern market, day twenty. It is midwinter and the plum trees are in leaf. A woman in vermilion sits on the debtor's stool, eating an orange."
			),
			foe(
				DAN,
				"Good morning, tired boy. Good morning, guard. I am not an envoy this time. I am the purse. My lady has bought twelve claims. I hold all of him."
			),
			deep(
				"She has a red book open on her knee. Twelve receipts are pasted into it. Bai Wuchen stands in front of her with the paper on his mouth."
			),
			lin("Day twenty. Twelve. The three on the chain as well?"),
			foe(
				DAN,
				"They sold at dawn, at two in ten, when their chain came loose. I do like your tide woman. Bai Wuchen. I have come to collect you. Shall we?"
			),
			captain("Day twenty. Dan Zhu. You asked first, the last time. I said so to people. Ask now."),
		},
	},
} :: { Episode }

StorylineActXXIII.specs = {
	{
		name = "The Fish Steps",
		boss = NA,
		minions = { "mountain_bandit", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = captain(
			"He may give you his wrists if he likes. They are his. The children are not his to give, and they are not yours to hold. Read me page two again."
		),
		scene = {
			foe(
				NA,
				"It is not unkind. The infants are fed. They are held, that is all, against a sum. When a thing is held against a sum it is called a pledge."
			),
			ah(
				"I know what a pledge is. I saw a vault of them. I do not say what he intends. I say there are irons in the boat and they are small."
			),
			deep(
				"The tablet: 'THE DEBT IS MINE. THE SECURITY MUST BE MINE. I OWN NO CHILDREN.' He turns it over. 'I OWN ONE BRUTE, A TENTH OF A TENTH.'"
			),
			brute("Me. Take me. I am large. Worth forty-one small ones. Do the sum."),
			foe(
				NA,
				"The brute is attached already. He cannot be pledged twice. I am sorry. I do not write the judgments. I only bring the boat."
			),
			wei(
				"Forty-one doors. The same forty-one. Sir, they know the way by now. I have the grandmothers posted. Two of them have halberds."
			),
			captain(
				"He may give you his wrists if he likes. They are his. The children are not his to give, and they are not yours to hold. Read me page two again."
			),
		},
		victory = brute(
			"Broke the boat. Small irons went in the sea. Boss is cross. He wanted to go. Wrote it down. I pretended I could not read it."
		),
		outro = {
			foe(
				NA,
				"Resisted. The person stands over to the twentieth day. The security I will report as refused. My principals hold other security. Eleven pieces of it."
			),
			lin("Eleven pieces. He means the children they kept. Ten. We have one. Tang Lian, where are they?"),
			tang(
				"Aboard. I have been counting washing. Ten flagships have very small linen on the stern rail. The Third Throne hangs it out at dawn."
			),
			deep(
				"The tablet: 'I SAID SUE ME SO THAT IT WOULD LAND ON A MAN.' He looks at it. He adds: 'IT HAS LANDED ON A HARBOUR.' He does not show that one."
			),
			captain(
				"I saw it. You cannot hide chalk from a guard. You bought forty-one children one quiet week, Bai Wuchen. It was not nothing. Now stand up straight."
			),
		},
		defeat = "Taken in execution. The person, and page two.",
		rewards = { edicts = 3, coins = 34496000, gems = 1137900 },
		spiritIron = true,
	},
	{
		name = "The Stern Cabin",
		boss = SHOU,
		minions = { "shadow_assassin", "mountain_bandit", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = captain(
			"He has seen it and he has said it. That is your own landlord's law, Keeper, in a witness's mouth. Now give me the key, or I will hold the door."
		),
		scene = {
			foe(
				SHOU,
				"Held is owned. I heard it was said in your hall. Good. The cradle is locked. I have the key. The child is in the cradle. I hold the child."
			),
			ah(
				"I see a lock. I see a key on his belt. I see a nurse with her hand through the bars. I see a child with a fist round two of her fingers."
			),
			foe(SHOU, "The nurse is hired."),
			ah(
				"She has not been paid. She said so. Then she is not held by you. She is here because she is held by the child. I attest what I see. The fist."
			),
			lin(
				"He is doing it again. It worked on a Tiger. Keeper, I should give up now. It is much less embarrassing."
			),
			deep(
				"The nurse says, to nobody, that the child's name is Little Tide, because of the week, and that she is not leaving without her."
			),
			captain(
				"He has seen it and he has said it. That is your own landlord's law, Keeper, in a witness's mouth. Now give me the key, or I will hold the door."
			),
		},
		victory = tang(
			"Both of them, in the boat, on the ebb, as the table said. The nurse rowed. She rows better than I do. I have asked her to stay."
		),
		outro = {
			foe(
				SHOU,
				"Then every throne in the roads holds nothing. Each of those children has hold of somebody. They always do. It is the first thing they learn."
			),
			lin(
				"Child two of eleven. Day seventeen. Nine. And he is right. We need only get the witness to nine cabins."
			),
			ah(
				"I will go to nine cabins. I will say what I see in each. I cannot promise what I will see. I think I know."
			),
			captain(
				"Little Tide. I did not look to see, with this one either. I looked because she had hold of my collar. ...It is not the same. I am nearly sure."
			),
			deep(
				"By evening the word has gone round the roads faster than a boat. On ten flagships somebody quietly takes a lock off a cradle."
			),
			wei(
				"Sir. South. One sail, red, coming up against the wind as if there were none. And it is warm. Why is it warm?"
			),
		},
		defeat = "Under lock. Stores are stores.",
		rewards = { edicts = 3, coins = 37213000, gems = 1199400, shards = { heroId = "tang_lian", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "The Red Junk",
		boss = ZHE,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = captain(
			"Then she can ask him herself, to his face, as she was taught. Not buy him by the pound from people who hate him. Broker. Put the book down."
		),
		scene = {
			foe(
				ZHE,
				"For herself. The thrones cannot hold a child now. Your witness saw to it. So their claim is worth what a sealed man fetches. My lady likes a bargain."
			),
			wei("One creditor. Sir, that is worse than twelve. Twelve had to agree on where to stand."),
			foe(
				ZHE,
				"The south paid for an heir too, in years. It did not sue. It waited, and bought the suit. A debt held is a debtor held. The west taught her that."
			),
			ah("That is the law as I attested it. I do not like where it is standing. I cannot say it is not there."),
			deep(
				"The tablet: 'SHE DOES NOT WANT THE MONEY.' He writes the next line slowly. 'SHE WANTS THE FIRM. THE ONE HOUSE THAT EVER SOLD A BIRTH.'"
			),
			lin(
				"And you are the firm, entire. You said it in a market. I was so proud of you. I should like that noted, before I shout."
			),
			captain(
				"Then she can ask him herself, to his face, as she was taught. Not buy him by the pound from people who hate him. Broker. Put the book down."
			),
		},
		victory = lin(
			"Day eighteen. Nine sold before we reached him. I hit a man for buying things. It did not unbuy them."
		),
		outro = {
			foe(
				ZHE,
				"Nine in the book. The other three will sell when they are frightened. They will be. My lady is on her way. You will know by the fruit."
			),
			deep(
				"Night, the east wall. Bai Wuchen sits with his back to the parapet. Mei Lan sits down beside him. She has the fan she is keeping for him."
			),
			captain(
				"You cannot talk, so I will. I was held sixteen years by a post. Nobody bought me. It is not the same. But I know the look. You have it."
			),
			deep(
				"He lifts the tablet. He does not write on it. After a while he puts it face down on the stone and leaves his hand on it."
			),
			captain(
				"Good. I do not need it in chalk. You took a seat so that a debt would fall on you, and it has. I am staying until the watch changes."
			),
			ah(
				"I am of record, and I am on the stair. I saw two people sit on a wall and say nothing for an hour. That is so. I do not think it was nothing."
			),
		},
		defeat = "Three in ten. Entered, and cheap.",
		rewards = { edicts = 3, coins = 39990000, gems = 1266900 },
		spiritIron = true,
	},
	{
		name = "The Harbour Mouth",
		boss = LIAN,
		minions = { "rogue_cultivator", "shadow_assassin", "mountain_bandit", "shadow_assassin" },
		intro = {},
		reply = captain(
			"You hold a chain, Admiral. The chain is fast to our wall. Our wall is held by forty grandmothers. I should check which way your law runs."
		),
		scene = {
			foe(
				LIAN,
				"Nothing leaves and nothing enters. The debtor is inside it. The security is inside it. We need not come ashore. We need only stay."
			),
			tang(
				"The landward end. He made it fast to the old east sluice. To our ringbolt. The one I hang my tide stick on."
			),
			ah(
				"Then I see a chain. I see three fleets holding one end. I see this city's wall holding the other. I attest both ends. That is so."
			),
			lin(
				"We hold his chain. So we hold his ships. So. Oh. I see. I really do like that law, when it is pointing the right way."
			),
			foe(LIAN, "A ringbolt does not hold a fleet."),
			brute("I do. Give me the end."),
			captain(
				"You hold a chain, Admiral. The chain is fast to our wall. Our wall is held by forty grandmothers. I should check which way your law runs."
			),
		},
		victory = brute("Pulled. Ships came. All three fleets, like ducks. Boss clapped. No sound. He did the hands."),
		outro = {
			foe(
				LIAN,
				"Hauled in by my own cable, before my own crews. They will sell now. I cannot stop them. A throne that has been towed is not a throne."
			),
			deep(
				"The tablet: 'DO NOT LET THEM SELL.' He holds it up to three fleets. They are already lowering boats toward a red sail."
			),
			lin("Day nineteen. We won, and it made it worse. I am beginning to recognise the feeling."),
			captain(
				"Twelve of twelve by morning, then. One hand on all of it. Ah Yu. When she comes she will put that hand on him. You will have to see it."
			),
			ah(
				"I will see it. I will say what I see. I have not once been able to do less. Mei Lan. I am sorry for what it is going to cost him."
			),
			tang(
				"The gauge reads summer. It is a tide gauge. It has no business reading a season. And the oranges on the south gate have ripened overnight."
			),
		},
		defeat = "Ship to ship. Nothing leaves.",
		rewards = { edicts = 4, coins = 43082000, gems = 1342200 },
		spiritIron = true,
	},
	{
		name = "The Lantern Market, Midwinter",
		boss = DAN,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "mountain_bandit" },
		intro = {},
		reply = captain(
			"He has answered. He nodded. I saw it, and so did the witness. Now you have to get him out of this market. Past me. I am asking you not to."
		),
		scene = {
			foe(
				DAN,
				"Very well. I ask. Bai Wuchen, head of the Blood Lotus: will you come south and keep my lady's books? She will have the firm either way."
			),
			deep(
				"The tablet: 'IF YOU HOLD THE DEBT AND YOU HOLD THE DEBTOR, WHAT IS OWED?' He holds it where she can read it. His hand is quite steady."
			),
			foe(
				DAN,
				"...Oh, you clever boy. Nothing. A purse cannot owe itself. The moment I take your sleeve, twelve advances are paid in full. And you are mine."
			),
			lin(
				"He knew. He has known since the red junk. That is why he said do not let them sell, and then let them. Bai Wuchen, you look at me."
			),
			ah(
				"If she takes his sleeve, I will see it, and it will be title. The debt will be gone from every child and every door. And he will be held. Both are so."
			),
			deep(
				"He looks at Lin Mei. He looks at the forty-one doors. He nods to the woman in vermilion, once, as a man nods to close a sale."
			),
			captain(
				"He has answered. He nodded. I saw it, and so did the witness. Now you have to get him out of this market. Past me. I am asking you not to."
			),
		},
		victory = ah(
			"I see her hand on his sleeve. I see that he put the sleeve there. The debt is held by the one who holds the debtor. It is paid. That is so."
		),
		outro = {
			deep(
				"She took his sleeve in the end because he held it out. Across the roads twelve flags come down. In the red book twelve receipts curl and go white."
			),
			foe(
				DAN,
				"Paid in full, by merger. The tidiest thing I ever bought. No child in this city is security for anything. Guard, you may have that in writing."
			),
			deep(
				"The paper strip on his mouth has nothing left to seal. It falls. Bai Wuchen opens his mouth. He looks at Lin Mei. He shuts it again."
			),
			deep(
				"He writes: 'I AM NOT MINE TO SPEAK FOR.' He gives her the tablet and the chalk. It is the first thing he has ever handed over without a remark."
			),
			lin(
				"Day twenty. No. You take that back. You do not get to be quiet on purpose. Dan Zhu. What does she want a firm that sells births for?"
			),
			foe(
				DAN,
				"For what you taught us, tired boy. Held is owned. My lady holds the one house that ever placed an order with the Wheel. Nine children came with it."
			),
			wei("Nine. Sir, she bought the cradles with the claims. The locks came off, and the receipts did not."),
			captain(
				"Day twenty of forty years. I had him for one hour on a wall. Dan Zhu. I liked you. I kept the orange. I am coming south for my friend."
			),
			foe(
				DAN,
				"I should be disappointed otherwise. Bring the witness. My lady has never been attested. She is rather looking forward to it."
			),
			deep(
				"At noon, in midwinter, the south gate opens from outside. There is no one there. Only summer, standing in the road, the colour of a wing."
			),
		},
		defeat = "Bought, and held. A purse cannot owe itself.",
		rewards = { edicts = 8, coins = 52075000, gems = 1768200 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActXXIII.specs == StorylineActXXIII.act.lastStage - StorylineActXXIII.act.firstStage + 1,
	"StorylineActXXIII: stage specs must cover the act's stage range"
)

return StorylineActXXIII
