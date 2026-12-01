--!strict
--[[
	RealmLadder: the pure rules behind the Heavenly Tribulation Ladder panel (no Roblox APIs, so
	tools/verify/ladder.luau loads it straight from source).

	Every rung is an entry of Shared/Realms; the caller passes the realm count and thresholds in, so this
	module holds no realm data of its own.
]]

local RealmLadder = {}

export type RungState = "passed" | "current" | "next" | "locked"

export type Rung = {
	index: number,
	state: RungState,
}

-- Shown instead of a time when no time can be promised (no Qi income, or nothing left to climb).
RealmLadder.NO_ETA = "—"
RealmLadder.READY = "Ready"
-- Syncs closer together than this are not used to measure Qi/sec (button presses send extra ones).
RealmLadder.MIN_SAMPLE_SECONDS = 0.4

local function isNumber(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

function RealmLadder.clampIndex(realmCount: number, realmIndex: any): number
	if not isNumber(realmIndex) then
		return 1
	end
	return math.clamp(math.floor(realmIndex), 1, math.max(realmCount, 1))
end

function RealmLadder.stateOf(index: number, realmIndex: number): RungState
	if index < realmIndex then
		return "passed"
	elseif index == realmIndex then
		return "current"
	elseif index == realmIndex + 1 then
		return "next"
	end
	return "locked"
end

-- One rung per realm, lowest first.
function RealmLadder.rungs(realmCount: number, realmIndex: any): { Rung }
	local current = RealmLadder.clampIndex(realmCount, realmIndex)
	local list: { Rung } = {}
	for index = 1, realmCount do
		table.insert(list, { index = index, state = RealmLadder.stateOf(index, current) })
	end
	return list
end

-- Share of the threshold already gathered, 0..1.
function RealmLadder.progress(qi: any, threshold: any): number
	if not isNumber(qi) or not isNumber(threshold) then
		return 0
	elseif threshold <= 0 then
		return 1
	end
	return math.clamp(qi / threshold, 0, 1)
end

-- Qi/sec seen between two syncs; nil when the pair cannot be measured (too close together, or Qi went down).
function RealmLadder.rateBetween(qiBefore: number, qiAfter: number, seconds: number): number?
	if not (isNumber(qiBefore) and isNumber(qiAfter) and isNumber(seconds)) then
		return nil
	elseif seconds < RealmLadder.MIN_SAMPLE_SECONDS or qiAfter < qiBefore then
		return nil
	end
	return (qiAfter - qiBefore) / seconds
end

-- "~42s", "~4m 12s", "~3h 05m", "~2d 4h"; "Ready" once the threshold is met; "—" with no Qi income.
function RealmLadder.formatEta(qi: any, threshold: any, qiPerSecond: any): string
	if not isNumber(qi) or not isNumber(threshold) then
		return RealmLadder.NO_ETA
	elseif qi >= threshold then
		return RealmLadder.READY
	elseif not isNumber(qiPerSecond) or qiPerSecond <= 0 then
		return RealmLadder.NO_ETA
	end
	local seconds = math.ceil((threshold - qi) / qiPerSecond)
	if not isNumber(seconds) or seconds > 365 * 86400 then
		return RealmLadder.NO_ETA
	elseif seconds < 60 then
		return `~{seconds}s`
	elseif seconds < 3600 then
		return `~{seconds // 60}m {string.format("%02d", seconds % 60)}s`
	elseif seconds < 86400 then
		return `~{seconds // 3600}h {string.format("%02d", seconds % 3600 // 60)}m`
	end
	return `~{seconds // 86400}d {seconds % 86400 // 3600}h`
end

-- 15000 -> "15,000". Whole Qi only.
function RealmLadder.formatQi(amount: any): string
	if not isNumber(amount) then
		return "0"
	end
	local digits = string.format("%d", math.max(0, math.floor(amount)))
	local grouped = string.reverse((string.gsub(string.reverse(digits), "(%d%d%d)", "%1,")))
	return (string.gsub(grouped, "^,", ""))
end

return RealmLadder
