--!strict

-- Storyline Act IX "The Stair the Living Cannot Descend": stages 46-50 across five episodes, unlocked once Act
-- VIII is cleared.
--
-- Tianyu goes down the stair under the Root Hall on a cord, with seven Wudang lamps burning at the top. Granny
-- Meng has kept his cup of forgetting for sixteen years (stage 46). The Magistrate of the dead has an error in
-- his book shaped like a prince, and an entry marked "held" where the death used to be (stage 47). The night of
-- the feast, from behind the screen: Mei Lan was clear, and walked back in (stage 48). A sixth Mei Lan memory
-- at an empty guard post, then the boy the book kept (stage 49). At the bottom the first Long Emperor sits on
-- the deed he hid from the root; the landlord's name is on it and is not said aloud (stage 50). Whether Mei
-- Lan lives is not settled: she went down walking, and left not by the stair. Song Yuan keeps the lamps.
--
-- Pure data registered by StorylineConfig, like StorylineActVIII. StorylineService grants the first-clear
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

local StorylineActIX = {}

StorylineActIX.act = {
	number = 9,
	numeral = "IX",
	title = "The Stair the Living Cannot Descend",
	glyph = "冥階",
	firstStage = 46,
	lastStage = 50,
}

local function yu(text: string): Line
	return { speaker = "Long Tianyu", portrait = "ah_yu", side = "ally", text = text }
end
-- Lin Mei and Song Yuan stay at the top; their voices come down the cord.
local function lin(text: string): Line
	return { speaker = "Lin Mei", sprite = "lin_mei", side = "ally", text = text }
end
local function song(text: string): Line
	return { speaker = "Song Yuan", sprite = "song_yuan", side = "ally", text = text }
end
-- Mei Lan only ever speaks from memory.
local function mei(text: string): Line
	return { speaker = "Mei Lan · a memory", portrait = "mei_lan", side = "ally", text = text }
end
local function bai(text: string): Line
	return { speaker = "Bai Wuchen", portrait = "bai_wuchen", faction = "blood", side = "ally", text = text }
end
-- The Regent is in his cell. Down here he is only what the dead remember of that night.
local function echo(text: string): Line
	return {
		speaker = "Long Zhenhai · an echo",
		sprite = "regent_long_zhenhai",
		portrait = "regent_long_zhenhai",
		faction = "gold",
		side = "enemy",
		text = text,
	}
end
local function deep(text: string): Line
	return { speaker = "The Stair", side = "narrator", text = text }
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
local MENG = boss(
	"granny_meng",
	"Granny Meng",
	"Keeper of the Unpoured Cup",
	"granny_meng",
	"jade",
	"staff",
	"The Cup You Sent Back",
	3500,
	98,
	32,
	106,
	"granny_meng",
	"忘茶"
)
local CUI = boss(
	"magistrate_cui_heng",
	"Magistrate Cui",
	"Auditor of the Struck Line",
	"magistrate_cui_heng",
	"ink",
	"fan",
	"Audit of the Dead",
	3700,
	104,
	32,
	118,
	"magistrate_cui_heng",
	"勾簿"
)
-- One of the six Mei Lan counted.
local QIU = boss(
	"sixth_blade_qiu",
	"Qiu the Sixth",
	"Sixth Through the Screen",
	"sixth_blade_qiu",
	"ink",
	"saber",
	"Six Were Counted",
	3600,
	102,
	32,
	112,
	"sixth_blade_qiu",
	"第六"
)
-- The death the book kept: Tianyu at his own feast.
local PRINCE = boss(
	"the_entered_prince",
	"The Prince as Entered",
	"Long Tianyu, Deceased",
	"the_entered_prince",
	"gold",
	"sword",
	"The Toast Unfinished",
	3700,
	102,
	34,
	106,
	"the_entered_prince",
	"故太子"
)
-- The act boss: the first Long Emperor, neither dead nor alive, sitting on the deed.
local TAIZU = boss(
	"first_emperor_long_taizu",
	"Long Taizu",
	"The First Tenant",
	"first_emperor_long_taizu",
	"gold",
	"sword",
	"The Founding Debt",
	4500,
	107,
	38,
	116,
	"first_emperor_long_taizu",
	"始債"
)

