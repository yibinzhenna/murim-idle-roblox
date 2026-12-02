--!strict

--[[
	Pill refining cinematic (丹成) of the Alchemy Pavilion: the timeline, as data. Pure Luau (no Roblox APIs),
	so tools/verify/alchemycinematic.luau runs it headless; StarterPlayerScripts/AlchemyFurnaceFX draws what
	it describes on the bronze 鼎 furnace.

	Display only. The inputs are the grade and flame of the pill the server just made (the `refine` part of
	its AlchemySync notice); nothing here picks a result or is sent anywhere.

	  build(input)            { beats = { { t, kind, params } }, duration, skipAfter, tier, grade, fire }
	  luminanceTimes(spec)    when the furnace stage brightens (flash / burst beats), for the 3 Hz check

	Full motion (about 4 to 7s): herbs fly in -> fire (文火 / 武火) -> qi wisps -> N lid rattles ->
	(top grade only) golden 丹雷 crackles -> the pill bursts out with its halo -> 丹成 stamp -> name card
	-> fade. Rarer pills rattle longer, glow wider and throw more sparks.
	ReduceMotion (about 3.7s): calm fire -> the pill fades in -> stamp -> card -> fade. Nothing flies,
	rattles, flashes or crackles.
]]

local AlchemyCinematic = {}

export type BeatKind =
	"cue"
	| "herbs"
	| "fire"
	| "smoke"
	| "rattle"
	| "thunder"
	| "flash"
	| "burst"
	| "reveal"
	| "sparks"
	| "stamp"
	| "card"
	| "fade"

export type Beat = { t: number, kind: BeatKind, params: { [string]: any } }

-- How big the flourish is for one pill grade.
export type Tier = {
	rattles: number,
	wisps: number,
	sparks: number,
	-- Golden 丹雷 crackles before the pill bursts out; 0 for every grade but the top one.
	thunder: number,
	-- Halo size, as a multiple of the common pill's.
	halo: number,
}

export type Label = { hanzi: string, name: string }

export type Spec = {
	beats: { Beat },
	duration: number,
	-- A tap before this many seconds is ignored.
	skipAfter: number,
	reduceMotion: boolean,
	rarity: string,
	tier: Tier,
	grade: Label,
	fire: Label,
	fireId: string,
}

export type Input = {
	-- Pill grade and flame, as the server sent them. Unknown values fall back to the plainest.
	rarity: any,
	fire: any,
	reduceMotion: boolean,
	phone: boolean,
}

AlchemyCinematic.DEFAULT_RARITY = "common"
AlchemyCinematic.TIERS = {
	common = { rattles = 2, wisps = 3, sparks = 6, thunder = 0, halo = 1 },
	rare = { rattles = 3, wisps = 4, sparks = 8, thunder = 0, halo = 1.2 },
	epic = { rattles = 4, wisps = 5, sparks = 10, thunder = 0, halo = 1.45 },
	legendary = { rattles = 5, wisps = 6, sparks = 14, thunder = 3, halo = 1.8 },
} :: { [string]: Tier }

-- Pill grade names shown on the card, by PillConfig rarity.
AlchemyCinematic.GRADES = {
	common = { hanzi = "凡品", name = "Mortal Grade" },
	rare = { hanzi = "上品", name = "Fine Grade" },
	epic = { hanzi = "極品", name = "Supreme Grade" },
	legendary = { hanzi = "仙品", name = "Immortal Grade" },
} :: { [string]: Label }

-- The two flames of the furnace, by PillConfig `fire`.
AlchemyCinematic.DEFAULT_FIRE = "wen"
AlchemyCinematic.FIRES = {
	wen = { hanzi = "文火", name = "Gentle Flame" },
	wu = { hanzi = "武火", name = "Fierce Flame" },
} :: { [string]: Label }

AlchemyCinematic.STAMP = { hanzi = "丹成", name = "Pill Formed" } :: Label
AlchemyCinematic.THUNDER = { hanzi = "丹雷", name = "Pill Thunder" } :: Label

-- Photosensitivity: the stage never brightens more often than this.
AlchemyCinematic.MAX_FLASH_HZ = 3
AlchemyCinematic.MIN_GAP = 0.4
AlchemyCinematic.SKIP_AFTER = 1
AlchemyCinematic.MIN_SECONDS = 3
AlchemyCinematic.MAX_SECONDS = 7
-- Phones draw at most this many wisps / sparks (mobile instance and overdraw budget).
AlchemyCinematic.PHONE_WISPS = 3
AlchemyCinematic.PHONE_SPARKS = 8

