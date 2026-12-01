--!strict

-- Storyline Act I "Hidden Dragon": stages 1-10 across seven chapters.
--
-- Crown Prince Long Tianyu of the Azure Dragon Dynasty was poisoned and stabbed on the night he came of age
-- by his uncle, Regent Long Zhenhai, and his half-brother, with Blood Lotus Cult steel. His guard Mei Lan
-- died in front of him. He wakes sixteen years later as "Lame Yu", a servant boy on Jade Lotus Peak, with
-- sealed meridians and fragments of memory. The act takes him from the bottom of the servants' yard to
-- his first Qi, the sect bully (stage 4), the outer-sect enforcer (stage 6) and the rival who will keep
-- coming back, Young Master Bai Wuchen (stage 10), and ends on the Regent's order to find "the reborn dragon".
--
-- Themes: loyalty against ambition, and what royalty is when the crown is gone. Mei Lan is the thread.
--
-- Pure data registered by StorylineConfig, like StorylineActIII: stage count, stats, minions and
-- first-clear rewards are unchanged from the old Act I, so saved progress and balance carry over.
-- Shapes mirror StorylineConfig's; this module cannot require StorylineConfig.

local BattleConfig = require(script.Parent.Parent.BattleConfig)

type Side = "ally" | "enemy" | "narrator"

export type Line = {
	speaker: string,
	sprite: string?,
	-- Portrait key for speakers with no uploaded sprite of their own: a BossSprites pixel sprite when one
	-- exists under that key, else the ink silhouette from `portraits`.
	portrait: string?,
	faction: string?,
	side: Side,
	text: string,
}

export type Portrait = {
	glyph: string,
	tint: Color3,
}

