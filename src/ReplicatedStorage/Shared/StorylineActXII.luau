--!strict

-- Storyline Act XII "What Steel Remembers": stages 61-65 across five episodes, unlocked once Act XI is cleared.
--
-- The White Tiger does not bid. A notice is nailed to the west gate with the gate's own nails: possession is
-- taken of all worked metal within the walls, being the Tiger's ore. The allies' weapons hesitate in their
-- hands (stage 61). On the Street of Smiths the city's steel turns on its owners, and a Wudang novice with an
-- ash-wood staff holds the street (stage 62). Bai Wuchen is called to ATTEND, because possession witnessed by
-- a witness of record is title; he ties the summons over his own eyes and picks a side (stage 63). One short
-- cell scene with the Regent, then a bailiff nails Mei Lan's shadow to the paving: a thing with a shadow has
-- a place and can be held there. She keeps it anyway, and bleeds (stage 64). The Marshal walks in, the city
-- talks its own iron back, and Mei Lan's shadow stops pointing west. It points straight down (stage 65).
--
-- Mei Lan speaks as herself throughout.
--
-- Pure data registered by StorylineConfig, like StorylineActXI. StorylineService grants the first-clear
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

local StorylineActXII = {}

StorylineActXII.act = {
	number = 12,
	numeral = "XII",
	title = "What Steel Remembers",
	glyph = "金令",
	firstStage = 61,
	lastStage = 65,
}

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
local function gang(text: string): Line
	return { speaker = "Tang Gang", sprite = "tang_gang", side = "ally", text = text }
end
-- A Wudang novice whose "iron" staff is wood.
local function qing(text: string): Line
	return { speaker = "Zhang Qing", sprite = "zhang_qing", side = "ally", text = text }
end
-- Herself, with a shadow now.
local function captain(text: string): Line
	return { speaker = "Mei Lan", portrait = "mei_lan", side = "ally", text = text }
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
	return { speaker = "The West Wind", side = "narrator", text = text }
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
local LU = boss(
	"usher_han_lu",
	"Usher Han Lu",
	"Server of Notices",
	"usher_han_lu",
	"ink",
	"saber",
	"Notice Is Served",
	3500,
	98,
	32,
	108,
	"usher_han_lu",
	"告示"
)
local REN = boss(
	"armourer_tie_ren",
	"Armourer Tie Ren",
	"Keeper of the Tally of Edges",
	"armourer_tie_ren",
	"ink",
	"guandao",
	"Every Edge Returns",
	3900,
	108,
	32,
	116,
	"armourer_tie_ren",
	"刃籍"
)
local SHA = boss(
	"provost_qiu_sha",
	"Provost Qiu Sha",
	"Provost of the Autumn Assize",
	"provost_qiu_sha",
	"gold",
	"sword",
	"Witnessed, Therefore Lawful",
	3650,
	102,
	33,
	110,
	"provost_qiu_sha",
	"秋決"
)
local DING = boss(
	"bailiff_ding_the_nailer",
	"Bailiff Ding",
	"The Nailer",
	"bailiff_ding_the_nailer",
	"ink",
	"spear",
	"Pinned Where It Falls",
	3700,
	102,
	34,
	108,
	"bailiff_ding_the_nailer",
	"釘影"
)
-- The act boss: the White Tiger's marshal.
local GENG = boss(
	"white_tiger_marshal_geng",
	"Marshal Geng",
	"Warden of the Western March",
	"white_tiger_marshal_geng",
	"gold",
	"guandao",
	"The West Takes Possession",
	4450,
	106,
	38,
	116,
	"white_tiger_marshal_geng",
	"白虎"
)

