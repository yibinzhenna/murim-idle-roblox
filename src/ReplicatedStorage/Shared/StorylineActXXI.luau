--!strict

-- Storyline Act XXI "The Tide Keeps Its Word": stages 106-110 across five episodes, unlocked once Act XX is
-- cleared. Arc IV, "The Buyers", continued.
--
-- Twelve heirs were proclaimed in one night, so twelve children are wearing the Azure Dragon's name and it
-- cannot rise. Its year of river is up: the sea comes up the dry bed, a mile at a time, with the hours posted
-- (stage 106). The twelve thrones' receiver attaches the Lotus firm's goods and seals its debtor's mouth; Bai
-- Wuchen will not break a writ, and Mo Gu turns up for the firm (stage 107). The Dragon's clerk holds a
-- hearing on a barge; a sealed man has no voice, so Lin Mei argues, badly, and it holds (stage 108). The
-- harbourmaster asks for the heir's seal, which is the name cut in jade and the last proof Ah Yu was a
-- prince (stage 109). At the east gate the Dragon is given its name back from a soup bowl. Eleven
-- proclamations go blank; the White Tiger holds its child by possession, and the tide turns west (stage 110).
--
-- Mei Lan speaks as herself throughout. Ah Yu is a witness of record: he does not lie and does not accuse.
-- Long Zhenhai has no line; he is reported once.
--
-- Pure data registered by StorylineConfig, like StorylineActXX. StorylineService grants the first-clear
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

local StorylineActXXI = {}