export type Boss = {
	id: string,
	name: string,
	title: string,
	sprite: string,
	portrait: string?,
	-- Hanzi epithet for the boss entrance nameplate; a boss with one gets the entrance.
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
	-- Full pre-battle exchange; replaces `intro` + `reply` when present.
	scene: { Line }?,
	victory: Line,
	-- Lines that follow `victory` after a win.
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

local StorylineActI = {}

StorylineActI.act = {
	number = 1,
	numeral = "I",
	title = "Hidden Dragon",
	glyph = "潛龍",
	firstStage = 1,
	lastStage = 10,
}

-- Portrait keys. The four bosses are drawn from Shared/BossSprites pixel data under the same key; the rest
-- are placeholders (an ink silhouette in the speaker's colour with their seal glyph) until art exists.
StorylineActI.portraits = {
	ah_yu = { glyph = "龍", tint = Color3.fromRGB(75, 122, 99) },
	mei_lan = { glyph = "蘭", tint = Color3.fromRGB(98, 128, 168) },
	steward_gou = { glyph = "貪", tint = Color3.fromRGB(206, 160, 52) },
	zhao_kun = { glyph = "霸", tint = Color3.fromRGB(150, 110, 52) },
	tie_heng = { glyph = "刑", tint = Color3.fromRGB(92, 88, 96) },
	bai_wuchen = { glyph = "蓮", tint = Color3.fromRGB(158, 47, 38) },
} :: { [string]: Portrait }

local function yu(text: string): Line
	return { speaker = "Ah Yu", portrait = "ah_yu", side = "ally", text = text }
end
local function lin(text: string): Line
	return { speaker = "Lin Mei", sprite = "lin_mei", side = "ally", text = text }
end
local function wei(text: string): Line
	return { speaker = "General Wei", sprite = "general_wei", side = "ally", text = text }
end
local function shen(text: string): Line
	return { speaker = "Elder Shen", sprite = "elder_shen", side = "ally", text = text }
end
-- Mei Lan only ever speaks from memory.
local function mei(text: string): Line
	return { speaker = "Mei Lan · a memory", portrait = "mei_lan", side = "ally", text = text }
end
local function peak(text: string): Line
	return { speaker = "Jade Lotus Peak", side = "narrator", text = text }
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
	portrait: string?,
	hanzi: string?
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

local GOU = boss(
	"steward_gou",
	"Steward Gou",
	"Keeper of the Good Broom",
	"steward_gou",
	"bandit",
	"saber",
	"Bucket Toss",
	900,
	40,
	10,
	92,
	"steward_gou",
	"貪吏"
)
local DING = boss(
	"ding_the_elder",
	"Ding the Elder",
	"Zhao Kun's Left Fist",
	"general_wei",
	"bandit",
	"saber",
	"Borrowed Courage",
	1050,
	44,
	12,
	98
)
local MA = boss(
	"warden_ma",
	"Warden Ma",
	"Keeper of the Spirit Well",
	"tang_yu",
	"ink",
	"sword",
	"Still Water Cut",
	1150,
	50,
	12,
	108
)
-- The sect bully.
local ZHAO_KUN = boss(
	"zhao_kun",
	"Zhao Kun",
	"Terror of the Servants' Yard",
	"zhao_kun",
	"gold",
	"fists",
	"Borrowed Lotus Palm",
	1100,
	56,
	10,
	116,
	"zhao_kun",
	"惡霸"
)
local HE = boss(
	"proctor_he",
	"Proctor He",
	"Keeper of the Outer Trial",
	"general_wei",
	"gold",
	"guandao",
	"Ninety-Nine Steps",
	1500,
	58,
	20,
	86
)
-- The outer-sect enforcer.
local TIE_HENG = boss(
	"tie_heng",
	"Enforcer Tie Heng",
	"Iron Rule of the Outer Sect",
	"tie_heng",
	"blood",
	"spear",
	"Thirty Strokes",
	1550,
	60,
	18,
	94,
	"tie_heng",
	"鐵律"
)
local RUO = boss(
	"attendant_ruo",
	"Crimson Attendant Ruo",
	"Bai Wuchen's Shadow",
	"tang_yu",
	"ink",
	"saber",
	"Snuffed Lantern",
	1500,
	68,
	14,
	124
)
local KUN = boss(
	"deacon_kun",
	"Deacon Kun",
	"Seller of Fallen Banners",
	"general_wei",
	"gold",
	"staff",
	"Banner Toll",
	1800,
	62,
	24,
	84
)
local YAN = boss(
	"lotus_shadow_yan",
	"Lotus Shadow Yan",
	"Blade Sent for the Witness",
	"tang_yu",
	"violet",
	"fan",
	"Tolling Petals",
	1700,
	72,
	16,
	118
)
-- The act boss, and the rival who keeps coming back.
local BAI_WUCHEN = boss(
	"bai_wuchen",
	"Bai Wuchen",
	"Young Master of the Blood Lotus Cult",
	"bai_wuchen",
	"blood",
	"sword",
	"Blood Lotus Palm, Ninth Form",
	2300,
	76,
	24,
	100,
	"bai_wuchen",
	"血蓮少主"
)

StorylineActI.episodes = {
	{
		id = "hd_ch1",
		actNumber = 1,
		number = 1,
		label = "Chapter",
		title = "The Lowest Broom",
		synopsis = "A prince wakes as the servant everyone steps over.",
		firstStage = 1,
		lastStage = 1,
		opening = {
			peak(
				"Dawn on Jade Lotus Peak. Three hundred disciples train on the terrace. One servant sweeps beneath it."
			),
			yu("In my dreams I had a throne. Awake, I would trade it for a broom with all its bristles."),
			peak("They call you Lame Yu. You stopped correcting them. You are no longer sure what to correct them to."),
		},
	},
	{
		id = "hd_ch2",
		actNumber = 1,
		number = 2,
		label = "Chapter",
		title = "Sealed Meridians",
		synopsis = "Elder Shen sees what the sect's bullies cannot.",
		firstStage = 2,
		lastStage = 3,
		opening = {
			shen("Sit. Breathe. Tell me what you feel when the Qi reaches your chest."),
			yu("A wall. Then a woman's voice, telling me to get behind her."),
			shen("Then someone who loved you built that wall. Seals made in hatred do not speak. We open it gently."),
		},
	},
	{
		id = "hd_ch3",
		actNumber = 1,
		number = 3,
		label = "Chapter",
		title = "The Dragon Wakes",
		synopsis = "First Qi, and the bully who owns the yard.",
		firstStage = 4,
		lastStage = 4,
		opening = {
			peak("The seal does not break. It opens, like a hand."),
			yu("Qi. Sixteen years late, and it still walks in as if it owns the place. I suppose I did too."),
			shen(
				"First realm. Do not grin. Zhao Kun has heard, and he is coming with friends and pills that are not ours."
			),
		},
	},
	{
		id = "hd_ch4",
		actNumber = 1,
		number = 4,
		label = "Chapter",
		title = "A Debt of Face",
		synopsis = "The Discipline Hall collects what the bully lost.",
		firstStage = 5,
		lastStage = 6,
		opening = {
			peak(
				"A servant beat an outer disciple. By noon the peak knows. By dusk the Discipline Hall has an opinion."
			),
			shen(
				"Zhao Kun's cousin Tie Heng enforces the outer sect. He collects face the way other men collect debts."
			),
			yu("Then I take the outer trial. Let him come for a disciple instead of a servant."),
			shen("You think a robe will protect you?"),
			yu("No. But it makes me expensive."),
		},
	},
	{
		id = "hd_ch5",
		actNumber = 1,
		number = 5,
		label = "Chapter",
		title = "The Lotus Envoy",
		synopsis = "Red palanquins climb the mountain road.",
		firstStage = 7,
		lastStage = 7,
		opening = {
			peak(
				"Red palanquins on the mountain road. The Blood Lotus Cult has come to renew its friendship with the sect."
			),
			foe(BAI_WUCHEN, "So this is the sect that shares half our name. Charming. A puddle named after the sea."),
			foe(BAI_WUCHEN, "I am Bai Wuchen, Young Master of the Blood Lotus. You may be impressed quietly."),
			yu("He is nineteen and he has rehearsed that."),
		},
	},
	{
		id = "hd_ch6",
		actNumber = 1,
		number = 6,
		label = "Chapter",
		title = "What the Guard Left Behind",
		synopsis = "A bent hairpin, and a list of crossed-out names.",
		firstStage = 8,
		lastStage = 9,
		opening = {
			lin(
				"Before the duel, look at this. The hairpin they sent back to my family. Captain of the Azure Cloud Guard."
			),
			yu("Plum blossom. Bent on the left. She bent it blocking a practice sword. Mine."),
			lin("...Nobody outside the palace knows that."),
			yu("Lin Mei. I do not know how to say this in any way that deserves her."),
			lin("Then don't, yet. Win first. I would hate to find you only to lose you to a man in red silk."),
		},
	},
	{
		id = "hd_ch7",
		actNumber = 1,
		number = 7,
		label = "Chapter",
		title = "Dragon and Lotus",
		synopsis = "A duel on the summit, and an order with the wrong seal.",
		firstStage = 10,
		lastStage = 10,
		opening = {
			peak("The summit terrace. Three hundred disciples, one red palanquin, and a duel nobody dared refuse."),
			foe(
				BAI_WUCHEN,
				"You came. My father buys sects the way other men buy tea. I told him this one was not worth it."
			),
			foe(
				BAI_WUCHEN,
				"Then a servant looked at me like an equal. Do you know how long it has been since anyone did?"
			),
			yu("Lonely at the top of the palanquin?"),
			foe(BAI_WUCHEN, "...Draw."),
		},
	},
} :: { Episode }

StorylineActI.specs = {
	{
		name = "The Servants' Yard",
		boss = GOU,
		minions = { "mountain_bandit" },
		intro = {},
		reply = lin("Stand behind us if you like. I get the feeling you never have."),
		scene = {
			foe(GOU, "You missed a leaf, Lame Yu. One leaf, one kowtow. Sect rules."),
			foe(GOU, "Zhao Kun wrote that rule this morning. On my advice."),
			yu("I knelt to one man in two lifetimes. He was my father, and he asked nicely."),
			lin("Stand behind us if you like. I get the feeling you never have."),
		},
		victory = yu("Keep the broom, Steward. It is the only thing in this yard with a spine."),
		defeat = "Lower. The leaf cannot see you.",
		rewards = { edicts = 2 },
	},
	{
		name = "Woodshed at Midnight",
		boss = DING,
		minions = { "mountain_bandit", "rogue_cultivator" },
		intro = {},
		reply = yu("The doorway. It only fits two of them at a time."),
		scene = {
			foe(DING, "Elder Shen's new pet. Zhao Kun says pets sleep in the woodshed. We came to tuck you in."),
			wei("Boy. A commander who cannot fight yet still chooses where the fight happens. Choose."),
			yu("The doorway. It only fits two of them at a time."),
		},
		victory = wei("That was Imperial doorway drill. Servants are not taught it. ...Sweep on. I saw nothing."),
		defeat = "Sweet dreams, pet.",
		rewards = { edicts = 2 },
	},
	{
		name = "The Spirit Well",
		boss = MA,
		minions = { "rogue_cultivator", "rogue_cultivator" },
		intro = {},
		reply = yu("This sect has a remarkable number of rules about me."),
		scene = {
			foe(MA, "The Spirit Well is for disciples with roots. You have a limp and a broom."),
			shen("He has my token, Ma."),
			foe(MA, "Then he has to pass my sword as well. Sect rules. I checked."),
			yu("This sect has a remarkable number of rules about me."),
		},
		victory = yu("The water is warm. ...Mei Lan. That was her name. Why does a name hurt?"),
		outro = {
			mei("You shared your rice with a guard's daughter, Highness. Nobody ordered you to. That is why I stayed."),
		},
		defeat = "Rules are rules.",
		rewards = { edicts = 2 },
	},
	{
		name = "The Dragon Wakes",
		boss = ZHAO_KUN,
		minions = { "poison_disciple", "poison_disciple" },
		intro = {},
		reply = yu("You rule a yard by making it afraid. I have met kings who did that. They were not kings either."),
		scene = {
			foe(ZHAO_KUN, "A servant with Qi. Cute. I own this yard, Lame Yu. The brooms, the rice, your kneecaps."),
			foe(
				ZHAO_KUN,
				"My cousin runs the Discipline Hall. My pills come from people you could not afford to look at."
			),
			yu("And I have a debt. Someone died standing in front of me. I have been repaying it badly."),
			yu("You rule a yard by making it afraid. I have met kings who did that. They were not kings either."),
		},
		victory = yu("Get up, Zhao Kun. Then pick up a broom. Royalty starts there. Ask me how I know."),
		outro = {
			lin("My sister said her prince fought like that. As if he were apologising in advance."),
			yu("...She sounds as if she was tired of him."),
			lin("She adored him. It was very annoying."),
		},
		defeat = "Kneecaps. I did warn you.",
		rewards = { edicts = 2 },
	},
	{
		name = "Ninety-Nine Steps",
		boss = HE,
		minions = { "mountain_bandit", "blood_acolyte", "rogue_cultivator" },
		intro = {},
		reply = wei("Thirty years I held gates for the Emperor. Nobody asked the gate's opinion. Climb."),
		scene = {
			foe(HE, "Ninety-nine steps, servant. Disciples climb them. You may sweep them."),
			foe(HE, "Tie Heng asked me to make certain you fail. I told him I would not need to."),
			wei("Thirty years I held gates for the Emperor. Nobody asked the gate's opinion. Climb."),
		},
		victory = yu("Outer disciple Yu. No family name. Write it down, Proctor. I will find the rest of it later."),
		defeat = "Sweep on your way down.",
		rewards = { edicts = 5, shards = { heroId = "lin_mei", amount = 10 } },
	},
	{
		name = "The Discipline Hall",
		boss = TIE_HENG,
		minions = { "blood_acolyte", "blood_acolyte" },
		intro = {},
		reply = shen("Ah. So that is where the lotus-red roof tiles came from."),
		scene = {
			foe(
				TIE_HENG,
				"Outer disciple Yu. Charged with striking a senior, rising above your station and shaming my family."
			),
			foe(TIE_HENG, "The sentence is thirty strokes. I added the last charge myself."),
			yu("You guard the rules, Enforcer. Who do the rules guard?"),
			foe(TIE_HENG, "Whoever pays for the hall's new roof."),
			shen("Ah. So that is where the lotus-red roof tiles came from."),
		},
		victory = shen("Blood Lotus silver in my Discipline Hall. Heng, you sold the law for roofing."),
		outro = {
			yu("He was loyal. Only to the wrong thing. Ambition likes to borrow loyalty's clothes."),
			wei("I knew a man at court who wore them very well."),
		},
		defeat = "Thirty. Count them aloud.",
		rewards = { edicts = 3 },
	},
	{
		name = "Lantern Terrace",
		boss = RUO,
		minions = { "shadow_assassin", "shadow_assassin" },
		intro = {},
		reply = lin("Blood Lotus steel. The same make they pulled out of my sister. I will take the left."),
		scene = {
			foe(RUO, "The Young Master does not duel brooms that learned to stand. He has me for that."),
			foe(
				BAI_WUCHEN,
				"Do not kill him, Ruo. He looked at me as though I were being received at court. I want to know why."
			),
			yu("I learned that look from a mirror, a long time ago. It did not suit me either."),
			lin("Blood Lotus steel. The same make they pulled out of my sister. I will take the left."),
		},
		victory = yu("Your shadow is down, Young Master. You are standing in the light now. Mind it."),
		outro = {
			foe(
				BAI_WUCHEN,
				"Father says loyalty is a leash and ambition is the hand that holds it. You fight as if it were backwards."
			),
			foe(BAI_WUCHEN, "Three days. The summit terrace. Bring whatever is behind those eyes."),
		},
		defeat = "The Young Master will be disappointed. He was almost curious.",
		rewards = { edicts = 3 },
	},
	{
		name = "Hall of Fallen Banners",
		boss = KUN,
		minions = { "blood_acolyte", "rogue_cultivator", "mountain_bandit" },
		intro = {},
		reply = yu("Told by whom?"),
		scene = {
			foe(KUN, "These banners belonged to better days. The Lotus pays well for old cloth and older loyalties."),
			foe(KUN, "Everything has a price, disciple. A sect. An Emperor's guard. Even a crown prince, I am told."),
			yu("Told by whom?"),
			foe(KUN, "Beat me and I may remember."),
		},
		victory = shen("Fold the banners gently. Kun sold what was never his. That is all ambition ever sells."),
		defeat = "Another banner for the pile.",
		rewards = { edicts = 3 },
	},
	{
		name = "Bell Tower Ridge",
		boss = YAN,
		minions = { "poison_disciple", "shadow_assassin", "blood_acolyte" },
		intro = {},
		reply = wei("Shields up. That one matters alive."),
		scene = {
			foe(YAN, "Deacon Kun talks too much. I was sent to tidy up. You are the mess."),
			foe(
				YAN,
				"Nothing personal. Someone in the capital pays gold for every sixteen-year-old with sealed meridians."
			),
			yu("Sixteen. Sealed. That is a very specific shopping list."),
			wei("Shields up. That one matters alive."),
		},
		victory = wei("She carried a list. Boys your age, from forty sects. Most of the names are crossed out."),
		outro = {
			mei("If they come again, Highness, do not hide behind me. Stand where I can see you, and be worth it."),
			yu("I heard you the first time, Mei Lan. I was only slow."),
		},
		defeat = "One more name crossed out.",
		rewards = { edicts = 3 },
	},
	{
		name = "Dragon and Lotus",
		boss = BAI_WUCHEN,
		minions = { "blood_acolyte", "shadow_assassin", "poison_disciple", "blood_acolyte" },
		intro = {},
		reply = yu("It only put me in debt. Royalty is paying it. Come, Young Master. Here is the first instalment."),
		scene = {
			foe(BAI_WUCHEN, "Blood Lotus Palm, ninth form. I mastered it at twelve. Father said: adequate."),
			foe(BAI_WUCHEN, "Everything I have, I took. That is what a young master is. What are you?"),
			yu("Someone a guard died for. I used to think that made me royal."),
			yu("It only put me in debt. Royalty is paying it. Come, Young Master. Here is the first instalment."),
		},
		victory = yu("Get up, Bai Wuchen. I will not make you kneel. I know exactly what it costs."),
		outro = {
			foe(BAI_WUCHEN, "Nobody spares a Bai. It is not done. ...I do not know what to do with it."),
			foe(BAI_WUCHEN, "Take this. My father's men all carry one. I was not supposed to read it."),
			peak(
				"A black lacquer order tablet. The seal is not the Lotus's. It is a dragon coiled around a regent's brush."
			),
			peak(
				'"By order of Regent Long Zhenhai: the dragon has been reborn. Find the boy. Leave no sect unsearched."'
			),
			wei("That seal. I knelt to that seal for thirty years."),
			yu("Uncle. Sixteen years, and you are still afraid of a dead boy."),
			shen("Then this mountain can no longer hide you. Good. It was getting crowded."),
		},
		defeat = "Adequate. That is what Father would say.",
		rewards = { edicts = 8, shards = { heroId = "general_wei", amount = 10 } },
	},
} :: { StageSpec }

return StorylineActI
