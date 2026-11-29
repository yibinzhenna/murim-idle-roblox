--!strict

-- Sect & Disciples: shared data shape, tuning and pure math.
-- The server owns all state; clients only render the snapshot they receive.

local Characters = require(script.Parent.Characters)

export type Disciple = {
	level: number,
	assignedAt: number,
}

-- Saved as the optional `sect` field on the player profile.
export type Sect = {
	disciples: { [string]: Disciple },
	slots: number,
}

export type DiscipleView = {
	characterId: string,
	level: number,
	qiPerSecond: number,
	levelUpCost: number?,
}

export type Snapshot = {
	slots: number,
	nextSlotRealm: number?,
	qiPerSecond: number,
	disciples: { DiscipleView },
	candidates: { string },
}

export type Notice = {
	ok: boolean,
	text: string,
}

local SectConfig = {
	REMOTES_FOLDER_NAME = "SectRemotes",
	ACTION_REMOTE_NAME = "SectAction", -- client -> server: (action, characterId?)
	SYNC_REMOTE_NAME = "SectSync", -- server -> client: (snapshot, notice?)

	MAX_LEVEL = 10,

	-- Disciple slots unlocked at each realm index (see Shared/Realms).
	SLOTS_BY_REALM = { 1, 1, 2, 2, 3, 3, 4 },

	-- Flat Qi/sec a level-1 disciple adds; each further level adds LEVEL_QI_GROWTH of that base.
	QI_PER_SECOND_BY_RARITY = {
		common = 0.25,
		rare = 0.5,
		epic = 1,
		legendary = 2,
		heavenly = 4,
	} :: { [string]: number },
	LEVEL_QI_GROWTH = 0.5,

	-- Coins to go from level L to L + 1 = base * L.
	LEVEL_COST_BY_RARITY = {
		common = 60,
		rare = 100,
		epic = 160,
		legendary = 250,
		heavenly = 400,
	} :: { [string]: number },
}

SectConfig.Actions = {
	Recruit = "recruit",
	Dismiss = "dismiss",
	LevelUp = "levelUp",
	Sync = "sync",
}

local MAX_REALM_INDEX = #SectConfig.SLOTS_BY_REALM

function SectConfig.createDefault(): Sect
	return {
		disciples = {},
		slots = SectConfig.SLOTS_BY_REALM[1],
	}
end

function SectConfig.getSlots(realmIndex: number): number
	local index = math.clamp(math.floor(realmIndex), 1, MAX_REALM_INDEX)
	return SectConfig.SLOTS_BY_REALM[index]
end

-- Lowest realm index that unlocks another slot, or nil when all slots are open.
function SectConfig.getNextSlotRealm(realmIndex: number): number?
	local current = SectConfig.getSlots(realmIndex)
	for index = math.max(math.floor(realmIndex), 1) + 1, MAX_REALM_INDEX do
		if SectConfig.SLOTS_BY_REALM[index] > current then
			return index
		end
	end
	return nil
end

local function getRarity(characterId: string): string?
	local character = Characters.get(characterId)
	return if character then character.rarity else nil
end

function SectConfig.getDiscipleQiPerSecond(characterId: string, level: number): number
	local rarity = getRarity(characterId)
	local base = if rarity then SectConfig.QI_PER_SECOND_BY_RARITY[rarity] or 0 else 0
	return base * (1 + (level - 1) * SectConfig.LEVEL_QI_GROWTH)
end

-- nil at max level or for unknown characters.
function SectConfig.getLevelUpCost(characterId: string, level: number): number?
	local rarity = getRarity(characterId)
	local base = if rarity then SectConfig.LEVEL_COST_BY_RARITY[rarity] else nil
	if not base or level >= SectConfig.MAX_LEVEL then
		return nil
	end
	return base * level
end

-- Total passive Qi/sec from assigned disciples. Used live (SectService) and offline (OfflineGains).
function SectConfig.getQiPerSecond(sect: Sect): number
	local total = 0
	for characterId, disciple in sect.disciples do
		total += SectConfig.getDiscipleQiPerSecond(characterId, disciple.level)
	end
	return total
end

function SectConfig.countDisciples(sect: Sect): number
	local count = 0
	for _ in sect.disciples do
		count += 1
	end
	return count
end

local function readInteger(value: any, fallback: number, minValue: number, maxValue: number): number
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return fallback
	end
	return math.floor(math.clamp(value, minValue, maxValue))
end

-- Rebuilds a sect from untrusted stored data: only known, owned characters; levels clamped;
-- slots derived from realm (the stored value is ignored); overflow keeps the earliest assigned.
function SectConfig.sanitize(raw: unknown, ownedCharacters: { [string]: number }, realmIndex: number): Sect
	local sect = SectConfig.createDefault()
	sect.slots = SectConfig.getSlots(realmIndex)
	if typeof(raw) ~= "table" or typeof((raw :: any).disciples) ~= "table" then
		return sect
	end

	local entries = {}
	for characterId, stored in (raw :: any).disciples do
		if
			typeof(characterId) == "string"
			and typeof(stored) == "table"
			and Characters.get(characterId)
			and (ownedCharacters[characterId] or 0) > 0
		then
			table.insert(entries, {
				id = characterId,
				level = readInteger(stored.level, 1, 1, SectConfig.MAX_LEVEL),
				assignedAt = readInteger(stored.assignedAt, 0, 0, math.huge),
			})
		end
	end
	table.sort(entries, function(a, b)
		if a.assignedAt ~= b.assignedAt then
			return a.assignedAt < b.assignedAt
		end
		return a.id < b.id
	end)
	for index = 1, math.min(#entries, sect.slots) do
		local entry = entries[index]
		sect.disciples[entry.id] = { level = entry.level, assignedAt = entry.assignedAt }
	end
	return sect
end

function SectConfig.formatRate(value: number): string
	return (string.gsub(string.format("%.2f", value), "%.?0+$", ""))
end

return SectConfig
