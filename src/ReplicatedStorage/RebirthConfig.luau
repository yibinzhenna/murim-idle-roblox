--!strict

-- Sect Rebirth / Dao Seals tuning. RebirthService (server) owns the saved state and validates every rebirth;
-- clients only use these helpers to preview what a rebirth would grant.
--
-- A rebirth needs StageConfig progress `highestCleared >= REQUIRED_STAGE`. It resets stage progress, squad
-- level/XP, Coins and the uncollected idle spoils, keeps heroes, gear and Gems, and adds Dao Seals.
--
-- Yield (`sealsForRebirth`): stage seals, which grow faster than linearly with the stage reached, plus 破境
-- record seals for every stage passed beyond `bestStage`, the highest stage any earlier rebirth was made from.
-- Bonus (`getMultiplier`): every Dao Seal multiplies hero ATK/HP/DEF and idle spoils by 1 + BONUS_PER_SEAL,
-- compounding. Enemies grow x1.16 per stage and 1.05 ^ 3 = 1.158, so three seals offset one stage.
-- Insight (DaoTreeConfig): the same seals are also spent on the 悟道 Dao Tree; spending never lowers the bonus.
-- A rebirth with the Rebirth Head Start node restarts at `runStart` instead of stage 0; the stages skipped
-- pay no stage seals and the next rebirth needs REQUIRED_STAGE stages cleared past it.
-- Curve picked with `lune run tools/verify/storybalance.luau --rebirth`.

local DaoTreeConfig = require(script.Parent.DaoTreeConfig)

export type SaveData = {
	count: number,
	-- Lifetime Dao Seals earned. Never spent: the passive bonus reads this.
	daoSeals: number,
	-- 破境 record: the highest `highestCleared` a rebirth was ever made from. 0 = never reborn.
	bestStage: number,
	-- Which seal rules `daoSeals` is counted under. CURVE_VERSION once converted; anything else = flat rule.
	curve: number,
	-- 悟道 Dao Tree ranks bought with Insight, and the respec marker.
	dao: DaoTreeConfig.SaveData,
	-- The `highestCleared` this run started from (Rebirth Head Start). 0 = started from the bottom.
	runStart: number,
}

export type Yield = {
	stage: number, -- seals for the stages cleared this run
	record: number, -- 破境 seals for stages passed beyond bestStage
	total: number, -- stage + record, capped at MAX_SEALS_PER_REBIRTH; 0 = not eligible
}

local RebirthConfig = {
	REQUIRED_STAGE = 10,
	BASE_SEALS = 1,
	-- Stage seals: BASE_SEALS + over / STAGES_PER_BONUS_SEAL + (over / CURVE_STAGES) ^ 2, with
	-- over = stages cleared beyond REQUIRED_STAGE.
	STAGES_PER_BONUS_SEAL = 5,
	CURVE_STAGES = 25,
	-- 破境 seals per stage passed beyond the record (the record starts at REQUIRED_STAGE).
	RECORD_SEALS_PER_STAGE = 1,
	MAX_SEALS_PER_REBIRTH = 600,
	-- Compounding bonus per Dao Seal.
	BONUS_PER_SEAL = 0.05,
	-- 1.05 ^ 330 is just under 1e7: about 108 stages of enemy growth, and small enough that scaled hero stats
	-- stay far below MAX_SCALED_STAT and an idle chest stays below the Coin ledger's grant limit.
	MAX_DAO_SEALS = 330,
	-- Scaled hero stats are clamped to this (BattleConfig.MAX_TEMPLATE_STAT is the hard limit of the battle readers).
	MAX_SCALED_STAT = 1e14,
	MAX_COUNT = 1e6,
	MAX_STAGE = 1e6,
	-- Seconds between two rebirths of the same player.
	COOLDOWN_SECONDS = 10,
	-- Hero stats scaled by the Dao Seal multiplier (SPD stays untouched so turn order is unchanged).
	SCALED_STATS = { "ATK", "HP", "DEF" },

	-- The rules before the compounding curve, kept to read saves written under them (see `sanitize`).
	-- Saved as `curve`: 2 = the compounding curve.
	CURVE_VERSION = 2,
	LEGACY = {
		BONUS_PER_SEAL = 0.05,
		MAX_SEALS_PER_REBIRTH = 20,
		STAGES_PER_BONUS_SEAL = 5,
		MAX_DAO_SEALS = 200,
	},
}

local function isFinite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function readInteger(value: unknown, maxValue: number): number
	if not isFinite(value) then
		return 0
	end
	return math.floor(math.clamp(value :: number, 0, maxValue))
end

local function clearedStage(highestCleared: number): number
	if not isFinite(highestCleared) then
		return 0
	end
	return math.floor(math.clamp(highestCleared, 0, RebirthConfig.MAX_STAGE))
