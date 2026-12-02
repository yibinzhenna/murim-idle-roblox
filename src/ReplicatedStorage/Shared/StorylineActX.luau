--!strict

-- Storyline Act X "The Tongue of the Bell": stages 51-55 across five episodes, unlocked once Act IX is cleared.
--
-- The name on the deed is the dynasty's own: the Azure Dragon. The first Long named his house for his
-- creditor. The root forecloses on Saltdeep, and a woman in guard's boots has gone east along the vein with the
-- bell's tongue (stage 51). At Still Lotus Lake the Blood Lotus turns out to be a collection agency: each dead
-- Long was a payment, and the Regent was its brush (stage 52). In the cells Tianyu defends his uncle from being
-- collected, because the decree said tried (stage 53). A seventh Mei Lan memory, then the Guard in the Bell
-- Court, who hid the tongue because voiding the deed would call in his life; the helmet comes off (stage 54).
-- The Azure Dragon comes in person. Bai Wuchen, witness, proves the life was bought, not lent. Tianyu strikes
-- the clause, gives the name back and keeps the people. Three more landlords heard the bell (stage 55).
--
-- Mei Lan is a memory until stage 54's outro; from there she speaks as herself, in no book and on no wheel.
--
-- Pure data registered by StorylineConfig, like StorylineActIX. StorylineService grants the first-clear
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

local StorylineActX = {}

StorylineActX.act = {
	number = 10,
	numeral = "X",
	title = "The Tongue of the Bell",
	glyph = "鐘舌",
	firstStage = 51,
	lastStage = 55,
}

local function yu(text: string): Line
	return { speaker = "Long Tianyu", portrait = "ah_yu", side = "ally", text = text }
end
-- Once the name is given back.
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
-- The Reeve of Saltdeep, a tenant with a grievance.
local function ge(text: string): Line
	return { speaker = "Reeve Ge", portrait = "reeve_ge_laosan", faction = "ink", side = "ally", text = text }
end
local function mei(text: string): Line
	return { speaker = "Mei Lan · a memory", portrait = "mei_lan", side = "ally", text = text }
end
-- Herself, from the moment the helmet comes off.
local function captain(text: string): Line
	return { speaker = "Mei Lan", portrait = "mei_lan", side = "ally", text = text }
end
-- The Regent, in his cell awaiting trial. One stage only.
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
	return { speaker = "The Dragon Vein", side = "narrator", text = text }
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
local TU = boss(
	"marshal_of_arrears_tu",
	"Marshal Tu",
	"Marshal of Arrears",
	"marshal_of_arrears_tu",
	"ink",
	"staff",
	"Everything Is the New Rate",
	3500,
	98,
	32,
	108,
	"marshal_of_arrears_tu",
	"追欠"
)
local CHI = boss(
	"abbess_chi_lian",
	"Abbess Chi Lian",
	"Last Seat of the Blood Lotus",
	"abbess_chi_lian",
	"blood",
	"fan",
	"Never Once Sent Light",
	3700,
	104,
	32,
	118,
	"abbess_chi_lian",
	"紅座"
)
local DU = boss(
	"sealkeeper_du_heng",
	"Seal-Keeper Du",
	"Keeper of the Dragon Seal",
	"sealkeeper_du_heng",
	"gold",
	"staff",
	"Countersigned",
	3600,
	102,
	32,
	110,
	"sealkeeper_du_heng",
	"掌印"
)
-- Helmet down until she is beaten.
local GUARD = boss(
	"guard_at_the_last_post",
	"The Guard",
	"At the Last Post",
	"guard_at_the_last_post",
	"gold",
	"sword",
	"The Post Is Covered",
	3700,
	102,
	34,
	106,
	"guard_at_the_last_post",
	"守"
)
-- The act boss: the landlord, in person.
local LONG = boss(
	"azure_dragon_landlord",
	"The Azure Dragon",
	"Landlord of the House of Long",
	"azure_dragon_landlord",
	"jade",
	"fists",
	"The Name Recalled",
	4400,
	105,
	38,
	116,
	"azure_dragon_landlord",
	"青龍"
)

