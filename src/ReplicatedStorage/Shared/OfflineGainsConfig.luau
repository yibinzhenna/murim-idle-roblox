--!strict

-- Shared tuning and payload shape for offline ("seclusion") cultivation.
-- The server computes and applies gains; clients only render the summary they receive.

export type Summary = {
	title: string,
	text: string,
	elapsedSeconds: number,
	qiGained: number,
	capped: boolean,
	efficiency: number,
}

local OfflineGainsConfig = {
	MAX_SECONDS = 8 * 60 * 60,
	EFFICIENCY = 0.5,
	-- Shorter absences still earn Qi but do not show the welcome-back panel.
	MIN_SUMMARY_SECONDS = 60,

	REMOTES_FOLDER_NAME = "PersistenceRemotes",
	SUMMARY_REMOTE_NAME = "OfflineSummary",
}

function OfflineGainsConfig.formatDuration(seconds: number): string
	local hours = math.floor(seconds / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	if hours > 0 then
		return `{hours}h {minutes}m`
	end
	return `{math.max(minutes, 1)}m`
end

function OfflineGainsConfig.formatNumber(value: number): string
	local text = tostring(math.floor(value))
	local formatted = string.reverse((string.gsub(string.reverse(text), "(%d%d%d)", "%1,")))
	return (string.gsub(formatted, "^,", ""))
end

return OfflineGainsConfig