end

-- Seals for reaching `highestCleared`, before the record bonus; 0 = not eligible yet.
function RebirthConfig.stageSeals(highestCleared: number): number
	local cleared = clearedStage(highestCleared)
	if cleared < RebirthConfig.REQUIRED_STAGE then
		return 0
	end
	local over = cleared - RebirthConfig.REQUIRED_STAGE
	local seals = RebirthConfig.BASE_SEALS
		+ over // RebirthConfig.STAGES_PER_BONUS_SEAL
		+ math.floor((over / RebirthConfig.CURVE_STAGES) ^ 2)
	return math.min(seals, RebirthConfig.MAX_SEALS_PER_REBIRTH)
end

-- 破境 seals for passing `bestStage` (the saved record) at `highestCleared`.
function RebirthConfig.recordSeals(highestCleared: number, bestStage: number): number
	local cleared = clearedStage(highestCleared)
	if cleared < RebirthConfig.REQUIRED_STAGE then
		return 0
	end
	local record = math.max(clearedStage(bestStage), RebirthConfig.REQUIRED_STAGE)
	local seals = math.floor(math.max(0, cleared - record) * RebirthConfig.RECORD_SEALS_PER_STAGE)
	return math.min(seals, RebirthConfig.MAX_SEALS_PER_REBIRTH)
end

-- The stage a rebirth made from `fromStage` restarts at (saved as `runStart`): the Rebirth Head Start share
-- of the record this rebirth leaves, but never above the stage the player actually reached this run.
function RebirthConfig.restartStage(ranks: DaoTreeConfig.Ranks, bestStage: number, fromStage: number): number
	local from = clearedStage(fromStage)
	local record = math.max(clearedStage(bestStage), from)
	return math.min(DaoTreeConfig.headStartStage(ranks, record), from)
end

-- The first stage a run that started at `runStart` may rebirth from: REQUIRED_STAGE stages into the run, so a
-- head start can not be rebirthed from again after a stage or two.
function RebirthConfig.rebirthStage(runStart: number?): number
	return clearedStage(runStart or 0) + RebirthConfig.REQUIRED_STAGE
end

-- What a rebirth at `highestCleared` grants a player whose record is `bestStage` and whose run started at
-- `runStart`. Only stages cleared this run pay stage seals.
function RebirthConfig.sealsForRebirth(highestCleared: number, bestStage: number, runStart: number?): Yield
	local cleared = clearedStage(highestCleared)
	local start = clearedStage(runStart or 0)
	local stage = RebirthConfig.stageSeals(cleared)
	if stage <= 0 or cleared < RebirthConfig.rebirthStage(start) then
		return { stage = 0, record = 0, total = 0 }
	end
	if start > 0 then
		stage = math.max(1, stage - RebirthConfig.stageSeals(start))
	end
	local record = RebirthConfig.recordSeals(cleared, bestStage)
	return {
		stage = stage,
		record = record,
		total = math.min(stage + record, RebirthConfig.MAX_SEALS_PER_REBIRTH),
	}
end

-- How many of `gain` seals a player holding `daoSeals` can still take; 0 once the seals are complete.
function RebirthConfig.sealsGranted(daoSeals: number, gain: number): number
	local room = RebirthConfig.MAX_DAO_SEALS - readInteger(daoSeals, RebirthConfig.MAX_DAO_SEALS)
	return math.clamp(math.floor(gain), 0, room)
end

-- Stage seals only (no record bonus); kept for callers that do not know the record.
function RebirthConfig.sealsForClear(highestCleared: number): number
	return RebirthConfig.stageSeals(highestCleared)
end

-- The next stage (> highestCleared) at which the stage seals go up; nil once they are capped.
function RebirthConfig.nextSealStage(highestCleared: number): number?
	local cleared = math.max(clearedStage(highestCleared), RebirthConfig.REQUIRED_STAGE - 1)
	local now = RebirthConfig.stageSeals(cleared)
	if now >= RebirthConfig.MAX_SEALS_PER_REBIRTH then
		return nil
	end
	-- The linear term alone raises the yield within STAGES_PER_BONUS_SEAL stages.
	for stage = cleared + 1, cleared + RebirthConfig.STAGES_PER_BONUS_SEAL do
		if RebirthConfig.stageSeals(stage) > now then
			return stage
		end
	end
	return nil
end

function RebirthConfig.getMultiplier(daoSeals: number): number
	local seals = readInteger(daoSeals, RebirthConfig.MAX_DAO_SEALS)
	return (1 + RebirthConfig.BONUS_PER_SEAL) ^ seals
end

