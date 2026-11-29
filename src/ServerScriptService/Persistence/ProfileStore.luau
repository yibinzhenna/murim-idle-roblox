--!strict

-- Thin DataStore wrapper: pcall + exponential-backoff retry, saves via UpdateAsync.

local DataStoreService = game:GetService("DataStoreService")

local ProfileSchema = require(script.Parent.ProfileSchema)

local STORE_NAME = "MurimPlayerProfiles"
local MAX_ATTEMPTS = 3
local RETRY_BASE_DELAY = 1

local ProfileStore = {}

local cachedStore: DataStore? = nil

local function getStore(): DataStore?
	if cachedStore then
		return cachedStore
	end
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if not ok then
		warn(`[ProfileStore] DataStore unavailable: {result}`)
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
		warn(`[ProfileStore] {label} failed (attempt {attempt}/{MAX_ATTEMPTS}): {result}`)
		if attempt < MAX_ATTEMPTS then
			task.wait(RETRY_BASE_DELAY * 2 ^ (attempt - 1))
		end
	end
	return false, nil
end

-- Returns (ok, rawData). rawData is nil for a brand-new player.
function ProfileStore.load(userId: number): (boolean, unknown)
	local store = getStore()
	if not store then
		return false, nil
	end
	return withRetry(`load {userId}`, function()
		return (store:GetAsync(keyFor(userId)))
	end)
end

function ProfileStore.save(userId: number, profile: ProfileSchema.Profile): boolean
	local store = getStore()
	if not store then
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
	return ok
end

return ProfileStore
