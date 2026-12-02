--!strict

-- Storyline Act XIII "The Ground That Walks": stages 66-70 across five episodes, unlocked once Act XII is cleared.
--
-- The Black Tortoise is not a landlord. It never charged. It has only ever carried the city, and it has decided
-- to leave. The wells are dry and the south gate has moved (stage 66). A street slides north with its people in
-- it, and a Mount Hua guard holds a doorframe up with a spear (stage 67). Bai Wuchen ties the blindfold back
-- on, because a witness who sees the ground leave puts the city on record as unfounded, and testifies by weight
-- (stage 68). One short cell scene with the Regent, then the Tortoise's terms: it will stay if everything is put
-- back where it was and nothing ever moves again. Ah Yu lets it go, and thanks it (stage 69). The city is set
-- down and stands on what four hundred thousand people can drive into the mud in a night. In the hollow where
-- the Tortoise lay there are four summonses under one seal, in a hand Ah Yu knows (stage 70).
--
-- Mei Lan speaks as herself throughout.
--
-- Pure data registered by StorylineConfig, like StorylineActXII. StorylineService grants the first-clear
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

local StorylineActXIII = {}

StorylineActXIII.act = {
	number = 13,
	numeral = "XIII",
	title = "The Ground That Walks",
	glyph = "地行",
	firstStage = 66,
	lastStage = 70,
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
-- A Mount Hua gate guard. He holds things up.
local function song(text: string): Line
	return { speaker = "Bai Song", sprite = "bai_song", side = "ally", text = text }
end
-- Herself, with a shadow and a weight.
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
	return { speaker = "The Ground", side = "narrator", text = text }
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
local GAN = boss(
	"wellwarden_he_gan",
	"Wellwarden He Gan",
	"Keeper of the Dry Wells",
	"wellwarden_he_gan",
	"ink",
	"staff",
	"The Water Goes First",
	3500,
	98,
	32,
	108,
	"wellwarden_he_gan",
	"涸井"
)
local TUO = boss(
	"hauler_tuo_shan",
	"Hauler Tuo Shan",
	"Chief of the Northern Bearers",
	"hauler_tuo_shan",
	"ink",
	"fists",
	"What It Carried In",
	3750,
	104,
	32,
	116,
	"hauler_tuo_shan",
	"負山"
)
local MING = boss(
	"recorder_ming_shui",
	"Recorder Ming Shui",
	"Clerk of the Still Court",
	"recorder_ming_shui",
	"ink",
	"fan",
	"Let the Record Hold Still",
	3780,
	105,
	33,
	110,
	"recorder_ming_shui",
	"靜庭"
)
local TENG = boss(
	"lady_teng_the_coil",
	"Lady Teng",
	"The Coil, Voice of the Tortoise",
	"lady_teng_the_coil",
	"blood",
	"sword",
	"Nothing Moves Again",
	3700,
	102,
	34,
	108,
	"lady_teng_the_coil",
	"螣蛇"
)
-- The act boss: the Black Tortoise's pillar.
local XUAN = boss(
	"black_tortoise_pillar_xuan_ming",
	"Lord Xuan Ming",
	"Pillar of the North",
	"black_tortoise_pillar_xuan_ming",
	"ink",
	"guandao",
	"The City Is Set Down",
	4450,
	106,
	38,
	116,
	"black_tortoise_pillar_xuan_ming",
	"玄武"
)

StorylineActXIII.episodes = {
	{
		id = "bt_ep1",
		actNumber = 13,
		number = 1,
		title = "Forty Paces",
		synopsis = "The well rope goes down its whole length and comes up dry, and warm.",
		firstStage = 66,
		lastStage = 66,
		opening = {
			deep(
				"The well in the Lantern Market. The rope goes down its whole length and comes up dry. The bucket is warm."
			),
			wei(
				"Sir. I paced it myself. South gate to the Assessor's stakes. Forty yesterday. Fifty-two this morning. The gate is not damaged."
			),
			lin(
				"The plum tree in the yard is where it was. The yard is not. I walked into the wall where the door used to be."
			),
			captain(
				"My shadow is under my feet at four in the afternoon. It is not pointing at anything. It is being left behind."
			),
			bai(
				"One morning. I had my eyes for one morning, and it was a very good one. Somebody hand me that silk. I will explain as I tie."
			),
			bai(
				"If the witness of record sees the ground leave, the city is on record with nothing under it. Unfounded. Any landlord may clear it."
			),
		},
	},
	{
		id = "bt_ep2",
		actNumber = 13,
		number = 2,
		title = "The Sliding Street",
		synopsis = "A whole street is going north at the pace of a tired ox, with its washing still out.",
		firstStage = 67,
		lastStage = 67,
		opening = {
			deep(
				"Coppersmiths' Row is going north. The whole street, at the pace of a tired ox. The washing is still out. A dog is barking at it."
			),
			deep(
				"At the last house a man in Mount Hua grey has a spear braced under a door lintel. A family is climbing out beneath his arms."
			),
			song(
				"Bai Song, Mount Hua, gate guard. I had a gate. It left on Tuesday. I am doing doors until someone finds me another."
			),
			captain("A guard without a gate. I know the trade. Hold that one. I will take the next."),
			song(
				"You are the one who stood sixteen years? They tell that at Mount Hua to frighten the novices. It worked on me."
			),
			foe(
				TUO,
				"Tuo Shan, of the Northern Bearers. Mind your feet. We are only moving the luggage. What it carried in, it carries out."
			),
		},
	},
	{
		id = "bt_ep3",
		actNumber = 13,
		number = 3,
		title = "The Still Court",
		synopsis = "The north takes no testimony from eyes. Eyes are quick. It asks what a thing weighs.",
		firstStage = 68,
		lastStage = 68,
		opening = {
			deep(
				"Under the north wall there is a court nobody built. Black water to the ankle, perfectly still. The clerks stand in it like herons."
			),
			bai(
				"I am told it is very dark and very wet. I can confirm the wet. Whose hand is this? ...Elder Shen. You have cold hands. Do not let go."
			),
			shen("I have steered blind men before. They complained less."),
			foe(
				MING,
				"Ming Shui, Recorder of the Still Court. The north takes no testimony from eyes. Eyes are quick. We ask what a thing weighs."
			),
			foe(
				MING,
				"One question, witness of record. This city. Is anything under it? Answer by weight. The record will hold still for you."
			),
			bai(
				"...It asks the one question I blinded myself not to answer. I am beginning to dislike how well they all know me."
			),
		},
	},
	{
		id = "bt_ep4",
		actNumber = 13,
		number = 4,
		title = "The Terms of Staying",
		synopsis = "It will stay, if it is asked properly. It asks only that nothing ever moves again.",
		firstStage = 69,
		lastStage = 69,
		opening = {
			deep(
				"The cells have tilted. The Regent's cup has slid to the wall. He has put his papers in order of date and is sitting on them."
			),
			regent(
				"Ask it to stay, nephew. Kneel, if it likes kneeling. Everything I did, I did so that nothing would move. You see now what moves."
			),
			regent(
				"I do not say it to be forgiven. I say it because my trial is in spring, and I should like there to be a floor under it."
			),
			deep(
				"The north gate, midnight. A woman in black scales is coiled on the gate-keeper's stool. No oranges. She has brought terms."
			),
			foe(
				TENG,
				"I am Teng. I speak for the one that carries, since it does not. It will stay, Long Tianyu. It only wants to be asked properly."
			),
			foe(
				TENG,
				"Put everything back where it stood. The Regent's order. The registers. The guard at her door. Then let nothing move again. Ever."
			),
		},
	},
	{
		id = "bt_ep5",
		actNumber = 13,
		number = 5,
		label = "Finale",
		title = "Set Down",
		synopsis = "Four hundred thousand people are driving anything that will stand into the mud.",
		firstStage = 70,
		lastStage = 70,
		opening = {
			deep(
				"The last night. Four hundred thousand people are driving piles. Bed-posts. Roof beams. Oars. A weaver's loom, upright, weeping."
			),
			song(
				"Deeper. It is a gate post now. I know gate posts. That one is a temple pillar. Apologise to it and hit it again."
			),
			deep(
				"The palace does not go north. It goes down, a storey at a time, very quietly, like an old man lowering himself into a bath."
			),
			foe(
				XUAN,
				"I am Xuan Ming, Pillar of the North. Nine hundred years I stood between the shell and your floor. I have come to be relieved."
			),
			ah("Then be relieved. Tell it thank you. Nobody ever did. We drank from its back and called it ours."),
			foe(
				XUAN,
				"It heard. It does not stay for thanks. And a load is not put down, boy. It is taken up by someone, or it falls. Show me who."
			),
		},
	},
} :: { Episode }

StorylineActXIII.specs = {
	{
		name = "The Dry Wells",
		boss = GAN,
		minions = { "mountain_bandit", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"Then it never lied to us, either. Wellwarden. Stand off that well. People are thirsty, and I mean to dig."
		),
		scene = {
			foe(
				GAN,
				"He Gan, Keeper of the Dry Wells. I am not here to serve anything. There is no notice. There are no terms. The water goes first."
			),
			ah("The Dragon lent. The Bird bought. The Tiger took. What does the Tortoise want for the city?"),
			foe(
				GAN,
				"Nothing. It never charged. It is not your landlord. It was your floor. Nine hundred years, and you thought it was geography."
			),
			wei("A floor does not get up and leave."),
			foe(
				GAN,
				"This one felt three landlords walk across its back in a single year. It is tired of being stood on by people who are selling it."
			),
			captain(
				"...I stood sixteen years while other people decided things over my head. I cannot say it is wrong."
			),
			bai(
				"Tied. I am blind again and the city is still founded, on paper. Paper is all I have ever had under me. It holds better than you think."
			),
			ah(
				"Then it never lied to us, either. Wellwarden. Stand off that well. People are thirsty, and I mean to dig."
			),
		},
		victory = wei("Twelve feet down and it is mud. Mud is water that has not made up its mind. Keep digging."),
		outro = {
			foe(
				GAN,
				"Dig. It is leaving at the pace it does everything. You have days. Then there is a hole the size of a city, and you over it."
			),
			lin("What happens to a city with nothing under it?"),
			foe(
				GAN,
				"What stands still goes with the shell. Walls. Halls. Granaries. Whatever moves is left behind. That is not a judgement. It is how carrying works."
			),
			captain(
				"Ah Yu. I tripped on the gate step. I have not tripped in sixteen years. I weigh something. It is very inconvenient."
			),
			ah("Are you hurt?"),
			captain("My knee. And my pride. I had forgotten you could bruise the second one too."),
		},
		defeat = "No notice. No terms. The water goes first.",
		rewards = { edicts = 3, coins = 314000, gems = 10240 },
		spiritIron = true,
	},
	{
		name = "Coppersmiths' Row",
		boss = TUO,
		minions = { "shadow_assassin", "mountain_bandit", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah("Then nobody stands still. Everyone out, and carry what you love. Bearer. Put my street down."),
		scene = {
			foe(
				TUO,
				"We take what holds still. The street holds still. The people in it may step off. Most do not. They hold the doorposts."
			),
			song(
				"Because it is their door. A man told me he was born behind this one. I said so was the door, and it is leaving anyway."
			),
			lin(
				"There is an old woman in the fourth house who will not come out. She says the house has never let her down."
			),
			foe(TUO, "Then she is luggage. I do not say it unkindly. I have carried emperors who were luggage."),
			captain(
				"I will fetch her. I know how to talk to people who will not leave a door. I will tell her what it got me."
			),
			deep(
				"Mei Lan goes into the fourth house. She is in there a long time. She comes out with the old woman on her back, and a kettle."
			),
			ah("Then nobody stands still. Everyone out, and carry what you love. Bearer. Put my street down."),
		},
		victory = song(
			"The lintel held. The house went. I am keeping the lintel. A guard should have something to stand under."
		),
		outro = {
			deep(
				"Coppersmiths' Row is gone north into the dark, empty, with its washing. Its people stand in a field of mud holding kettles."
			),
			song("If you have a gate, I should like to stay. If you have no gate, I should like to stay until you do."),
			captain(
				"She asked me what I told her. I said: the door does not remember you stood there. Only the people you stood for."
			),
			foe(
				TUO,
				"The row is one street. The palace is next. Then the wall. But the north is a court before it is a road. You will be heard first."
			),
			bai(
				"Heard. By whom? ...Do not tell me. A witness. They want the one man in the city who can make a hole official."
			),
			foe(
				TUO,
				"The Still Court sits under the north wall. It asks one thing. Bring the blind one. He need not look. He need only weigh."
			),
		},
		defeat = "Luggage. It is not said unkindly.",
		rewards = { edicts = 3, coins = 338000, gems = 10790, shards = { heroId = "bai_song", amount = 15 } },
		spiritIron = true,
	},
	{
		name = "The Still Court",
		boss = MING,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "rogue_cultivator" },
		intro = {},
		reply = ah(
			"You asked for weight and he gave it. Enter it as he said it, Recorder. Or we will hold the brush for you."
		),
		scene = {
			foe(
				MING,
				"Hold out your hands, witness. In the left, the city. In the right, what is under it. Tell the court which is heavier."
			),
			deep(
				"Something is set in each of Bai Wuchen's hands. The left sinks to his knee. The right holds nothing at all. His arm shakes."
			),
			bai("...There is nothing in my right hand. I cannot lie. Ah Yu, I cannot lie, and there is nothing in it."),
			foe(
				MING,
				"Then say so, and it is entered. Unfounded. The north clears unfounded ground. It is not cruelty. It is housekeeping."
			),
			bai(
				"Wait. I am a Bai. We never weighed a thing without asking who was holding it. Elder. Are you still holding my sleeve?"
			),
			shen("I have not let go. You asked me not to. It was the only sensible thing you have said this year."),
			bai(
				"Then enter this. Under the city: nothing. Under the witness: an old man's hand. I did not fall. Weigh that. It is on the record."
			),
			ah(
				"You asked for weight and he gave it. Enter it as he said it, Recorder. Or we will hold the brush for you."
			),
		},
		victory = bai(
			"Somebody tell me I was magnificent. Then somebody tell me where the edge of this water is. In that order."
		),
		outro = {
			foe(
				MING,
				"'Held up by hands.' It is entered. I have kept this record nine hundred years and it has never had a line like it."
			),
			bai(
				"I should like it noted that I was frightened. I should also like it struck out. Leave it in. I have stopped tidying myself."
			),
			lin("You could take the silk off in here. It is too dark to see the ground leave."),
			bai(
				"I will take it off when there is something under us that I am not ashamed to look at. Not before. Lead on."
			),
			foe(
				MING,
				"The record does not stop it going. It only says what you were when it went. But it can be asked to stay. The Coil has the terms."
			),
			captain(
				"Ah Yu. When I stand in this water I can feel which way it is walking. Through my heels. It is very sad, and very sure."
			),
		},
		defeat = "Entered: unfounded. The north clears the ground.",
		rewards = { edicts = 3, coins = 364000, gems = 11390 },
		spiritIron = true,
	},
	{
		name = "The North Gate",
		boss = TENG,
		minions = { "rogue_cultivator", "shadow_assassin", "mountain_bandit", "shadow_assassin" },
		intro = {},
		reply = ah(
			"No. Let it go. Tell it thank you, and let it go. Take that back to it, Coil, or get out of our way."
		),
		scene = {
			foe(
				TENG,
				"It is not a hard price. Your walls stand. Your wells fill. No one drowns in a hole. You have only to stop. All of you."
			),
			wei(
				"Four hundred thousand people keep their houses. Sir. I have buried enough soldiers to say it: that is not nothing."
			),
			ah("...No. It is not nothing. Mei Lan. You would go back to the door."),
			captain("I would. And I would do it, if you asked. That is why you must hear this before you ask."),
			captain(
				"I held still for sixteen years. I know exactly what it carries. Nothing. It keeps a thing where it is, and that is all it keeps."
			),
			captain(
				"I have a bruise, a grey hair, and a kettle an old woman gave me. I should like to see what I get next. But it is your city."
			),
			foe(
				TENG,
				"The Regent says kneel. The General counts houses. The guard has a kettle. Choose, boy. It has waited nine hundred years. It can wait a breath."
			),
			ah("No. Let it go. Tell it thank you, and let it go. Take that back to it, Coil, or get out of our way."),
		},
		victory = captain("I did not go back to the door. I keep saying it to myself. I did not go back to the door."),
		outro = {
			foe(
				TENG,
				"Then it goes tonight, and the palace with it, and the wall, and every hall that has a name. You have thrown away a floor."
			),
			ah(
				"We never had one. We had a back, and we stood on it without asking. Wei. Every beam in the city. Bai Song. Show them how."
			),
			song(
				"Piles. Deep as a man, close as teeth. I have never founded a city. I have held up a door. It is the same, with more doors."
			),
			wei("Sir. If it does not hold, that is four hundred thousand on your word."),
			ah("I know. I have counted them too. I am going to be sick, and then I am going to carry a beam."),
			deep("Under the city something very large breathes out, once, and begins to turn north."),
		},
		defeat = "Then nothing moves again. Put her back at the door.",
		rewards = { edicts = 4, coins = 392000, gems = 12070 },
		spiritIron = true,
	},
	{
		name = "The Hall Without a Floor",
		boss = XUAN,
		minions = { "shadow_assassin", "rogue_cultivator", "shadow_assassin", "mountain_bandit" },
		intro = {},
		reply = ah("All of us. Badly. With bed-posts. Put it down on us, Xuan Ming, and see."),
		scene = {
			foe(
				XUAN,
				"I have held this floor since before your house had a name. Do you know what it weighs? Not the stone. The staying."
			),
			lin("He is not angry. I thought he would be angry."),
			foe(
				XUAN,
				"I am tired, girl. That is older than angry. I will set it on you as I received it. All at once. If you break, it was never yours."
			),
			bai(
				"Is he very large? ...Nobody answers. He is very large. Elder, your hand. General, the other. I am going to stand in a row."
			),
			captain(
				"Feet apart. Knees soft. It comes up through the heels. Do not fight it, carry it. I can feel it. I will call the turn."
			),
			deep(
				"They stand in a line across the hall. Behind them, in the dark, four hundred thousand people put their hands on a beam."
			),
			foe(XUAN, "The first form is the Pillar. The second is the weight itself. Who takes it up?"),
			ah("All of us. Badly. With bed-posts. Put it down on us, Xuan Ming, and see."),
		},
		victory = song(
			"It is standing. It is crooked, and it is standing. I have never been so proud of something so ugly."
		),
		outro = {
			deep(
				"The city drops the height of a man, all at once, and stops. Every roof tile in the capital jumps and lands. Then, silence."
			),
			foe(
				XUAN,
				"...Held up by hands. The record said so. I did not believe a record. I am relieved. I had forgotten the word had two meanings."
			),
			bai(
				"It stopped. I felt it stop. Off it comes. ...Oh. Mud, beams, and a great many people with blisters. Yes. I can look at that."
			),
			captain(
				"My shadow is where the lamp puts it. Only that. Ah Yu, I am so tired. Actually tired. Is it always like this? It is wonderful."
			),
			deep(
				"Where the palace stood there is a hollow the shape of a shell. At the bottom, a seat of yellow clay facing no direction at all."
			),
			foe(
				XUAN,
				"We did not come for your city. Not one of us. East, south, west, north. We were called. Go down and read the summons."
			),
			deep(
				"Four strips of silk lie on the yellow seat, under one seal. The same words on each: 'The house of Long is vacant. Come and bid.'"
			),
			ah(
				"...This is my hand. Not Ah Yu's. The hand I had before. I wrote these. The night of the feast. Before the wine."
			),
			captain("You gave me four letters that night. You said they were to your tutors. I posted them myself."),
		},
		defeat = "Set down. It was never yours.",
		rewards = { edicts = 8, coins = 474000, gems = 15910 },
		spiritIron = true,
	},
} :: { StageSpec }

assert(
	#StorylineActXIII.specs == StorylineActXIII.act.lastStage - StorylineActXIII.act.firstStage + 1,
	"StorylineActXIII: stage specs must cover the act's stage range"
)

return StorylineActXIII
