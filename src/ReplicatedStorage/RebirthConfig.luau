--!strict

-- Sect Rebirth / Dao Seals tuning. RebirthService (server) owns the saved state and validates every rebirth;
-- clients only use these helpers to preview what a rebirth would grant.
--
-- A rebirth needs StageConfig progress `highestCleared >= REQUIRED_STAGE` (the Story Act II finale). It resets
-- stage progress, squad level/XP, Coins and the uncollected idle spoils, keeps heroes, gear and Gems, and adds
-- Dao Seals. Every Dao Seal permanently adds BONUS_PER_SEAL to Team Power (hero ATK/HP/DEF) and idle spoils.

export type SaveData = {
	count: number,
	daoSeals: number,
}

local RebirthConfig = {
	REQUIRED_STAGE = 10,
	BASE_SEALS = 1,
	-- One extra Dao Seal for every this many stages cleared beyond REQUIRED_STAGE.
	STAGES_PER_BONUS_SEAL = 5,
	MAX_SEALS_PER_REBIRTH = 20,
	BONUS_PER_SEAL = 0.05,
	MAX_DAO_SEALS = 200,
	MAX_COUNT = 1e6,
	-- Seconds between two rebirths of the same player.
	COOLDOWN_SECONDS = 10,
	-- Hero stats scaled by the Dao Seal multiplier (SPD stays untouched so turn order is unchanged).
	SCALED_STATS = { "ATK", "HP", "DEF" },
}

-- Dao Seals a rebirth grants at `highestCleared`; 0 = not eligible yet.
function RebirthConfig.sealsForClear(highestCleared: number): number
	local cleared = math.floor(highestCleared)
	if cleared ~= cleared or cleared < RebirthConfig.REQUIRED_STAGE then
		return 0
	end
	local bonus = (cleared - RebirthConfig.REQUIRED_STAGE) // RebirthConfig.STAGES_PER_BONUS_SEAL
	return math.min(RebirthConfig.BASE_SEALS + bonus, RebirthConfig.MAX_SEALS_PER_REBIRTH)
end

function RebirthConfig.getMultiplier(daoSeals: number): number
	local seals = math.clamp(math.floor(daoSeals), 0, RebirthConfig.MAX_DAO_SEALS)
	return 1 + seals * RebirthConfig.BONUS_PER_SEAL
end

-- "+15%" for 3 seals.
function RebirthConfig.formatBonus(daoSeals: number): string
	return `+{math.floor((RebirthConfig.getMultiplier(daoSeals) - 1) * 100 + 0.5)}%`
end

function RebirthConfig.createDefault(): SaveData
	return { count = 0, daoSeals = 0 }
end

local function readInteger(value: unknown, maxValue: number): number
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return 0
	end
	return math.floor(math.clamp(value :: number, 0, maxValue))
end

function RebirthConfig.sanitize(raw: unknown): SaveData
	local data: { [string]: unknown } = if typeof(raw) == "table" then raw :: any else {}
	return {
		count = readInteger(data.count, RebirthConfig.MAX_COUNT),
		daoSeals = readInteger(data.daoSeals, RebirthConfig.MAX_DAO_SEALS),
	}
end

return RebirthConfig
