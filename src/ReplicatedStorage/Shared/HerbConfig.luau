--!strict

-- Spirit herbs: ids, rarity and gather rates. Herbs grow on their own over time (online and, at reduced
-- efficiency and capped, while away). Counts are stored as fractional numbers; whole herbs are spendable.

local OfflineGainsConfig = require(script.Parent.OfflineGainsConfig)

export type Herb = {
	id: string,
	name: string,
	glyph: string,
	rarity: string,
	unlockRealm: number,
	perHour: number,
}

local HerbConfig = {
	-- Storage cap per herb; growth stops once reached.
	MAX_STORED = 500,
	-- Offline growth follows the seclusion rules in OfflineGainsConfig.
	OFFLINE_MAX_SECONDS = OfflineGainsConfig.MAX_SECONDS,
	OFFLINE_EFFICIENCY = OfflineGainsConfig.EFFICIENCY,

	-- Growth multiplier at each realm index (see Shared/Realms).
	GATHER_MULTIPLIER_BY_REALM = { 1, 1.2, 1.4, 1.7, 2, 2.5, 3 },
}

HerbConfig.List = {
	{
		id = "dew_grass",
		name = "Morning Dew Grass",
		glyph = "草",
		rarity = "common",
		unlockRealm = 1,
		perHour = 30,
	},
	{
		id = "jade_lotus",
		name = "Jade Heart Lotus",
		glyph = "莲",
		rarity = "rare",
		unlockRealm = 2,
		perHour = 10,
	},
	{
		id = "crimson_ginseng",
		name = "Crimson Ginseng",
		glyph = "参",
		rarity = "epic",
		unlockRealm = 4,
		perHour = 4,
	},
	{
		id = "moonlit_lingzhi",
		name = "Moonlit Lingzhi",
		glyph = "芝",
		rarity = "legendary",
		unlockRealm = 6,
		perHour = 1,
	},
} :: { Herb }

local byId: { [string]: Herb } = {}
for _, herb in HerbConfig.List do
	byId[herb.id] = herb
end

function HerbConfig.get(herbId: string): Herb?
	return byId[herbId]
end

local function getRealmMultiplier(realmIndex: number): number
	local list = HerbConfig.GATHER_MULTIPLIER_BY_REALM
	return list[math.clamp(math.floor(realmIndex), 1, #list)]
end

-- Herbs per hour at this realm; 0 while the herb is still locked.
function HerbConfig.getPerHour(herbId: string, realmIndex: number): number
	local herb = byId[herbId]
	if not herb or realmIndex < herb.unlockRealm then
		return 0
	end
	return herb.perHour * getRealmMultiplier(realmIndex)
end

-- Grows every unlocked herb for `seconds` (already capped/scaled by the caller), up to MAX_STORED.
function HerbConfig.gather(herbs: { [string]: number }, realmIndex: number, seconds: number)
	if seconds <= 0 then
		return
	end
	for _, herb in HerbConfig.List do
		local perHour = HerbConfig.getPerHour(herb.id, realmIndex)
		if perHour > 0 then
			local current = herbs[herb.id] or 0
			herbs[herb.id] = math.min(current + perHour * seconds / 3600, math.max(current, HerbConfig.MAX_STORED))
		end
	end
end

return HerbConfig