-- "+16%" for 3 seals, "x12.4" from 100% up, "x1.2e9" for the far end.
function RebirthConfig.formatBonus(daoSeals: number): string
	local multiplier = RebirthConfig.getMultiplier(daoSeals)
	if multiplier < 2 then
		return `+{math.floor((multiplier - 1) * 100 + 0.5)}%`
	elseif multiplier < 100 then
		return string.format("x%.1f", multiplier)
	elseif multiplier < 1e6 then
		return string.format("x%d", math.floor(multiplier + 0.5))
	end
	local exponent = math.floor(math.log10(multiplier))
	return string.format("x%.1fe%d", multiplier / 10 ^ exponent, exponent)
end

function RebirthConfig.createDefault(): SaveData
	return {
		count = 0,
		daoSeals = 0,
		bestStage = 0,
		curve = RebirthConfig.CURVE_VERSION,
		dao = DaoTreeConfig.createDefault(),
		runStart = 0,
	}
end

-- The record of a save written before `bestStage` existed. The old rules paid
-- 1 + (stage - REQUIRED_STAGE) // LEGACY.STAGES_PER_BONUS_SEAL seals, so the average seals per rebirth give the
-- average stage those rebirths were made from; the true record is at least that.
function RebirthConfig.estimateLegacyBestStage(count: number, daoSeals: number): number
	if count <= 0 then
		return 0
	end
	-- No rebirth paid more than LEGACY.MAX_SEALS_PER_REBIRTH.
	local average = math.min(daoSeals / count, RebirthConfig.LEGACY.MAX_SEALS_PER_REBIRTH)
	local over = math.max(0, math.floor((average - 1) * RebirthConfig.LEGACY.STAGES_PER_BONUS_SEAL))
	return math.min(RebirthConfig.REQUIRED_STAGE + over, RebirthConfig.MAX_STAGE)
end

-- Dao Seals of a save written under the flat rule, converted once to the compounding curve: the fewest seals
-- whose multiplier is at least what the save had (1 + LEGACY.BONUS_PER_SEAL per seal), so power is kept, not
-- multiplied. 0 -> 0, 1 -> 1, 20 -> 15, 200 -> 50.
function RebirthConfig.convertLegacySeals(legacySeals: number): number
	local legacy = readInteger(legacySeals, RebirthConfig.LEGACY.MAX_DAO_SEALS)
	local target = 1 + legacy * RebirthConfig.LEGACY.BONUS_PER_SEAL
	local seals = 0
	while seals < RebirthConfig.MAX_DAO_SEALS and RebirthConfig.getMultiplier(seals) < target - 1e-9 do
		seals += 1
	end
	return seals
end

-- Reads any stored `rebirth` value. Missing or invalid keys get safe defaults (no Dao Tree ranks, no head start). A save whose `curve` is not
-- CURVE_VERSION was written under the flat rule: its Dao Seals are converted (`convertLegacySeals`) and its
-- missing `bestStage` is estimated from what those rebirths paid. The result carries CURVE_VERSION, so the
-- conversion runs once: reading it again changes nothing.
function RebirthConfig.sanitize(raw: unknown): SaveData
	local data: { [string]: unknown } = if typeof(raw) == "table" then raw :: any else {}
	local count = readInteger(data.count, RebirthConfig.MAX_COUNT)
	local converted = isFinite(data.curve) and (data.curve :: number) >= RebirthConfig.CURVE_VERSION
	local daoSeals: number
	local legacyBest = 0
	if converted then
		daoSeals = readInteger(data.daoSeals, RebirthConfig.MAX_DAO_SEALS)
	else
		local legacySeals = readInteger(data.daoSeals, RebirthConfig.LEGACY.MAX_DAO_SEALS)
		daoSeals = RebirthConfig.convertLegacySeals(legacySeals)
		legacyBest = RebirthConfig.estimateLegacyBestStage(count, legacySeals)
	end
	local bestStage: number
	if isFinite(data.bestStage) and (data.bestStage :: number) >= 0 then
		bestStage = readInteger(data.bestStage, RebirthConfig.MAX_STAGE)
	else
		bestStage = legacyBest
	end
	-- A record proves a rebirth, and a rebirth proves the required stage.
	if count <= 0 then
		bestStage = 0
	elseif bestStage < RebirthConfig.REQUIRED_STAGE then
		bestStage = RebirthConfig.REQUIRED_STAGE
	end
	local dao = DaoTreeConfig.sanitize(data.dao, daoSeals)
	dao.respecAt = math.min(dao.respecAt, count)
	-- A head start is always below the record it was taken from.
	local runStart = math.min(readInteger(data.runStart, RebirthConfig.MAX_STAGE), math.max(0, bestStage - 1))
	return {
		count = count,
		daoSeals = daoSeals,
		bestStage = bestStage,
		curve = RebirthConfig.CURVE_VERSION,
		dao = dao,
		runStart = runStart,
	}
end

return RebirthConfig
