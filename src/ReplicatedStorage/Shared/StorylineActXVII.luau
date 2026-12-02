--!strict

-- Storyline Act XVII "The Mirror Terrace": stages 86-90 across five episodes, unlocked once Act XVI is cleared.
-- Arc III, "The Lower Courts", continued.
--
-- The Mirror shows what was done, not what is remembered, so it can try a man who holds nothing. It is every
-- still surface in order. Cups: a polisher comes for one accused and one witness, and is made to take counsel,
-- a log and a city (stage 86). Ice: the stopped river shows the hands that measured the Sleeping Lotus; the
-- line ordering Bai Wuchen's death was the Mother's, not his grandmother's (stage 87). Lacquer: the feast table
-- shows the purchase sealed with the heir's own seal, unread, and Mei Lan's log shows the finger held on the
-- place (stage 88). Bronze: what Yin Furong did steps out of a bell; she refused the Mother one line, her gate
-- was barred, and she walked out and went up (stage 89). The Terrace: the Regent's one short scene, the Mirror
-- examined by counsel, and its sentence. The new judge of the bench above came up with a ledger (stage 90).
--
-- Mei Lan speaks as herself throughout. Ah Yu is a witness of record: he does not lie and does not accuse.
--
-- Pure data registered by StorylineConfig, like StorylineActXVI. StorylineService grants the first-clear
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

local StorylineActXVII = {}

