--!strict

-- Hero Upgrade tuning shared by HeroLineupService (authoritative) and HeroesLineupUI (display only).
-- Ascend is a breakthrough separate from Star Up: once a hero reaches its level cap it can ascend for
-- Coins, raising the cap and its ATK/HP/DEF. Ascension tier N needs at least N stars.

local HeroUpgradeConfig = {
	MAX_ASCENSION = 5,
	ASCEND_LEVEL_BONUS = 20,
	ASCEND_STAT_BONUS = 0.08,
	-- Coins to go from ascension N to N+1 (index = N + 1).
	ASCEND_COINS = { 2500, 6000, 15000, 36000, 90000 },
	TIER_NAMES = { "Unawakened", "First Gate", "Second Gate", "Third Gate", "Fourth Gate", "Grandmaster" },
}

function HeroUpgradeConfig.clampAscension(ascension: number?): number
	return math.clamp(math.floor(ascension or 0), 0, HeroUpgradeConfig.MAX_ASCENSION)
end

function HeroUpgradeConfig.getLevelBonus(ascension: number?): number
	return HeroUpgradeConfig.clampAscension(ascension) * HeroUpgradeConfig.ASCEND_LEVEL_BONUS
end

-- Multiplier on ATK/HP/DEF (SPD is left alone so turn order stays readable).
function HeroUpgradeConfig.getStatMultiplier(ascension: number?): number
	return 1 + HeroUpgradeConfig.clampAscension(ascension) * HeroUpgradeConfig.ASCEND_STAT_BONUS
end

-- Coins to ascend once from `ascension`, or nil at max.
function HeroUpgradeConfig.getAscendCost(ascension: number?): number?
	local current = HeroUpgradeConfig.clampAscension(ascension)
	if current >= HeroUpgradeConfig.MAX_ASCENSION then
		return nil
	end
	return HeroUpgradeConfig.ASCEND_COINS[current + 1]
end

function HeroUpgradeConfig.getRequiredStars(ascension: number?): number
	return HeroUpgradeConfig.clampAscension(ascension) + 1
end

function HeroUpgradeConfig.getTierName(ascension: number?): string
	return HeroUpgradeConfig.TIER_NAMES[HeroUpgradeConfig.clampAscension(ascension) + 1]
end

return HeroUpgradeConfig
