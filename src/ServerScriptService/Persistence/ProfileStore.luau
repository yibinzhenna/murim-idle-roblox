--!strict

-- Thin DataStore wrapper: pcall + exponential-backoff retry, saves via UpdateAsync.
-- In Studio without DataStore access (or when a load hangs past STUDIO_LOAD_TIMEOUT) it falls back to
-- PlayerDataMemoryStore for the playtest, so stored data is never overwritten by a defaults-only session.

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local PlayerDataMemoryStore = require(script.Parent.PlayerDataMemoryStore)
local ProfileSchema = require(script.Parent.ProfileSchema)

local STORE_NAME = "MurimPlayerProfiles"
local MAX_ATTEMPTS = 3
local RETRY_BASE_DELAY = 1
-- Studio playtests should never sit on a stalled DataStore queue before the game can start.
local STUDIO_MAX_ATTEMPTS = 2
local STUDIO_RETRY_BASE_DELAY = 0.5
local STUDIO_LOAD_TIMEOUT = 5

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
	local maxAttempts = if IS_STUDIO then STUDIO_MAX_ATTEMPTS else MAX_ATTEMPTS
	local baseDelay = if IS_STUDIO then STUDIO_RETRY_BASE_DELAY else RETRY_BASE_DELAY
	for attempt = 1, maxAttempts do
		local ok, result = pcall(callback)
		if ok then
			return true, result
		end
		if IS_STUDIO and isStudioAccessError(result) then
			enableMemoryStore(result)
			return false, nil
		end
		warn(`[ProfileStore] {label} failed (attempt {attempt}/{maxAttempts}): {result}`)
		if attempt < maxAttempts then
			task.wait(baseDelay * 2 ^ (attempt - 1))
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
	local function fetch(): (boolean, any)
		return withRetry(`load {userId}`, function()
			return (store:GetAsync(keyFor(userId)))
		end)
	end
	local ok, raw
	if IS_STUDIO then
		local done = false
		task.spawn(function()
			local fetched, value = fetch()
			if not done then
				done = true
				ok, raw = fetched, value
			end
		end)
		local deadline = os.clock() + STUDIO_LOAD_TIMEOUT
		while not done and os.clock() < deadline do
			task.wait()
		end
		if not done then
			done = true
			enableMemoryStore(`load timed out after {STUDIO_LOAD_TIMEOUT}s`)
			ok, raw = false, nil
		end
	else
		ok, raw = fetch()
	end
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
