--!strict

--[[
	Heavenly Tribulation breakthrough cinematic (天劫): the timeline, as data. Pure Luau (no Roblox APIs), so
	tools/verify/breakthroughcinematic.luau runs it headless; StarterPlayerScripts/BreakthroughCinematicFX
	draws what it describes.

	Display only. The inputs are two entries of Shared/Realms (the realm the server just moved the player
	out of and into); nothing here is sent anywhere or feeds back into cultivation.

	  gains(fromRealm, toRealm)   the stat lines on the plaque, read from the two realm entries
	  build(input)                { beats = { { t, kind, params } }, duration, skipAfter, seal, gains }
	  luminanceTimes(spec)        when the screen brightens (flash / burst beats), for the 3 Hz check

	Full motion (about 5.5s): darken -> clouds -> N strikes (each a bolt, a flash, a shake and a thunder
	cue) -> vortex -> burst -> seal slam -> plaque -> motes -> fade.
	ReduceMotion (about 4s): darken -> seal -> plaque -> fade. No strike, flash, shake, burst or drift.
]]

local BreakthroughCinematic = {}

-- The fields of a Shared/Realms entry this module reads.
export type RealmInfo = {
	name: string,
	hanzi: string,
	passiveQiPerSec: number,
	meditateQiBonus: number,
}

export type Gain = { id: string, label: string, from: number, to: number }

export type BeatKind =
	"darken"
	| "clouds"
	| "strike"
	| "flash"
	| "shake"
	| "cue"
	| "vortex"
	| "burst"
	| "seal"
	| "plaque"
	| "motes"
	| "fade"

export type Beat = { t: number, kind: BeatKind, params: { [string]: any } }

export type Glow = "jade" | "violet"

export type Spec = {
	beats: { Beat },
	duration: number,
	-- A tap before this many seconds is ignored.
	skipAfter: number,
	reduceMotion: boolean,
	seal: { hanzi: string, english: string, size: number },
	text: { name: number, gain: number },
	gains: { Gain },
}

export type Input = {
	fromRealm: RealmInfo?,
	toRealm: RealmInfo,
	-- Index of `toRealm` in Shared/Realms; picks the storm's tier.
	toIndex: number,
	gains: { Gain },
	reduceMotion: boolean,
	phone: boolean,
}

-- Storm per realm reached (index in Shared/Realms). Realms not listed get DEFAULT_TIER.
export type Tier = { strikes: number, glow: Glow }
BreakthroughCinematic.DEFAULT_TIER = { strikes = 3, glow = "jade" } :: Tier
BreakthroughCinematic.TIERS = {
	[6] = { strikes = 4, glow = "violet" },
	[7] = { strikes = 5, glow = "violet" },
} :: { [number]: Tier }

BreakthroughCinematic.MIN_STRIKES = 3
BreakthroughCinematic.MAX_STRIKES = 5
-- Photosensitivity: the screen never brightens more often than this.
BreakthroughCinematic.MAX_FLASH_HZ = 3
BreakthroughCinematic.MIN_STRIKE_GAP = 0.4
BreakthroughCinematic.SKIP_AFTER = 1.5
BreakthroughCinematic.MIN_SECONDS = 4
BreakthroughCinematic.MAX_SECONDS = 6
BreakthroughCinematic.MIN_TEXT_PIXELS = 15

BreakthroughCinematic.SEAL_SIZE = { desktop = 120, phone = 72 }
BreakthroughCinematic.NAME_SIZE = { desktop = 30, phone = 22 }
BreakthroughCinematic.GAIN_SIZE = { desktop = 22, phone = 17 }

-- Which realm fields the plaque lists, in order.
BreakthroughCinematic.GAIN_FIELDS = {
	{ id = "passiveQiPerSec", label = "Qi per second" },
	{ id = "meditateQiBonus", label = "Meditation Qi" },
}

local FIRST_STRIKE = 0.9
local STRIKE_WINDOW = 1.2
local FLASH_SECONDS = 0.22
local FADE_SECONDS = 0.6
-- Strike strength grows from the first bolt to the last.
local SHAKE_PIXELS = { first = 4, last = 10 }
local FLASH_ALPHA = { first = 0.35, last = 0.6 }

local function finite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

local function lerp(range: { first: number, last: number }, alpha: number): number
	return range.first + (range.last - range.first) * alpha
end

function BreakthroughCinematic.tierFor(toIndex: any): Tier
	return (if finite(toIndex) then BreakthroughCinematic.TIERS[toIndex] else nil) or BreakthroughCinematic.DEFAULT_TIER
end

