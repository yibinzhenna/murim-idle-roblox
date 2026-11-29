--!strict

-- Server-side offline cultivation: passive Qi at reduced efficiency for time spent away, capped.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
local OfflineGainsConfig = require(ReplicatedStorage.Shared.OfflineGainsConfig)
local Realms = require(ReplicatedStorage.Shared.Realms)
local SectConfig = require(ReplicatedStorage.Shared.SectConfig)
local Summons = require(ReplicatedStorage.Shared.Summons)

local ProfileSchema = require(script.Parent.ProfileSchema)

export type Summary = OfflineGainsConfig.Summary

local OfflineGains = {
	MAX_SECONDS = OfflineGainsConfig.MAX_SECONDS,
	EFFICIENCY = OfflineGainsConfig.EFFICIENCY,
	MIN_SUMMARY_SECONDS = OfflineGainsConfig.MIN_SUMMARY_SECONDS,
}

-- Mirrors CultivationService's passive rate: realm passive Qi/s * best manual * companion bonus,
-- plus the flat Qi/s from assigned sect disciples.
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
		+ SectConfig.getQiPerSecond(profile.sect)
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

function OfflineGains.buildSummary(qiGained: number, elapsed: number): Summary?
	if qiGained <= 0 or elapsed < OfflineGains.MIN_SUMMARY_SECONDS then
		return nil
	end
	local capped = elapsed >= OfflineGains.MAX_SECONDS
	local capNote = if capped
		then ` (seclusion is limited to {OfflineGainsConfig.formatDuration(OfflineGains.MAX_SECONDS)})`
		else ""
	local away = OfflineGainsConfig.formatDuration(elapsed)
	local gathered = OfflineGainsConfig.formatNumber(qiGained)
	return {
		title = "You cultivated in seclusion",
		text = `Away {away}{capNote}. Your meridians gathered {gathered} Qi.`,
		elapsedSeconds = elapsed,
		qiGained = qiGained,
		capped = capped,
		efficiency = OfflineGains.EFFICIENCY,
	}
end

return OfflineGains