local FIRST_RATTLE = 0.9
local RATTLE_GAP = 0.4
local HOLD_SECONDS = 1.6
local FADE_SECONDS = 0.5
local FLASH_ALPHA = { first = 0.18, last = 0.32 }

function AlchemyCinematic.rarityOf(rarity: any): string
	if type(rarity) == "string" and AlchemyCinematic.TIERS[rarity] then
		return rarity
	end
	return AlchemyCinematic.DEFAULT_RARITY
end

function AlchemyCinematic.fireOf(fire: any): string
	if type(fire) == "string" and AlchemyCinematic.FIRES[fire] then
		return fire
	end
	return AlchemyCinematic.DEFAULT_FIRE
end

function AlchemyCinematic.build(input: Input): Spec
	local still = input.reduceMotion == true
	local phone = input.phone == true
	local rarity = AlchemyCinematic.rarityOf(input.rarity)
	local fireId = AlchemyCinematic.fireOf(input.fire)
	local tier = AlchemyCinematic.TIERS[rarity]
	local beats: { Beat } = {}
	local function beat(t: number, kind: BeatKind, params: { [string]: any }?)
		table.insert(beats, { t = t, kind = kind, params = params or {} })
	end

	local duration: number
	if still then
		beat(0, "fire", { fire = fireId, calm = true })
		beat(0, "cue", { name = "loot_collect" })
		beat(0.5, "reveal", { seconds = 0.5, halo = tier.halo })
		beat(0.9, "stamp", { seconds = 0.5, slam = false })
		beat(0.9, "cue", { name = "gong" })
		beat(1.2, "card", { seconds = 0.4 })
		beat(3.2, "fade", { seconds = FADE_SECONDS })
		duration = 3.2 + FADE_SECONDS
	else
		local wisps = if phone then math.min(tier.wisps, AlchemyCinematic.PHONE_WISPS) else tier.wisps
		local sparks = if phone then math.min(tier.sparks, AlchemyCinematic.PHONE_SPARKS) else tier.sparks
		local last = FIRST_RATTLE + (tier.rattles - 1) * RATTLE_GAP

		beat(0, "herbs", { seconds = 0.45, stagger = 0.1 })
		beat(0, "cue", { name = "loot_collect" })
		beat(0.5, "fire", { fire = fireId, calm = false })
		beat(0.6, "smoke", { count = wisps, seconds = last + 0.4 })
		for index = 1, tier.rattles do
			local power = if tier.rattles > 1 then (index - 1) / (tier.rattles - 1) else 1
			beat(FIRST_RATTLE + (index - 1) * RATTLE_GAP, "rattle", { index = index, power = power, seconds = 0.3 })
		end
		for index = 1, tier.thunder do
			local power = if tier.thunder > 1 then (index - 1) / (tier.thunder - 1) else 1
			last += AlchemyCinematic.MIN_GAP
			beat(last, "thunder", { index = index, power = power })
			beat(last, "flash", {
				alpha = FLASH_ALPHA.first + (FLASH_ALPHA.last - FLASH_ALPHA.first) * power,
				seconds = 0.2,
			})
			beat(last, "cue", { name = "thunder" })
		end
		local burst = last + 0.45
		beat(burst, "burst", { seconds = 0.45, halo = tier.halo })
		beat(burst, "cue", { name = "summon_reveal" })
		beat(burst + 0.05, "sparks", { count = sparks, seconds = 0.9, golden = tier.thunder > 0 })
		beat(burst + 0.35, "stamp", { seconds = 0.25, slam = true })
		beat(burst + 0.35, "cue", { name = "gong" })
		beat(burst + 0.6, "card", { seconds = 0.3 })
		beat(burst + 0.6 + HOLD_SECONDS, "fade", { seconds = FADE_SECONDS })
		duration = burst + 0.6 + HOLD_SECONDS + FADE_SECONDS
	end
	table.sort(beats, function(a: Beat, b: Beat): boolean
		return a.t < b.t
	end)

	return {
		beats = beats,
		duration = duration,
		skipAfter = AlchemyCinematic.SKIP_AFTER,
		reduceMotion = still,
		rarity = rarity,
		tier = tier,
		grade = AlchemyCinematic.GRADES[rarity],
		fire = AlchemyCinematic.FIRES[fireId],
		fireId = fireId,
	}
end

-- Times at which the furnace stage brightens.
function AlchemyCinematic.luminanceTimes(spec: Spec): { number }
	local times: { number } = {}
	for _, entry in spec.beats do
		if entry.kind == "flash" or entry.kind == "burst" then
			table.insert(times, entry.t)
		end
	end
	return times
end

return AlchemyCinematic
