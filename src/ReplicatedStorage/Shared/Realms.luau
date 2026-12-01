--!strict

export type Realm = {
	id: string,
	name: string,
	qiRequired: number,
	passiveQiPerSec: number,
	meditateQiBonus: number,
	-- Display only (Heavenly Tribulation Ladder): classical name and a one-line flavour caption.
	hanzi: string,
	flavor: string,
}

local Realms: { Realm } = {
	{
		id = "qi_condensation_1",
		name = "Qi Condensation I",
		qiRequired = 0,
		passiveQiPerSec = 1,
		meditateQiBonus = 2,
		hanzi = "煉氣一層",
		flavor = "First breath of Qi stirs in the dantian.",
	},
	{
		id = "qi_condensation_2",
		name = "Qi Condensation II",
		qiRequired = 100,
		passiveQiPerSec = 2,
		meditateQiBonus = 3,
		hanzi = "煉氣二層",
		flavor = "Qi flows through the twelve meridians.",
	},
	{
		id = "qi_condensation_3",
		name = "Qi Condensation III",
		qiRequired = 300,
		passiveQiPerSec = 4,
		meditateQiBonus = 5,
		hanzi = "煉氣三層",
		flavor = "The breath gathers like a mountain spring.",
	},
	{
		id = "foundation_establishment",
		name = "Foundation Establishment",
		qiRequired = 750,
		passiveQiPerSec = 8,
		meditateQiBonus = 10,
		hanzi = "築基",
		flavor = "A foundation of jade is laid within.",
	},
	{
		id = "core_formation",
		name = "Core Formation",
		qiRequired = 2000,
		passiveQiPerSec = 15,
		meditateQiBonus = 20,
		hanzi = "結丹",
		flavor = "Qi condenses into a golden core.",
	},
	{
		id = "nascent_soul",
		name = "Nascent Soul",
		qiRequired = 5000,
		passiveQiPerSec = 30,
		meditateQiBonus = 40,
		hanzi = "元嬰",
		flavor = "The soul awakens and walks the clouds.",
	},
	{
		id = "heavenly_tribulation",
		name = "Heavenly Tribulation",
		qiRequired = 15000,
		passiveQiPerSec = 60,
		meditateQiBonus = 80,
		hanzi = "渡劫",
		flavor = "Stand beneath the lightning of Heaven.",
	},
}

return Realms