StorylineActXXI.act = {
	number = 21,
	numeral = "XXI",
	title = "The Tide Keeps Its Word",
	glyph = "潮信",
	firstStage = 106,
	lastStage = 110,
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
-- Head of the Blood Lotus and its debtor. From stage 107 he is sealed and has no lines: he writes on a tablet.
local function bai(text: string): Line
	return { speaker = "Bai Wuchen", portrait = "bai_wuchen", faction = "blood", side = "ally", text = text }
end
local function tang(text: string): Line
	return { speaker = "Tang Lian", sprite = "tang_lian", side = "ally", text = text }
end
-- The Lotus's brute, who sat down at the gate in Act X. He uses very few words.
local function brute(text: string): Line
	return { speaker = "Mo Gu", sprite = "mo_gu", side = "ally", text = text }
end
-- Herself, on days six to ten of forty years.
local function captain(text: string): Line
	return { speaker = "Mei Lan", portrait = "mei_lan", side = "ally", text = text }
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
local CHAO = boss(
	"tide_herald_chao_xin",
	"Tide-Herald Chao Xin",
	"Poster of the Hours",
	"tide_herald_chao_xin",
	"jade",
	"staff",
	"High Water as Posted",
	3700,
	102,
	32,
	108,
	"tide_herald_chao_xin",
	"潮信"
)
local FENG = boss(
	"receiver_feng_tiao",
	"Receiver Feng Tiao",
	"Receiver for the Twelve Thrones",
	"receiver_feng_tiao",
	"blood",
	"fan",
	"Taken in Hand",
	3750,
	104,
	32,
	116,
	"receiver_feng_tiao",
	"封條"
)
local LU = boss(
	"clerk_lu_shi",
	"Clerk Lu Shi",
	"Clerk of the East",
	"clerk_lu_shi",
	"jade",
	"sword",
	"Entered Where It Lies",
	4160,
	115,
	33,
	110,
	"clerk_lu_shi",
	"錄事"
)
local GUI = boss(
	"harbourmaster_gui_xu",
	"Harbourmaster Gui Xu",
	"Keeper of the Door All Water Runs Through",
	"harbourmaster_gui_xu",
	"jade",
	"staff",
	"Sounded and Entered",
	3700,
	102,
	34,
	108,
	"harbourmaster_gui_xu",
	"歸墟"
)
-- The act boss: the landlord of Act X, fetched back down by twelve proclamations. A new entry with its own
-- sprite; Act X's `azure_dragon_landlord` is untouched.
local DRAGON = boss(
	"azure_dragon_at_high_water",
	"The Azure Dragon",
	"Owner of the Name",
	"azure_dragon_at_high_water",
	"jade",
	"fists",
	"All Rivers Return",
	4350,
	115,
	38,
	118,
	"azure_dragon_at_high_water",
	"歸海"
)

StorylineActXXI.episodes = {
	{
		id = "tw_ep1",
		actNumber = 21,
		number = 1,
		title = "The Year Is Up",
		synopsis = "The gauge at the east sluice has stood dry since the river stopped. This morning there is a hand of water on it.",
		firstStage = 106,
		lastStage = 106,
		opening = {
			deep(
				"The east sluice. The gauge has stood dry since the river stopped. This morning there is a hand of water on it, and it is salt."
			),
			tang(
				"Salt. I tasted it twice. The river is not coming back down. The sea is coming up it. A mile since dawn, by my stakes."
			),
			lin("Day six. And the sky has been the wrong colour for all of it."),
			captain(
				"Day six. I stood sixteen years at a post nothing came up. I should like it noted that the first thing to come up it is an ocean."
			),
			deep(
				"Ahead of the water, on foot in the dry bed, a man in blue oilcloth is nailing a board of figures to each bridge pier."
			),
			foe(
				CHAO,
				"Chao Xin, tide-herald. The Azure Dragon left these rivers one year, as a courtesy. The year ended at noon. I post the hours. The tide keeps them."
			),
		},
	},
	{
		id = "tw_ep2",
		actNumber = 21,
		number = 2,
		title = "Attached",
		synopsis = "Every stall that ever paid the Lotus a copper has a paper strip across its shutter. There are a great many.",
		firstStage = 107,
		lastStage = 107,
		opening = {
			deep(
				"The lantern market. Every stall that ever paid the Lotus a copper has a paper strip across its shutter. There are a great many."
			),
			foe(
				FENG,
				"Feng Tiao, receiver for the twelve. The firm is in default; I take its goods in hand. One sword. One red silk. One fan. The debtor will stand still."
			),
			bai("The fan was a gift. ...From me, to me. Yes. I see how that reads."),
			deep(
				"At the end of the row a very large man is sitting on a rice barrel. There is a paper strip across his chest. He is reading it, slowly."
			),
			brute(
				"Says 'one brute, large'. Says I belong to the firm. Boss. You are the firm now. Heard it in the market. So I came."
			),
			lin("Day seven. The idiot has a retainer."),
		},
	},
	{
		id = "tw_ep3",
		actNumber = 21,
		number = 3,
		title = "The Clerk of the East",
		synopsis = "A flat barge on the lip of the tide, moving at a walk. A desk, a lamp, and a man who does not look up.",
		firstStage = 108,
		lastStage = 108,
		opening = {
			deep(
				"A flat barge on the lip of the tide, moving at a walk up the dry river. A desk. A lamp. A man in blue who does not look up from the page."
			),
			foe(
				LU,
				"Lu Shi, clerk of the east. I sat at your auction and bid nothing. I wrote down what the land fetched. My lord read it. He was not flattered."
			),
			foe(
				LU,
				"Hearing of the name. Twelve entries. I require the witness of record, and one to speak for the city. Not the debtor. A sealed man has no voice here."
			),
			deep(
				"Bai Wuchen holds up a chalk tablet. It says: 'I KNOW.' He turns it over. The back says: 'LIN MEI. BREATHE.'"
			),
			lin(
				"Day eight. I will speak for the city. I have never argued anything. I have only ever been right, loudly. It is not the same."
			),
			captain(
				"It is nearer than you think. I will stand at your shoulder. Say the true thing first and the clever thing never."
			),
		},
	},
	{
		id = "tw_ep4",
		actNumber = 21,
		number = 4,
		title = "The Soup Bowl",
		synopsis = "The Bell Court, ankle-deep. Nine bronze bells hang over their own reflections.",
		firstStage = 109,
		lastStage = 109,
		opening = {
			deep(
				"The Bell Court, ankle-deep. Nine bronze bells hang over their own reflections. A man in a coat of wet rope is sounding the depth with a pole."
			),
			foe(
				GUI,
				"Gui Xu, harbourmaster. Every water runs down to my lord in the end. I keep the door it runs through. The jade, please. It is his. It is spelling him."
			),
			lin(
				"Day nine. It is in a soup bowl in my sleeve. I am holding it for a man who will not hold it. Ask him. He will tell you exactly where it is."
			),
			ah("It is in her left sleeve. That is so. I am sorry, Lin Mei."),
			lin("Do not be. I knew what you were when I took it."),
			deep(
				"Under the court, in the cells, a man has been told the water is rising. He asked one thing: whether it would be still. Nobody could tell him."
			),
		},
	},
	{
		id = "tw_ep5",
		actNumber = 21,
		number = 5,
		label = "Finale",
		title = "All Rivers",
		synopsis = "The east gate, day ten. The water outside it is standing in a wall as high as the lintel, and has not come in.",
		firstStage = 110,
		lastStage = 110,
		opening = {
			deep(
				"The east gate, day ten. The water outside stands in a wall as high as the lintel, and has not come in. In it, a shape in azure robes, walking."
			),
			foe(
				DRAGON,
				"Ah Yu. You see I use it. You kept the people; I kept my word. One year of river. I did not think to be back. I do not enjoy being fetched."
			),
			foe(
				DRAGON,
				"Twelve of them are wearing me. I cannot rise with it on. I was the patient one. I have been patient in the sky ten days. It is undignified."
			),
			lin(
				"Day ten. I have what you want. It is in a soup bowl. Before I hand it over you will hear how. I argued once this week and I mean to do it again."
			),
			deep(
				"Bai Wuchen stands a pace behind her, sealed. He has written nothing. He has put the chalk away. He is only standing where she can see him."
			),
			captain(
				"Day ten, Lin Mei. I am at your other shoulder. Landlord. We met when I had no shadow. I have one now. Mind where you put the water."
			),
		},
	},
} :: { Episode }

StorylineActXXI.specs = {
	{
		name = "The East Sluice",
		boss = CHAO,
		minions = { "mountain_bandit", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"I will answer what I am asked, Herald, when the one who is owed asks it. Not on a pier, to a board. Take your nails out of our bridge."
		),
		scene = {
			foe(
				CHAO,
				"It is not anger. My lord cannot rise. Somebody has put the name on again. Twelve times, in one night, in twelve courts. So it comes back for it."
			),
			ah(
				"I struck that clause. I saw the silk burn. The house of Long holds nothing of the Dragon's. That is so."
			),
			foe(
				CHAO,
				"The house, no. The house is void. These twelve were proclaimed by people with no house and no right. My lord does not ask who put it on. Only where."
			),
			wei(
				"Sir. The piles. Forty thousand, driven by hand, into ground that has never been wet. He is posting high water at the lintels."
			),
			captain(
				"Then we have until his board says. Herald. What does it want here? The twelve are not in this city. Our forty-one went home with no name on them."
			),
			foe(
				CHAO,
				"Two things are here. The name, cut in jade, in a soup bowl. And a witness who cannot lie, to say which of twelve is real. My lord dislikes error."
			),
			ah(
				"I will answer what I am asked, Herald, when the one who is owed asks it. Not on a pier, to a board. Take your nails out of our bridge."
			),
		},
		victory = tang(
			"Two miles by nightfall. I have moved my stakes four times. I have never before been outrun by a measurement."
		),
		outro = {
			foe(
				CHAO,
				"Pull the boards. The hours do not change. High water at the east gate on the tenth day. Tell the one who counts."
			),
			lin(
				"I heard. Day ten. I was already counting to forty years. Now I have a smaller number inside it. I hate it."
			),
			bai(
				"A creditor who comes in person, with notice. I always said the Dragon was the civil one. ...Why is that woman putting a paper on my sword?"
			),
			deep(
				"A woman in plum silk is tying a strip of sealed paper round the hilt at his hip. She does not ask him to take it off. She only ties it."
			),
			captain(
				"Bai Wuchen. Do not draw. Break a seal of attachment and it doubles. I have read enough writs on that gate to know."
			),
		},
		defeat = "High water as posted. The tide keeps its hours.",
		rewards = { edicts = 3, coins = 13475000, gems = 444500 },
		spiritIron = true,
	},
	{
		name = "The Lantern Market, Sealed",
		boss = FENG,
		minions = { "shadow_assassin", "mountain_bandit", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = brute(
			"Boss cannot talk. Fine. I never could. Lady. Take the paper off him, or I take the market off you."
		),
		scene = {
			foe(
				FENG,
				"My principals proclaimed their heirs last night. They can wait for an heir to grow. They will not wait for an advance. They want it today."
			),
			bai(
				"I have nothing. That was rather the point. I took the seat so that the suit landed on a man and not on a nursery."
			),
			foe(
				FENG,
				"A man has parts. Sword, silk, fan and brute fetch a tenth. For the rest, the debtor's standing. You will not plead, sign or witness until clear."
			),
			deep(
				"She ties the last strip across his mouth, loosely, the way one seals a jar. It is paper. He could breathe it off. He does not."
			),
			captain(
				"He talked himself onto a shelf and off it. And she has shut him with a strip of paper, because he will not break his word to a writ."
			),
			ah(
				"I see a seal on his mouth. I see that he could remove it. I see that he has not. That is so. Mo Gu. Are you attached?"
			),
			brute(
				"Paper says so. Paper never asked me. Rent went to a landlord nine years. Now a lady says I am a tenth of a tenth. No."
			),
			brute("Boss cannot talk. Fine. I never could. Lady. Take the paper off him, or I take the market off you."),
		},
		victory = brute("Still attached. Tore mine. It doubled. Now I am two brutes. Good. She will need both."),
		outro = {
			foe(
				FENG,
				"Resisted. The strips stay. He is sealed until the twelve are paid, and nobody alive can pay the twelve. I would get used to the quiet."
			),
			deep(
				"Bai Wuchen takes out a tablet and chalk. He writes: 'I HAVE SO MUCH TO SAY.' He underlines it. He shows it to everyone in turn."
			),
			lin("Day seven. It is the best day so far."),
			captain(
				"Give me the fan. I have the coat already. I will carry it until you are solvent. ...I had not known how much of the noise was you. It is very flat."
			),
			tang(
				"Four miles. The salt is at the Coppersmiths' field. And there is a barge on the front of it, riding the bore, with a lamp and a desk."
			),
			deep(
				"He writes: 'THE CLERK.' Then, smaller: 'HE WRITES EVERYTHING DOWN. DO NOT LET HER ARGUE.' He is pointing at Lin Mei."
			),
		},
		defeat = "Taken in hand. The debtor will stand still.",
		rewards = { edicts = 3, coins = 14536000, gems = 468500, shards = { heroId = "mo_gu", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "The Barge on the Bore",
		boss = LU,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = captain(
			"Then he need not wait. They are a week old. They answer to nothing yet. Clerk. Write that down, and then put down the pen."
		),
		scene = {
			foe(
				LU,
				"Witness. Twelve infants were proclaimed Crown Prince of the house of Long. Is any of the twelve a Long?"
			),
			ah(
				"None was named by anyone with the right. There is no house to be born into. I ended it. I cannot say what a child is. I can say what was done to it."
			),
			foe(
				LU,
				"'What was done to it.' Then the name was put on. It is on. Entered. My lord collects it where it lies. In the ordinary way, as he told you once."
			),
			lin(
				"The ordinary way is a death. Say it. You are going to drown twelve babies for a word somebody else wrote on them."
			),
			foe(
				LU,
				"I say nothing. I write. The name must come off before he can rise. It came off the Longs one grave at a time. No one has shown me another method."
			),
			deep("The tablet goes up. 'ASK WHOSE HAND.' Lin Mei reads it. She frowns. She asks it anyway."),
			lin(
				"Whose hand put it on? Not theirs. They are a week old. They cannot hold a brush. You collect from the one who signed. That is what a debt is. Ask him."
			),
			foe(
				LU,
				"...The proclaimers. Twelve thrones. It is arguable. But a name sits where it is answered to. In ten years they will answer. My lord will not wait."
			),
			captain(
				"Then he need not wait. They are a week old. They answer to nothing yet. Clerk. Write that down, and then put down the pen."
			),
		},
		victory = lin(
			"I argued. I did it badly and it worked. Do not tell him it worked. Look at him. He already knows."
		),
		outro = {
			foe(
				LU,
				"Entered: the name lies on twelve who do not yet answer to it. The question of the hand is reserved to my lord. He hears it at the east gate. Day ten."
			),
			deep(
				"'RESERVED IS NOT LOST,' says the tablet. Then: 'THAT WAS MY LINE AND YOU DID IT WITH YOUR ELBOWS.' Then he rubs it out with his sleeve."
			),
			captain("He is proud of you. He would have said so in forty words and ruined it. Day eight, Lin Mei."),
			lin(
				"Day eight. Do not be kind to me. I can feel the bowl in my sleeve. It is heavier since the water turned."
			),
			ah(
				"The seal. It is the name, cut in jade. Every proclamation copies it or pretends to. I think it is what the tide is steering by."
			),
			wei(
				"Sir. The harbour. I mean, we have one. As of an hour ago the low quarter is a harbour, and somebody has come to master it."
			),
		},
		defeat = "Entered. The name lies where it lies.",
		rewards = { edicts = 3, coins = 15621000, gems = 494900 },
		spiritIron = true,
	},
	{
		name = "The Bell Court, Ankle-Deep",
		boss = GUI,
		minions = { "rogue_cultivator", "shadow_assassin", "mountain_bandit", "shadow_assassin" },
		intro = {},
		reply = lin(
			"Not to you. I am holding it for people, not for a door. Harbourmaster. If your lord wants his name, he can come and ask me himself."
		),
		scene = {
			foe(
				GUI,
				"Give it up and the tide has what it steers by. It will stop here. I cannot say it will go back. I do not promise for the sea."
			),
			captain("And the twelve? If he has his name in stone, does he still want it off the children?"),
			foe(
				GUI,
				"A seal recalled voids what was sealed with it. Eleven of those papers are forgeries of this jade. They go blank. I have seen it done with deeds."
			),
			wei("Eleven. He said eleven."),
			foe(
				GUI,
				"The west does not use paper. The Tiger nailed up one word and took a child in hand. Possession. No seal on it to recall. My lord must go and ask."
			),
			deep(
				"The tablet: 'IT IS THE LAST PROOF HE WAS A PRINCE.' He holds it where only Ah Yu can see. Ah Yu reads it twice."
			),
			ah(
				"It is. Mei Lan's log says a boy. That jade says which boy. When it is gone I am a man who says he remembers a palace. I can say that, and it is so."
			),
			captain(
				"I poured my way out into a wheel. I know that face. You need not be glad. You need only not take it back. ...Lin Mei holds it. She says when."
			),
			lin(
				"Not to you. I am holding it for people, not for a door. Harbourmaster. If your lord wants his name, he can come and ask me himself."
			),
		},
		victory = lin("Day nine. I have told the sea to come and ask nicely. Somebody stop me before day ten."),
		outro = {
			foe(
				GUI,
				"He will come. You have asked the east to your gate by name. I have kept this door a long time. Nobody has done that who was not a Long."
			),
			brute(
				"Carried the old ones up. Forty-one doors. Mothers on the roofs. Boss wrote me a list. Good list. No words I did not know."
			),
			deep("'HE CAN READ,' says the tablet, to nobody in particular, with some feeling."),
			captain(
				"Day nine. My knees have opinions about roofs. Ah Yu. One life, and a tide. I am not afraid. I am annoyed. I had plans for thirty-nine of the years."
			),
			ah(
				"I know. I mean to be beside you for them. That is not a thing I saw. It is a thing I intend. I may say it if I say which it is."
			),
			tang("The gauge at the east gate. It has stopped rising. It is not falling. It is standing up."),
		},
		defeat = "Sounded and entered. The jade goes down.",
		rewards = { edicts = 4, coins = 16829000, gems = 524300 },
		spiritIron = true,
	},
	{
		name = "The East Gate, High Water",
		boss = DRAGON,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "mountain_bandit" },
		intro = {},
		reply = captain(
			"We have held worse gates with less. Ah Yu, beside. Lin Mei, keep the bowl dry. Landlord. Come in by the door, like a guest."
		),
		scene = {
			foe(DRAGON, "Witness. My clerk reserved a question. Whose hand. Answer it."),
			ah(
				"Twelve thrones proclaimed. I heard the riders. No child signed. No child answers. The name was put on by those who gained by it. That is what I saw."
			),
			foe(
				DRAGON,
				"Then twelve thrones owe me, and the children are only where they left it. Well. I can collect from thrones. It is slower, and a great deal wetter."
			),
			lin(
				"Or take the original. Your name, in jade, given back by those it was lent to. Eleven papers go blank. Eleven thrones hold a baby and nothing more."
			),
			foe(
				DRAGON,
				"Given. Not collected. You see what that is. If it is given, the house of Long did not lose my name. It returned it. There was never a default."
			),
			ah(
				"I see it. Nothing is left that says I was him. I did not want the chair. I find I wanted the proof. Give it to him, Lin Mei. I am asking, not telling."
			),
			foe(
				DRAGON,
				"A gift, from a soup bowl. ...No. I take nothing I have not tested. The first form is the creditor's. The second is the sea's. Hold your gate."
			),
			captain(
				"We have held worse gates with less. Ah Yu, beside. Lin Mei, keep the bowl dry. Landlord. Come in by the door, like a guest."
			),
		},
		victory = lin(
			"Day ten. Dry. I did not spill it. Take your name, and say thank you, and I will know if you do not mean it."
		),
		outro = {
			deep(
				"She holds the bowl out over the water. The Dragon takes the jade in two fingers. On eleven thrones, in eleven halls, a word goes off eleven papers."
			),
			foe(
				DRAGON,
				"Returned, by the hand that held it last. Entered. I owe this city nothing and it owes me nothing. That has not been so of any city in three centuries."
			),
			ah("It is gone. I watched it go. ...Mei Lan. Say what I am."),
			captain(
				"Late. Tired. Mine to stand beside. I have a log that says the rest, and I wrote it round the hole. That will have to be proof enough. It is for me."
			),
			wei(
				"Sir. If the papers are blank, eleven courts are holding a child that is no use to them. I served a court. I know what is done with what is no use."
			),
			captain(
				"Eleven mothers' children, in eleven halls, by morning nobody's heir. Then we go and fetch them. All eleven. ...Lin Mei, how many days is that?"
			),
			lin(
				"I do not know. I am not starting a third count. ...Fine. Day ten of forty years. Child one of eleven."
			),
			deep(
				"The tablet, at last: 'ELEVEN THRONES HAVE LOST AN HEIR AND REMEMBERED A DEBTOR.' He shows it only to Mo Gu, who nods, and stands closer."
			),
			foe(
				DRAGON,
				"One remains. The Tiger holds a child in its hand and calls it Long. There is no paper on that to go blank. I must go west and take it out of the hand."
			),
			deep(
				"The wall of water does not go back to the sea. It turns, and looks west. The capital is what lies between. Every bell in it begins to ring, low."
			),
		},
		defeat = "All rivers return. So does the name.",
		rewards = { edicts = 8, coins = 20342000, gems = 690700 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActXXI.specs == StorylineActXXI.act.lastStage - StorylineActXXI.act.firstStage + 1,
	"StorylineActXXI: stage specs must cover the act's stage range"
)

return StorylineActXXI