StorylineActIX.episodes = {
	{
		id = "ds_ep1",
		actNumber = 9,
		number = 1,
		title = "It Is Only Stairs",
		synopsis = "Seven lamps, one cord, and an old woman pouring tea for nobody.",
		firstStage = 46,
		lastStage = 46,
		opening = {
			deep("The Root Hall. The door in the floor stands open. Cold air, and two names cut in the top step."),
			deep(
				"A Wudang swordsman is setting seven lamps on the floor in the shape of a ladle. Nobody has introduced him."
			),
			song(
				"Song Yuan, Wudang. Elder Shen wrote. Seven lamps, one cord. While they burn, he can be pulled back. Nobody sneeze."
			),
			lin("Tie it to his wrist. No. Tighter. I have lost enough people to stairs."),
			yu("It is only stairs."),
			deep(
				"He goes down. At the ninth step the lamplight stops following. At the tenth his feet stop making a sound."
			),
			deep("The first landing. A stove, a kettle, a bench worn smooth. An old woman is pouring tea for nobody."),
		},
	},
	{
		id = "ds_ep2",
		actNumber = 9,
		number = 2,
		title = "The Registry",
		synopsis = "Every book is the same book, the line does not move, and one total has been short for sixteen years.",
		firstStage = 47,
		lastStage = 47,
		opening = {
			deep(
				"The Registry of the Dead. Shelves with no far wall. Every book is the same book. No clerk has a shadow."
			),
			deep("The dead stand in a line that does not move. They are patient. They have, after all, the time."),
			deep("Three places from the front stands a man in red silk, holding a number."),
			bai(
				"Before you ask. I am, on paper, a deposit. Deposits go down. Nobody stopped me. I find that insulting, and useful."
			),
			yu("You followed me into the land of the dead to jump a queue."),
			bai(
				"I came to read one page. The queue was an accident. It has not moved in an hour. I have begun to take it personally."
			),
		},
	},
	{
		id = "ds_ep3",
		actNumber = 9,
		number = 3,
		title = "The Other Side of the Screen",
		synopsis = "The feast is laid, the lamps are lit, and this time he is standing with the seven.",
		firstStage = 48,
		lastStage = 48,
		opening = {
			deep(
				"The Hall of Ten Thousand Autumns, as the dead remember it. The tables are laid. The lamps are lit. It is that night."
			),
			deep(
				"But this time he is behind the painted screen, in the dark, with seven men who are waiting for a cup to fall."
			),
			echo("To my nephew, who is a man tonight. Drink, Tianyu. It is an honour."),
			deep(
				"Through the silk he watches a boy stand to toast. The boy's knees go. A guard captain has him before the cup lands."
			),
			foe(
				QIU,
				"That is our mark. Seven of us. She will count six. I went through first, so I was the first she counted."
			),
		},
	},
	{
		id = "ds_ep4",
		actNumber = 9,
		number = 4,
		title = "The Watch",
		synopsis = "A door, a stool, a lamp on a hook. He knows the look of a guard post.",
		firstStage = 49,
		lastStage = 49,
		opening = {
			deep(
				"The last landing before the bottom. A door, a stool, a lamp on a hook. A guard post. He knows the look of one."
			),
			mei(
				"You are nine. You have found me at the night post, and you want to know what a guard does when nothing happens."
			),
			yu("You said: this. This is most of it."),
			mei(
				"And you asked who stands the watch when I sleep. I said the next guard. And when she sleeps, the next."
			),
			yu("I asked who stood it at the very end. After the last guard."),
			mei(
				"I said nobody had ever needed to find out. You said that was a poor arrangement. You were nine. You were right."
			),
			mei("Go to bed, Highness. The post is covered."),
			deep(
				"That is the memory. The stool is real. So is the hollow worn in the stone before the door, the width of two boots."
			),
			deep("Somebody stood here a long time. The lamp on the hook is out. The glass is still warm."),
		},
	},
	{
		id = "ds_ep5",
		actNumber = 9,
		number = 5,
		title = "The First Tenant",
		synopsis = "No hall at the bottom. Packed earth, a bell hung from nothing, and a man on a stool.",
		firstStage = 50,
		lastStage = 50,
		opening = {
			deep(
				"The bottom of the stair. No hall. Packed earth, a bronze bell hung from nothing, and under it a man on a plain stool."
			),
			deep(
				"Dragon robes gone the colour of dust. He has taken his crown off and set it on his knee, like a man kept waiting."
			),
			foe(
				TAIZU,
				"A Long. At last. I am Taizu. I founded your house. I also mortgaged it. The one rather goes with the other."
			),
			yu("The first Emperor has been dead three hundred years."),
			foe(TAIZU, "The first Emperor has been neither, for three hundred years. Try it. It is extremely dull."),
		},
	},
} :: { Episode }

