--!strict

export type Realm = {
	id: string,
	name: string,
	qiRequired: number,
	passiveQiPerSec: number,
	meditateQiBonus: number,
}

local Realms: { Realm } = {
	{
		id = "qi_condensation_1",
		name = "Qi Condensation I",
		qiRequired = 0,
		passiveQiPerSec = 1,
		meditateQiBonus = 2,
	},
	{
		id = "qi_condensation_2",
		name = "Qi Condensation II",
		qiRequired = 100,
		passiveQiPerSec = 2,
		meditateQiBonus = 3,
	},
	{
		id = "qi_condensation_3",
		name = "Qi Condensation III",
		qiRequired = 300,
		passiveQiPerSec = 4,
		meditateQiBonus = 5,
	},
	{
		id = "foundation_establishment",
		name = "Foundation Establishment",
		qiRequired = 750,
		passiveQiPerSec = 8,
		meditateQiBonus = 10,
	},
	{
		id = "core_formation",
		name = "Core Formation",
		qiRequired = 2000,
		passiveQiPerSec = 15,
		meditateQiBonus = 20,
	},
	{
		id = "nascent_soul",
		name = "Nascent Soul",
		qiRequired = 5000,
		passiveQiPerSec = 30,
		meditateQiBonus = 40,
	},
	{
		id = "heavenly_tribulation",
		name = "Heavenly Tribulation",
		qiRequired = 15000,
		passiveQiPerSec = 60,
		meditateQiBonus = 80,
	},
}

return Realms
