--!strict

-- Storyline Act XV "Two Bowls": stages 76-80 across five episodes, unlocked once Act XIV is cleared.
-- It opens Arc III, "The Lower Courts".
--
-- The name was said before a witness and a man entered as dead answered to it, so the lower courts send a
-- constable to correct him. Granny Meng has two bowls poured at the south gate: his, sixteen years late, and one
-- for Mei Lan, who can be poured for now that she has a shadow (stage 76). The court sits at the feast the dead
-- keep; the boy in feast robes stands up off the floor, the ink takes Mei Lan's name, and the Blood Lotus files
-- for the spare Tianyu as an unpaid fee (stage 77). Bai Wuchen's own testimony is turned on Mei Lan, so he has
-- himself struck as a witness and goes on a shelf as a deposit (stage 78). One short cell scene with the Regent,
-- then Mei Lan holds her bowl and sets it down full (stage 79). The boy drinks the first bowl, the entry closes
-- with no line through it, and the name goes with him. The second bowl is gone from the table (stage 80).
--
-- Mei Lan speaks as herself throughout.
--
-- Pure data registered by StorylineConfig, like StorylineActXIV. StorylineService grants the first-clear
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

local StorylineActXV = {}

StorylineActXV.act = {
	number = 15,
	numeral = "XV",
	title = "Two Bowls",
	glyph = "兩碗",
	firstStage = 76,
	lastStage = 80,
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
-- The Blood Sect saber freed from the dark in Act IV. She asked one thing then: which way.
local function xue(text: string): Line
	return { speaker = "Xue Ying", sprite = "xue_ying", side = "ally", text = text }
end
-- Herself.
local function captain(text: string): Line
	return { speaker = "Mei Lan", portrait = "mei_lan", side = "ally", text = text }
end
-- The death the book kept (Act IX): Ah Yu's second shadow, in feast robes.
local function boy(text: string): Line
	return {
		speaker = "The Prince as Entered",
		sprite = "the_entered_prince",
		portrait = "the_entered_prince",
		faction = "gold",
		side = "ally",
		text = text,
	}
end
-- Granny Meng from the first landing (Act IX), come up with her cart.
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
-- The Blood Lotus's auctioneer from Act XIV, without her hammer.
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
local NIU = boss(
	"constable_niu_tou",
	"Constable Niu",
	"Server of the Lower Courts",
	"constable_niu_tou",
	"ink",
	"staff",
	"Return of Service",
	3500,
	98,
	32,
	108,
	"constable_niu_tou",
	"牛頭"
)
local MA = boss(
	"usher_ma_mian",
	"Usher Ma",
	"Usher to the Feast in Session",
	"usher_ma_mian",
	"ink",
	"saber",
	"One Shadow Each",
	3750,
	104,
	32,
	116,
	"usher_ma_mian",
	"馬面"
)
local XUN = boss(
	"proctor_xun_zheng",
	"Proctor Xun Zheng",
	"Examiner of Witnesses",
	"proctor_xun_zheng",
	"ink",
	"fan",
	"Three Questions",
	3780,
	105,
	33,
	110,
	"proctor_xun_zheng",
	"訊證"
)
local OU = boss(
	"advocate_hong_ou",
	"Advocate Hong Ou",
	"Pleader for the Still Lotus Rooms",
	"advocate_hong_ou",
	"blood",
	"sword",
	"Kindly Meant",
	3700,
	102,
	34,
	108,
	"advocate_hong_ou",
	"紅藕"
)
-- The act boss: the judge of the lower bench, who corrects entries.
local LU = boss(
	"judge_lu_of_the_lower_bench",
	"Judge Lu",
	"Corrector of Entries",
	"judge_lu_of_the_lower_bench",
	"ink",
	"staff",
	"Struck at One Stroke",
	4450,
	106,
	38,
	116,
	"judge_lu_of_the_lower_bench",
	"勾正"
)

StorylineActXV.episodes = {
	{
		id = "tb_ep1",
		actNumber = 15,
		number = 1,
		title = "Soup Keeps",
		synopsis = "A soup cart at the south gate with one wheel off the ground. Two bowls, poured, steaming.",
		firstStage = 76,
		lastStage = 76,
		opening = {
			deep(
				"The south gate, an hour after the hammer. A soup cart with one wheel off the ground. An old woman. Two bowls, poured, steaming."
			),
			ah("Granny Meng. You kept my cup sixteen years. You told me it had gone cold."),
			granny("I warmed it. I can do that. Sit. Everyone sits. ...No. You never do. Stand, then, and be told."),
			granny(
				"A name was called and a dead man answered. Below, that is an error. One bowl, and you are not him. No error. On you go, lighter."
			),
			captain("And the second bowl?"),
			granny("Later. Soup keeps. Here comes the paperwork."),
			foe(
				NIU,
				"Niu, constable to the Lower Courts. Long Tianyu, deceased. You are to attend and be corrected. I am to bring you. I have a rope."
			),
		},
	},
	{
		id = "tb_ep2",
		actNumber = 15,
		number = 2,
		title = "The Feast, In Session",
		synopsis = "The feast tables are desks now. Every plate is an abacus. Nobody is eating.",
		firstStage = 77,
		lastStage = 77,
		opening = {
			deep(
				"Under the cracked seat, the stair. Lin Mei ties the cord to his wrist. She says nothing about stairs this time. She ties it very tight."
			),
			deep(
				"At the first turn a woman is sitting on the step in the dark, a saber across her knees. She has been there some time."
			),
			xue(
				"Xue Ying. Your people broke a lock at Still Lotus Lake. I asked which way. Somebody pointed. I am returning it. Down. I see well in this."
			),
			captain(
				"A year in the dark, they said. I did sixteen at a door. We should compare. Later. Take his left. I have his right."
			),
			deep(
				"The Hall of Ten Thousand Autumns, as the dead keep it. The feast tables are desks now. Every plate is an abacus. Nobody is eating."
			),
			foe(
				MA,
				"Ma, usher. Parties to the left. Witnesses to the right. Shadows, one each. ...Sir. You have two. One will have to wait outside."
			),
		},
	},
	{
		id = "tb_ep3",
		actNumber = 15,
		number = 3,
		title = "The Witness Is Examined",
		synopsis = "The witness stand is a place setting. One cup, turned over.",
		firstStage = 78,
		lastStage = 78,
		opening = {
			deep(
				"The witness stand is a place setting. One cup, turned over. Bai Wuchen sits at it very straight. He has gone the colour of the cloth."
			),
			foe(
				XUN,
				"Xun Zheng, Proctor. Three questions. You are of record. You cannot lie. We find that restful. One. Did a man say: I am Long Tianyu?"
			),
			bai("...He did. This morning. I witnessed it, eyes open. I was rather proud of the eyes."),
			foe(XUN, "Two. On the Dragon Stair you swore his second life was a sale. Not a loan. Sold to whom?"),
			bai(
				"To the woman who paid. ...Oh. Oh, that is neat. I see where three is going, and I should like to go home."
			),
		},
	},
	{
		id = "tb_ep4",
		actNumber = 15,
		number = 4,
		title = "The Second Bowl",
		synopsis = "The court has risen for the evening. Someone has set a bowl at her place. It is still warm.",
		firstStage = 79,
		lastStage = 79,
		opening = {
			deep(
				"The cells, propped level on roof beams. Long Zhenhai has been allowed a lamp. He has a caller. She did not use the door."
			),
			regent(
				"A woman in crimson. She says there is a soup that ends a trial. No memory, no evidence. She asked what I would give for it."
			),
			regent(
				"I told her to get out. It took me too long to say. She noticed. She smiled, and she left the door open behind her."
			),
			deep(
				"Below. The court has risen for the evening. At an empty place on the petitioners' table, someone has set a bowl. It is steaming."
			),
			foe(
				OU,
				"Hong Ou, advocate for the Rooms. Captain. The Granny's cart is slow, so we had yours brought down. Sit. Nobody is watching."
			),
			captain("Everyone is watching. It is a court. And I do not sit."),
		},
	},
	{
		id = "tb_ep5",
		actNumber = 15,
		number = 5,
		label = "Finale",
		title = "Corrected",
		synopsis = "The high table, where the uncle sat. A brush as long as a spear, and a book with no far edge.",
		firstStage = 80,
		lastStage = 80,
		opening = {
			deep(
				"The high table, where the uncle sat. A judge in ink-black robes. A brush as long as a spear. A book, open, with no far edge."
			),
			foe(
				LU,
				"Lu, of the lower bench. I correct entries. I have corrected kings. Long Tianyu. Both of you. Stand where I can read you."
			),
			foe(
				LU,
				"A death was struck out of my book from below. Sixteen years, one short. Magistrate Cui wept on my sleeve. I had to get a new sleeve."
			),
			ah("I met him. I was sorry about his sums. I am still not holding still."),
			foe(
				LU,
				"No witness. Evidence that will not drink. A cult filing for the remains. I shall make it simple. One line. One of you goes under it."
			),
			captain(
				"Then you will want to move me first, my lord. I am standing next to him. It is a new post. I mean to keep it."
			),
		},
	},
} :: { Episode }

StorylineActXV.specs = {
	{
		name = "The South Gate",
		boss = NIU,
		minions = { "mountain_bandit", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"Coil your rope, Constable. I know the way down. I have been once, and I did not care for being led."
		),
		scene = {
			foe(
				NIU,
				"It is not an arrest. An arrest is for the living. This is a return. Entered. Struck out. Now answering. Three states. One is allowed."
			),
			lin("He gave that name back. To a dragon, in front of all of us. He is Ah Yu."),
			foe(
				NIU,
				"He said it this morning, in open court, before a witness. We heard it through the floor. So did the other one."
			),
			deep(
				"His second shadow lifts its head. It does not lie where the lamp says it should. It is wearing feast robes, and it is facing the cart."
			),
			captain(
				"He goes down on his own feet, Constable, and I go next to him. Not behind. Put that in your return. It is a recent arrangement."
			),
			foe(
				NIU,
				"You, I cannot see properly. You were a hole. You are less of one. ...There is a second bowl, Captain. I should think about that."
			),
			ah("Coil your rope, Constable. I know the way down. I have been once, and I did not care for being led."),
		},
		victory = lin(
			"He had the head of an ox. I hit a constable of the dead and he was an ox. I am not sorry. He had a rope."
		),
		outro = {
			granny(
				"The second is hers. I would not pour for her before. No shadow, no bowl. Now she trips on steps. So. It is poured."
			),
			captain("...A grey hair, a kettle, and now a bowl. People keep giving me things."),
			granny(
				"Both drink, and it is clean. No prince. No guard who wrote a line. A staff boy and a tired woman, strangers, in a city that stands."
			),
			ah("And the boy in the robes?"),
			granny(
				"Nobody's. Back to his feast, and no one living knows he is at it. That is what forgotten is, child. You said you did not care for it."
			),
			foe(
				NIU,
				"The stair is under the seat. The court sits at the feast. Bring the witness. The bench has questions about his handwriting."
			),
			bai("My handwriting is superb. That is what worries me."),
		},
		defeat = "Returned, as entered. Mind the rope.",
		rewards = { edicts = 3, coins = 803000, gems = 26500 },
		spiritIron = true,
	},
	{
		name = "The Hall, In Session",
		boss = MA,
		minions = { "shadow_assassin", "mountain_bandit", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah("Two of us, Usher, and neither waits outside. Count again. Use the plates."),
		scene = {
			foe(
				MA,
				"The book says one Long Tianyu. I count two. One breathing, which is irregular. One not, which is correct, but out of his place."
			),
			deep(
				"The second shadow stands up off the floor. A boy in feast robes, wine down the front. He looks at the tables. He has seen them before."
			),
			boy(
				"They called the name. I answered. So did you. I left the post for it. First time in a year my eyes have been anywhere but front."
			),
			boy("...Is that her? She has a grey hair. Nobody told me she could get one."),
			captain(
				"You held the post. I heard. You stood it straighter than I did. I am sorry I left without a goodbye. I was in a hurry to save you."
			),
			foe(
				MA,
				"And the guard. Name? ...It takes. Sixteen years the ink would not hold her, and it takes. Entered: Mei Lan, present. Oh, well done."
			),
			xue("He is pleased. When a clerk is pleased, somebody is about to owe."),
			ah("Two of us, Usher, and neither waits outside. Count again. Use the plates."),
		},
		victory = xue("He had a horse's face. I have fought worse, in worse light. Which way."),
		outro = {
			deep(
				"At the petitioners' table sits a woman in crimson, with a lotus crown and no hammer. She has a number. She has plainly not queued."
			),
			lotus(
				"Hong Lian, for the Rooms. We lost a seat upstairs. We are down here about a fee. One Long, collected sixteen years ago. Never paid."
			),
			lotus(
				"The work is sitting there in feast robes. If the court finds one Tianyu too many, the house will take the spare. We are not fussy which."
			),
			bai("She is filing for the corpse. I would call it shameless, but it is rather well pleaded."),
			captain(
				"Ah Yu. They wrote me down. I felt it, like a hand on the back of the neck. I can be found now. By anyone with a book."
			),
			foe(
				MA,
				"The court hears the witness first. Bai Wuchen, of record. Do not be clever. The bench has read your file. It is mostly cleverness."
			),
		},
		defeat = "One shadow each. The other waits outside.",
		rewards = { edicts = 3, coins = 866000, gems = 27940, shards = { heroId = "xue_ying", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "The Witness Stand",
		boss = XUN,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"You heard him. He is no witness. He is my friend, and he has just made himself a great deal poorer. Proctor. Stand up."
		),
		scene = {
			foe(
				XUN,
				"Three. The buyer was in no book. A thing bought by no one of record has no owner. It reverts to the court. Is that the law, witness?"
			),
			bai(
				"...It is the law. I cannot lie. I stood on that stair and built that argument to save him, and it is the law."
			),
			foe(
				XUN,
				"And today she is entered. So the life is ours, or it is hers and she answers for the error. Which, witness? The court will take your word."
			),
			ah("Bai. Say what is so. I will not think less of you."),
			bai(
				"Do not be kind to me. I am thinking. ...A witness cannot be collateral. I wrote that under the mountains. It has kept me safe a year."
			),
			bai(
				"It also means a witness has no interest. Proctor. Strike me. I have an interest. I have had one for some time. I am his friend."
			),
			foe(
				XUN,
				"An interested party's testimony is void. All of it. The name this morning. The sale. And you are a Bai again. Collateral."
			),
			bai("On a shelf. Yes. I have read my own clause. Ah Yu, hit this man before I change my mind."),
			ah(
				"You heard him. He is no witness. He is my friend, and he has just made himself a great deal poorer. Proctor. Stand up."
			),
		},
		victory = bai(
			"I am not of record. I can lie. I am magnificent and not at all frightened. ...There. It works. How horrible."
		),
		outro = {
			foe(
				XUN,
				"Struck. The court did not hear the name. The court did not hear of a sale. The court has eyes, however, and it has a deposit."
			),
			deep(
				"Two clerks take Bai Wuchen by the sleeves. They are polite about it. A shelf has been cleared. It has his grandmother's number on it."
			),
			bai(
				"Deposits go down. I said that once, to jump a queue. Do not look like that, any of you. I have been filed before. Ask them to dust."
			),
			captain(
				"Bai Wuchen. I know shelves. Count something. Anything. It keeps the edges on you. We are coming back for you."
			),
			xue(
				"I was inventory once, at your family's lake. You had the cell opened. I have marked your shelf. I find things in the dark."
			),
			lotus(
				"No name, no sale. Then there is only an entry, and a man walking about on it. The Rooms renew their petition. And add the Captain."
			),
		},
		defeat = "Three questions. Answered. The life reverts.",
		rewards = { edicts = 3, coins = 931000, gems = 29490 },
		spiritIron = true,
	},
	{
		name = "The Second Bowl",
		boss = OU,
		minions = { "rogue_cultivator", "shadow_assassin", "mountain_bandit", "shadow_assassin" },
		intro = {},
		reply = ah("She has answered. Advocate, the bowl stays where she put it. Touch it and I will see you entered."),
		scene = {
			foe(
				OU,
				"The staff boy remembers a feast? A dream. He was a baby. Who says otherwise? You. You are the last proof he was ever Long Tianyu."
			),
			foe(
				OU,
				"Drink, and no one living knew the prince. They cannot correct a dream. He walks out. It is kindly meant. And you would sleep."
			),
			captain(
				"...It is true. I am the only one left who knew him at nine. And I would not know I wrote the line. Noon. Four letters. Gone."
			),
			captain("I have wanted that every hour since the reading room. I want it now. Ah Yu. Tell me what to do."),
			ah(
				"No. I said beside. Beside means I do not get to choose it for you. I hate it. It is still what I said."
			),
			boy(
				"She would forget me. Both of me. The one at the night post who would not go to bed. I am not too proud to ask. Please do not."
			),
			deep(
				"She lifts the bowl. She holds it one long breath, the way she held a corridor. Then she sets it down, full, and squares it to the table."
			),
			captain(
				"No. I wrote it standing. I will carry it standing. And someone should know what he was like at nine. He was unbearable. I am keeping that."
			),
			ah("She has answered. Advocate, the bowl stays where she put it. Touch it and I will see you entered."),
		},
		victory = captain(
			"I wanted it. I want that known. I wanted it very much, and I did not. I think that is what I am now. It is not a hole."
		),
		outro = {
			foe(
				OU,
				"Then she is evidence, and evidence is kept. The Rooms will ask the bench to seal her with the exhibits. We did try it kindly."
			),
			boy(
				"Then it is me. There is one bowl left that matters. Mine. Poured sixteen years ago, and somebody paid to have it carried past."
			),
			boy(
				"I have done the feast six thousand times. I know the moment the knees go. I am the one in the book, and I am tired. Let me drink it."
			),
			ah(
				"If you drink, you go on. And the name goes with you. I could not say it again. Not once. Not even to her."
			),
			boy(
				"You gave it to a dragon. You sold the house with it this morning. You keep spending me. Spend me properly."
			),
			xue(
				"His bowl is at the gate, with the Granny. Someone has to bring it down that stair without spilling. I have steady hands. Which way."
			),
			deep(
				"A gong, above the hall. The bench is sitting. It has not sat in person since the book went one short."
			),
		},
		defeat = "Kindly meant. Drink up, Captain.",
		rewards = { edicts = 4, coins = 1003000, gems = 31250 },
		spiritIron = true,
	},
	{
		name = "The High Table",
		boss = LU,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "mountain_bandit" },
		intro = {},
		reply = ah(
			"Test it, my lord. Mei Lan, beside me. Highness, mind your bowl. He was late to everything. Not to this."
		),
		scene = {
			deep(
				"Xue Ying comes down the last flight with a bowl in both hands. Not a drop gone. She sets it on the high table and steps back."
			),
			boy(
				"Mine. My lord, the entry reads: Long Tianyu, deceased, the night of his coming of age. It is true. I am he. I died."
			),
			boy(
				"Strike nothing. Add nothing. Let the line stand, and let me go where a line goes. He is somebody else. He has been for sixteen years."
			),
			foe(LU, "And the one breathing? He holds your memories. Unlicensed. That is the error now."),
			ah(
				"Then I hold them as she holds hers. As a witness. Not his name. Not his chair. Only what he was like. Somebody should know."
			),
			foe(
				LU,
				"A witness to himself. It is irregular. It is not, I find, incorrect. But I do not take a man's word for a line. I test the hand."
			),
			foe(
				LU,
				"The first form is the bench. The second is the brush. If you are an error, it will go through you like ink through paper."
			),
			ah(
				"Test it, my lord. Mei Lan, beside me. Highness, mind your bowl. He was late to everything. Not to this."
			),
		},
		victory = boy(
			"All shoulder. Still. She never cured either of us. ...It is warm. She did warm it. Eyes front, both of you."
		),
		outro = {
			deep(
				"The boy drinks the way he drank the wine. All at once, and pleased. The feast robes are empty before the bowl touches the table."
			),
			foe(
				LU,
				"Entered, and closed. Long Tianyu, deceased. No line through it. My column balances. Tell Cui. He will weep again."
			),
			captain(
				"The name is gone. I can feel where it was. You were nine and would not go to bed, and I cannot say what I called you."
			),
			ah("One shadow. ...Ah Yu will do. It did me no harm. Say that one, Mei Lan. As often as you like."),
			foe(
				LU,
				"The court keeps one deposit, lawfully surrendered. Bai, on the shelf. Apply in the usual way. There is a queue. It has not moved in a year."
			),
			lotus(
				"And one bowl, poured and refused. Abandoned goods, my lord. The Rooms are an agency. We shall find someone who wants it."
			),
			deep(
				"At the petitioners' table her place is bare. A ring on the cloth, still warm, where a full bowl stood."
			),
			deep(
				"Dawn, at the top of the stair. Lin Mei has the cord in both fists. General Wei is beside her. He has run here."
			),
			wei(
				"Sir. The cells. His door is open and he has not run. He is sitting very straight. He asked me, politely, whose city this is."
			),
		},
		defeat = "Struck at one stroke. The column balances.",
		rewards = { edicts = 8, coins = 1213000, gems = 41180 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActXV.specs == StorylineActXV.act.lastStage - StorylineActXV.act.firstStage + 1,
	"StorylineActXV: stage specs must cover the act's stage range"
)

return StorylineActXV
