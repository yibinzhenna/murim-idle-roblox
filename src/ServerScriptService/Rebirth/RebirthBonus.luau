--!strict

-- Live Dao Seal multiplier per player, set only by RebirthService. StageService scales idle spoils with `get`,
-- HeroLineupService scales team stats with `applyToTeam`, and both re-publish through `onChanged`.
-- Kept free of service requires so StageService can read it without a cycle through RebirthService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BondConfig = require(ReplicatedStorage.BondConfig)
local HeroRoster = require(ReplicatedStorage.HeroRoster)
local RebirthConfig = require(ReplicatedStorage.RebirthConfig)

local RebirthBonus = {}

local multipliers: { [Player]: number } = {}
local listeners: { (Player) -> () } = {}

function RebirthBonus.get(player: Player): number
	return multipliers[player] or 1
end

function RebirthBonus.set(player: Player, multiplier: number)
	local value = if multiplier == multiplier and multiplier >= 1 and multiplier < math.huge then multiplier else 1
	if (multipliers[player] or 1) == value then
		multipliers[player] = value
		return
	end
	multipliers[player] = value
	for _, listener in listeners do
		task.spawn(listener, player)
	end
end

function RebirthBonus.clear(player: Player)
	multipliers[player] = nil
end

function RebirthBonus.onChanged(listener: (Player) -> ())
	table.insert(listeners, listener)
end

-- Scales each hero's ATK/HP/DEF in place and recomputes the team totals and CP.
function RebirthBonus.applyToTeam(player: Player, result: BondConfig.TeamResult)
	local multiplier = RebirthBonus.get(player)
	if multiplier == 1 then
		return
	end
	local cp = 0
	local teamStats = result.stats :: any
	for _, stats in result.heroStats do
		local heroStats = stats :: any
		for _, stat in RebirthConfig.SCALED_STATS do
			local before: number = heroStats[stat]
			local after = math.min(math.floor(before * multiplier + 0.5), RebirthConfig.MAX_SCALED_STAT)
			heroStats[stat] = after
			teamStats[stat] += after - before
		end
		cp += HeroRoster.computeCP(stats)
	end
	result.cp = cp
end

return RebirthBonus
