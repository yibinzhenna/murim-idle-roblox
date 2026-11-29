--!strict

export type Slot = {
	id: string,
	name: string,
	stat: string,
	description: string,
	baseCost: number,
	costGrowth: number,
	powerPerLevel: number,
}

export type Character = {
	id: string,
	name: string,
	title: string,
}

export type GearLevels = { [string]: { [string]: number } }

local Gear = {
	MAX_LEVEL = 30,
	MILESTONE_INTERVAL = 5,
	MILESTONE_POWER = 25,
	BASE_POWER = 100,
	-- A Refinement Scroll halves the Coin cost of a single upgrade.
	SCROLL_COST_MULTIPLIER = 0.5,
}

Gear.SlotOrder = { "Weapon", "Robe", "Talisman", "Manual" }

Gear.Slots = {
	Weapon = {
		id = "Weapon",
		name = "Weapon",
		stat = "Attack",
		description = "Folded steel tempered in spring water.",
		baseCost = 60,
		costGrowth = 1.18,
		powerPerLevel = 12,
	},
	Robe = {
		id = "Robe",
		name = "Robe",
		stat = "Defense",
		description = "Silk woven with protective sutras.",
		baseCost = 50,
		costGrowth = 1.16,
		powerPerLevel = 9,
	},
	Talisman = {
		id = "Talisman",
		name = "Talisman",
		stat = "Spirit",
		description = "Cinnabar wards that steady the meridians.",
		baseCost = 55,
		costGrowth = 1.17,
		powerPerLevel = 10,
	},
	Manual = {
		id = "Manual",
		name = "Manual",
		stat = "Technique",
		description = "Annotated forms passed down by former masters.",
		baseCost = 80,
		costGrowth = 1.2,
		powerPerLevel = 14,
	},
} :: { [string]: Slot }

Gear.Characters = {
	{ id = "disciple", name = "Wandering Disciple", title = "You" },
	{ id = "jade_maiden", name = "Lin Qingyu", title = "Jade Sword Maiden" },
	{ id = "iron_monk", name = "Brother Huang", title = "Iron Bell Monk" },
} :: { Character }

local characterById: { [string]: Character } = {}
for _, character in Gear.Characters do
	characterById[character.id] = character
end

function Gear.getCharacter(characterId: string): Character?
	return characterById[characterId]
end

function Gear.getSlot(slotId: string): Slot?
	return Gear.Slots[slotId]
end

function Gear.createDefaultLevels(): GearLevels
	local levels: GearLevels = {}
	for _, character in Gear.Characters do
		local slots: { [string]: number } = {}
		for _, slotId in Gear.SlotOrder do
			slots[slotId] = 0
		end
		levels[character.id] = slots
	end
	return levels
end

-- Coin cost to go from `currentLevel` to `currentLevel + 1`. Level 0 -> 1 is the initial forge.
function Gear.getUpgradeCost(slotId: string, currentLevel: number, useScroll: boolean): number?
	local slot = Gear.Slots[slotId]
	if slot == nil or currentLevel >= Gear.MAX_LEVEL then
		return nil
	end
	local cost = math.floor(slot.baseCost * slot.costGrowth ^ currentLevel)
	if useScroll then
		cost = math.floor(cost * Gear.SCROLL_COST_MULTIPLIER)
	end
	return math.max(cost, 1)
end

-- Linear power per level plus a flat bonus every MILESTONE_INTERVAL levels.
function Gear.getPowerBonus(slotId: string, level: number): number
	local slot = Gear.Slots[slotId]
	if slot == nil or level <= 0 then
		return 0
	end
	local milestones = math.floor(level / Gear.MILESTONE_INTERVAL)
	return level * slot.powerPerLevel + milestones * Gear.MILESTONE_POWER
end

function Gear.getCharacterPower(slotLevels: { [string]: number }): number
	local total = 0
	for _, slotId in Gear.SlotOrder do
		total += Gear.getPowerBonus(slotId, slotLevels[slotId] or 0)
	end
	return total
end

function Gear.computePowerRating(levels: GearLevels): number
	local total = Gear.BASE_POWER
	for _, character in Gear.Characters do
		local slotLevels = levels[character.id]
		if slotLevels then
			total += Gear.getCharacterPower(slotLevels)
		end
	end
	return total
end

return Gear
