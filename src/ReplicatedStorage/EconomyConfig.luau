--!strict

-- Spirit Iron: the gear-material currency. Earned from arena victories (idle mob waves and story stage
-- clears), spent on forging and refining gear (see GearConfig). Display copy shared by GearPanel.

local EconomyConfig = {
	CURRENCY_NAME = "Spirit Iron",
	CURRENCY_HANZI = "鐵",
	-- Player attribute mirroring the live balance for any HUD that wants it.
	BALANCE_ATTRIBUTE = "MurimSpiritIron",
}

-- Spirit Iron for winning one idle mob wave at `stage`.
function EconomyConfig.getWaveReward(stage: number): number
	return 3 + math.floor(math.max(stage, 1) / 2)
end

-- Spirit Iron for clearing a story stage; first clears pay much more than repeats.
function EconomyConfig.getStageClearReward(stage: number, firstClear: boolean): number
	local s = math.max(stage, 1)
	return if firstClear then 60 + 15 * s else 15 + 3 * s
end

return EconomyConfig
