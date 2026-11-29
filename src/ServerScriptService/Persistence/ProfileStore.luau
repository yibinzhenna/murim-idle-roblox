--!strict

-- Thin DataStore wrapper: pcall + exponential-backoff retry, saves via UpdateAsync.
-- In Studio without DataStore access it falls back to PlayerDataMemoryStore for the playtest.

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local PlayerDataMemoryStore = require(script.Parent.PlayerDataMemoryStore)
local ProfileSchema = require(script.Parent.ProfileSchema)

local STORE_NAME = "MurimPlayerProfiles"
local MAX_ATTEMPTS = 3
local RETRY_BASE_DELAY = 1

local ProfileStore = {}

local IS_STUDIO = RunService:IsStudio()

local cachedStore: DataStore? = nil
local useMemoryStore = false

local function enableMemoryStore(reason: any)
	if useMemoryStore then
		return
	end
	useMemoryStore = true
	warn(`[ProfileStore] DataStore unavailable in Studio ({reason}); using in-memory profiles for this playtest`)
end

-- Studio raises these when API access is off or the place was never published; retrying cannot help.
local function isStudioAccessError(err: any): boolean
	local message = string.lower(tostring(err))
	return string.find(message, "studioaccesstoapisnotallowed", 1, true) ~= nil
		or string.find(message, "access to apis", 1, true) ~= nil
		or string.find(message, "publish", 1, true) ~= nil
end

local function getStore(): DataStore?
	if cachedStore then
		return cachedStore
	end
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if not ok then
		if IS_STUDIO then
			enableMemoryStore(result)
		else
			warn(`[ProfileStore] DataStore unavailable: {result}`)
		end
		return nil
	end
	cachedStore = result
	return result
end

local function keyFor(userId: number): string
	return `player_{userId}`
end

local function withRetry(label: string, callback: () -> any): (boolean, any)
	for attempt = 1, MAX_ATTEMPTS do
		local ok, result = pcall(callback)
		if ok then
			return true, result
		end
		if IS_STUDIO and isStudioAccessError(result) then
			enableMemoryStore(result)
			return false, nil
		end
		warn(`[ProfileStore] {label} failed (attempt {attempt}/{MAX_ATTEMPTS}): {result}`)
		if attempt < MAX_ATTEMPTS then
			task.wait(RETRY_BASE_DELAY * 2 ^ (attempt - 1))
		end
	end
	return false, nil
end

-- Returns (ok, rawData). rawData is nil for a brand-new player.
function ProfileStore.load(userId: number): (boolean, unknown)
	local store = if useMemoryStore then nil else getStore()
	if not store then
		if useMemoryStore then
			return true, PlayerDataMemoryStore.get(keyFor(userId))
		end
		return false, nil
	end
	local ok, raw = withRetry(`load {userId}`, function()
		return (store:GetAsync(keyFor(userId)))
	end)
	if not ok and useMemoryStore then
		return true, PlayerDataMemoryStore.get(keyFor(userId))
	end
	return ok, raw
end

function ProfileStore.save(userId: number, profile: ProfileSchema.Profile): boolean
	local store = if useMemoryStore then nil else getStore()
	if not store then
		if useMemoryStore then
			PlayerDataMemoryStore.set(keyFor(userId), profile)
			return true
		end
		return false
	end
	local ok = withRetry(`save {userId}`, function()
		store:UpdateAsync(keyFor(userId), function(stored: any): any
			-- Never overwrite data written by a newer schema version.
			if typeof(stored) == "table" and typeof(stored.version) == "number" then
				if stored.version > ProfileSchema.VERSION then
					return nil
				end
			end
			return profile
		end)
		return true
	end)
	if not ok and useMemoryStore then
		PlayerDataMemoryStore.set(keyFor(userId), profile)
		return true
	end
	return ok
end

return ProfileStore
