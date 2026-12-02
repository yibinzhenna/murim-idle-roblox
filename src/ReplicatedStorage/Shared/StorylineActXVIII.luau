--!strict

-- Storyline Act XVIII "A Ledger of People": stages 91-95 across five episodes, unlocked once Act XVII is cleared.
-- Arc III, "The Lower Courts", continued.
--
-- Yin Furong's second ledger went up with her, and the bench above pays for ledgers. With the Dragon gone and
-- the house vacant, a name nobody holds is stock: it is read from a stair of ruled paper, and it answers and
-- climbs. Mei Lan carries one old woman back down (stage 91). On the paymaster's landing General Wei's
-- regiment is one line, "spent", so he says all of them (stage 92). In the copy room Mei Lan's entry reads
-- "stands in the way", priced at one measure; Lin Mei writes "spoken for" under it, and the good ink takes
-- (stage 93). Bai Wuchen is asked into chambers as a grandson and declines as counsel, while the city writes
-- under each other's names (stage 94). On the bench he strikes the book on its own form, and does not ask his
-- question. The buyer was the Tenth Room, which keeps the Wheel and holds Mei Lan's pledged turn (stage 95).
--
-- Mei Lan speaks as herself throughout. Ah Yu is a witness of record: he does not lie and does not accuse.
-- Long Zhenhai has no line; he is only reported.
--
-- Pure data registered by StorylineConfig, like StorylineActXVII. StorylineService grants the first-clear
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

local StorylineActXVIII = {}

