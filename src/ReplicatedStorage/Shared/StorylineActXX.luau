--!strict

-- Storyline Act XX "Every Bell at Once": stages 101-105 across five episodes, unlocked once Act XIX is cleared.
-- It opens Arc IV, "The Buyers", back in the living world.
--
-- The Wheel forgot its orders; the buyers did not. Forty-one children were born in the capital that morning,
-- and a dozen thrones' factors come to take one of each. Ah Yu, who cannot lie, confirms that a boy was born
-- on a given turn, and it is worth more to them than a receipt (stage 101). The White Tiger takes possession
-- of the lying-in houses; Bai Song holds a door all night and has it witnessed (stage 102). The buyers pool
-- and serve the last Bai as heir to the firm; in daylight he takes his grandmother's seat so that the debt is
-- his and not the children's, and stops being counsel (stage 103). The Regent's old court raises a canopy and
-- proclaims a Crown Prince reborn, to be found, sealed and given a regency (stage 104). The Grand Secretary
-- has the heir's seal and needs only a child; nobody living can say the name. By nightfall every buyer has
-- proclaimed an heir, and the sky over the eastern sea is the colour of a robe (stage 105).
--
-- Mei Lan speaks as herself throughout. Ah Yu is a witness of record: he does not lie and does not accuse.
-- Long Zhenhai has no line; he is reported.
--
-- Pure data registered by StorylineConfig, like StorylineActXIX. StorylineService grants the first-clear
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

local StorylineActXX = {}