StorylineActX.episodes = {
	{
		id = "tb_ep1",
		actNumber = 10,
		number = 1,
		title = "Rent Day",
		synopsis = "He says the name aloud, above ground. It has been on the soup bowls the whole time.",
		firstStage = 51,
		lastStage = 51,
		opening = {
			deep(
				"He comes up the last step with two lamps burning. Lin Mei has the cord in both fists. She does not let go for some time."
			),
			lin("You read it. You know the name. Say it up here, then."),
			yu("Look at a coin. Any coin. The side that is not the Emperor's face."),
			shen("...The dragon. Azure Dragon Dynasty. Boy, that is a banner. It is on the soup bowls."),
			yu("It is a signature. The first Long did not name his house for a dragon. He named it for his creditor."),
			deep(
				"Above them Saltdeep is dark. Ten thousand lamps out. In the streets, the sound of doors being counted."
			),
		},
	},
	{
		id = "tb_ep2",
		actNumber = 10,
		number = 2,
		title = "The Bloom",
		synopsis = "He burned the red lotus here once. It has grown back, and it is not red.",
		firstStage = 52,
		lastStage = 52,
		opening = {
			deep(
				"Still Lotus Lake. He burned the red lotus here, once. It has grown back. Every flower on the water is black."
			),
			deep("On the shrine island the cult kneels in rows. Not praying. Being counted."),
			bai(
				"Red was only what it looked like in daylight. Grandmother must have known. She hooked every nine and never said a word."
			),
			foe(
				CHI,
				"Young Master Bai. You signed a deed as witness. The root sent word. It is displeased. It used the word 'irregular'."
			),
			bai("I have been called worse by better. Usually in this building."),
		},
	},
	{
		id = "tb_ep3",
		actNumber = 10,
		number = 3,
		title = "Tried, Not Collected",
		synopsis = "A warrant nobody signed, forty clerks, and a prisoner sitting very straight.",
		firstStage = 53,
		lastStage = 53,
		opening = {
			deep(
				"The capital. Every dragon in the city is looking at him: gates, coins, roof ridges. He had never counted them."
			),
			wei(
				"Highness. The Seal-Keeper has gone down to the cells with the dragon seal and forty clerks. He has a warrant for your uncle."
			),
			yu("Signed by whom?"),
			wei("That is the difficulty. It is sealed. Properly. Nobody signed it."),
			deep(
				"The cells under the Bell Court. One lamp. Long Zhenhai is sitting very straight, the way he sat at the feast."
			),
			regent(
				"Nephew. They have come for the first Long within reach. I find I am he. I did wonder how the cup looked from the other side."
			),
		},
	},
	{
		id = "tb_ep4",
		actNumber = 10,
		number = 4,
		title = "A Better Order",
		synopsis = "Nine bells, a stool, and the first order he ever gave her.",
		firstStage = 54,
		lastStage = 54,
		opening = {
			deep(
				"The Bell Court. Nine bronze bells. Under the largest, at the foot of the frame, someone has set a stool."
			),
			mei(
				"You are sixteen. It is the morning of your feast, and you have just given me your first order. You did it very badly."
			),
			yu("I said: Captain, tonight you are off duty. Sit at a table. Eat something. That is an order."),
			mei(
				"And I said: orders from you begin tomorrow, Highness, when you are a man. Tonight I am still on your father's."
			),
			yu("I said that was a technicality."),
			mei(
				"It was. I have never been so glad of one. Give me a better order someday. I will know it when I hear it."
			),
			deep(
				"That is the memory. Someone is on the stool. Guard's boots, visor down. Across her knees, a bronze tongue as long as an arm."
			),
		},
	},
	{
		id = "tb_ep5",
		actNumber = 10,
		number = 5,
		title = "The Third Stroke",
		synopsis = "One stroke on the largest bell, and every dragon in the city turns its head.",
		firstStage = 55,
		lastStage = 55,
		opening = {
			deep(
				"They hang the tongue in the largest bell. It takes General Wei, Mo Gu, and a great deal of language."
			),
			deep("He pulls the rope himself. One stroke. Every dragon in the city turns its head."),
			deep(
				"It does not come up through the floor. It comes down the Dragon Stair on foot, in azure robes, like a man come to view a property."
			),
			foe(
				LONG,
				"Long Tianyu. I am the Azure Dragon. You have been using my name. All of you. Three hundred years. I should like it back."
			),
			yu("You are the landlord."),
			foe(LONG, "I am the land. The other is only how I am addressed in writing."),
		},
	},
} :: { Episode }