StorylineActXVIII.act = {
	number = 18,
	numeral = "XVIII",
	title = "A Ledger of People",
	glyph = "人簿",
	firstStage = 91,
	lastStage = 95,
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
-- Herself.
local function captain(text: string): Line
	return { speaker = "Mei Lan", portrait = "mei_lan", side = "ally", text = text }
end
-- The head of the Still Lotus Rooms, sent up with the Lotus's books in Act XVII.
local function mother(text: string): Line
	return {
		speaker = "Mother Wu You",
		sprite = "mother_wu_you",
		portrait = "mother_wu_you",
		faction = "blood",
		side = "enemy",
		text = text,
	}
end
local function deep(text: string): Line
	return { speaker = "The Bench Above", side = "narrator", text = text }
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
local DIAN = boss(
	"caller_dian_ming",
	"Caller Dian Ming",
	"Caller of the Roll",
	"caller_dian_ming",
	"jade",
	"staff",
	"Answer to Your Name",
	3500,
	98,
	32,
	108,
	"caller_dian_ming",
	"點名"
)
local CHOU = boss(
	"paymaster_chou_jin",
	"Paymaster Chou Jin",
	"Paymaster to the Bench Above",
	"paymaster_chou_jin",
	"gold",
	"fists",
	"Paid by the Head",
	3750,
	104,
	32,
	116,
	"paymaster_chou_jin",
	"酬金"
)
local HAO = boss(
	"engrosser_mo_hao",
	"Engrosser Mo Hao",
	"Keeper of the Fair Copy",
	"engrosser_mo_hao",
	"ink",
	"fan",
	"Entered in Good Ink",
	4160,
	115,
	33,
	110,
	"engrosser_mo_hao",
	"謄錄"
)
local GUI = boss(
	"marshal_gui_ju",
	"Marshal Gui Ju",
	"Marshal of the Judge's Chambers",
	"marshal_gui_ju",
	"jade",
	"saber",
	"Off the Record",
	3700,
	102,
	34,
	108,
	"marshal_gui_ju",
	"規矩"
)
-- The act boss: the Matriarch of Act IV, who did not burn. She was promoted, with her ledger of people.
local FURONG = boss(
	"judge_yin_furong",
	"Judge Yin Furong",
	"Judge of the Bench Above",
	"judge_yin_furong",
	"blood",
	"fan",
	"Name, Use, Price",
	4450,
	106,
	38,
	116,
	"judge_yin_furong",
	"人簿"
)

StorylineActXVIII.episodes = {
	{
		id = "lp_ep1",
		actNumber = 18,
		number = 1,
		title = "The Roll",
		synopsis = "A stair of ruled paper going up out of sight. Each tread has a name on it, and someone is reading them out.",
		firstStage = 91,
		lastStage = 91,
		opening = {
			deep(
				"Night. Above the Terrace there is a stair that was not there. Paper treads, ruled in red, going up out of sight. A name on each."
			),
			deep(
				"A voice from the top, unhurried: 'Coppersmiths' Row. Fourth house.' An old woman with a kettle puts down her mending and starts to climb."
			),
			captain("No. Not her. She does not even know me. ...That does not matter. Out of my way."),
			foe(
				DIAN,
				"Dian Ming, caller of the roll. The bench above has a ledger of people. It is being read. When a name is read, it answers."
			),
			bai(
				"Grandmother's second ledger. Forty sects, forty lists. The Regent thought it was his census. She was only ever lending it to him."
			),
			ah(
				"It has not read me. I gave my name back and the rest went in a bowl. So I can walk up it. Caller. Stop reading."
			),
		},
	},
	{
		id = "lp_ep2",
		actNumber = 18,
		number = 2,
		title = "Paid by the Head",
		synopsis = "A counting table. Strings of cash the colour of bone, paid out one to a name, into nobody's hand.",
		firstStage = 92,
		lastStage = 92,
		opening = {
			deep(
				"The first landing. A counting table. Strings of cash the colour of bone. A man pays them out, one string to a name, into nobody's hand."
			),
			foe(
				CHOU,
				"Chou Jin, paymaster. This is the court that pays for ledgers. A name entered is a name bought. I pay the keeper. The keeper is the judge."
			),
			wei(
				"By the head. I know this table. I stood at one for thirty years. Mine paid by the head as well. I never asked whose."
			),
			foe(
				CHOU,
				"General Wei. You are in here. So is your regiment. Azure Cloud, three thousand. One line. Use: spent. One string for the lot."
			),
			captain(
				"One line for three thousand. I kept a log for forty guards and gave each a page. You are not keeping a book, Paymaster. That is a bin."
			),
			wei("Read them out. ...You cannot. You have only the number. Stand there, then. I will do it."),
		},
	},
	{
		id = "lp_ep3",
		actNumber = 18,
		number = 3,
		title = "The Fair Copy",
		synopsis = "Forty grey backs copying one book into another, in good ink. Name. Use. Price.",
		firstStage = 93,
		lastStage = 93,
		opening = {
			deep(
				"The second landing. A long room of grey backs. Forty clerks copying one book into another, in good ink, without the sound of a brush."
			),
			bai(
				"I know how those backs sit. I grew up being bowed to by them. Lotus, in court grey. The Censorate was only the first place they were sent."
			),
			foe(
				HAO,
				"Mo Hao, engrosser. Rough book to fair copy. Name. Use. Price. Three columns. I do not compose. I make it permanent."
			),
			captain(
				"Then you have mine. Read it. A man with a cash table told me the price. I should like the rest from a clerk."
			),
			foe(
				HAO,
				"'Mei Lan. Guard captain. Use: stands in the way. Price: one measure, blades.' Entered sixteen years ago. It is rather a fine hand."
			),
			lin(
				"'Stands in the way.' That is all of it? Sixteen years at a door, and what she is for is 'stands in the way'?"
			),
		},
	},
	{
		id = "lp_ep4",
		actNumber = 18,
		number = 4,
		title = "In Chambers",
		synopsis = "A door of red lacquer. She will see her grandson, off the record. Counsel is the one who has come.",
		firstStage = 94,
		lastStage = 94,
		opening = {
			deep(
				"The third landing. A door of red lacquer. There was one like it at the lake, and he went through that one behind somebody else."
			),
			foe(
				GUI,
				"Gui Ju, marshal of the judge's chambers. Counsel only. No witness. No guard. No record. She will see her grandson, off the record."
			),
			bai(
				"Then she will see nobody. Her grandson is not here. Counsel is, and counsel does nothing off the record. Tell her so. Use those words."
			),
			captain(
				"Bai Wuchen. You could ask her. Why she would not write the line. Nobody would blame you. I would not."
			),
			bai(
				"I have wanted to ask since the ice. That is why it is in open court or not at all. I learned that from a friend who cannot lie."
			),
			deep("From behind the lacquer, a voice. Not loud. 'Adequate. Send him in anyway.' The Marshal draws."),
		},
	},
	{
		id = "lp_ep5",
		actNumber = 18,
		number = 5,
		label = "Finale",
		title = "Name, Use, Price",
		synopsis = "A desk the width of a street. One ledger, open. An old woman in judge's grey, with a red lotus where no one can miss it.",
		firstStage = 95,
		lastStage = 95,
		opening = {
			deep(
				"The bench above. A desk the width of a street. One ledger, open. Behind it, an old woman in judge's grey, a red lotus pinned at the collar."
			),
			foe(
				FURONG,
				"Counsel. You have your grandfather's ears. Do not thank me, it was not a compliment. I am Judge Yin. Begin, and be brief."
			),
			mother("Furong. You sit well. I taught you that."),
			foe(
				FURONG,
				"Mother. You are item nine. Wait your turn. ...She taught me to keep books. The Regent taught me that a census outlives its king."
			),
			bai(
				"May it please the bench. I appear for the occupants. I have one point, and it is the bench's own. Her ledgers always had a holder's column."
			),
			foe(
				FURONG,
				"And this has none, because none of them is held. Not my doing. Your friend gave the Dragon back its name. I only read what was left."
			),
		},
	},
} :: { Episode }

StorylineActXVIII.specs = {
	{
		name = "The Stair of Names",
		boss = DIAN,
		minions = { "mountain_bandit", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"I saw her come down those treads on someone's back, Caller. I mean to see the rest come down. Close your book."
		),
		scene = {
			foe(
				DIAN,
				"Four hundred thousand sat as a bench last night, without warrant. The judge noted it. She has every name that said 'Ask it questions.'"
			),
			deep(
				"Mei Lan takes the old woman off the third tread and onto her own back. The woman says, politely, that she does not know her."
			),
			captain(
				"You do not have to. I carried you once and you forgot. I will carry you again. I do not need it remembered. I only need you down."
			),
			wei(
				"Sir. They are reading by street. Nobody refuses. They just get up, like people who have heard the kettle."
			),
			foe(
				DIAN,
				"One man in the cells was read an hour ago and did not answer. He does not know the name is his. It is the only gap on her page."
			),
			bai(
				"He cannot be called. So forgetting is an exemption. ...Nobody look at the kettle. I have already looked at the kettle."
			),
			ah(
				"I saw her come down those treads on someone's back, Caller. I mean to see the rest come down. Close your book."
			),
		},
		victory = wei(
			"The roll is stopped at Lantern Market. For tonight. I know a roll-call when I hear one. Somebody upstairs has the list."
		),
		outro = {
			foe(
				DIAN,
				"I only call. The book is upstairs. Pay. Copy. Chambers. Bench. Nobody read up that stair has ever been read back down."
			),
			lin("She walked straight past me. Eyes open. I said her name and she kept going. It only hears the book."),
			captain(
				"Thirty-eight swallows. Thirty-eight people who could not be called. I counted before anyone said it. I am carrying it up all the same."
			),
			ah("I may not tell you what to do with it, Mei Lan."),
			captain("I know. It is very restful. Carry the log for me. My hands are full."),
			deep(
				"They climb. A name on every tread. Ah Yu reads each one as he steps on it. He cannot help it. He has begun to keep count."
			),
		},
		defeat = "Read, and answered. Up you come.",
		rewards = { edicts = 3, coins = 3290000, gems = 108500 },
		spiritIron = true,
	},
	{
		name = "The Paymaster's Landing",
		boss = CHOU,
		minions = { "shadow_assassin", "mountain_bandit", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = wei(
			"So was my regiment, to the men who spent it. I was one of the men. Paymaster. Take your strings off my dead."
		),
		scene = {
			wei(
				"Han Lie, before he turned. Old Zhou, who could not march, and marched. The Deng brothers. I am going to say all of them. Sit down."
			),
			deep(
				"He says them. It takes most of the night. Somewhere past two thousand his voice goes. He drinks water without looking into it, and goes on."
			),
			foe(CHOU, "It changes nothing. A list is not a ledger. There is no use entered. There is no price."),
			bai(
				"No. But there is now a second record, and it differs from yours as to number. He makes it three thousand and four. Counsel notes it."
			),
			wei(
				"Four I never put on the rolls. Too young. I sent them home and they came back. I spent them too. That is mine, and it is not one line."
			),
			captain("Ah Yu. Write them in the log as he says them. I will not have them in a bin and nowhere else."),
			ah("I am writing. Three thousand and four. I can attest the count. I heard every one."),
			wei(
				"So was my regiment, to the men who spent it. I was one of the men. Paymaster. Take your strings off my dead."
			),
		},
		victory = wei(
			"Three thousand and four. I had not said them aloud since the war. I thought it would break something. It set something down."
		),
		outro = {
			foe(
				CHOU,
				"Take it to the copy room. I pay on what is engrossed. Once it is in good ink it is the record, and yours is a soldier talking."
			),
			bai(
				"'In the good ink.' Yin Suhe said that when she entered me deceased. It is a house phrase. I know who taught it to her."
			),
			lin("Is my sister in that book?"),
			foe(
				CHOU,
				"Everyone is, girl. The Captain has had a line since before the feast. Ask the Engrosser what it says. I only know what it fetched."
			),
			captain("What did it fetch?"),
			foe(CHOU, "One measure."),
			deep(
				"Mei Lan says nothing. She shifts the kettle to her other hip, like a woman carrying a child that has got heavy, and goes up."
			),
		},
		defeat = "Paid by the head. One string for the lot.",
		rewards = { edicts = 3, coins = 3549000, gems = 114400, shards = { heroId = "general_wei", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "The Copy Room",
		boss = HAO,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"I can attest one of these books. I wrote three thousand lines of it myself last night. Put down the brush, Engrosser."
		),
		scene = {
			captain(
				"It is not wrong. I did stand in the way. I had wondered what I cost. It is less than I hoped, and more than I was afraid of."
			),
			foe(
				HAO,
				"And 'Bai Wuchen. Heir. Use: adequate. Price: one measure.' Entered in one hand and struck out in another. I copied both. It is untidy."
			),
			bai(
				"Struck out. In another hand. ...Counsel will not be asking whose. Counsel is here on a point of form."
			),
			bai(
				"Three columns. Her death ledgers had four. Buyer, dose, price, and who it was for. Where is your fourth, Engrosser? Who holds these people?"
			),
			foe(
				HAO,
				"Nobody. The Dragon is gone. The house is vacant. A name nobody holds is stock. That is why it can be bought."
			),
			captain(
				"My log has one column, Engrosser. What they were like. I thought it was a small book. I begin to think yours is."
			),
			ah(
				"I can attest one of these books. I wrote three thousand lines of it myself last night. Put down the brush, Engrosser."
			),
		},
		victory = lin(
			"She is in a book as 'stands in the way'. I am going to write under it. I do not care whose ink it is. Hold him still."
		),
		outro = {
			deep(
				"Lin Mei writes under her sister's entry in the fair copy. The ink takes. 'Spoken for. Lin Mei, sister. Late, but here.' The clerks stop."
			),
			foe(
				HAO,
				"...That is a fourth column. You have entered a holder. In good ink. I cannot strike good ink. Only the bench can."
			),
			bai(
				"Spoken for. A name with a holder is not stock. ...Oh. That is form. That is her own form. I need a quiet corner and six minutes."
			),
			captain("Lin Mei. You did not have to."),
			lin(
				"Sixteen years I did not knock. The rain barrel showed me. I am knocking. Be quiet, and be spoken for."
			),
			foe(
				HAO,
				"The judge will have felt that. She feels every stroke in this book. She will want counsel in chambers. She asked for him by the short name."
			),
		},
		defeat = "Entered in good ink. It is the record now.",
		rewards = { edicts = 3, coins = 3814000, gems = 120800 },
		spiritIron = true,
	},
	{
		name = "The Lacquer Door",
		boss = GUI,
		minions = { "rogue_cultivator", "shadow_assassin", "mountain_bandit", "shadow_assassin" },
		intro = {},
		reply = bai(
			"No terms. Counsel sees the judge on the bench, with a witness, a guard and a record. Marshal. You are standing in the way."
		),
		scene = {
			foe(
				GUI,
				"She offers terms. The city's page comes off the roll. In exchange counsel withdraws, and the witness attests her ledger. Privately."
			),
			wei("The whole city. For one signature."),
			ah(
				"I cannot attest it. Not will not. I have not seen a use. I have not seen a price. I have seen people. The brush would not move."
			),
			foe(
				GUI,
				"Then the roll resumes at dawn. Lantern Market, and on. By noon the city is upstairs, and you are witness to an empty floor."
			),
			deep(
				"On the stair below, the old woman from the fourth house has started up again. Her eyes are open. Mei Lan's hand goes to the kettle lid."
			),
			captain(
				"One swallow and she could not be called. She would lose the piles, and the house, and me again. ...No. I do not decide what she keeps."
			),
			captain(
				"Lin Mei. Go down. Write under her name. Then the next door. Tell them to write under each other. Anyone who can hold a brush."
			),
			bai(
				"No terms. Counsel sees the judge on the bench, with a witness, a guard and a record. Marshal. You are standing in the way."
			),
		},
		victory = bai(
			"I did not go in. I should like that noted. I have gone in at her door every time I was sent for, all my life. Not today."
		),
		outro = {
			foe(
				GUI,
				"She heard. She said: 'Then let him come up and see how it is done.' The bench sits at dawn. She has added an item. The Captain's turn."
			),
			captain("My turn?"),
			foe(
				GUI,
				"Of the wheel. Pledged sixteen years ago, under the mountains. Pledges are ledger business. It came up with the book. It is on her desk."
			),
			captain(
				"I gave it away. I did not expect to see it again. It is like being shown a tooth you lost. ...Ah Yu. Keep the log. I want my hands."
			),
			ah("I have it."),
			deep(
				"Below, in the dark, a sound like rain on a roof. Four hundred thousand people, writing under each other's names."
			),
		},
		defeat = "Off the record, then. Nothing happened here.",
		rewards = { edicts = 4, coins = 4109000, gems = 128000 },
		spiritIron = true,
	},
	{
		name = "The Bench Above",
		boss = FURONG,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "mountain_bandit" },
		intro = {},
		reply = bai(
			"The bench has an entry for me. 'Adequate.' Counsel does not appeal it. Counsel moves to strike the book. Stand up, my lady."
		),
		scene = {
			bai(
				"Not left, my lady. Look at the fair copy. Under each name, since midnight, a second hand. 'Spoken for.' In good ink."
			),
			foe(
				FURONG,
				"By neighbours. By sisters. That is sentiment. A holder answers for the use and can pay the price. Who answers for a city?"
			),
			ah(
				"I am of record. I do not accuse this bench. I say what I saw. I saw them drive piles. I saw them sit as a bench. I saw them write."
			),
			ah(
				"I read nine hundred treads on the way up, and nine hundred lines in the copy. Not one was bare. I attest nine hundred. That is so."
			),
			foe(
				FURONG,
				"There is yours, witness. You have no name to write under. And hers. Spoken for by a sister, yes. But her turn is on my desk."
			),
			captain(
				"Then read my entry as it stands, my lady. 'Stands in the way.' It was true at the feast. It is true this morning. I am in yours."
			),
			foe(
				FURONG,
				"The first form is the judge. The second is the ledger. It has every one of you in it. Try not to take it personally. I never did."
			),
			bai(
				"The bench has an entry for me. 'Adequate.' Counsel does not appeal it. Counsel moves to strike the book. Stand up, my lady."
			),
		},
		victory = bai(
			"The ledger is struck for want of a column. Her own column. And I did not ask her the question. I want that entered. I did not ask."
		),
		outro = {
			foe(
				FURONG,
				"Sound. The form is mine and I am held to it. Spoken for is held. The page stands down. ...You did not ask me, Wuchen. I had an answer ready."
			),
			bai("I know you did. Counsel has no further questions."),
			foe(
				FURONG,
				"That is the first thing you have done that I did not predict. I will not say the word you want. I will say I had to turn a page to find you."
			),
			foe(
				FURONG,
				"Now look at what you did not strike. The buyer's column. I did not buy your city, little dragon. I kept the book. 'Buyer: the Tenth Room.'"
			),
			mother("...There are nine Rooms. I kept nine. I was told there were nine."),
			foe(
				FURONG,
				"You were a hand, Mother. So was I. The Tenth Room keeps the Wheel. The Lotus never only sold deaths. Who do you think orders the births?"
			),
			foe(
				FURONG,
				"It set the hour this boy was born again. I only copied the letter out. And it holds the Captain's turn. Unspent. With a name beside it. Not hers."
			),
			deep(
				"The judge turns the ledger round. Ah Yu reads the name. He is a witness. He says what he sees. He opens his mouth, and nothing comes."
			),
			captain("You cannot say it. ...Then I know whose it is. I can feel exactly where it goes."),
		},
		defeat = "Name. Use. Price. Entered.",
		rewards = { edicts = 8, coins = 4966000, gems = 168600 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActXVIII.specs == StorylineActXVIII.act.lastStage - StorylineActXVIII.act.firstStage + 1,
	"StorylineActXVIII: stage specs must cover the act's stage range"
)

return StorylineActXVIII
