--!strict

-- Converts the active lineup (bond-adjusted HeroRoster stats) into BattleConfig.UnitTemplate entries
-- in formation order, so AutoBattleService fights with the player's heroes through its existing
-- squad path (BattleConfig.buildSquad still applies the arena squad-level multiplier on top).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroRoster = require(ReplicatedStorage.HeroRoster)

export type BattleEntry = {
	id: string,
	name: string,
	faction: string,
	weapon: string,
	role: string,
	hp: number,
	atk: number,
	def: number,
	spd: number,
}

local LineupBattleSquad = {}

-- HeroRoster stats run about 2x the arena's starter scale; this maps the default five starters at
-- Lv 1 (with their bonds) to roughly the power of BattleConfig.StarterSquad.
LineupBattleSquad.STAT_SCALE = { ATK = 0.45, HP = 0.55, DEF = 0.35, SPD = 0.8 }

local FACTION_PALETTE: { [string]: string } = {
	MountHua = "jade",
	Wudang = "azure",
	Tang = "crimson",
	Blood = "blood",
}

local WEAPONS: { [string]: string } = {
	Jian = "sword",
	Spear = "spear",
	Guandao = "guandao",
	Fan = "fan",
	Needles = "bow",
	Saber = "saber",
	Staff = "staff",
	Claw = "fists",
	Chain = "fists",
}

local ROLES: { [string]: string } = {
	Bastion = "guardian",
	Swift = "striker",
	Command = "striker",
	Arcane = "support",
}

local function scaled(value: number, factor: number): number
	return math.max(1, math.floor(value * factor))
end

-- `heroIds` is the team in slot order ("" for empty); `heroStats` holds bond-adjusted stats per hero.
function LineupBattleSquad.build(heroIds: { string }, heroStats: { [string]: HeroRoster.Stats }): { BattleEntry }
	local squad: { BattleEntry } = {}
	for _, heroId in heroIds do
		local hero = HeroRoster.getHero(heroId)
		local stats = heroStats[heroId]
		if hero and stats then
			local scale = LineupBattleSquad.STAT_SCALE
			table.insert(squad, {
				id = hero.id,
				name = hero.name,
				faction = FACTION_PALETTE[hero.faction] or "jade",
				weapon = WEAPONS[hero.visual.weapon] or "sword",
				role = if hero.visual.weapon == "Needles" then "ranged" else ROLES[hero.style] or "striker",
				hp = scaled(stats.HP, scale.HP),
				atk = scaled(stats.ATK, scale.ATK),
				def = scaled(stats.DEF, scale.DEF),
				spd = scaled(stats.SPD, scale.SPD),
			})
		end
	end
	return squad
end

return LineupBattleSquad