-- One line per listed field that both realms carry as a finite number; nothing is computed beyond that.
function BreakthroughCinematic.gains(fromRealm: any, toRealm: any): { Gain }
	local list: { Gain } = {}
	if type(fromRealm) ~= "table" or type(toRealm) ~= "table" then
		return list
	end
	for _, field in BreakthroughCinematic.GAIN_FIELDS do
		local from, to = fromRealm[field.id], toRealm[field.id]
		if finite(from) and finite(to) then
			table.insert(list, { id = field.id, label = field.label, from = from, to = to })
		end
	end
	return list
end

function BreakthroughCinematic.build(input: Input): Spec
	local phone = input.phone == true
	local still = input.reduceMotion == true
	local size = if phone then "phone" else "desktop"
	local beats: { Beat } = {}
	local function beat(t: number, kind: BeatKind, params: { [string]: any }?)
		table.insert(beats, { t = t, kind = kind, params = params or {} })
	end

	local duration: number
	if still then
		beat(0, "darken", { seconds = 0.8 })
		beat(0, "cue", { name = "breakthrough" })
		beat(0.6, "seal", { seconds = 0.6, slam = false })
		beat(0.6, "cue", { name = "gong" })
		beat(1.1, "plaque", { seconds = 0.5 })
		beat(3.6, "fade", { seconds = FADE_SECONDS })
		duration = 3.6 + FADE_SECONDS
	else
		local tier = BreakthroughCinematic.tierFor(input.toIndex)
		local strikes =
			math.clamp(math.floor(tier.strikes), BreakthroughCinematic.MIN_STRIKES, BreakthroughCinematic.MAX_STRIKES)
		local gap = math.max(BreakthroughCinematic.MIN_STRIKE_GAP, STRIKE_WINDOW / (strikes - 1))
		local lastStrike = FIRST_STRIKE + (strikes - 1) * gap
		local burst = lastStrike + 0.7

		beat(0, "darken", { seconds = 0.6 })
		beat(0, "cue", { name = "breakthrough" })
		beat(0.15, "clouds", { seconds = 0.9 })
		for index = 1, strikes do
			local t = FIRST_STRIKE + (index - 1) * gap
			local power = (index - 1) / (strikes - 1)
			beat(t, "strike", { index = index, power = power, branches = index, glow = tier.glow })
			beat(t, "flash", { alpha = lerp(FLASH_ALPHA, power), seconds = FLASH_SECONDS })
			beat(t, "shake", { pixels = math.round(lerp(SHAKE_PIXELS, power)), seconds = 0.25 })
			beat(t, "cue", { name = "thunder" })
		end
		beat(FIRST_STRIKE + 0.3, "vortex", { seconds = burst - FIRST_STRIKE - 0.3, glow = tier.glow })
		beat(burst, "burst", { seconds = 0.5 })
		beat(burst + 0.1, "seal", { seconds = 0.28, slam = true })
		beat(burst + 0.1, "cue", { name = "gong" })
		beat(burst + 0.38, "shake", { pixels = SHAKE_PIXELS.last, seconds = 0.3 })
		beat(burst + 0.5, "plaque", { seconds = 0.35 })
		beat(burst + 0.6, "motes", { seconds = 1.8 })
		beat(burst + 2, "fade", { seconds = FADE_SECONDS })
		duration = burst + 2 + FADE_SECONDS
	end
	table.sort(beats, function(a: Beat, b: Beat): boolean
		return a.t < b.t
	end)

	local realm = input.toRealm
	return {
		beats = beats,
		duration = duration,
		skipAfter = BreakthroughCinematic.SKIP_AFTER,
		reduceMotion = still,
		seal = { hanzi = realm.hanzi, english = realm.name, size = BreakthroughCinematic.SEAL_SIZE[size] },
		text = { name = BreakthroughCinematic.NAME_SIZE[size], gain = BreakthroughCinematic.GAIN_SIZE[size] },
		gains = input.gains,
	}
end

-- Times at which the whole screen brightens.
function BreakthroughCinematic.luminanceTimes(spec: Spec): { number }
	local times: { number } = {}
	for _, entry in spec.beats do
		if entry.kind == "flash" or entry.kind == "burst" then
			table.insert(times, entry.t)
		end
	end
	return times
end

-- "8", "1,500": plaque numerals, rounded to whole numbers.
function BreakthroughCinematic.formatNumber(value: any): string
	if not finite(value) then
		return "0"
	end
	local digits = tostring(math.round(math.abs(value)))
	while true do
		local replaced, count = string.gsub(digits, "^(%d+)(%d%d%d)", "%1,%2")
		digits = replaced
		if count == 0 then
			break
		end
	end
	return if value < 0 and digits ~= "0" then "-" .. digits else digits
end

return BreakthroughCinematic