StorylineActIX.specs = {
	{
		name = "The First Landing",
		boss = MENG,
		minions = { "rogue_cultivator", "poison_disciple", "rogue_cultivator", "shadow_assassin" },
		intro = {},
		reply = yu(
			"Then they will smell it. Keep the cup, Granny. I have been forgotten once already. I did not care for it."
		),
		scene = {
			foe(
				MENG,
				"Sit. Everyone sits. One cup, and you put it all down: the names, the faces, who owed you. Then on you go, lighter."
			),
			foe(
				MENG,
				"...Oh. It is you. The one whose cup came back full. Sixteen years I have kept it. It has gone cold. I have not."
			),
			yu("I do not remember refusing it."),
			foe(
				MENG,
				"You did not refuse. Somebody paid to have it carried past you. I was told to look at the wall. I looked at the wall."
			),
			foe(
				MENG,
				"Going down, you drink. That is the rule. You cannot walk among them remembering. They will smell it on you."
			),
			yu(
				"Then they will smell it. Keep the cup, Granny. I have been forgotten once already. I did not care for it."
			),
		},
		victory = lin(
			"Tianyu? The cord went slack, then it pulled like a fish. Say something. Anything. Say something rude."
		),
		outro = {
			foe(MENG, "Stubborn. So was the other one. The one who went down ahead of you, with no cord at all."),
			yu("Who went down?"),
			foe(
				MENG,
				"I do not keep names, boy. That is the entire point of me. Guard's boots. She did not sit. She did not drink either."
			),
			foe(
				MENG,
				"Below is the Registry. Mind the Magistrate. He has had an error in his book for sixteen years. It is shaped like you."
			),
			song("Six lamps. One went out when she lifted the kettle. I should like it noted that I did not sneeze."),
		},
		defeat = "Drink up, Highness. It is easier the second time.",
		rewards = { edicts = 3, coins = 46000, gems = 1460, shards = { heroId = "song_yuan", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "The Registry of the Dead",
		boss = CUI,
		minions = { "shadow_assassin", "blood_acolyte", "shadow_assassin", "poison_disciple" },
		intro = {},
		reply = yu(
			"I am sorry about your sums, Magistrate. Truly. But I am not a rounding error, and I am not holding still."
		),
		scene = {
			foe(
				CUI,
				"Long Tianyu. Crown Prince. Entered: deceased, the night of his coming of age. And then a line through it."
			),
			foe(
				CUI,
				"Not my line. Not my ink. Somebody reached into my book from below and struck a death out. Do you know what that does to a total?"
			),
			foe(
				CUI,
				"Sixteen years my columns have been one short. I have recounted the dead of four provinces. Twice."
			),
			foe(
				CUI,
				"Now the error walks in on its own feet. Hold still, Highness. I only want to balance. It will take a moment, and all of you."
			),
			yu(
				"I am sorry about your sums, Magistrate. Truly. But I am not a rounding error, and I am not holding still."
			),
		},
		victory = bai(
			"While he audited you, I read my page. It does not say 'heir'. It says 'heir, or equivalent'. I adore a loose clause."
		),
		outro = {
			foe(
				CUI,
				"Go down, then. Take your line with you. But the book must hold someone, Highness. Know what I have instead of you."
			),
			yu("Instead?"),
			foe(
				CUI,
				"An entry was removed. An entry was supplied. Same night, same ink. I am not permitted to read it. It is marked 'held'."
			),
			lin("Tianyu. The cord is humming. What did he say? ...Tianyu?"),
			yu("Nothing. Keep hold."),
			deep(
				"Past the shelves the stair goes on. From below comes music, and plates, and somebody laughing at a feast."
			),
		},
		defeat = "Balanced, Highness. At last. You have no idea the relief.",
		rewards = { edicts = 3, coins = 49500, gems = 1540 },
		spiritIron = true,
	},
	{
		name = "Behind the Screen",
		boss = QIU,
		minions = { "blood_acolyte", "shadow_assassin", "blood_acolyte", "shadow_assassin" },
		intro = {},
		reply = yu(
			"She walked back in. Then I am not standing behind a screen while she does. Get up, Sixth. Count again."
		),
		scene = {
			foe(
				QIU,
				"Sixteen years to think it over. We were quick. She was quicker. Six of us down before the wine stopped rolling."
			),
			yu("And the seventh struck her from behind."),
			foe(
				QIU,
				"That is how the living tell it. Watch. She has you in the cart. The gate is open. She is clear. She could ride out with you."
			),
			foe(
				QIU,
				"And she turns round. She walks back in, to hold the corridor, so the cart has the time. She was facing him, Highness."
			),
			foe(QIU, "The dead do this night over, and over, and it wants its seventh. You are here. Take your place."),
			yu(
				"She walked back in. Then I am not standing behind a screen while she does. Get up, Sixth. Count again."
			),
		},
		victory = yu(
			"She counted six, and she said sorry for it. And she had turned round to face the seventh on purpose."
		),
		outro = {
			foe(
				QIU,
				"She said one thing in the corridor, at the end. Not to him. To a woman with a brush. 'Will it hurt him?'"
			),
			foe(
				QIU,
				"Then she signed, and she got up. I have turned that over. We do not get up. She got up, and went down the stair, walking."
			),
			bai(
				"Walking. I should not build on that, Tianyu. Everything walks down here. I have been overtaken by a salt merchant."
			),
			deep(
				"Behind them the feast begins again. Same toast, same cup. He looks back, once. She told him to. Then he goes down."
			),
		},
		defeat = "Seven, Highness. The night has its seventh. Sit down. The toast is starting.",
		rewards = { edicts = 3, coins = 53500, gems = 1630 },
		spiritIron = true,
	},
	{
		name = "The Last Post",
		boss = PRINCE,
		minions = { "poison_disciple", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = yu(
			"You are owed that. Come on, then. But I am going through that door, and you already know it. You are me."
		),
		scene = {
			deep(
				"The door opens from inside. A boy in feast robes, wine down the front. His own face, sixteen years younger, not breathing."
			),
			foe(
				PRINCE,
				"You are late. I am what the book kept. The Magistrate cannot read me, so I am filed here. I am the dead one. You are the loan."
			),
			yu("Who stood at this post?"),
			foe(
				PRINCE,
				"She did. Sixteen years, in front of this door, facing out. I asked what she was guarding. She said: 'You. Both of you.'"
			),
			foe(
				PRINCE,
				"That is what it cost, since nobody will tell you plainly. Not her life. Her turn. Everyone else here moves on. She stood."
			),
			foe(
				PRINCE,
				"Then the bell rang twice. She put out the lamp and went down. No goodbye. She said: 'Post is yours. Eyes front.'"
			),
			foe(
				PRINCE,
				"So I am the guard now. You got the life. I got the feast, over and over. I should like to hit you. Once. Properly."
			),
			yu(
				"You are owed that. Come on, then. But I am going through that door, and you already know it. You are me."
			),
		},
		victory = yu("He hits the way I did at that age. All shoulder. She never could cure me of it."),
		outro = {
			foe(PRINCE, "...Go on. She would have let you through. She let you do everything, eventually."),
			yu("Come with me."),
			foe(
				PRINCE,
				"I am an entry. If I leave the book, the Magistrate's sums go wrong and he weeps. Somebody stands it at the very end. Mind the step."
			),
			lin(
				"Tianyu. Five lamps. Song Yuan says the cord is colder than it should be. Whatever you are doing, do it faster."
			),
			deep(
				"He hangs the lamp back on its hook and lights it. Then the last flight. The boy does not watch him go. Eyes front."
			),
		},
		defeat = "Post is mine, Highness. Eyes front. Go back up.",
		rewards = { edicts = 4, coins = 58000, gems = 1730 },
		spiritIron = true,
	},
	{
		name = "The Bottom Step",
		boss = TAIZU,
		minions = { "shadow_assassin", "blood_acolyte", "rogue_cultivator", "blood_acolyte" },
		intro = {},
		reply = yu(
			"I came to read it, Ancestor, not to carry it. Stand up. I will not be the first Long who asked nicely."
		),
		scene = {
			foe(
				TAIZU,
				"I was a salt smuggler with a good sword. The root lent me a throne. The collateral was the house of Long. Every one of the name."
			),
			foe(
				TAIZU,
				"So I cheated. I took the deed down a stair no servant of the root can walk, and I sat on it. No deed, no foreclosure."
			),
			yu("So it made someone who could walk the stair."),
			foe(
				TAIZU,
				"It let a prince be killed and bought him back. Three hundred years of patience and one guard's signature. I admire it. I do not like it."
			),
			foe(
				TAIZU,
				"This is what you were sent to fetch. I have kept it from every Long who might come for it. Above all an obedient one."
			),
			lin("Four lamps. Tianyu, tell him. You have never once done as you were told."),
			foe(
				TAIZU,
				"Then prove it on me. The first form is the smuggler's. The second is the debt's. Forgive it. It is three hundred years overdue."
			),
			yu(
				"I came to read it, Ancestor, not to carry it. Stand up. I will not be the first Long who asked nicely."
			),
		},
		victory = yu("It stays down here, where the root cannot walk. But I am reading every line of it first."),
		outro = {
			foe(TAIZU, "...Bad shoulder. Good head. Read, then. The last clause is mine. I am rather proud of it."),
			deep(
				"One sheet of black silk. The last clause: void, if struck out before the landlord by one of the name who has died and returned."
			),
			deep(
				"Above it, the two parties. The tenant: Long. The landlord: one name. He reads it. He reads it twice."
			),
			yu("...I know this name."),
			lin("Who? Tianyu, who is it?"),
			yu("Not down here. It listens down here. Pull me up."),
			foe(
				TAIZU,
				"The bell, boy. Three strokes and it comes to collect in person. It has rung twice. It cannot ring a third. Look up."
			),
			deep(
				"The bell has no tongue. The hook where the clapper hung is bright, where a hand worked it loose not long ago."
			),
			foe(
				TAIZU,
				"A woman in guard's boots. She read the deed. Twice. Then she took the tongue out of the bell and left. Not by the stair."
			),
			bai(
				"A contract wants a witness, and this one has a blank. ...There. Bai Wuchen, witness. A witness cannot be collateral."
			),
			deep(
				"Three lamps. The cord goes tight. As he rises, far above, ten thousand lamps in a city of salt go out, row by row."
			),
		},
		defeat = "An obedient one after all. Carry it up, boy. The root thanks you. I do not.",
		rewards = { edicts = 8, coins = 70000, gems = 2280 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActIX.specs == StorylineActIX.act.lastStage - StorylineActIX.act.firstStage + 1,
	"StorylineActIX: stage specs must cover the act's stage range"
)

return StorylineActIX