StorylineActXII.episodes = {
	{
		id = "wt_ep1",
		actNumber = 12,
		number = 1,
		title = "Notice",
		synopsis = "Every blade in the armoury is on the floor, neat as a parade, pointing at the west gate.",
		firstStage = 61,
		lastStage = 61,
		opening = {
			deep(
				"Morning. The armoury doors are open. Every blade is on the floor, neat as a parade, points to the west gate."
			),
			wei(
				"I stood my halberd in the corner at midnight. At dawn it was at the door, like a dog that hears its master. Thirty years I carried it."
			),
			deep(
				"On the west gate a notice is nailed. No one saw it posted. The nails came out of the gate's own hinges to do it."
			),
			bai(
				"'Possession is taken of all worked metal within the walls, being the White Tiger's ore. No reply is invited.' I admire the confidence."
			),
			captain("My shadow is leaning at that gate. I am standing straight. It is not."),
			foe(
				LU,
				"Han Lu, usher of the Western March. I do not bring terms. I bring a notice, and the notice has been served. Good morning."
			),
		},
	},
	{
		id = "wt_ep2",
		actNumber = 12,
		number = 2,
		title = "The Street of Smiths",
		synopsis = "Forty kitchen knives stand on their points in the road. A boy with a staff is holding the street.",
		firstStage = 62,
		lastStage = 62,
		opening = {
			deep(
				"The Street of Smiths. Every forge is cold. The anvils have turned on their blocks to face west. One rings, now and then, alone."
			),
			deep(
				"A boy in Wudang grey is holding the street with a staff. Around him forty kitchen knives stand on their points, waiting."
			),
			qing(
				"Zhang Qing, of Wudang. They call me the Iron Staff. It is ash wood. The elders thought the name was funny. I have never been so glad."
			),
			gang(
				"My chain went over the wall in the night. Link by link. I watched it go. Eleven years I oiled that chain."
			),
			qing(
				"Then borrow a bench leg, Senior. There are grandmothers in these houses, and every one of them owns scissors."
			),
			foe(
				REN,
				"Tie Ren, Keeper of the Tally of Edges. Every blade forged since the first fire is in my tally. Yours are overdue."
			),
		},
	},
	{
		id = "wt_ep3",
		actNumber = 12,
		number = 3,
		title = "Attend",
		synopsis = "His belt buckle goes ahead of him up the stairs, a little, like a dog on a lead.",
		firstStage = 63,
		lastStage = 63,
		opening = {
			deep(
				"The Drum Tower by the west gate. Bai Wuchen walks there on his own feet. His belt buckle goes a little ahead, like a dog on a lead."
			),
			bai(
				"If I see the Marshal take his seat, it is lawful. I cannot lie. I cannot say I did not see. The south taught them what I am for."
			),
			shen("Then do not go."),
			bai(
				"My buckles go, Elder. My coat follows from habit, and I am in the coat. I have thought of everything. It is not enough."
			),
			ah(
				"Sixty winters your family was useful to every side. What do you want, Bai Wuchen? Not what is arranged. Want."
			),
			bai("...Nobody has asked me that. I find it a rude question. Give me until the top of the stairs."),
		},
	},
	{
		id = "wt_ep4",
		actNumber = 12,
		number = 4,
		title = "A Place to Be Nailed",
		synopsis = "A man in white kneels at the west gate with a mallet. He is not kneeling to her.",
		firstStage = 64,
		lastStage = 64,
		opening = {
			deep(
				"The cells. The bars of his grating have bent west in the night, wide enough for a man. Long Zhenhai is sitting where he was."
			),
			regent(
				"The west holds its assize in autumn, I am told, and does not trouble with evidence. They sent a man to say my door is open."
			),
			regent(
				"I am waiting for spring. I was promised a trial, nephew. I find I have become particular about it. Shut that on your way out."
			),
			deep(
				"The west gate, dusk. Mei Lan is on watch. A man in white is kneeling on the paving, a long nail in one hand, a mallet in the other."
			),
			deep("He is not kneeling to her. He is kneeling to her shadow."),
			foe(DING, "Bailiff Ding. Hold still, Captain. It is only the shadow. You will hardly feel the first one."),
		},
	},
	{
		id = "wt_ep5",
		actNumber = 12,
		number = 5,
		label = "Finale",
		title = "Possession",
		synopsis = "He does not besiege the city. He walks in, and every hinge on the gate turns to let him.",
		firstStage = 65,
		lastStage = 65,
		opening = {
			deep(
				"The third dawn. He does not besiege the city. He walks in at the west gate, and every hinge on it turns to let him."
			),
			foe(
				GENG,
				"Marshal Geng, Warden of the Western March. I take possession. I do not say 'I claim'. Note the difference. It is already done."
			),
			deep(
				"Behind him every blade in the capital stands in the street on its point. Cleavers. Shears. Halberds. One small sewing needle."
			),
			bai("Somebody tell me what I am not seeing. Briefly. I gather from the silence that it is impressive."),
			ah(
				"He has all the steel in the city. We have a staff, a bench leg, and four hundred thousand people who are not armed."
			),
			foe(
				GENG,
				"Correct. Steel remembers its ore. It was mine in the mountain. All since has been a loan of shape. Kneel, and keep your hands."
			),
		},
	},
} :: { Episode }

