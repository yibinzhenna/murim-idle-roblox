--!strict

-- Server-side offline cultivation: passive Qi at reduced efficiency for time spent away, capped.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
local Realms = require(ReplicatedStorage.Shared.Realms)
local Summons = require(ReplicatedStorage.Shared.Summons)

local ProfileSchema = require(script.Parent.ProfileSchema)

export type Summary = {
	title: string,
	text: string,
}

local OfflineGains = {
	MAX_SECONDS = 8 * 60 * 60,
	EFFICIENCY = 0.5,
	-- Shorter absences still earn Qi but do not show a summary toast.
	MIN_SUMMARY_SECONDS = 60,
}

-- Mirrors CultivationService's passive rate: realm passive Qi/s * best manual * companion bonus.
function OfflineGains.getQiPerSecond(profile: ProfileSchema.Profile): number
	local realm = Realms[profile.realm] or Realms[1]
	local bestManualMultiplier = 1.0
	for manualId in profile.manuals do
		local manual = Summons.getManual(manualId)
		if manual and manual.qiMultiplier > bestManualMultiplier then
			bestManualMultiplier = manual.qiMultiplier
		end
	end
	return realm.passiveQiPerSec * bestManualMultiplier * Characters.calculateQiBonus(profile.characters)
end

-- Returns (qiGained, elapsedSeconds). A profile that has never been saved earns nothing.
function OfflineGains.compute(profile: ProfileSchema.Profile, now: number): (number, number)
	if profile.lastSeen <= 0 then
		return 0, 0
	end
	local elapsed = math.clamp(now - profile.lastSeen, 0, OfflineGains.MAX_SECONDS)
	local qiGained = math.floor(OfflineGains.getQiPerSecond(profile) * elapsed * OfflineGains.EFFICIENCY)
	return qiGained, elapsed
end

local function formatDuration(seconds: number): string
	local hours = math.floor(seconds / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	if hours > 0 then
		return `{hours}h {minutes}m`
	end
	return `{math.max(minutes, 1)}m`
end

local function formatNumber(value: number): string
	local text = tostring(math.floor(value))
	local formatted = string.reverse((string.gsub(string.reverse(text), "(%d%d%d)", "%1,")))
	return (string.gsub(formatted, "^,", ""))
end

function OfflineGains.buildSummary(qiGained: number, elapsed: number): Summary?
	if qiGained <= 0 or elapsed < OfflineGains.MIN_SUMMARY_SECONDS then
		return nil
	end
	local capped = if elapsed >= OfflineGains.MAX_SECONDS then " (seclusion is limited to 8h)" else ""
	return {
		title = "You cultivated in seclusion",
		text = `Away {formatDuration(elapsed)}{capped}. Your meridians gathered {formatNumber(qiGained)} Qi.`,
	}
end

return OfflineGains
