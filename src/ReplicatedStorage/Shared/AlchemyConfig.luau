--!strict

-- Alchemy: saved data shape, remotes and sanitizing. Herb/pill tuning lives in HerbConfig/PillConfig.
-- The server owns all state; clients only render the snapshot they receive.

local HerbConfig = require(script.Parent.HerbConfig)
local PillConfig = require(script.Parent.PillConfig)

-- Saved as the optional `alchemy` field on the player profile.
export type Alchemy = {
	herbs: { [string]: number }, -- herbId -> count (fractional while growing)
	pills: { [string]: number }, -- pillId -> count
	buffs: { [string]: number }, -- buff pillId -> expiresAt (os.time)
}

export type Snapshot = {
	herbs: { [string]: number }, -- whole herbs
	herbRates: { [string]: number }, -- herbs per hour; 0 = locked
	pills: { [string]: number },
	buffs: { [string]: number }, -- seconds remaining
	multiplier: number,
	realmIndex: number,
}

-- What the furnace just made, sent with the notice of a successful craft. The Pavilion's refining cinematic
-- is drawn from this and nothing else; it is never saved.
export type Refine = {
	pillId: string,
	rarity: string, -- the pill's grade: picks the size of the flourish
	fire: string, -- "wen" | "wu"
	herbs: { [string]: number }, -- herbId -> herbs consumed
	coins: number, -- Coins spent
	held: number, -- pills of this kind now held
}

export type Notice = {
	ok: boolean,
	text: string,
	effect: string?, -- "craft" | "consume" on success, for a gentle UI flourish
	refine: Refine?, -- successful craft only
	reason: string?, -- failed craft only: a value of AlchemyConfig.Reasons
	missing: { [string]: number }?, -- reason "herbs": herbId -> how many more are needed
}

local AlchemyConfig = {
	REMOTES_FOLDER_NAME = "AlchemyRemotes",
	ACTION_REMOTE_NAME = "AlchemyAction", -- client -> server: (action, pillId?)
	SYNC_REMOTE_NAME = "AlchemySync", -- server -> client: (snapshot, notice?)
}

AlchemyConfig.Actions = {
	Craft = "craft",
	Consume = "consume",
	Sync = "sync",
}

-- Why a craft was refused.
AlchemyConfig.Reasons = {
	Herbs = "herbs",
	Coins = "coins",
	Full = "full",
}

function AlchemyConfig.createDefault(): Alchemy
	return {
		herbs = {},
		pills = {},
		buffs = {},
	}
end

local function readNumber(value: any, minValue: number, maxValue: number): number?
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return nil
	end
	return math.clamp(value, minValue, maxValue)
end

-- Rebuilds alchemy data from untrusted stored data: known ids only, counts clamped, expired buffs dropped.
function AlchemyConfig.sanitize(raw: unknown, now: number): Alchemy
	local alchemy = AlchemyConfig.createDefault()
	if typeof(raw) ~= "table" then
		return alchemy
	end
	local data = raw :: any

	if typeof(data.herbs) == "table" then
		for herbId, count in data.herbs do
			local amount = readNumber(count, 0, HerbConfig.MAX_STORED)
			if typeof(herbId) == "string" and HerbConfig.get(herbId) and amount and amount > 0 then
				alchemy.herbs[herbId] = amount
			end
		end
	end
	if typeof(data.pills) == "table" then
		for pillId, count in data.pills do
			local amount = readNumber(count, 0, PillConfig.MAX_HELD)
			if typeof(pillId) == "string" and PillConfig.get(pillId) and amount and amount >= 1 then
				alchemy.pills[pillId] = math.floor(amount)
			end
		end
	end
	if typeof(data.buffs) == "table" then
		for pillId, expiresAt in data.buffs do
			local expiry = readNumber(expiresAt, 0, now + PillConfig.MAX_BUFF_SECONDS)
			if typeof(pillId) == "string" and PillConfig.isBuff(pillId) and expiry and expiry > now then
				alchemy.buffs[pillId] = math.floor(expiry)
			end
		end
	end
	return alchemy
end

function AlchemyConfig.formatRemaining(seconds: number): string
	local total = math.max(math.floor(seconds), 0)
	local minutes = math.floor(total / 60)
	if minutes >= 60 then
		return `{math.floor(minutes / 60)}h {minutes % 60}m`
	end
	return `{minutes}m {total % 60}s`
end

function AlchemyConfig.formatMultiplier(value: number): string
	return "×" .. (string.gsub(string.format("%.2f", value), "%.?0+$", ""))
end

return AlchemyConfig