StorylineActXII.specs = {
	{
		name = "The West Gate",
		boss = LU,
		minions = { "mountain_bandit", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"Then nobody draws. Fists, feet, the gate bar. Usher. You served your notice. Take our answer back in your teeth."
		),
		scene = {
			foe(
				LU,
				"The south bids. We never understood it. Ore is ours in the ground. It is ours in the pot, the plough and the sword. We collect."
			),
			ah("People made those. Smiths. Three hundred years of them."),
			foe(
				LU,
				"People shaped them. One does not own a river by cupping one's hands. General, your halberd, please. It wishes to come."
			),
			deep(
				"General Wei's halberd turns in his grip, slowly, until the blade is at his own collar. He does not let go. His knuckles are white."
			),
			wei(
				"...It has never once done that. Not at Liang Pass. Not at the feast. Sir, I do not think I can use it."
			),
			lin("Mine will not leave the sheath. It is not stuck. It is thinking about it."),
			captain("Mine came out. It is pointing where my shadow points. I would rather it had stuck."),
			ah(
				"Then nobody draws. Fists, feet, the gate bar. Usher. You served your notice. Take our answer back in your teeth."
			),
		},
		victory = shen(
			"Taiji has no edge on it. I have said so for fifty years and been thought dull. Who is dull now?"
		),
		outro = {
			foe(
				LU,
				"Resisted. That is noted, and it changes nothing. Possession is not an argument. By the third dawn the Marshal sits in your hall."
			),
			wei(
				"Sir. Reports. Cleavers in the Lantern Market. Needles in the tailors' row. A plough walked out of a shed at the east farms."
			),
			captain(
				"Ah Yu. It pulls. Not hard. Like a hand on a sleeve. Before the fire I was nowhere, and nothing can pull at nowhere."
			),
			ah("Does it hurt?"),
			captain(
				"No. It is only that I can be found now. I had forgotten that being somewhere comes with an address."
			),
		},
		defeat = "Served. Possession is taken. No reply was invited.",
		rewards = { edicts = 3, coins = 196000, gems = 6320 },
		spiritIron = true,
	},
	{
		name = "The Street of Smiths",
		boss = REN,
		minions = { "shadow_assassin", "mountain_bandit", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"Lay it down, Lin Mei. Zhang Qing, the staff. Keeper. Your tally is short one street. Strike it out."
		),
		scene = {
			foe(
				REN,
				"You think a sword is yours because you carried it. It carried you. It was ore before you were born. It will be rust after."
			),
			lin("Twenty-four Plum Blossoms. I learned every one with this sword. It knows them better than I do."),
			foe(REN, "It knows them. Yes. Draw it, girl, and see whose forms they are now."),
			deep(
				"Lin Mei's sword comes out a hand's width, by itself, and stops. The edge is toward her. It is shaking. So is she."
			),
			captain(
				"Little one. Put it down. Gently. It is not betraying you. It is being pulled, and it has not gone yet. That is all it can do."
			),
			lin("...It is trying. It is trying not to. Oh, I am so angry."),
			ah("Lay it down, Lin Mei. Zhang Qing, the staff. Keeper. Your tally is short one street. Strike it out."),
		},
		victory = qing(
			"Forty knives and a tally-keeper. Master said the staff teaches patience. I do not think he meant this. I shall say he did."
		),
		outro = {
			deep(
				"The knives fall over all at once, like men fainting on parade. An old smith picks one up. It lets him. He looks at it a long time."
			),
			qing("I should like to stay. I am the only one of you who can hold what he is holding."),
			foe(
				REN,
				"One street. The tally has ten thousand. And the Provost does not need your blades to lie down. He needs one man to watch."
			),
			bai(
				"...Watch. Ah. ATTEND. I did wonder why a robbery wanted a witness. Possession, witnessed, is title. Is it not?"
			),
			foe(
				REN,
				"Witnessed by a witness of record. There is only the one. He sits at the Drum Tower. You will come. Your buckles are his."
			),
			captain(
				"My shadow is longer than it was. At noon. I have decided not to think about that until this evening."
			),
		},
		defeat = "Overdue. Every edge returns. Yours first.",
		rewards = { edicts = 3, coins = 211000, gems = 6660, shards = { heroId = "zhang_qing", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "The Drum Tower",
		boss = SHA,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah("Around him. Nobody touches the silk. Provost, you wanted one man to watch. He declines. So do I."),
		scene = {
			foe(
				SHA,
				"Qiu Sha, Provost of the Autumn Assize. Witness of record. You will stand there. You will look at that chair. It is all we require."
			),
			bai(
				"And when the Marshal sits in it, I shall have seen it, and it is title. Neat. I should have charged the Dragon more."
			),
			foe(SHA, "You have no choice in it. A witness sees. It is not an act. It is what you are. Look."),
			bai(
				"For sixty winters the Bais watched. Who owed, who paid, who was about to. We called it arrangement. It was only looking."
			),
			deep(
				"He takes the white silk from his sleeve. ATTEND. He ties it over his own eyes, twice round, and knots it. His hands are steady."
			),
			bai(
				"I am attending. For the record: the witness sees nothing. The witness has picked a side. Enter that. It is the first true thing I own."
			),
			foe(SHA, "...Take it off him. Take it off him."),
			ah("Around him. Nobody touches the silk. Provost, you wanted one man to watch. He declines. So do I."),
		},
		victory = bai(
			"Did we win? Somebody describe it. Slowly, and flatter me. I am not taking this off until that chair is firewood."
		),
		outro = {
			lin("You cannot see. You walked up forty stairs toward a drawn sword and you cannot see."),
			bai(
				"I counted them on the way in. I am still a Bai. Thirty-nine, as it turns out. Somebody might have mentioned the last one."
			),
			shen(
				"Sixty winters of looking, and the boy's first honest act is to shut his eyes. I shall never understand the young. Well done."
			),
			foe(
				SHA,
				"Unwitnessed possession is only force. Very well. The Marshal has force. And there are older ways to hold a thing than to be seen."
			),
			foe(
				SHA,
				"Your guard has a shadow now. A thing that casts a shadow has a place. A thing with a place can be nailed to it."
			),
			captain(
				"...He means me. Ah Yu, do not look like that. I was a guard. Being the thing in the way is the whole trade."
			),
		},
		defeat = "Seen. Entered. Title passes.",
		rewards = { edicts = 3, coins = 227000, gems = 7030 },
		spiritIron = true,
	},
	{
		name = "A Nail Through a Shadow",
		boss = DING,
		minions = { "rogue_cultivator", "shadow_assassin", "mountain_bandit", "shadow_assassin" },
		intro = {},
		reply = ah("Then we pull the nail. Bailiff. You brought nine. You will not need the other eight."),
		scene = {
			deep(
				"One nail is in. Mei Lan is standing very straight at the west gate. She has not moved her left foot, and cannot."
			),
			captain(
				"Do not run, any of you. I am all right. I am only... here. Very much here. I had not been anywhere for sixteen years."
			),
			foe(
				DING,
				"Possession of the shadow is possession of the guard. Nine nails. Then she stands this gate for the Marshal. She is good at gates."
			),
			lin(
				"Then she must not have one. Ah Yu. It came with the fire. Put out every lamp. Let it go. She was safe before."
			),
			captain(
				"Safe. I was nowhere, little one. Nothing hurt and nothing held. I could not even be late. I am keeping it."
			),
			ah("It makes you a thing that can be taken."),
			captain(
				"So are you. So is everyone I ever guarded. I should like to be in the same danger as the people I love. That is not an order."
			),
			ah("Then we pull the nail. Bailiff. You brought nine. You will not need the other eight."),
		},
		victory = lin(
			"It would not come out for steel. So I used my hands. I have no skin on two fingers and I have never been happier."
		),
		outro = {
			deep(
				"The nail is out. Where it stood there is a small dark mark on the paving, and another on Mei Lan's heel. It is bleeding."
			),
			captain(
				"Look at that. I bleed. Sixteen years at a door and not one drop. Somebody fetch a rag. No, wait. Let me look at it a moment."
			),
			deep(
				"In the lamplight her shadow lies the right way, for the first time, away from the flame. Then, slowly, it swings west again."
			),
			captain(
				"...And there is a grey hair. Here. Do not laugh. I am owed sixteen years of them. I intend to collect."
			),
			foe(
				DING,
				"She kept it. They never keep it. Then the Marshal takes the gate the plain way. He is on the road. Listen."
			),
			deep("From the west, no drums. Only a sound like ten thousand scabbards emptying at once."),
		},
		defeat = "Nine nails. She stands the gate. She is good at gates.",
		rewards = { edicts = 4, coins = 245000, gems = 7450 },
		spiritIron = true,
	},
	{
		name = "The Hall Without a Throne",
		boss = GENG,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "mountain_bandit" },
		intro = {},
		reply = ah(
			"Nobody is arguing. We are using what is ours. That is what possession is, Marshal. You said so. Come and take it from a hand."
		),
		scene = {
			foe(
				GENG,
				"The Dragon lent. The Bird buys. I am the simple one. What is in my hand is mine. Your city is in my hand."
			),
			ah(
				"Steel remembers its ore. Does it remember nothing else? Old man. The smith. Tell that knife what it did."
			),
			deep(
				"The old smith from the cold street steps out. He speaks to a cleaver. 'Thirty years. Every New Year pig. My wife's hands.' It wavers."
			),
			deep(
				"Then all of them at once, talking to their own iron. A plough. A wedding hairpin. A halberd, thirty years, Liang Pass."
			),
			wei("...You stood in the corner of every room I ever slept in. Come here, you old fool. Come here."),
			deep(
				"The halberd crosses the hall by itself and lies down in General Wei's hands. He does not say anything else for a while."
			),
			captain("Mine stood sixteen years at a door. It knows what it is. It was only waiting to be asked."),
			foe(
				GENG,
				"Sentiment. The first form is the Marshal's. The second is the Tiger's, and it has never been argued out of anything."
			),
			ah(
				"Nobody is arguing. We are using what is ours. That is what possession is, Marshal. You said so. Come and take it from a hand."
			),
		},
		victory = lin(
			"It came back. It came out of the sheath the right way round. I am never polishing it again. I shall only say thank you."
		),
		outro = {
			deep(
				"His armour leaves him a plate at a time. It walks back to the Street of Smiths. Under it he is an old man in a white shirt."
			),
			foe(
				GENG,
				"Possession lapses where the thing possessed will not stay. I have not lost a city before. I had not known it was done by talking."
			),
			bai(
				"Is the chair firewood? ...Good. Off it comes. Oh. It is morning. Nobody said it would be so bright. I should have looked sooner."
			),
			foe(
				GENG,
				"Your witness chose. Your guard kept her shadow. You are all very pleased. Ask her which way it points now."
			),
			captain("...Not west. It is not west any longer. Ah Yu. It is pointing straight down."),
			foe(
				GENG,
				"The Dragon lent. The Bird asked. I took. The north does none of these. The Black Tortoise has never wanted your city."
			),
			foe(
				GENG,
				"It has only ever carried it. It has felt three landlords come and go across its back, and it has decided to leave."
			),
			wei(
				"Sir. The Assessor's red stakes at the south gate. They are where he drove them. The gate is forty paces north of them."
			),
			deep(
				"In the wells the water is going down, and something very old and very patient has taken its first step in nine hundred years."
			),
		},
		defeat = "In my hand. Therefore mine. It was never complicated.",
		rewards = { edicts = 8, coins = 296000, gems = 9820 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActXII.specs == StorylineActXII.act.lastStage - StorylineActXII.act.firstStage + 1,
	"StorylineActXII: stage specs must cover the act's stage range"
)

return StorylineActXII