StorylineActXVII.act = {
	number = 17,
	numeral = "XVII",
	title = "The Mirror Terrace",
	glyph = "孽鏡",
	firstStage = 86,
	lastStage = 90,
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
-- The head of the Still Lotus Rooms from Act XVI.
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
-- The Regent, before the Mirror. One short scene only.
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
	return { speaker = "The Mirror", side = "narrator", text = text }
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
local MO = boss(
	"polisher_mo_jing",
	"Polisher Mo Jing",
	"Polisher to the Mirror Terrace",
	"polisher_mo_jing",
	"jade",
	"fists",
	"Hold Still and Look",
	3500,
	98,
	32,
	108,
	"polisher_mo_jing",
	"磨鏡"
)
local BING = boss(
	"ice_sister_po_bing",
	"Sister Po Bing",
	"Breaker of the Stopped River",
	"ice_sister_po_bing",
	"blood",
	"staff",
	"Break the Surface",
	3750,
	104,
	32,
	116,
	"ice_sister_po_bing",
	"破冰"
)
local QI = boss(
	"defender_qi_hei",
	"Defender Qi Hei",
	"Defender of the Absent",
	"defender_qi_hei",
	"ink",
	"fan",
	"The Hand Was the Boy's",
	3850,
	107,
	33,
	110,
	"defender_qi_hei",
	"漆黑"
)
-- What Yin Furong (Act IV) did, standing up out of a polished bell. Not her.
local FU = boss(
	"the_reflected_matriarch",
	"The Matriarch as Reflected",
	"Yin Furong, in Bronze",
	"the_reflected_matriarch",
	"blood",
	"fan",
	"Adequate, Never More",
	3700,
	102,
	34,
	108,
	"the_reflected_matriarch",
	"鏡中"
)
-- The act boss: the keeper of the Mirror of Retribution.
local QIN = boss(
	"lord_qin_guang",
	"Lord Qin Guang",
	"Keeper of the Mirror Terrace",
	"lord_qin_guang",
	"jade",
	"staff",
	"The Mirror Needs No Counsel",
	4450,
	106,
	38,
	116,
	"lord_qin_guang",
	"秦廣"
)

StorylineActXVII.episodes = {
	{
		id = "mt_ep1",
		actNumber = 17,
		number = 1,
		title = "A Cup of Water",
		synopsis = "Nobody in the city has finished a cup of tea. Every still surface shows something. People are learning to stir.",
		firstStage = 86,
		lastStage = 86,
		opening = {
			deep(
				"Morning. Nobody in the city has finished a cup of tea. Every still surface shows something. People are learning to stir."
			),
			deep(
				"The cells. Long Zhenhai's water cup lies face down on the floor. A man in grey is polishing the back of it with his sleeve."
			),
			foe(
				MO,
				"Mo Jing, polisher to the Mirror Terrace. The court above sits tonight. I convey one accused and one witness. No papers. No counsel."
			),
			bai("No counsel. I have only just been made counsel. I had a coat cut for it."),
			captain(
				"And no guard, I expect. I have a kettle and a logbook, polisher. Tell me which of those your Mirror is afraid of."
			),
			ah(
				"I will come. I am a witness. It is the one thing I am. But I told this city it would sit as the bench, and it was so when I said it."
			),
		},
	},
	{
		id = "mt_ep2",
		actNumber = 17,
		number = 2,
		title = "The Stopped River",
		synopsis = "The Dragon's year ran out at midnight. The river did not dry. It stopped, and it holds the sky wrong.",
		firstStage = 87,
		lastStage = 87,
		opening = {
			deep(
				"The river has stopped, from the spring to the sea. Not frozen. Stopped. It is hard as glass, warm to the hand, and it holds the sky wrong."
			),
			deep(
				"Under the surface, slow as fish: a room, a brass scale, a woman's hands measuring something white into two paper twists."
			),
			lin(
				"I will go first. I am lightest. If it shows me the corridor I will keep walking. I have wanted to see her walk back in. I think."
			),
			captain("You do not want to. Go anyway. I am behind you. ...Beside. I keep having to learn it."),
			foe(
				BING,
				"Po Bing, of the Rooms. Mother says break it. All of it, spring to sea. A river in pieces shows nothing. Stand off."
			),
			bai("Leave it whole. That is an exhibit. I am counsel, and I have not finished reading those hands."),
		},
	},
	{
		id = "mt_ep3",
		actNumber = 17,
		number = 3,
		title = "The Lacquer Table",
		synopsis = "The feast table is black lacquer, and it is showing a morning. A boy with ink to the elbow, and forty papers.",
		firstStage = 88,
		lastStage = 88,
		opening = {
			deep(
				"The Hall of Ten Thousand Autumns, forty feet down, floored with stopped river. The feast table is black lacquer. It is showing a morning."
			),
			deep(
				"A boy of sixteen, ink to the elbow. An uncle setting papers before him one at a time, a finger on each place to seal. Forty."
			),
			foe(
				QI,
				"Qi Hei. The court above appoints me to defend the absent. My client is present, and absent. I have never had a better one."
			),
			foe(
				QI,
				"Exhibit. Paper thirty-one. 'Sleeping Lotus, two measures. Paid in palace gold.' Look at the seal on it. It is not the Regent's."
			),
			bai("...It is the heir's. He paid for it himself. Ah Yu. Answer nothing yet. Counsel is thinking."),
			captain("He need not answer. I logged that morning. Somebody ask me for the book."),
		},
	},
	{
		id = "mt_ep4",
		actNumber = 17,
		number = 4,
		title = "Nine Bells, Polished",
		synopsis = "In each bell, a garden burning beside a lake. In the largest, a woman walking out of it.",
		firstStage = 89,
		lastStage = 89,
		opening = {
			deep(
				"The Bell Court. Nine bronze bells, sanded and oiled to gold. In each, a garden burning beside a lake. In the largest, a woman walking out."
			),
			bai(
				"The night you burned the Lotus garden. I watched the house go. I thought she burned with her ledgers. I said so. For years."
			),
			deep(
				"The woman in the bronze does not hurry. She has a ledger under her arm. She walks to the lip of the bell, and steps down out of it."
			),
			foe(FU, "Wuchen, child. Counsel, now. With a coat. You were always adequate."),
			mother("Furong. ...No. Only what she did. I taught her to stand like that."),
			captain(
				"That is not a ghost and it is not a memory. I have been both. That is a deed, standing up. Do not speak to it as if it were her."
			),
		},
	},
	{
		id = "mt_ep5",
		actNumber = 17,
		number = 5,
		label = "Finale",
		title = "What Was Done",
		synopsis = "A floor of still bright metal the width of the old palace, and the whole city round the rim, as the bench.",
		firstStage = 90,
		lastStage = 90,
		opening = {
			deep(
				"The Terrace. A floor of still bright metal the width of the old palace. Four hundred thousand people stand round the rim. The bench."
			),
			deep(
				"Long Zhenhai is walked to the middle. The floor shows the Hall of Ten Thousand Autumns, and a man pouring wine for a boy."
			),
			regent("Who is that, pouring? He has a steady hand. ...He is wearing my ring."),
			regent(
				"The boy thinks it is an honour. Look at him. Why does nobody stop the man? I am asking. Why did nobody stop him?"
			),
			deep(
				"Nobody answers. He looks for the place in himself where the reason was kept. There is nothing there to stand behind. He goes on looking."
			),
			foe(
				QIN,
				"I am Qin Guang. I keep the Mirror. It has shown. That is the trial. Judgment follows the reflection. The Mirror needs no counsel."
			),
		},
	},
} :: { Episode }

StorylineActXVII.specs = {
	{
		name = "A Cup of Water",
		boss = MO,
		minions = { "mountain_bandit", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"Then lengthen your list, polisher. He goes with counsel, a log and a city. I may not accuse him. I can walk beside the ones who may."
		),
		scene = {
			foe(
				MO,
				"The Mirror does not ask what a man remembers. So he need not remember. That is its whole use. He is why it is uncovered."
			),
			wei("Then it can try him. Sir. As he is."),
			foe(
				MO,
				"It shows what was done. To him. To everyone standing near. I would stand well back, witness. Most do, after the first time."
			),
			lin(
				"I looked in the rain barrel. Sixteen years of incense and sword forms, and I never once went and knocked on a door. It showed me not knocking."
			),
			captain(
				"I looked in the kettle. Even forgetting has a surface. It showed me a boy, and my mouth saying his name. Mirrors have no sound."
			),
			foe(
				MO,
				"One accused. One witness. The rest are not on my list. And the city is not a bench. It is four hundred thousand people avoiding puddles."
			),
			ah(
				"Then lengthen your list, polisher. He goes with counsel, a log and a city. I may not accuse him. I can walk beside the ones who may."
			),
		},
		victory = bai(
			"Counsel is admitted. Under protest. His, not mine. I should like it noted that I won my first motion with my feet."
		),
		outro = {
			foe(
				MO,
				"On your heads, then. The Terrace is not a place. It is every surface, in order. Cup. Ice. Lacquer. Bronze. Then itself."
			),
			wei("Ice. It is midsummer."),
			foe(
				MO,
				"The Dragon's year ran out at midnight. The river did not dry. It stopped. Your Lotus is already out on it, with picks."
			),
			bai(
				"They want it broken before it shows their hands. Whose hands? I have a list. I should like to be wrong about the top of it."
			),
			captain(
				"Ah Yu. When it shows that day, do not look for me in it. Look at the table. I have been reading my old log. There is something on the table."
			),
			deep(
				"Long Zhenhai is helped to his feet. He thanks the man who helps him. He asks if they are going somewhere nice."
			),
		},
		defeat = "Hold still, and look.",
		rewards = { edicts = 3, coins = 2056000, gems = 67800 },
		spiritIron = true,
	},
	{
		name = "The Stopped River",
		boss = BING,
		minions = { "shadow_assassin", "mountain_bandit", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"I saw two hands write that. I will say so tonight. Breaker, you are standing on evidence. Get off the river."
		),
		scene = {
			deep(
				"The hands under the ice write the entry. Sleeping Lotus, two measures. One for the cup. One for the blades. The nine has a hooked tail."
			),
			bai("Grandmother's hand. I have known that since the lake. I did not need to watch it done."),
			deep(
				"The hands turn the page. The same hook. One measure, for Bai Wuchen, should he be spared again. But the sleeve is white. Not red."
			),
			bai("...Grandmother never wore white. Not once. She said it was for people with nothing to hide."),
			foe(
				BING,
				"Mother taught the Matriarch her figures. Rapped her knuckles till the nines hooked. A daughter writes like her mother. Much good may it do you."
			),
			captain(
				"Bai Wuchen. On your feet. You are counsel. Ask it as a question, in a court. Not here, of a woman with a pick."
			),
			ah(
				"I saw two hands write that. I will say so tonight. Breaker, you are standing on evidence. Get off the river."
			),
		},
		victory = lin(
			"It showed me the corridor. She did not look back at the cart. Not once. I always hoped she had. ...No. I am glad she did not."
		),
		outro = {
			bai(
				"Yin Furong was the Mother's daughter. So that old woman is my great-grandmother. I was ordered dead by a relative I had never met."
			),
			bai(
				"And Grandmother would not write it. She wrote the prince. She wrote the blades. She would not write me. It is not much. I find I am keeping it."
			),
			foe(
				BING,
				"She refused Mother one thing in sixty years. Mother wrote it herself, and did not forgive it. Ask the bronze what came of that."
			),
			wei(
				"Sir. The ice runs clear into the sunken palace. The old feast table is standing in it to the knees. Black lacquer. You can see your face."
			),
			captain(
				"That is the table. The log says: morning, forty papers. I will read it when they ask. I wanted you to hear the number from me first."
			),
			ah("Forty papers. ...I remember four letters. I do not remember forty of anything."),
		},
		defeat = "Broken, spring to sea. It shows nothing now.",
		rewards = { edicts = 3, coins = 2218000, gems = 71500, shards = { heroId = "lin_mei", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "The Lacquer Table",
		boss = QI,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"I sealed it. He held the place. Both are so, and I will say both wherever I am asked. Sit down, Defender. The log is in."
		),
		scene = {
			foe(
				QI,
				"My client was a brush. Your own Abbess said so. The hand that sealed the purchase was the boy's. Witness. Is that your seal?"
			),
			ah(
				"It is my seal. I saw it go down. I did not read what was under it. That is so. It is not a defence, and I may not make one."
			),
			foe(
				QI,
				"Then the prince bought his own death, and the blades for his guard. The Mirror shows what was done. It does not show reading."
			),
			lin("The blades for his guard. Ah Yu. Do not take that one. You did not know."),
			bai("Counsel calls the duty officer's log. Captain. The entry for that morning. As written."),
			captain(
				"'Morning. The Regent brought the heir forty papers for his coming of age. He kept a finger on each seal-place. The heir did not read.'"
			),
			captain(
				"'The duty officer asked to read them, as she reads all that leaves those rooms. The Regent said: these do not leave. They stay with me.'"
			),
			bai(
				"A finger on each place. And they never left the room, so no guard could read them. Defender, your brush had a very steady finger."
			),
			ah(
				"I sealed it. He held the place. Both are so, and I will say both wherever I am asked. Sit down, Defender. The log is in."
			),
		},
		victory = captain(
			"Ink. I said soup does not take ink. I did not know, that morning, that I was writing it for a mirror."
		),
		outro = {
			foe(
				QI,
				"Entered. The court above will weigh a seal against a finger. I do not know how it falls. I never do. It is what I like about the work."
			),
			ah(
				"Mei Lan. One measure was for the blades, if you stood in the way. I paid for that. With my own seal, at a desk, happy."
			),
			captain(
				"You did. And I logged the line that told him the hour. We have one each. I will carry yours if you carry mine. That is what beside is."
			),
			ah("...Yes. That is so."),
			wei(
				"Sir. The Bell Court. Somebody has been at the bells all night with sand and oil. All nine. You could shave in them."
			),
			bai("The bronze. She said ask the bronze. I should like it noted that counsel does not want to."),
		},
		defeat = "The hand was the boy's. So shown.",
		rewards = { edicts = 3, coins = 2384000, gems = 75500 },
		spiritIron = true,
	},
	{
		name = "The Bell Court, Polished",
		boss = FU,
		minions = { "rogue_cultivator", "shadow_assassin", "mountain_bandit", "shadow_assassin" },
		intro = {},
		reply = bai(
			"I counted on you saying that, Grandmother. It made it easier, once. It does not now. Stand still, and be examined."
		),
		scene = {
			foe(
				FU,
				"I am what Yin Furong did. All of it, and nothing she meant. Ask what you like. I cannot lie either. Deeds cannot."
			),
			bai("Did you write the measure for me?"),
			foe(
				FU,
				"No. I locked a door behind you. I called you adequate. I sold a prince. I did not write that line. It is the one clean thing in me."
			),
			mother(
				"She refused me. Sixty years obedient, and she refused me one line. I wrote it. And when the prince came with fire, I had her gate barred."
			),
			ah(
				"I burned that garden. I saw it burn. I did not see who barred the gate. I am saying all three, because all three are so."
			),
			foe(
				FU,
				"And I walked out, with the second ledger. The one of people. Not to the Regent. Up. There is a court that pays for ledgers."
			),
			foe(
				FU,
				"The last thing she did here was climb. That is all I hold. Now, child. Show me more than adequate."
			),
			bai(
				"I counted on you saying that, Grandmother. It made it easier, once. It does not now. Stand still, and be examined."
			),
		},
		victory = bai(
			"More than adequate. She did not say it. A deed cannot say a new thing. I had to stand and hear it not said. Counsel rests."
		),
		outro = {
			deep(
				"The reflection goes back up into the bronze, a step at a time, and the bell is only a bell. It rings once, with nothing touching it."
			),
			mother(
				"She went up. I had it reported that she burned. I believed my own report. ...Wuchen. I did not know. I have a little truth left. That is some."
			),
			bai(
				"Do not use the short form. You have not earned it. Great-grandmother. You will be shown tonight, and I will be asking the questions."
			),
			captain("Bai Wuchen. Sit a moment. Here. It is only tea. I stirred it. It shows nothing."),
			captain(
				"Ah Yu. The kettle is on my belt. Thirty-eight swallows. Tonight of all nights I should like one. I am saying so. I am not having it."
			),
			wei(
				"Sir. The hollow. The yellow seat is gone. There is a floor of something bright. The polisher says it is ready. It is the Terrace."
			),
		},
		defeat = "Adequate, child. Never more.",
		rewards = { edicts = 4, coins = 2568000, gems = 80000 },
		spiritIron = true,
	},
	{
		name = "The Mirror Terrace",
		boss = QIN,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "mountain_bandit" },
		intro = {},
		reply = ah(
			"I have looked, my lord. I sealed it. I burned a garden. I am still standing here. Bai. Ask your questions when he sits down."
		),
		scene = {
			bai(
				"With respect, my lord, a mirror is a witness. Witnesses are examined. Yours shows a seal. It took a guard's log to show the finger."
			),
			foe(
				QIN,
				"It shows what was done. A cup was poured. A seal was set. A line was logged. A gate was barred. Four hands. The Mirror does not rank them."
			),
			foe(
				QIN,
				"So all four are judged alike. The uncle. The heir. The guard. The Lotus. That is its justice. It is exact, and it is blind to why."
			),
			ah(
				"I may not accuse, and I may not defend. I say what I saw. I saw a cup. I saw a ring. I saw a seal that was mine. I saw him hold the place."
			),
			captain(
				"And I wrote it down that same day, my lord, before anyone knew what it was for. The Mirror has the deed. The log has the morning. Take both."
			),
			deep(
				"Round the rim, a sound. Four hundred thousand people do not shout. A grandmother says, quite quietly: 'Ask it questions.' Then the rest."
			),
			foe(
				QIN,
				"The bench asks. Let counsel earn it. The first form is the Keeper. The second is the Mirror. It will show each of you. Do not stop to look."
			),
			ah(
				"I have looked, my lord. I sealed it. I burned a garden. I am still standing here. Bai. Ask your questions when he sits down."
			),
		},
		victory = bai(
			"The Mirror is examined. First time. I put nine questions. It answered eight. For the ninth it showed me my own face. Fair."
		),
		outro = {
			foe(
				QIN,
				"Examined, and judged. The heir sealed unread, at sixteen. Shown, and noted. The guard logged the truth. Shown, and noted. No sentence."
			),
			foe(
				QIN,
				"The Lotus. Its books go up, and the Mother with them. And Long Zhenhai, who holds nothing. He keeps the Mirror. Not the memory. The sight."
			),
			foe(
				QIN,
				"Every still surface, as long as he lives. That night, from outside, with no reason to hand. He asked why nobody stopped him. He may ask it daily."
			),
			deep(
				"They walk him back across the bright floor. He does not look down. He has begun to walk the way the city walks round puddles."
			),
			captain(
				"He heard it. I said he would live to. I thought I would feel it finish. I only feel tired. Ah Yu. Is that so for you?"
			),
			ah("That is so. ...I thought it would be larger. It is the size of a cup."),
			foe(
				QIN,
				"One thing. I keep the Mirror. I do not command it. It was uncovered by order of the bench above. A new judge. She came up with a ledger."
			),
			bai(
				"A ledger of people. ...She did not burn. She was promoted. Grandmother is on the bench above. I am going to need a better coat."
			),
		},
		defeat = "Shown, and judged. The Mirror needs no counsel.",
		rewards = { edicts = 8, coins = 3104000, gems = 105400 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActXVII.specs == StorylineActXVII.act.lastStage - StorylineActXVII.act.firstStage + 1,
	"StorylineActXVII: stage specs must cover the act's stage range"
)

return StorylineActXVII
