--!strict

export type ShopGrant = {
	coins: number?,
	spiritStones: number?,
	refinementScrolls: number?,
}

export type ShopItem = {
	id: string,
	category: string,
	name: string,
	description: string,
	gemCost: number,
	grant: ShopGrant,
}

local Summons = require(script.Parent.Summons)

-- Bundles map exactly onto one 1x / 10x Martial Summon.
local SINGLE_SUMMON_STONES = Summons.SINGLE_COST
local MULTI_SUMMON_STONES = Summons.MULTI_COST

local Economy = {
	STARTING_COINS = 200,
	STARTING_GEMS = 60,
	SINGLE_SUMMON_STONES = SINGLE_SUMMON_STONES,
	MULTI_SUMMON_STONES = MULTI_SUMMON_STONES,
}

Economy.CategoryOrder = { "Coin Pouches", "Spirit Stones", "Refinement" }

Economy.ShopItems = {
	{
		id = "coin_pouch_small",
		category = "Coin Pouches",
		name = "Silk Coin Pouch",
		description = "A merchant's pouch of copper and silver.",
		gemCost = 20,
		grant = { coins = 400 },
	},
	{
		id = "coin_pouch_large",
		category = "Coin Pouches",
		name = "Imperial Coin Chest",
		description = "Lacquered chest stamped with the treasury seal.",
		gemCost = 90,
		grant = { coins = 2200 },
	},
	{
		id = "spirit_stones_single",
		category = "Spirit Stones",
		name = "Spirit Stone Pouch",
		description = "Enough stones for one Martial Summon (1x).",
		gemCost = 40,
		grant = { spiritStones = SINGLE_SUMMON_STONES },
	},
	{
		id = "spirit_stones_multi",
		category = "Spirit Stones",
		name = "Spirit Stone Coffer",
		description = "Enough stones for a ten-fold Martial Summon (10x).",
		gemCost = 360,
		grant = { spiritStones = MULTI_SUMMON_STONES },
	},
	{
		id = "refinement_scroll",
		category = "Refinement",
		name = "Refinement Scroll",
		description = "Halves the Coin cost of one gear upgrade.",
		gemCost = 15,
		grant = { refinementScrolls = 1 },
	},
	{
		id = "refinement_bundle",
		category = "Refinement",
		name = "Refinement Scroll Bundle",
		description = "Five scrolls bound with gold thread.",
		gemCost = 60,
		grant = { refinementScrolls = 5 },
	},
} :: { ShopItem }

local itemById: { [string]: ShopItem } = {}
for _, item in Economy.ShopItems do
	itemById[item.id] = item
end

function Economy.getShopItem(itemId: string): ShopItem?
	return itemById[itemId]
end

function Economy.describeGrant(grant: ShopGrant): string
	local parts = {}
	if grant.coins then
		table.insert(parts, `{grant.coins} Coins`)
	end
	if grant.spiritStones then
		table.insert(parts, `{grant.spiritStones} Spirit Stones`)
	end
	if grant.refinementScrolls then
		local plural = if grant.refinementScrolls == 1 then "" else "s"
		table.insert(parts, `{grant.refinementScrolls} Refinement Scroll{plural}`)
	end
	return table.concat(parts, " + ")
end

return Economy