StorylineActX.specs = {
	{
		name = "Saltdeep, Dark",
		boss = TU,
		minions = { "mountain_bandit", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = yu(
			"Reeve, get your people to the shaft. Marshal. You want everything. Start here. I am the most expensive item."
		),
		scene = {
			foe(
				TU,
				"Rent day. The landlord has raised the rate. First time in three hundred years. The new rate is everything. Form a line."
			),
			ge(
				"Never once raised the rate. I said that to you. With pride. I should like my nephew's nine years of rice back."
			),
			foe(
				TU,
				"The prince went down for a deed and came up without it. So the root collects what it can reach. Lamps first. Then tenants."
			),
			yu("They did not leave the deed down there. I did. Collect from me."),
			foe(TU, "Oh, we shall. You are on the list. You are the list. The rest is interest."),
			yu(
				"Reeve, get your people to the shaft. Marshal. You want everything. Start here. I am the most expensive item."
			),
		},
		victory = ge("Lamp rent is suspended. I have always wanted to say that. I do not know who I am saying it to."),
		outro = {
			ge(
				"A woman came up the Dragon's Throat three days ahead of you. That shaft has been sealed since my grandfather. She paid the toll."
			),
			ge(
				"With this. Palace copper, sixteen years out of date. She said: 'Tell him the post is covered. Tell him not to follow.'"
			),
			lin("Guard's boots. Three days. ...Give me the coin, Reeve. Please."),
			yu("Which way?"),
			ge(
				"East, along the vein. Under the passes, under the lake, all the way to the capital. The palace sits on its head. We are the tail."
			),
			bai("East. Toward a lake I know. How dull. I had hoped never to go home."),
		},
		defeat = "Everything, Highness. That is the new rate.",
		rewards = { edicts = 3, coins = 75000, gems = 2400 },
		spiritIron = true,
	},
	{
		name = "Still Lotus Lake",
		boss = CHI,
		minions = { "blood_acolyte", "shadow_assassin", "blood_acolyte", "poison_disciple" },
		intro = {},
		reply = yu("He signed in front of me. That makes him my witness, Abbess. Not your arrears. Come and take him."),
		scene = {
			foe(
				CHI,
				"We were never a cult, Highness. We were a collection agency with incense. The root is owed every one of the name. We collect."
			),
			foe(
				CHI,
				"A poisoned cup. A fever. A regent with ambitions and a little encouragement. Each dead Long, a payment. Never once sent light."
			),
			yu("My uncle thought he was stealing a throne."),
			foe(
				CHI,
				"Your uncle was a brush. He believes he was the hand. Most brushes do. Now. The witness and the prince, and the lake goes red again."
			),
			bai(
				"She means me. I am touched. I should mention that I cannot be collected. I looked it up. I am, however, easily stabbed."
			),
			yu("He signed in front of me. That makes him my witness, Abbess. Not your arrears. Come and take him."),
		},
		victory = bai("'My witness.' He said 'my witness'. I shall have it embroidered."),
		outro = {
			foe(
				CHI,
				"She came through. The guard. Walked across the island at noon, and not one sister could write her down. The ink would not take."
			),
			foe(
				CHI,
				"No entry in the red book or the black. Do you know what that is, to us? That is a hole in the world. In boots."
			),
			lin("Did she speak?"),
			foe(
				CHI,
				"To the big one at the gate. She told Mo Gu his rent had gone to a landlord for nine years. He sat down. He is still sitting."
			),
			deep("At the gate a very large man stands up. He has clearly been thinking. It has clearly cost him."),
			bai(
				"Mo Gu would like a word with the landlord. I should bring him. He uses very few words, and none of them is 'irregular'."
			),
		},
		defeat = "Paid, Highness. The lake goes red.",
		rewards = { edicts = 3, coins = 80500, gems = 2530, shards = { heroId = "mo_gu", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "The Cells Under the Bells",
		boss = DU,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = yu(
			"My father wrote: tried, not crowned. Nobody wrote 'collected'. You will hear all of it, Uncle. Seal-Keeper. Put it down."
		),
		scene = {
			foe(
				DU,
				"Do not look so shocked, Highness. The court has always had two masters. I served the senior one. Every decree was countersigned."
			),
			foe(
				DU,
				"The prisoner is of the name. The name is collateral. I am to deliver him below. It is not an execution. It is a transfer."
			),
			regent(
				"He is right. I killed you for a chair that was never ours. A letter told me the hour of your birth. I never asked who posts such letters."
			),
			regent("Let them have me. It is cheaper than a trial, and I should not have to sit through the evidence."),
			yu("No."),
			regent("...No?"),
			yu(
				"My father wrote: tried, not crowned. Nobody wrote 'collected'. You will hear all of it, Uncle. Seal-Keeper. Put it down."
			),
		},
		victory = wei("The seal, Highness. It is lighter than I thought. Forty years I saluted this."),
		outro = {
			regent(
				"You defended me. Do not expect thanks. I would not know where to begin. I notice I should like to."
			),
			regent(
				"She was here. Three nights ago. She stood at that grating and looked at me. I have been looked at by executioners. It was not that."
			),
			regent(
				"She said: 'You will live to hear it read, my lord. I am seeing to it.' Then she went up. Toward the bells."
			),
			lin("Up. The Bell Court. She is right above us."),
			foe(
				DU,
				"You cannot summon it. The bell has no tongue, and she will not give it up. Ask why a guard hides a thing from her own prince."
			),
		},
		defeat = "Transferred, Highness. With the rest of the name.",
		rewards = { edicts = 3, coins = 86500, gems = 2670 },
		spiritIron = true,
	},
	{
		name = "The Bell Court",
		boss = GUARD,
		minions = { "rogue_cultivator", "mountain_bandit", "rogue_cultivator", "mountain_bandit" },
		intro = {},
		reply = yu("Then I owe you a better order than the last one. After. Guard yourself, Captain."),
		scene = {
			foe(GUARD, "That is close enough, Highness."),
			lin("That voice. Take the helmet off. Take it off."),
			foe(GUARD, "Not while I am on duty, little one. Stand behind him. You always did stand too far forward."),
			yu("You have the tongue of the bell. I need it."),
			foe(
				GUARD,
				"I read the deed. Twice. The root says your life was a loan. Void the deed and every loan under it is called."
			),
			foe(
				GUARD,
				"Strike that clause and you fall down dead on this floor. I watched you do it once. I am not watching it again."
			),
			yu("You told me nobody ever had to find out who stands the watch at the very end. I found out. It is me."),
			foe(GUARD, "You were nine. You do not come past me, Highness. I have sixteen years' practice at a door."),
			yu("Then I owe you a better order than the last one. After. Guard yourself, Captain."),
		},
		victory = yu("You saw that coming. You have seen it coming since I was nine. You let it land."),
		outro = {
			deep(
				"The helmet comes off. She is not a day older than the night of the feast. She is out of breath. Memories are not."
			),
			lin(
				"Sixteen years. I burned incense. I learned the sword for the men who killed you. And you were standing at a door?"
			),
			captain(
				"You grew. Nobody told me you would be taller than me. ...I could not come, little one. I was on a watch. I am sorry."
			),
			yu("Captain Mei Lan. Give me the tongue of the bell. That is an order."),
			captain("...There it is. The first proper order you ever gave me. It is a terrible order. Yes, Highness."),
			captain(
				"I do not know what I am. I am in no book. The Granny would not pour for me. But my feet hurt. I think that counts for something."
			),
			bai(
				"I hate to interrupt a reunion. But she said 'loan'. Before anyone rings anything, I have a small question about the word 'loan'."
			),
		},
		defeat = "The post is covered, Highness. Go home.",
		rewards = { edicts = 4, coins = 93500, gems = 2830 },
		spiritIron = true,
	},
	{
		name = "The Dragon Stair",
		boss = LONG,
		minions = { "shadow_assassin", "blood_acolyte", "rogue_cultivator", "blood_acolyte" },
		intro = {},
		reply = yu(
			"You will have your name back, Dragon. From my hand, struck out, as written. Not from my corpse. Come down the last step."
		),
		scene = {
			foe(
				LONG,
				"I lent a smuggler my name and my luck for one lifetime. Rivers that ran his way. Salt. A mandate. He kept it three hundred years."
			),
			foe(
				LONG,
				"While any of you carries my name, I cannot rise. So I collect it. One Long at a time. The lotus was slow. You I had made specially."
			),
			yu("And when you rise? The rivers?"),
			foe(
				LONG,
				"Come with me. Naturally. They are mine. You look at me as if I were cruel. I am a creditor. I waited."
			),
			foe(
				LONG,
				"Strike your clause. Every loan under the deed is called. Including the one you are breathing. Your guard knows it."
			),
			bai(
				"Objection. Bai Wuchen, witness of record. It was not a loan. Your own Notary said: 'that was the trade.' A trade is a sale."
			),
			bai(
				"Paid in full, by a woman who does not lend. She spends. Sales are final, landlord. You taught my family that for sixty winters."
			),
			foe(
				LONG,
				"...Entered as a sale. So it is. How irregular. Then I cannot recall the life. I shall have to take it the ordinary way."
			),
			foe(
				LONG,
				"The first form is the landlord's. The second is the land's. I regret the second. I have regretted it before."
			),
			yu(
				"You will have your name back, Dragon. From my hand, struck out, as written. Not from my corpse. Come down the last step."
			),
		},
		victory = yu("Hold him there. Somebody give me a brush. ...No. Not the seal. A brush."),
		outro = {
			deep(
				"He strikes the clause out on the bell itself, in ink, in front of the landlord. Under the mountains a sheet of black silk goes to ash."
			),
			foe(
				LONG,
				"Void. The house of Long owes me nothing, and has nothing of mine. You know what you struck out, boy. You are not a Long."
			),
			ah("I was Ah Yu for sixteen years. It did me no harm. Keep the name. I will keep the people."),
			deep(
				"On every gate and coin and roof ridge in the city, the dragons are gone. Plain stone. Plain copper. In his cell a man starts to laugh, and stops."
			),
			captain(
				"No 'Highness', then. I shall have to call you something. It will take me a while. I only had the one word."
			),
			lin("Call him late. He is always late. Sit down, both of you. Neither of you is going near a stair."),
			bai(
				"The Bai account is closed. I find I have no idea what to do with a morning. Witness fees are customary, by the way."
			),
			foe(
				LONG,
				"The rivers I leave running one year. A courtesy. After that this land finds a landlord, or learns to do without."
			),
			foe(
				LONG,
				"I was the patient one. There are four of us. The other three will have heard that bell. They do not write letters."
			),
			deep("It goes up, not down. For one breath the whole sky over the capital is the colour of its robe."),
			wei("...Sir. A woman in vermilion at the south gate. No escort. She says she has come about the vacancy."),
		},
		defeat = "Collected, Long Tianyu. The ordinary way. I did wait.",
		rewards = { edicts = 8, coins = 113000, gems = 3730 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActX.specs == StorylineActX.act.lastStage - StorylineActX.act.firstStage + 1,
	"StorylineActX: stage specs must cover the act's stage range"
)

return StorylineActX
