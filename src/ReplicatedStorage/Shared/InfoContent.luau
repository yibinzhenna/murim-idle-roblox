--!strict
--[[
	InfoContent: the words behind every info seal (see Shared/InfoTip), keyed by section id.

	Each entry is one line of "what it is", two to four short "how it works" bullets and one tip, written for
	a twelve-year-old. Every number is read from the system's own config module when this module loads, so the
	copy can never drift from the tuning. An entry whose config changed shape is skipped with a warning
	instead of breaking the panels that show its seal; tools/verify/infotip.luau fails CI when that happens.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArchiveConfig = require(script.Parent.ArchiveConfig)
local BondConfig = require(ReplicatedStorage.BondConfig)
local BountyConfig = require(ReplicatedStorage.BountyConfig)
local CharacterArt = require(script.Parent.CharacterArt)
local Economy = require(script.Parent.Economy)
local Gear = require(script.Parent.Gear)
local HerbConfig = require(script.Parent.HerbConfig)
local HeroRoster = require(ReplicatedStorage.HeroRoster)
local OfflineGainsConfig = require(script.Parent.OfflineGainsConfig)
local PillConfig = require(script.Parent.PillConfig)
local Realms = require(script.Parent.Realms)
local RebirthConfig = require(ReplicatedStorage.RebirthConfig)
local SectConfig = require(script.Parent.SectConfig)
local StorylineConfig = require(script.Parent.StorylineConfig)
local SummoningConfig = require(script.Parent.SummoningConfig)
local Summons = require(script.Parent.Summons)

export type Entry = {
	title: string,
	what: string,
	how: { string },
	tip: string,
}

local InfoContent = {}

InfoContent.MIN_BULLETS = 2
InfoContent.MAX_BULLETS = 4
-- The HUD dock plaques (MurimFrame.DOCK_SLOTS); each carries the seal of the same id.
InfoContent.DOCK_IDS = { "Bounty", "Rebirth", "Deeds", "Codex", "Ladder", "Gear", "Shop", "Alchemy", "Sect" }

InfoContent.Entries = {} :: { [string]: Entry }

-- Formatting --------------------------------------------------------------------------------------------

-- 0.25 -> "0.25", 2 -> "2", 2200 -> "2,200".
local function num(value: number): string
	if value % 1 ~= 0 then
		return (string.gsub(string.format("%.2f", value), "%.?0+$", ""))
	end
	return ArchiveConfig.formatNumber(value)
end

-- 0.12 -> "12%".
local function percent(share: number): string
	return num(math.floor(share * 1000 + 0.5) / 10) .. "%"
end

local function minutes(seconds: number): string
	return num(math.floor(seconds / 60 + 0.5)) .. " minutes"
end

local function hours(seconds: number): string
	return num(math.floor(seconds / 360 + 0.5) / 10) .. " hours"
end

local function capital(text: string): string
	return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2)
end

-- "a, b and c".
local function listing(parts: { string }): string
	if #parts <= 1 then
		return parts[1] or ""
	end
	return table.concat(parts, ", ", 1, #parts - 1) .. " and " .. parts[#parts]
end

-- Collapses the wide "  ·  " separators some config formatters use.
local function tidy(text: string): string
	return (string.gsub(text, "%s+", " "))
end

local SECT_RARITIES = { "common", "rare", "epic", "legendary", "heavenly" }

-- "Common 60, Rare 100, ..." for a SectConfig per-rarity table.
local function byRarity(values: { [string]: number }): string
	local parts = {}
	for _, rarity in SECT_RARITIES do
		local value = values[rarity]
		if value then
			table.insert(parts, `{capital(rarity)} {num(value)}`)
		end
	end
	return table.concat(parts, ", ")
end

-- "+12% ATK, +8% SPD" in the game's stat order.
local function bonusText(bonus: { [string]: number }): string
	local parts = {}
	for _, stat in HeroRoster.STAT_ORDER do
		local share = bonus[stat]
		if share then
			table.insert(parts, `+{percent(share)} {stat}`)
		end
	end
	return table.concat(parts, ", ")
end

local OFFLINE_SPEED = percent(OfflineGainsConfig.EFFICIENCY)
local OFFLINE_CAP = hours(OfflineGainsConfig.MAX_SECONDS)

local function define(id: string, build: () -> Entry)
	local ok, result = pcall(build)
	if ok then
		InfoContent.Entries[id] = result
	else
		warn(`[InfoContent] {id} could not be written: {result}`)
	end
end

-- HUD dock ----------------------------------------------------------------------------------------------

define("Sect", function(): Entry
	local slots = SectConfig.SLOTS_BY_REALM
	return {
		title = "Sect",
		what = "Your own sect hall. Companions you own sit here as disciples and gather Qi for you.",
		how = {
			`Each disciple adds Qi every second: {byRarity(SectConfig.QI_PER_SECOND_BY_RARITY)}.`,
			`You begin with {num(slots[1])} seat and earn up to {num(slots[#slots])} as your realm rises.`,
			`Disciples keep gathering while you are away, at {OFFLINE_SPEED} speed for up to {OFFLINE_CAP}.`,
		},
		tip = "Give your seats to your rarest companions first.",
	}
end)

define("Alchemy", function(): Entry
	local weakest, strongest = math.huge, 0
	for _, pill in PillConfig.List do
		if pill.multiplier then
			weakest = math.min(weakest, pill.multiplier)
			strongest = math.max(strongest, pill.multiplier)
		end
	end
	return {
		title = "Alchemy",
		what = "A quiet pavilion where spirit herbs grow by themselves and a furnace turns them into pills.",
		how = {
			`The garden grows {num(#HerbConfig.List)} kinds of herb with no work from you.`,
			`The furnace knows {num(#PillConfig.List)} recipes. Each one costs herbs and Coins.`,
			`Most pills make your Qi flow faster for a while, from x{num(weakest)} up to x{num(strongest)}.`,
		},
		tip = "Only your strongest active pill counts, so take one kind at a time.",
	}
end)

define("Bounty", function(): Entry
	local first = BountyConfig.Bounties[1]
	local chests = {}
	for _, chest in BountyConfig.Chests do
		table.insert(chests, num(chest.required))
	end
	return {
		title = "Daily Bounties",
		what = "A notice board of small daily jobs that pay Coins, Gems and Spirit Iron.",
		how = {
			`{num(#BountyConfig.Bounties)} bounties are posted each day, such as "{first.title}" for {BountyConfig.formatReward(
				first.reward
			)}.`,
			"Finish a bounty, then press Claim to take its reward.",
			`Claiming {listing(chests)} bounties opens the bonus chests.`,
			"The board is wiped clean at midnight UTC.",
		},
		tip = "Claim before the reset. Unclaimed rewards do not carry over.",
	}
end)

define("Rebirth", function(): Entry
	return {
		title = "Sect Rebirth",
		what = "Walk the road again, wiser. You give up this run's progress for Dao Seals that last forever.",
		how = {
			`It opens once you clear Stage {num(RebirthConfig.REQUIRED_STAGE)}.`,
			`You lose: stage progress, squad level and XP, uncollected idle spoils, and any Coins above {num(
				Economy.STARTING_COINS
			)}.`,
			"You keep: your heroes, your gear and your Gems.",
			`Every Dao Seal you gain is a {RebirthConfig.formatBonus(1)} boost that never fades.`,
		},
		tip = "Collect your idle spoils before you rebirth, or they are lost.",
	}
end)

define("Deeds", function(): Entry
	local first: { [string]: ArchiveConfig.Milestone } = {}
	local last: { [string]: ArchiveConfig.Milestone } = {}
	local counts: { [string]: number } = {}
	for _, milestone in ArchiveConfig.Milestones do
		first[milestone.kind] = first[milestone.kind] or milestone
		last[milestone.kind] = milestone
		counts[milestone.kind] = (counts[milestone.kind] or 0) + 1
	end
	return {
		title = "Archive of Deeds",
		what = "A record of your great feats. Each deed pays its reward once.",
		how = {
			`{num(counts.stage)} Stage Records, from "{ArchiveConfig.describe(first.stage)}" to "{ArchiveConfig.describe(
				last.stage
			)}".`,
			`{num(counts.heroLevel)} Hero Cultivation deeds, from "{ArchiveConfig.describe(first.heroLevel)}" to "{ArchiveConfig.describe(
				last.heroLevel
			)}".`,
			`Bigger deeds pay more. The first Stage Record pays {tidy(ArchiveConfig.formatReward(first.stage.reward))}.`,
			"Your best stage is remembered through Rebirth, so a deed never locks again.",
		},
		tip = "A gold dot on the Deeds button means a reward is waiting.",
	}
end)

define("Codex", function(): Entry
	return {
		title = "Murim Codex",
		what = "A picture scroll of the legends of the Jianghu.",
		how = {
			`It holds {num(#CharacterArt.Profiles)} portraits, each with a name, sect, weapon and short tale.`,
			"Pick a portrait, then press Ink Ripple, Jade Mist or Seal Reveal to see its brushwork move.",
			"Looking is free. Nothing in the Codex costs Coins or Gems.",
		},
		tip = "Met a new face in the story? Look them up here.",
	}
end)

define("Gear", function(): Entry
	local names = {}
	for _, slotId in Gear.SlotOrder do
		table.insert(names, Gear.Slots[slotId].name)
	end
	return {
		title = "Gear",
		what = "The sect armory, where Coins temper your fighters' equipment.",
		how = {
			`{num(#Gear.Characters)} fighters each carry {num(#names)} pieces: {listing(names)}.`,
			`Every upgrade adds Power, and a piece can reach level {num(Gear.MAX_LEVEL)}.`,
			`Every {num(Gear.MILESTONE_INTERVAL)} levels a piece gives {num(Gear.MILESTONE_POWER)} bonus Power.`,
			`A Refinement Scroll cuts the Coin price of one upgrade by {percent(1 - Gear.SCROLL_COST_MULTIPLIER)}.`,
		},
		tip = "Each level costs more than the last, so spread your Coins across pieces.",
	}
end)

define("Shop", function(): Entry
	local how = {}
	for _, category in Economy.CategoryOrder do
		for _, item in Economy.ShopItems do
			if item.category == category then
				table.insert(how, `{item.name}: {Economy.describeGrant(item.grant)} for {num(item.gemCost)} Gems.`)
				break
			end
		end
	end
	return {
		title = "Shop",
		what = "The Pavilion of Treasures, where Gems buy Coins, Spirit Stones and Refinement Scrolls.",
		how = how,
		tip = "Gems come from bounties, deeds and story stages. Spend them where you are stuck.",
	}
end)

define("Ladder", function(): Entry
	local first, last = Realms[1], Realms[#Realms]
	return {
		title = "Tribulation Ladder",
		what = "The road of cultivation: every realm you have passed, and the ones still above you.",
		how = {
			`{num(#Realms)} realms, from {first.name} up to {last.name}, which asks for {num(last.qiRequired)} Qi.`,
			"The bar on the next rung shows your Qi so far. The time beside it is a guess from how fast your Qi flows right now.",
			"When the bar is full, press Break Through. The server checks your Qi, so it only works once you truly have enough.",
			`A breakthrough keeps your Qi, pays {num(Summons.BREAKTHROUGH_REWARD)} Spirit Stones and quickens your own Qi, from {num(
				first.passiveQiPerSec
			)} a second at the bottom to {num(last.passiveQiPerSec)} at the top.`,
		},
		tip = "Pills and disciples fill the bar faster.",
	}
end)

-- Inside panels -----------------------------------------------------------------------------------------

define("SectHall", function(): Entry
	local slots = SectConfig.SLOTS_BY_REALM
	local seats = {}
	for index = 2, #slots do
		if slots[index] > slots[index - 1] then
			table.insert(seats, `{num(slots[index])} at {Realms[index].name}`)
		end
	end
	local topLevel = 1 + (SectConfig.MAX_LEVEL - 1) * SectConfig.LEVEL_QI_GROWTH
	return {
		title = "Sect Hall",
		what = "Where you seat, train and dismiss your disciples.",
		how = {
			`More seats open as your realm rises: {listing(seats)}.`,
			`Training costs Coins and stops at level {num(SectConfig.MAX_LEVEL)}, where a disciple gathers {num(
				topLevel
			)} times their starting Qi.`,
			`A level costs the disciple's current level times a price by rarity: {byRarity(
				SectConfig.LEVEL_COST_BY_RARITY
			)} Coins.`,
			"A dismissed disciple starts again from level 1.",
		},
		tip = "Choose well before you train. Dismissing a disciple throws the training away.",
	}
end)

define("SpiritGarden", function(): Entry
	local rates = {}
	for _, herb in HerbConfig.List do
		table.insert(rates, `{herb.name} {num(herb.perHour)}`)
	end
	local growth = HerbConfig.GATHER_MULTIPLIER_BY_REALM
	return {
		title = "Spirit Garden",
		what = "Herb beds that fill up by themselves as time passes.",
		how = {
			`Herbs grown each hour: {table.concat(rates, ", ")}.`,
			`Rarer herbs wake at higher realms, and a higher realm grows everything faster, up to x{num(
				growth[#growth]
			)}.`,
			`A bed holds {num(HerbConfig.MAX_STORED)} herbs, then stops growing.`,
			`While you are away herbs grow at {percent(HerbConfig.OFFLINE_EFFICIENCY)} speed, for up to {hours(
				HerbConfig.OFFLINE_MAX_SECONDS
			)}.`,
		},
		tip = "Use your herbs before a bed fills. A full bed grows nothing.",
	}
end)

define("PillFurnace", function(): Entry
	local function recipe(pill: PillConfig.Pill): string
		local parts = {}
		for _, herb in HerbConfig.List do
			local amount = pill.herbs[herb.id]
			if amount then
				table.insert(parts, `{num(amount)} {herb.name}`)
			end
		end
		table.insert(parts, `{num(pill.coins)} Coins`)
		return listing(parts)
	end
	local cheapest: PillConfig.Pill? = nil
	local strongest: PillConfig.Pill? = nil
	local instant: PillConfig.Pill? = nil
	for _, pill in PillConfig.List do
		if pill.multiplier and pill.durationSeconds then
			cheapest = cheapest or pill
			if not strongest or pill.multiplier > (strongest.multiplier or 0) then
				strongest = pill
			end
		elseif pill.qiGrantSeconds then
			instant = instant or pill
		end
	end
	assert(cheapest and strongest and instant, "PillConfig has no buff pill or no Qi pill")
	return {
		title = "Pill Furnace",
		what = "The furnace cooks herbs and Coins into pills you can swallow whenever you like.",
		how = {
			`{cheapest.name} ({recipe(cheapest)}) gives x{num(cheapest.multiplier or 1)} Qi for {minutes(
				cheapest.durationSeconds or 0
			)}.`,
			`The strongest, {strongest.name}, gives x{num(strongest.multiplier or 1)} Qi for {minutes(
				strongest.durationSeconds or 0
			)}.`,
			`{instant.name} is different: it gives Qi at once, as much as your realm makes in {minutes(
				instant.qiGrantSeconds or 0
			)}.`,
			`Another dose of the same pill adds time, up to {minutes(PillConfig.MAX_BUFF_SECONDS)}. You can carry {num(
				PillConfig.MAX_HELD
			)} of each pill.`,
		},
		tip = "Different pills do not add together. Only the strongest one counts.",
	}
end)

define("Bonds", function(): Entry
	local steps: { [string]: { string } } = { Faction = {}, Trait = {} }
	for _, bond in BondConfig.Bonds do
		for _, tier in bond.tiers do
			local count = num(tier.count)
			if not table.find(steps[bond.kind], count) then
				table.insert(steps[bond.kind], count)
			end
		end
	end
	local example = BondConfig.Bonds[1]
	local low, high = example.tiers[1], example.tiers[#example.tiers]
	return {
		title = "Bonds",
		what = "Heroes who share a sect or a fighting style grow stronger side by side.",
		how = {
			`Your team holds {num(HeroRoster.TEAM_SIZE)} heroes.`,
			`Sect bonds wake with {listing(steps.Faction)} heroes of one sect, style bonds with {listing(steps.Trait)} of one style.`,
			`{example.name}: {bonusText(low.bonus)} with {num(low.count)} heroes, or {bonusText(high.bonus)} with {num(
				high.count
			)}.`,
			"Only the highest step of a bond counts, but different bonds add together.",
		},
		tip = "Press Bonds to see how close each bond is to waking.",
	}
end)

define("SummonRates", function(): Entry
	local rates = {}
	for index = #HeroRoster.RarityOrder, 1, -1 do
		local rarityId = HeroRoster.RarityOrder[index]
		table.insert(rates, `{HeroRoster.Rarities[rarityId].label} {num(SummoningConfig.Rates[rarityId] or 0)}%`)
	end
	local lowest = HeroRoster.RarityOrder[1]
	local highest = HeroRoster.RarityOrder[#HeroRoster.RarityOrder]
	local pity = SummoningConfig.PITY_THRESHOLD
	return {
		title = "Summon Rates",
		what = "Your chances each time you spend an Edict to call a hero.",
		how = {
			`Each summon: {table.concat(rates, ", ")}.`,
			`A {num(SummoningConfig.MULTI_COUNT)}x summon always brings at least one {SummoningConfig.MULTI_FLOOR_RARITY} or better.`,
			`After {num(pity - 1)} summons with no {SummoningConfig.PITY_MIN_RARITY}, summon {num(pity)} is sure to be {SummoningConfig.PITY_MIN_RARITY} or better.`,
			`A hero you already own becomes shards for Star Up: {num(SummoningConfig.getDuplicateShards(lowest))} to {num(
				SummoningConfig.getDuplicateShards(highest)
			)}, more for rarer heroes.`,
		},
		tip = `Edicts come back by themselves: 1 every {minutes(SummoningConfig.EDICT_INTERVAL)}, until you hold {num(
			SummoningConfig.ACCRUAL_CAP
		)}.`,
	}
end)

define("Story", function(): Entry
	local acts = {}
	for _, act in StorylineConfig.Acts do
		table.insert(acts, act.title)
	end
	local function pay(stage: StorylineConfig.Stage): string
		local rewards = stage.rewards
		local parts = {}
		if rewards.edicts > 0 then
			table.insert(parts, `{num(rewards.edicts)} Edicts`)
		end
		if rewards.coins then
			table.insert(parts, `{num(rewards.coins)} Coins`)
		end
		if rewards.gems then
			table.insert(parts, `{num(rewards.gems)} Gems`)
		end
		if rewards.spiritIron then
			table.insert(parts, `{num(rewards.spiritIron)} Spirit Iron`)
		end
		if rewards.shards then
			table.insert(parts, `{num(rewards.shards.amount)} hero shards`)
		end
		return listing(parts)
	end
	local count = StorylineConfig.STAGE_COUNT
	return {
		title = "Storyline",
		what = "The tale of your sect, told one battle at a time.",
		how = {
			`{num(count)} stages in {num(#acts)} acts: {listing(acts)}.`,
			"Stages are fought in order by your Heroes team. Clear a whole act to open the next.",
			`The first win on a stage pays a reward, once. Stage 1 pays {pay(StorylineConfig.Stages[1])}; Stage {num(
				count
			)} pays {pay(StorylineConfig.Stages[count])}.`,
		},
		tip = "Stuck on a boss? Level up your heroes or wake a new bond, then try again.",
	}
end)

define("DaoSeals", function(): Entry
	return {
		title = "Dao Seals",
		what = "Marks of insight earned by Rebirth. They never fade.",
		how = {
			`Each seal adds +{percent(RebirthConfig.BONUS_PER_SEAL)} to your heroes' {listing(
				RebirthConfig.SCALED_STATS
			)}, and to idle spoils.`,
			`A rebirth gives {num(RebirthConfig.BASE_SEALS)} seal, plus 1 more for every {num(
				RebirthConfig.STAGES_PER_BONUS_SEAL
			)} stages cleared past Stage {num(RebirthConfig.REQUIRED_STAGE)} (at most {num(
				RebirthConfig.MAX_SEALS_PER_REBIRTH
			)} at a time).`,
			`You can hold {num(RebirthConfig.MAX_DAO_SEALS)} seals in all, a {RebirthConfig.formatBonus(
				RebirthConfig.MAX_DAO_SEALS
			)} bonus.`,
		},
		tip = `Close to the next {num(RebirthConfig.STAGES_PER_BONUS_SEAL)}-stage mark? Push on first for an extra seal.`,
	}
end)

define("BountyChests", function(): Entry
	local how = {}
	for _, chest in BountyConfig.Chests do
		table.insert(
			how,
			`{chest.title}: claim {num(chest.required)} bounties to earn {BountyConfig.formatReward(chest.reward)}.`
		)
	end
	table.insert(how, "Only claimed bounties count, so press Claim on each finished one first.")
	table.insert(how, "Chests reset with the board at midnight UTC.")
	return {
		title = "Daily Completion",
		what = "Bonus chests for clearing most of the day's board.",
		how = how,
		tip = `Clear all {num(#BountyConfig.Bounties)} bounties to open every chest in one day.`,
	}
end)

function InfoContent.get(id: string): Entry?
	return InfoContent.Entries[id]
end

return InfoContent
