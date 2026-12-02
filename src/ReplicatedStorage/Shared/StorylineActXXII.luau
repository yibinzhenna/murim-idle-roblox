--!strict

-- Storyline Act XXII "In the Hand": stages 111-115 across five episodes, unlocked once Act XXI is cleared.
-- Arc IV, "The Buyers", continued.
--
-- The sea stands at the east wall and the White Tiger comes in at the west with a child in its hand. Its
-- pacer walks the western wards: where the Tiger's man has stood and nobody else has, the ground is taken,
-- so the city stands in its own doorways (stage 111). One of the eleven courts puts its useless heir out on
-- the tide road; Zhang Qing brings the child back with an ash-wood staff for a ferry pole (stage 112). The
-- Tiger sends the one who does not sleep to hold the west gate, and the city answers in shifts (stage 113).
-- The Tiger wants one thing in the capital: the witness of record, to see the child in its hand, because
-- witnessed possession is title. The city stands in the line of sight, and Mei Lan in front of his eyes
-- (stage 114). In the Hall Without a Throne Ah Yu looks anyway, and attests to the smaller hand: the child
-- is holding its mother's finger. She names it, the Dragon rises, and the sea stays where it is (stage 115).
--
-- Mei Lan speaks as herself throughout. Ah Yu is a witness of record: he does not lie and does not accuse.
-- Bai Wuchen is sealed and has no line: he writes on a tablet. Long Zhenhai has no line; his cell is
-- reported once.
--
-- Pure data registered by StorylineConfig, like StorylineActXXI. StorylineService grants the first-clear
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

local StorylineActXXII = {}

