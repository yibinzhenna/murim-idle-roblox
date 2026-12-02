--!strict

-- Pill recipes: herbs + Coins at the furnace. A pill either grants a timed Qi/sec multiplier ("buff")
-- or a one-time Qi grant worth `qiGrantSeconds` of the current realm's passive Qi ("qi").

export type Pill = {
	id: string,
	name: string,
	glyph: string,
	rarity: string,
	-- Display only: the flame the furnace shows while refining, a key of AlchemyCinematic.FIRES.
	fire: string,
	herbs: { [string]: number },
	coins: number,
	effect: string,
	multiplier: number?,
	durationSeconds: number?,
	qiGrantSeconds: number?,
}

local PillConfig = {
	-- Most pills of one kind a player can hold.
	MAX_HELD = 99,
	-- Repeat doses extend a buff, up to this much remaining time.
	MAX_BUFF_SECONDS = 60 * 60,

	Effects = {
		Buff = "buff",
		Qi = "qi",
	},
}

PillConfig.List = {
	{
		id = "qi_gathering_pill",
		name = "Qi Gathering Pill",
		glyph = "聚",
		rarity = "common",
		fire = "wen",
		herbs = { dew_grass = 10 },
		coins = 40,
		effect = PillConfig.Effects.Buff,
		multiplier = 1.5,
		durationSeconds = 10 * 60,
	},
	{
		id = "clear_meridian_pill",
		name = "Clear Meridian Pill",
		glyph = "通",
		rarity = "rare",
		fire = "wen",
		herbs = { dew_grass = 20, jade_lotus = 5 },
		coins = 120,
		effect = PillConfig.Effects.Qi,
		qiGrantSeconds = 15 * 60,
	},
	{
		id = "jade_marrow_pill",
		name = "Jade Marrow Pill",
		glyph = "髓",
		rarity = "epic",
		fire = "wu",
		herbs = { jade_lotus = 10, crimson_ginseng = 4 },
		coins = 300,
		effect = PillConfig.Effects.Buff,
		multiplier = 2,
		durationSeconds = 15 * 60,
	},
	{
		id = "heavens_breath_elixir",
		name = "Heaven's Breath Elixir",
		glyph = "天",
		rarity = "legendary",
		fire = "wu",
		herbs = { crimson_ginseng = 6, moonlit_lingzhi = 2 },
		coins = 800,
		effect = PillConfig.Effects.Buff,
		multiplier = 3,
		durationSeconds = 10 * 60,
	},
} :: { Pill }

local byId: { [string]: Pill } = {}
for _, pill in PillConfig.List do
	byId[pill.id] = pill
end

function PillConfig.get(pillId: string): Pill?
	return byId[pillId]
end

function PillConfig.isBuff(pillId: string): boolean
	local pill = byId[pillId]
	return pill ~= nil and pill.effect == PillConfig.Effects.Buff
end

-- Active buffs do not stack: the strongest unexpired one applies. `buffs` maps pillId -> expiresAt (os.time).
function PillConfig.getMultiplier(buffs: { [string]: number }, now: number): number
	local best = 1
	for pillId, expiresAt in buffs do
		local pill = byId[pillId]
		if pill and pill.multiplier and expiresAt > now and pill.multiplier > best then
			best = pill.multiplier
		end
	end
	return best
end

return PillConfig
