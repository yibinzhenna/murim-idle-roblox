--!strict

export type Episode = {
	id: string,
	actNumber: number,
	episodeNumber: number,
	title: string,
	synopsis: string,
	recommendedPower: number,
	firstClearCoins: number,
	firstClearGems: number,
	repeatCoins: number,
	vignette: { string },
}

export type Act = {
	id: string,
	actNumber: number,
	title: string,
	actClearGems: number,
	episodes: { Episode },
}

local StoryActs = {}

StoryActs.Acts = {
	{
		id = "act1",
		actNumber = 1,
		title = "Siege of Jade Valley",
		actClearGems = 150,
		episodes = {
			{
				id = "act1_ep1",
				actNumber = 1,
				episodeNumber = 1,
				title = "Smoke Over the Terraces",
				synopsis = "Blood Crow raiders torch the valley's outer tea terraces.",
				recommendedPower = 100,
				firstClearCoins = 300,
				firstClearGems = 40,
				repeatCoins = 60,
				vignette = {
					"Ash drifts over the tea rows like black snow.",
					"A wounded courier presses a jade token into your palm: 'The sect gate must not fall.'",
				},
			},
			{
				id = "act1_ep2",
				actNumber = 1,
				episodeNumber = 2,
				title = "The Broken Rope Bridge",
				synopsis = "Hold the gorge crossing while refugees flee to the inner sect.",
				recommendedPower = 160,
				firstClearCoins = 420,
				firstClearGems = 45,
				repeatCoins = 80,
				vignette = {
					"The bridge sways above a river swollen with spring melt.",
					"Twelve raiders advance in step. You plant your feet and draw.",
					"Behind you, a child's sandal slips into the gorge and is gone.",
				},
			},
			{
				id = "act1_ep3",
				actNumber = 1,
				episodeNumber = 3,
				title = "Lanterns at the Sect Gate",
				synopsis = "Elder Mo's disciples light the warding lanterns as the siege begins.",
				recommendedPower = 240,
				firstClearCoins = 560,
				firstClearGems = 50,
				repeatCoins = 110,
				vignette = {
					"Paper lanterns flare jade-green along the wall, one by one.",
					"Elder Mo does not look up from his brush: 'Ink dries. Courage must not.'",
				},
			},
			{
				id = "act1_ep4",
				actNumber = 1,
				episodeNumber = 4,
				title = "Traitor in the Archive",
				synopsis = "Someone opened the scripture vault to the enemy. Find them before dawn.",
				recommendedPower = 340,
				firstClearCoins = 720,
				firstClearGems = 55,
				repeatCoins = 140,
				vignette = {
					"Scroll cases lie open, their silk ties cut clean.",
					"A familiar voice speaks from the shadows of the stacks: 'Brother, the Crow pays in gold.'",
					"Your senior brother's sword is already drawn.",
				},
			},
			{
				id = "act1_ep5",
				actNumber = 1,
				episodeNumber = 5,
				title = "The Crow Lord's Descent",
				synopsis = "The Blood Crow Lord himself lands upon the main hall's roof.",
				recommendedPower = 460,
				firstClearCoins = 1000,
				firstClearGems = 80,
				repeatCoins = 180,
				vignette = {
					"Black feathers fall where his qi touches the tiles.",
					"'Jade Valley was a pretty cage,' he says. 'I came to open it.'",
				},
			},
		},
	},
	{
		id = "act2",
		actNumber = 2,
		title = "Ashen Lotus Road",
		actClearGems = 250,
		episodes = {
			{
				id = "act2_ep1",
				actNumber = 2,
				episodeNumber = 1,
				title = "Pilgrims of Grey Ash",
				synopsis = "The valley survives, but its elders are taken west along the Ashen Lotus Road.",
				recommendedPower = 600,
				firstClearCoins = 1300,
				firstClearGems = 60,
				repeatCoins = 220,
				vignette = {
					"The road is paved with crushed lotus stone, grey as old bone.",
					"Pilgrims walk it barefoot and never speak of what waits at its end.",
				},
			},
			{
				id = "act2_ep2",
				actNumber = 2,
				episodeNumber = 2,
				title = "The Ferryman's Toll",
				synopsis = "A blind ferryman will carry you across the Mourning River for a price.",
				recommendedPower = 780,
				firstClearCoins = 1600,
				firstClearGems = 65,
				repeatCoins = 260,
				vignette = {
					"'Coin for the living, a memory for the dead,' the ferryman rasps.",
					"Midstream, the water begins to whisper your master's name.",
				},
			},
			{
				id = "act2_ep3",
				actNumber = 2,
				episodeNumber = 3,
				title = "Night Market of Masks",
				synopsis = "Track the Crow's paymaster through a market where no one shows their face.",
				recommendedPower = 1000,
				firstClearCoins = 2000,
				firstClearGems = 70,
				repeatCoins = 310,
				vignette = {
					"A thousand painted masks turn to watch as you pass.",
					"One mask is your own face, smiling.",
					"The merchant behind it whispers: 'Everything is for sale tonight.'",
				},
			},
			{
				id = "act2_ep4",
				actNumber = 2,
				episodeNumber = 4,
				title = "Siege Engines at Red Pass",
				synopsis = "Burn the imperial siege towers the Crow has stolen before they reach the capital.",
				recommendedPower = 1250,
				firstClearCoins = 2500,
				firstClearGems = 75,
				repeatCoins = 370,
				vignette = {
					"Oxen strain beneath towers taller than any pagoda.",
					"You count the torches below, then the arrows in your quiver. Not enough.",
				},
			},
			{
				id = "act2_ep5",
				actNumber = 2,
				episodeNumber = 5,
				title = "Temple of the Ashen Lotus",
				synopsis = "At the road's end, the captive elders kneel before a lotus of black flame.",
				recommendedPower = 1550,
				firstClearCoins = 3200,
				firstClearGems = 100,
				repeatCoins = 440,
				vignette = {
					"The black lotus opens one petal for each elder's breath.",
					"Elder Mo meets your eyes and gives the smallest shake of his head.",
					"You step forward anyway.",
				},
			},
		},
	},
} :: { Act }

local orderedEpisodes: { Episode } = {}
local episodeById: { [string]: Episode } = {}
local episodeIndexById: { [string]: number } = {}
local actByNumber: { [number]: Act } = {}

for _, act in StoryActs.Acts do
	actByNumber[act.actNumber] = act
	for _, episode in act.episodes do
		table.insert(orderedEpisodes, episode)
		episodeById[episode.id] = episode
		episodeIndexById[episode.id] = #orderedEpisodes
	end
end

StoryActs.OrderedEpisodes = orderedEpisodes

function StoryActs.getEpisode(episodeId: string): Episode?
	return episodeById[episodeId]
end

function StoryActs.getAct(actNumber: number): Act?
	return actByNumber[actNumber]
end

-- An episode is unlocked when it is the first episode or its predecessor in story order is cleared.
function StoryActs.isUnlocked(clearedEpisodes: { [string]: number }, episodeId: string): boolean
	local index = episodeIndexById[episodeId]
	if index == nil then
		return false
	end
	if index == 1 then
		return true
	end
	local previous = orderedEpisodes[index - 1]
	return (clearedEpisodes[previous.id] or 0) > 0
end

function StoryActs.isActCleared(clearedEpisodes: { [string]: number }, actNumber: number): boolean
	local act = actByNumber[actNumber]
	if act == nil then
		return false
	end
	for _, episode in act.episodes do
		if (clearedEpisodes[episode.id] or 0) == 0 then
			return false
		end
	end
	return true
end

return StoryActs