StorylineActXXII.act = {
	number = 22,
	numeral = "XXII",
	title = "In the Hand",
	glyph = "在握",
	firstStage = 111,
	lastStage = 115,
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
-- The Wudang novice whose ash-wood staff held the Street of Smiths in Act XII.
local function novice(text: string): Line
	return { speaker = "Zhang Qing", sprite = "zhang_qing", side = "ally", text = text }
end
-- Mount Hua's doorkeeper, who held the lying-in house in Act XX.
local function gate(text: string): Line
	return { speaker = "Bai Song", sprite = "bai_song", side = "ally", text = text }
end
local function brute(text: string): Line
	return { speaker = "Mo Gu", sprite = "mo_gu", side = "ally", text = text }
end
-- Herself, on days eleven to fifteen of forty years.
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
local XUN = boss(
	"pacer_xun_jie",
	"Pacer Xun Jie",
	"Walker of the Tiger's Bounds",
	"pacer_xun_jie",
	"blood",
	"staff",
	"Stood On, Therefore Held",
	3700,
	102,
	32,
	108,
	"pacer_xun_jie",
	"巡界"
)
local QI = boss(
	"chamberlain_qi_zi",
	"Chamberlain Qi Zi",
	"Chamberlain to a Throne With No Heir",
	"chamberlain_qi_zi",
	"blood",
	"fan",
	"The Piece Given Up",
	3750,
	104,
	32,
	116,
	"chamberlain_qi_zi",
	"棄子"
)
local WU = boss(
	"sleepless_wu_mian",
	"Wu Mian the Sleepless",
	"Holder of What Is Left Unwatched",
	"sleepless_wu_mian",
	"blood",
	"sword",
	"One Blink",
	4160,
	115,
	33,
	110,
	"sleepless_wu_mian",
	"無眠"
)
local QING = boss(
	"roadclearer_qing_dao",
	"Road-Clearer Qing Dao",
	"He Who Goes Before the Tiger",
	"roadclearer_qing_dao",
	"blood",
	"staff",
	"Make Way",
	3700,
	102,
	34,
	108,
	"roadclearer_qing_dao",
	"清道"
)
-- The act boss: the landlord of the west in person. Act XII's `white_tiger_marshal_geng` was its marshal.
local TIGER = boss(
	"white_tiger_in_possession",
	"The White Tiger",
	"Holder of the West",
	"white_tiger_in_possession",
	"blood",
	"fists",
	"What Is Held Is Owned",
	4350,
	115,
	38,
	118,
	"white_tiger_in_possession",
	"在握"
)

StorylineActXXII.episodes = {
	{
		id = "ih_ep1",
		actNumber = 22,
		number = 1,
		title = "Between",
		synopsis = "The east wall has a sea against it. The west gate has footprints through it, in white ash, one pace apart.",
		firstStage = 111,
		lastStage = 111,
		opening = {
			deep(
				"The east wall has a sea against it, as high as a man's chest, and no wind. The fishermen have not decided yet whether to be pleased."
			),
			tang(
				"It is not rising. It is leaning. I put a cup on the parapet and the water in the cup leans west. I have stopped measuring. I am only watching."
			),
			lin("Day eleven. I should like one day that is only a day."),
			wei(
				"Sir. The west gate. Nobody forced it. There are footprints through it in white ash, one pace apart, and they go round every block."
			),
			deep(
				"In the Coopers' Ward a man in grey felt is walking the kerb with a counting-cord. Behind him the doors do not open. Nobody has told them not to."
			),
			foe(
				XUN,
				"Xun Jie. I pace. Where the Tiger's man has stood and no other has, that ground is held. I have stood on nine wards since dawn. Nobody came out."
			),
			captain(
				"Then somebody is going to. Day eleven, and I have just been told how to hold a city. I did it for sixteen years with one doorway."
			),
		},
	},
	{
		id = "ih_ep2",
		actNumber = 22,
		number = 2,
		title = "The Tide Road",
		synopsis = "At low water a causeway shows, a mile out. On it there is a sedan chair, set down, and nobody carrying it.",
		firstStage = 112,
		lastStage = 112,
		opening = {
			deep(
				"The east wall at low water. A causeway shows, a mile out, the old river road. On it a sedan chair has been set down. Nobody is carrying it."
			),
			foe(
				QI,
				"Qi Zi, chamberlain. My throne proclaimed an heir. The paper is blank. A blank heir is a mouth, a nurse and a question. I am returning it to the sea."
			),
			lin(
				"Day twelve. Child one of eleven. He has put a baby down on a road that is under water twice a day and he is calling it a return."
			),
			novice(
				"Zhang Qing, of Wudang. I held a street once with this. It is ash. It does not rust and it does not mind getting wet. How long until the road goes?"
			),
			tang("One incense stick. Less. Novice, it is a mile."),
			captain(
				"Then do not talk. Go. I will keep this man talking. I am told I am good at standing in front of things."
			),
		},
	},
	{
		id = "ih_ep3",
		actNumber = 22,
		number = 3,
		title = "The One Who Does Not Sleep",
		synopsis = "The west gate, the third night. A man is sitting under the arch with his eyes open. He has been there since the first.",
		firstStage = 113,
		lastStage = 113,
		opening = {
			deep(
				"The west gate, the third night. A man in white lamellar is sitting under the arch with his eyes open. He has been there since the first."
			),
			foe(
				WU,
				"Wu Mian. Your doorkeeper held a house until morning and called it law. I do not have mornings. What is left unwatched for one blink is mine."
			),
			gate(
				"Bai Song. He is right. I held one night. I slept for two days after it. He was sent for me, specifically. I find I am flattered."
			),
			lin("Day thirteen. Nobody is to be flattered. How do you out-wait a man who does not sleep?"),
			captain(
				"You do not. I tried, for sixteen years, and I was dead for most of them, which helped. You take turns. I never had anyone to take turns with."
			),
			deep(
				"The tablet: 'A WATCH ROSTER IS A CONTRACT. I CANNOT DRAW ONE.' Then: 'MO GU CAN. HE HAS A LIST.' Mo Gu looks at the list. He nods."
			),
		},
	},
	{
		id = "ih_ep4",
		actNumber = 22,
		number = 4,
		title = "The Line of Sight",
		synopsis = "A straight road has been swept from the west gate to the Hall. It was not straight yesterday.",
		firstStage = 114,
		lastStage = 114,
		opening = {
			deep(
				"A straight road has been swept from the west gate to the Hall Without a Throne. It was not straight yesterday. Three houses are missing."
			),
			foe(
				QING,
				"Qing Dao. I clear the road. My lord walks it at dawn with the child in its hand. It wants one thing here. The witness is to look. Then it is done."
			),
			ah(
				"Witnessed possession is title. If I see the child in its hand, the child is the Tiger's, and I made it so. I cannot shut my eyes. That is a lie."
			),
			lin("Day fourteen. Then you will not have to. Stand behind me."),
			captain(
				"Behind me, Lin Mei. You are short. Ah Yu. I have stood in front of a door. I have never stood in front of a pair of eyes. Hold still."
			),
			deep(
				"Along the swept road the city is coming out of its houses. It does not block the road. It stands along it, shoulder to shoulder, facing in."
			),
		},
	},
	{
		id = "ih_ep5",
		actNumber = 22,
		number = 5,
		label = "Finale",
		title = "The Smaller Hand",
		synopsis = "The Hall Without a Throne, day fifteen. The sea is at the east door. Something white has come in at the west.",
		firstStage = 115,
		lastStage = 115,
		opening = {
			deep(
				"The Hall Without a Throne, day fifteen. Through the east door, the sea, standing. Through the west, something white, as tall as the lintel."
			),
			foe(
				TIGER,
				"I am the west. I do not bid and I do not write. This is in my hand. I call it Long. The east wants the word. It may come through you to fetch it."
			),
			deep(
				"In its one hand, in a fold of white fur, a child fifteen days old is asleep. Behind it, a woman with split shoes has stopped in the doorway."
			),
			lin("Day fifteen. Who is she?"),
			wei(
				"She has walked behind its column since Stonebridge. Nine days. The pickets let her. She is in nobody's hand, so they did not see her."
			),
			captain(
				"I see her. Ah Yu, I am going to stand aside in a moment. Not yet. When I do, look at all of it. Not only at what he is showing you."
			),
		},
	},
} :: { Episode }

StorylineActXXII.specs = {
	{
		name = "The Coopers' Ward",
		boss = XUN,
		minions = { "mountain_bandit", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = captain(
			"Every door on this street. Open it and stand in it. You need not fight. You need only be there when he counts. Pacer. Count again."
		),
		scene = {
			foe(
				XUN,
				"I harm nobody. I stand. The law of the west is that a place belongs to whoever is in it. Your people are indoors. I am in the street."
			),
			ah(
				"That is so. I see him standing in it. I see nobody else. I am sorry. I cannot see a thing that is not there."
			),
			wei(
				"Why the wards? The Tiger has its child. It wants to keep the child from the sea. What is our west side to it?"
			),
			foe(
				XUN,
				"The sea owes this city nothing and is owed nothing. It said so. It will not drown what it is quits with. So my lord will stand in the middle of you."
			),
			lin("We are a wall. It has looked at a city of people and seen a wall with a child behind it."),
			deep(
				"The tablet, held high: 'HE COUNTS PRESENCE. SO BE PRESENT.' Bai Wuchen cannot say it. He walks to the nearest door and knocks, and waits."
			),
			captain(
				"Every door on this street. Open it and stand in it. You need not fight. You need only be there when he counts. Pacer. Count again."
			),
		},
		victory = wei(
			"Nine wards, nine thousand doorsteps, and a grandmother on each. I have commanded worse lines. I have not commanded a more stubborn one."
		),
		outro = {
			foe(
				XUN,
				"Contested. I enter it so, on the cord. A knot for each ward. My lord does not mind. It was only the short way. It will take the long one."
			),
			ah(
				"I see the cooper's wife in her door. I see the cooper. I see Mo Gu in a door that is too small for him. This ward is held. That is so."
			),
			brute("Stood. Easy. Best job yet."),
			captain(
				"He said a place belongs to whoever is in it. I was sixteen years in one doorway. Nobody told me it was mine. I should have charged rent."
			),
			tang(
				"The sea. It has gone out a mile, all at once, as if it stepped back to look. There is a road under it. And there is something on the road."
			),
		},
		defeat = "Stood on. Therefore held. Nobody came out.",
		rewards = { edicts = 3, coins = 21560000, gems = 711200 },
		spiritIron = true,
	},
	{
		name = "The Causeway at Low Water",
		boss = QI,
		minions = { "shadow_assassin", "mountain_bandit", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = captain(
			"You are not returning anything. You are leaving a child where you will not have to watch. I know the difference. I was left at a post."
		),
		scene = {
			foe(
				QI,
				"You voided our paper. With the name she was an heir. Without it she is a girl from a salt village whom we took by mistake. We keep no mistakes."
			),
			ah(
				"I gave up the seal. The paper went blank because I did. I do not say he is wrong about the cause. I say the child is on the road."
			),
			foe(
				QI,
				"And her village is four hundred li off, and we do not know which. We asked the Lotus for the mother's name. The Lotus is sealed at the mouth."
			),
			deep(
				"The tablet: 'THE FIRM KEPT NO SUCH NAMES. I LOOKED. I AM SORRY.' He holds it up to the chamberlain, and then, for longer, to Mei Lan."
			),
			lin(
				"He looked. He has been through every book that firm has for a week, with a paper on his mouth, and there is nothing."
			),
			deep(
				"On the causeway a small figure is running with a staff across his shoulders like a yoke. The sea is coming back in behind him at a walk."
			),
			captain(
				"You are not returning anything. You are leaving a child where you will not have to watch. I know the difference. I was left at a post."
			),
		},
		victory = novice(
			"She slept. All the way. I vaulted the last gap on the staff and she slept. I am going to sit down now. Somebody take her. Mind her head."
		),
		outro = {
			foe(
				QI,
				"Kept, then. By you. Ten more thrones are doing these same sums tonight. Not all of them are near a road. Some are near a well."
			),
			lin("Child one of eleven. Day twelve. Ten. He said ten more, and he said well."),
			deep(
				"Mei Lan has the child before anyone sees her move. She holds her as a guard holds a thing: level, away from the sword arm."
			),
			captain(
				"Not the boy. A girl. I did not look to see. I was handed her. ...It is allowed, if you are handed. I have decided it is allowed."
			),
			novice(
				"Captain. There is a tag sewn in her wrap. A village mark. Three strokes and a fish. I do not know it."
			),
			tang(
				"I do. Salt-pan country. Three days by boat, now that there is a sea to take a boat on. I will say this once: thank you, Landlord."
			),
			gate(
				"Captain. The west gate. He has come. The one they said they would send. He sat down an hour ago and he has not blinked. I counted."
			),
		},
		defeat = "The piece is given up. The board is tidier.",
		rewards = { edicts = 3, coins = 23258000, gems = 749600, shards = { heroId = "zhang_qing", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "The West Gate, Third Night",
		boss = WU,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = gate(
			"A door is held by whoever is under it in the morning. I said that. I was one man then. Sleepless. Meet the second watch."
		),
		scene = {
			foe(
				WU,
				"I have held this arch three nights. Your guard changes at the bell. Between the old guard's last step and the new guard's first, it is mine."
			),
			ah(
				"There is a gap. I counted it. Four breaths, at the change. I see nobody under the arch for four breaths. That is so."
			),
			gate(
				"Then no gap. The relief stands in before the watch stands out. Mount Hua sent me eleven novices. They are children. They are very punctual."
			),
			deep(
				"Mo Gu's list goes up on the gatepost. It has no words on it. It has drawings: a moon, a number of fingers, a face. Everybody can read it."
			),
			brute(
				"Moon up, baker. Moon high, nuns. Moon down, me. Nobody goes till the next one is touching the wall. Touch the wall."
			),
			captain(
				"I will take the dog watch. No. Do not argue. I am the only one here who has done it alone, and I want to know what it is like in company."
			),
			gate(
				"A door is held by whoever is under it in the morning. I said that. I was one man then. Sleepless. Meet the second watch."
			),
		},
		victory = gate(
			"He blinked. At the handover, when the nuns came on singing. I saw it. He was so surprised that he did it again."
		),
		outro = {
			foe(
				WU,
				"I have held passes against armies. They sleep. I had not met a thing that hands itself on. ...It makes no difference. He is not coming for a gate."
			),
			deep(
				"The dog watch. Mei Lan under the arch, Ah Yu beside her with the log open on his knee. A lantern. The sea, very faint, leaning."
			),
			ah(
				"Read me the day I fell off the pear tree. I remember falling. I do not know if I remember it or if I remember you reading it."
			),
			captain(
				"'Fourth month. The heir fell from the pear tree and said he had meant to.' ...It does not matter which. It is the same boy either way."
			),
			ah(
				"It is the only place I am written down. If it were lost I could still say what I saw. Nobody could say that I was there to see it."
			),
			captain(
				"I know what I am carrying. I carried a kettle for you and this is heavier. So I am not to be lost on a wall. I have told my knees."
			),
			lin("Day thirteen. I heard none of that. I was asleep. I am on at moon-down with Mo Gu, and he hums."),
		},
		defeat = "One blink. It was enough.",
		rewards = { edicts = 3, coins = 24994000, gems = 791800 },
		spiritIron = true,
	},
	{
		name = "The Swept Road",
		boss = QING,
		minions = { "rogue_cultivator", "shadow_assassin", "mountain_bandit", "shadow_assassin" },
		intro = {},
		reply = captain(
			"I am not hiding him. I am standing where I have a right to stand. So are they. Road-Clearer. You may clear a road. Clear us."
		),
		scene = {
			foe(
				QING,
				"You cannot keep a man from seeing. He has only to be in the hall at dawn with his eyes open. I have only to make the hall empty of everyone else."
			),
			deep(
				"The tablet: 'IT NEEDS HIM TO SEE THE HAND AND ONLY THE HAND.' Then, quickly: 'A WITNESS ATTESTS WHAT IS IN FRONT OF HIM. ALL OF IT.'"
			),
			lin(
				"All of it. He is saying, crowd the hall. Give him a great deal to see. Is that it? Nod. He nodded. I am getting good at him."
			),
			ah(
				"If the hall is full I will see a full hall. I will say so. I cannot leave anything out, and I cannot put the hand first because I am told to."
			),
			foe(
				QING,
				"Then I sweep the hall. One at a time, by the collar. I am very thorough. I swept three houses off this road before breakfast."
			),
			wei(
				"He did. Sir, the families were in them. They walked out and stood on the kerb, and they are still there. That is who is lining it."
			),
			captain(
				"I am not hiding him. I am standing where I have a right to stand. So are they. Road-Clearer. You may clear a road. Clear us."
			),
		},
		victory = lin("Day fourteen. He swept me. Twice. I came back. It turns out that I am very difficult to sweep."),
		outro = {
			foe(
				QING,
				"The road is clear enough. My lord does not need it empty. Only straight. You have filled your hall with tanners and nuns. It has seen crowds."
			),
			novice(
				"Captain. There is a woman at the west picket. She has walked from Stonebridge. She will not say why. She only asks where the white one is."
			),
			captain(
				"Let her through. Give her my place on the kerb. No. Give her water first. Then my place. I know that walk. I did it down a stair."
			),
			deep(
				"Under the Bell Court the turnkey does his round. Nine cells shut. The tenth is open, with a paper strip across the bars. It says: 'ONE REGENT.'"
			),
			tang(
				"The cup on the parapet. The water in it is level. It is not leaning. Whatever was looking west has finished looking."
			),
			deep(
				"From the east, no wave. From the west, no drum. Only, at each end of the swept road, something arriving at a walk."
			),
		},
		defeat = "Make way. The road is swept.",
		rewards = { edicts = 4, coins = 26926000, gems = 838900 },
		spiritIron = true,
	},
	{
		name = "The Hall Without a Throne, Dawn",
		boss = TIGER,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "mountain_bandit" },
		intro = {},
		reply = captain(
			"Now. I am standing aside. Look at all of it, Ah Yu. Tiger. You wanted a witness. You have never had one who could not be told where to look."
		),
		scene = {
			foe(TIGER, "Witness. Look. This is in my hand. Say it."),
			deep(
				"At the east door the water has a shape in it, in azure, and a voice like a tide table. It says: 'I want one word. Give it and I do not come in.'"
			),
			foe(
				TIGER,
				"It will not come in. It is quits with these. That is why I am standing in them. Witness. I have walked nine days for your eyes. Look."
			),
			wei(
				"Sir. If he attests, the child is the Tiger's by title and a Long by its saying so, and the sea comes through this hall to take a name off an infant."
			),
			ah("And if I look away, I have lied with my head. Mei Lan. I have to look."),
			deep(
				"The tablet. One word: 'LOOK.' He holds it with both hands. The woman from Stonebridge has crossed the hall. Nobody stopped her. Nobody could say why."
			),
			captain(
				"Now. I am standing aside. Look at all of it, Ah Yu. Tiger. You wanted a witness. You have never had one who could not be told where to look."
			),
		},
		victory = ah(
			"I see a child. I see her holding a woman's finger. I see the Tiger's hand, under both. What is held is owned. He said so. I attest the smaller hand."
		),
		outro = {
			deep(
				"The child woke in the fighting. She did what a child fifteen days old does with anything put near her. She took hold, and she did not let go."
			),
			foe(
				TIGER,
				"...It is holding. Witnessed. By my own law, before your witness, in my own hand. I have taken cities. Nothing I took ever took anything back."
			),
			captain(
				"Mother. You have the right and nobody else in this hall does. What is she called? Say it to him. He writes nothing down, but he cannot forget."
			),
			deep(
				"The woman says it. It is a milk-name, two syllables, something to do with a bridge. It is not Long. Ah Yu says: 'Named, by her mother. I heard it.'"
			),
			deep(
				"At the east door the shape in the water bows, once, to a woman in split shoes. Then the sky over the capital is only blue, for the first time."
			),
			lin("Day fifteen. It went up. It did not take the sea with it. Tang Lian. Why is the sea still here?"),
			tang(
				"He promised for the name. He never promised for the water. We are a port. ...There are sails. I count twelve colours, and they are not fishing."
			),
			wei(
				"The twelve thrones. They have no heirs, a road of deep water to our wall, and one man here who said in a market: 'Sue me.'"
			),
			deep(
				"The tablet: 'GOOD. I AM THE ONE THING HERE THEY ARE OWED.' He turns it. 'THE CELL IS OPEN. THEY HAVE BOUGHT THEMSELVES A REGENT. I WOULD HAVE.'"
			),
			captain(
				"Day fifteen of forty years, and a fleet. Ah Yu. They will put him in front of you, in a good coat. I am at your shoulder. I have the log."
			),
		},
		defeat = "In the hand. Witnessed. It was never complicated.",
		rewards = { edicts = 8, coins = 32547000, gems = 1105100 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActXXII.specs == StorylineActXXII.act.lastStage - StorylineActXXII.act.firstStage + 1,
	"StorylineActXXII: stage specs must cover the act's stage range"
)

return StorylineActXXII