StorylineActXX.act = {
	number = 20,
	numeral = "XX",
	title = "Every Bell at Once",
	glyph = "齊鳴",
	firstStage = 101,
	lastStage = 105,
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
-- The Mount Hua gate guard who lost his gate in Act XIII.
local function gate(text: string): Line
	return { speaker = "Bai Song", sprite = "bai_song", side = "ally", text = text }
end
-- Herself, on the first days of forty years.
local function captain(text: string): Line
	return { speaker = "Mei Lan", portrait = "mei_lan", side = "ally", text = text }
end
-- The Vermilion Bird's envoy (Acts XI and XIV), here as a buyer with a receipt.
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
local SHOU = boss(
	"factor_shou_ju",
	"Factor Shou Ju",
	"Factor to a Throne Abroad",
	"factor_shou_ju",
	"gold",
	"fan",
	"Paid in Advance",
	3700,
	102,
	32,
	108,
	"factor_shou_ju",
	"收據"
)
local BO = boss(
	"seizer_bo_duo",
	"Seizer Bo Duo",
	"The White Tiger's Hand",
	"seizer_bo_duo",
	"ink",
	"saber",
	"Possession by Morning",
	3750,
	104,
	32,
	116,
	"seizer_bo_duo",
	"剝奪"
)
local ZHAI = boss(
	"assignee_zhai_zhu",
	"Assignee Zhai Zhu",
	"Assignee for the Twelve Buyers",
	"assignee_zhai_zhu",
	"blood",
	"sword",
	"Deliver or Refund",
	4160,
	115,
	33,
	110,
	"assignee_zhai_zhu",
	"債主"
)
local XUAN = boss(
	"herald_xuan_gao",
	"Herald Xuan Gao",
	"Herald of the Restoration",
	"herald_xuan_gao",
	"gold",
	"staff",
	"Proclaimed at Noon",
	3700,
	102,
	34,
	108,
	"herald_xuan_gao",
	"宣告"
)
-- The act boss: the head of the Regent's old court, holding the heir's seal from the vault of Act V.
local CHENG = boss(
	"grand_secretary_cheng_gui",
	"Grand Secretary Cheng Gui",
	"Protector of the Restoration",
	"grand_secretary_cheng_gui",
	"gold",
	"sword",
	"By the Heir's Own Seal",
	4450,
	106,
	38,
	118,
	"grand_secretary_cheng_gui",
	"成規"
)

StorylineActXX.episodes = {
	{
		id = "eb_ep1",
		actNumber = 20,
		number = 1,
		title = "Every Bell",
		synopsis = "Forty-one children were born in the capital between dawn and the second watch. Nobody ordered one of them.",
		firstStage = 101,
		lastStage = 101,
		opening = {
			deep(
				"The capital, held up by hands. Every bell in it is ringing. Forty-one children were born here this morning. Nobody ordered one of them."
			),
			lin("Day one. Of forty years. I am counting aloud so that you hear it, Mei Lan. Get used to it."),
			captain(
				"Day one. I had forgotten what stairs do to knees. It is wonderful. Do not tell me how many are left. Tell me how many are done."
			),
			deep(
				"At the south gate, a carriage. Then another. By noon the road is carriages to the horizon, and each has a different crest."
			),
			dan(
				"Good morning, tired boy. My lady paid for an heir for the south. In years, in advance. I have the receipt. I hear the shop has lost its books."
			),
			foe(
				SHOU,
				"Shou Ju, factor to a throne across the water. One son, ordered, paid. Born this morning, by the bells. I am to take delivery. Which is ours?"
			),
		},
	},
	{
		id = "eb_ep2",
		actNumber = 20,
		number = 2,
		title = "Forty-One Doors",
		synopsis = "No carriage comes to this door. The paving in front of it has simply become somebody's.",
		firstStage = 102,
		lastStage = 102,
		opening = {
			deep(
				"A lying-in house by the Coppersmiths' field. A man in Mount Hua grey has put a lintel across the door and is standing under it."
			),
			gate(
				"Bai Song, Mount Hua, gate guard. I asked you for a gate. You have given me forty-one doors, with a mother behind each. I accept."
			),
			deep(
				"No carriage comes to this door. The paving in front of it has simply become somebody's. A white notice is nailed to the post. It says: OURS."
			),
			foe(
				BO,
				"Bo Duo. The west does not take delivery. It takes possession. The Tiger paid for a cub. What is born under a roof it has claimed is claimed."
			),
			captain(
				"I have had that nail through my shadow. I know how it goes in. Gate guard. Which hand does he favour?"
			),
			gate(
				"The left. I have watched him an hour. He has not blinked. I have, twice. I am ashamed of the second."
			),
		},
	},
	{
		id = "eb_ep3",
		actNumber = 20,
		number = 3,
		title = "The Heir to the Firm",
		synopsis = "The lantern market, in daylight. A table, and twelve receipts laid out in a fan.",
		firstStage = 103,
		lastStage = 103,
		opening = {
			deep(
				"The lantern market, in daylight. A table. Twelve receipts laid out in a fan. Behind it a woman in dark red, with a clerk's patience."
			),
			foe(
				ZHAI,
				"Zhai Zhu, assignee for the buyers. All twelve. They have pooled. It is cheaper to sue once. Bai Wuchen. You are served."
			),
			bai("For what? I am counsel. I have a coat."),
			foe(
				ZHAI,
				"You are the last Bai. The Matriarch's seat is yours. The Regent offered it to you in this market. The Rooms traded under that seat."
			),
			foe(
				ZHAI,
				"The firm took payment and has not delivered. Its heir delivers, or refunds. Twelve thrones' advances. Or forty-one children, as security."
			),
			captain(
				"Bai Wuchen. You lost a duel here once, on purpose, so that nobody would watch you. It is noon. Everyone is watching."
			),
		},
	},
	{
		id = "eb_ep4",
		actNumber = 20,
		number = 4,
		title = "Proclaimed at Noon",
		synopsis = "A yellow canopy in the Bell Court, and grey court robes not seen in the street since the dragons came off the gates.",
		firstStage = 104,
		lastStage = 104,
		opening = {
			deep(
				"The Bell Court. A yellow canopy. Under it, grey court robes that have not been seen in the street since the dragons came off the gates."
			),
			foe(
				XUAN,
				"Xuan Gao, herald. Hear it. The house of Long is not vacant. By the bells, the Crown Prince is born again. The Restoration will find him."
			),
			wei(
				"The Regent's men. The old court. I wondered where they went when the palace sank. They went home and kept their caps."
			),
			foe(
				XUAN,
				"One of forty-one. Each will be examined. The child that is found will be acknowledged, sealed and raised. A regency will be required."
			),
			captain(
				"Naturally. They do not want a prince. They want sixteen more years of a chair with a boy beside it."
			),
			ah(
				"I was that boy. I can say what it was like. I cannot say they mean harm. I have not seen them do any yet. That is so, and I dislike it."
			),
		},
	},
	{
		id = "eb_ep5",
		actNumber = 20,
		number = 5,
		label = "Finale",
		title = "The Yellow Cradle",
		synopsis = "A cradle in yellow silk, a lacquer box, and forty-one mothers kept back by spears.",
		firstStage = 105,
		lastStage = 105,
		opening = {
			deep(
				"The rim of the hollow, where the city sat as a bench. A cradle in yellow silk. A lacquer box. Forty-one mothers, kept back by spears."
			),
			foe(
				CHENG,
				"Cheng Gui, Grand Secretary. I served your father, your uncle, and the chair between them. I am what a court is when the king is out."
			),
			foe(
				CHENG,
				"I do not need to know which child. I need a child, a seal and a morning. The occupants have owned this realm a year. Look at it. It is crooked."
			),
			gate(
				"It is standing. I have never been so proud of something so ugly. I said that once. I should like it entered again."
			),
			bai(
				"For the Lotus, in default. The firm objects. You are sealing stock the firm never delivered. Take it up with me. I am very available."
			),
			captain(
				"Grand Secretary. That cradle has no tag. I was there when it went blank. I poured. You are filling the one thing I emptied."
			),
		},
	},
} :: { Episode }

StorylineActXX.specs = {
	{
		name = "The South Road",
		boss = SHOU,
		minions = { "mountain_bandit", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"I watched the orders go, Factor. Every tag went blank. I can attest that nobody ordered these children. Turn your carriage."
		),
		scene = {
			foe(
				SHOU,
				"Any of them might be ours. So my instructions are simple. Take one of each crest, and let the throne decide at leisure."
			),
			wei(
				"One of each. Sir, there are a dozen crests on that road, and forty-one children. He means all of them."
			),
			dan(
				"Oh, I shall take none. The Bird lends nothing and steals nothing. But I am the only one on this road who was told to ask first."
			),
			ah(
				"A boy was born this morning on a turn that was given. I do not know which child. I do not know that he is in this city. That is so."
			),
			foe(
				SHOU,
				"The witness confirms it. There is one. And he cannot lie. Thank you. That is worth more to my throne than the receipt."
			),
			captain(
				"Ah Yu. ...No. Do not be sorry. I would not have you otherwise. But I shall stand a little in front of you when they ask things."
			),
			ah(
				"I watched the orders go, Factor. Every tag went blank. I can attest that nobody ordered these children. Turn your carriage."
			),
		},
		victory = wei(
			"Forty-one. I have the list. I am not saying this one aloud. A list of children is a thing you keep inside your coat."
		),
		outro = {
			foe(
				SHOU,
				"I am one factor. There are eleven crests behind me, and four buyers who do not use carriages. You cannot fight a queue."
			),
			bai(
				"A receipt lies against the firm that issued it. Sue the Wheel. ...It has forgotten that it owes you. Yes. Counsel sees the difficulty."
			),
			dan(
				"The Wheel had spokes, Young Master. Nine Rooms. The Rooms had a house. The house has an heir. He is wearing rather a nice coat."
			),
			bai("...I do not care for where that sentence went."),
			lin("Mei Lan. One of those forty-one might be..."),
			captain(
				"Do not. I gave him so that I would not know. If I look at them to see, I have taken it back. I am going to look at all of them the same."
			),
		},
		defeat = "Paid in advance. Delivery taken.",
		rewards = { edicts = 3, coins = 8422000, gems = 277800 },
		spiritIron = true,
	},
	{
		name = "The Lying-In House",
		boss = BO,
		minions = { "shadow_assassin", "mountain_bandit", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = gate(
			"A door is not held by the one who nails it. It is held by whoever is still under it in the morning. Seizer. I have all night."
		),
		scene = {
			foe(
				BO,
				"The others will bicker over receipts. We do not. The house is ours, so the cradle is ours, so what is in it. It is very quiet law."
			),
			bai("Witnessed possession is title. I remember. I tied a silk over my eyes so as not to witness it."),
			ah(
				"I cannot do that. I am of record. If I see him hold this door one night, I have seen it. Then it is his, and I made it so by standing here."
			),
			captain(
				"Then do not stand here. Go and be a witness somewhere else until morning. That is not hiding. I am asking as the duty officer."
			),
			ah(
				"...I will go and count the other forty doors. I will not see this one. Mei Lan. That is the first time you have sent me away."
			),
			captain("It is. I do not like it. Go."),
			gate(
				"A door is not held by the one who nails it. It is held by whoever is still under it in the morning. Seizer. I have all night."
			),
		},
		victory = gate(
			"Morning. I am under it. He is not. I should like the witness fetched now, please. I want this one seen."
		),
		outro = {
			deep(
				"Ah Yu comes back at dawn. He looks at the door, the lintel, the man under it. He says: I see Bai Song holding this door. That is so."
			),
			foe(
				BO,
				"Witnessed. Against us. By our own rule. ...The Tiger will send someone who does not need to sleep."
			),
			gate(
				"Then I want relief. Mount Hua has novices who were frightened into the trade by a story about a guard at a door. Send for them."
			),
			captain(
				"Sixteen years at a door. ...Tell them she got forty more after it, and bad knees. They should have the end of the story."
			),
			lin("Day two."),
			wei(
				"Sir. The Bell Court. The benches are full, and not with our people. Grey robes. Court caps. They have put up a yellow canopy."
			),
		},
		defeat = "Possession by morning. OURS.",
		rewards = { edicts = 3, coins = 9085000, gems = 292800, shards = { heroId = "bai_song", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "The Lantern Market, Noon",
		boss = ZHAI,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = bai(
			"The firm disputes nothing and delivers nothing. The firm has one asset, and it is me. Assignee. Come and attach it."
		),
		scene = {
			bai(
				"I can disclaim. One line. 'I am not the Lotus.' I have said it since the lake. Then the suit falls on nobody, and they take the children."
			),
			foe(
				ZHAI,
				"Just so. Or you accept the seat and the debt is yours. A dozen thrones' worth. You would be the poorest man under heaven, by some way."
			),
			lin(
				"You are thinking about it. Stop looking pleased. This is not a clever thing. It is a stupid, enormous thing."
			),
			bai(
				"It is both. Ah Yu. I want it witnessed, in daylight, with the roofs full. I am done with having watchers and no witness."
			),
			deep(
				"He takes off counsel's coat and folds it. Underneath he is wearing red silk. He has been wearing it the whole time."
			),
			bai(
				"I am Bai Wuchen. I take my grandmother's seat. I am the Blood Lotus, entire. The firm is in default. It will not deliver. Sue me."
			),
			ah("I saw him take it. Noon, the lantern market. Nobody made him. That is so."),
			bai(
				"The firm disputes nothing and delivers nothing. The firm has one asset, and it is me. Assignee. Come and attach it."
			),
		},
		victory = bai(
			"I spent my whole life getting out of that chair. I should like it noted that I sat down in it on purpose."
		),
		outro = {
			foe(
				ZHAI,
				"Then the children are not security. You are. Twelve thrones have one debtor, and he is standing in a market. They will be so relieved."
			),
			bai(
				"A party cannot be counsel. I have just lost the only work I was ever good at. Somebody else must be clever at the bench."
			),
			captain("I will carry the coat. I carry things. You may have it back when you are solvent."),
			lin("Day three. And the idiot is the Blood Lotus."),
			ah("Bai. You chose a side."),
			bai("In daylight. I thought I should try it once. ...What is that canopy? Nobody told me about a canopy."),
		},
		defeat = "Deliver, or refund. Forty-one, as security.",
		rewards = { edicts = 3, coins = 9763000, gems = 309300 },
		spiritIron = true,
	},
	{
		name = "Under the Canopy",
		boss = XUAN,
		minions = { "rogue_cultivator", "shadow_assassin", "mountain_bandit", "shadow_assassin" },
		intro = {},
		reply = captain(
			"You will examine no one. A guard reads everything that goes into those rooms, and I have read you. Herald. Fold your canopy."
		),
		scene = {
			foe(
				XUAN,
				"Witness. You are of record. One question, before the city. Was the Crown Prince born again this morning?"
			),
			ah(
				"A boy was born this morning on a turn that was given him. He is no prince. He has no name. He is not mine to point at. That is all that is so."
			),
			foe(
				XUAN,
				"'A boy was born.' The witness of record confirms the birth. Enter it. The rest is for the Restoration to determine."
			),
			lin("He is using you. Every true thing you say, he nails up. Ah Yu, stop answering."),
			ah(
				"I may not refuse a question in open court. I can only be exact. I mean to be so exact that he chokes on it."
			),
			captain(
				"Herald. I carried the last one out of that hall in a wine cart. Ask me what a regency is for. I will answer at length."
			),
			deep(
				"They carry one infant to the cells to be acknowledged. Long Zhenhai will not look. He looks at nothing now that holds a reflection. An eye does."
			),
			captain(
				"You will examine no one. A guard reads everything that goes into those rooms, and I have read you. Herald. Fold your canopy."
			),
		},
		victory = wei(
			"I served that court thirty years. I knew every cap. Not one of them drove a pile. I checked my list."
		),
		outro = {
			foe(
				XUAN,
				"The Restoration does not need your leave. It has an instrument. Under the old throne there was a lacquer box. The Grand Secretary has it."
			),
			ah(
				"The heir's seal. The last I saw of it, it was in the vault. I sealed forty papers with it once without reading. I know what it can do."
			),
			bai(
				"Whoever holds it speaks with the heir's mouth. They do not need the right child. They need any child, and that."
			),
			captain(
				"Whichever child they seal is some mother's, and is not him. And I still will not look at their faces to check. Hold me to it."
			),
			lin("Day four. I am holding both of you to things. It is exhausting."),
			deep(
				"At dusk the canopy is carried to the rim of the hollow. Under it, a cradle in yellow silk, empty, and a man with a lacquer box on his knees."
			),
		},
		defeat = "Proclaimed at noon. A regency will be required.",
		rewards = { edicts = 4, coins = 10518000, gems = 327700 },
		spiritIron = true,
	},
	{
		name = "The Rim of the Hollow",
		boss = CHENG,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "mountain_bandit" },
		intro = {},
		reply = ah(
			"I will say what that seal did in my hand, to anyone who asks, for as long as you hold it. Put it down, Grand Secretary."
		),
		scene = {
			foe(CHENG, "Witness. This seal. Is it the heir's?"),
			ah("It is the seal I held at sixteen. I see it. That is so."),
			foe(CHENG, "And is the heir dead?"),
			ah(
				"A boy of that name is entered deceased, with no line through it. I watched him drink. The name went with him. I cannot say it. Nor can you. Try."
			),
			deep(
				"The Grand Secretary opens his mouth to proclaim. Nothing comes. He tries again. Round the rim, forty-one mothers watch a man fail to say a word."
			),
			foe(
				CHENG,
				"...Then he shall have a new one. A seal does not need a name. It needs a hand. The first form is the Secretary's. The second is the seal's own."
			),
			captain(
				"Lin Mei. Day five. If this goes badly, count the rest without me, and count them properly. Ah Yu. Beside."
			),
			ah(
				"I will say what that seal did in my hand, to anyone who asks, for as long as you hold it. Put it down, Grand Secretary."
			),
		},
		victory = gate(
			"Forty-one doors, forty-one mothers, forty-one children. I counted them home. Nobody is to tell me which one. I have a gate. That will do."
		),
		outro = {
			deep(
				"The lacquer box falls. The seal rolls to the lip of the hollow and stops against Ah Yu's foot. He does not pick it up. He looks at it some time."
			),
			ah(
				"I will not hold it. I will not break it. If I am asked where it is, I will say. Mei Lan. I do not know what to do with a thing I cannot lie about."
			),
			captain(
				"Give it to someone who is not you. ...Not me. I have put down enough. Lin Mei. You are the one holding people to things."
			),
			lin(
				"Day five. Fine. I have a tally, a sister, and the Imperial Seal in a soup bowl. Somebody is going to write this down wrong."
			),
			foe(
				CHENG,
				"It is done regardless. I did not need to say his name. I only needed it known that there is one. Listen."
			),
			wei(
				"Sir. Riders, on every road. The south has proclaimed a Crown Prince reborn. So has the west. So has a throne I never heard of. Each has a child."
			),
			bai(
				"A dozen heirs by nightfall, each sealed by somebody. And one true answer, which the only honest man alive does not know."
			),
			deep(
				"Far off, over the eastern sea, a colour comes into the sky that the city has seen once before. It is the colour of a robe."
			),
		},
		defeat = "Sealed, by the heir's own seal. Long live the Regency.",
		rewards = { edicts = 8, coins = 12714000, gems = 431700 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActXX.specs == StorylineActXX.act.lastStage - StorylineActXX.act.firstStage + 1,
	"StorylineActXX: stage specs must cover the act's stage range"
)

return StorylineActXX
