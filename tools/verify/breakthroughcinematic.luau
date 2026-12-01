--[[
	Headless test of the Heavenly Tribulation breakthrough cinematic's timeline (run with Lune from the
	repo root):

	  lune run tools/verify/breakthroughcinematic.luau

	Shared/BreakthroughCinematic and Shared/Realms are pure Luau (no Roblox APIs), so both are loaded
	straight from source. For every breakthrough in the config, on desktop and phone, with and without
	ReduceMotion, it checks beat order, total length, the skip window, that ReduceMotion has no strike /
	flash / shake / burst, that the screen never brightens faster than 3 Hz, and that the seal and the
	stat gains are exactly what Shared/Realms says. Drawing is covered by smoke.luau.
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local function load(name: string): any
	return luau.load(fs.readFile(`src/ReplicatedStorage/Shared/{name}.luau`), { debugName = name })()
end
local Realms = load("Realms")
local Cinematic = load("BreakthroughCinematic")

local failures: { string } = {}
local checks = 0
local function check(condition: any, message: string)
	checks += 1
	if not condition then
		table.insert(failures, message)
	end
end
local function equal(actual: any, expected: any, what: string)
	check(actual == expected, `{what}: got "{tostring(actual)}", expected "{tostring(expected)}"`)
end

local KINDS = {
	darken = true,
	clouds = true,
	strike = true,
	flash = true,
	shake = true,
	cue = true,
	vortex = true,
	burst = true,
	seal = true,
	plaque = true,
	motes = true,
	fade = true,
}
-- Cues the timeline may ask AudioManager for; all exist in AudioConfig (some silent, id 0).
local CUES = { breakthrough = true, gong = true, thunder = true }
local audioSource = fs.readFile("src/ReplicatedStorage/AudioConfig.luau")
for name in CUES do
	check(string.find(audioSource, `\n\t{name} = cue%(`) ~= nil, `AudioConfig has no "{name}" cue`)
end

local function count(spec: any, kind: string): number
	local total = 0
	for _, beat in spec.beats do
		if beat.kind == kind then
			total += 1
		end
	end
	return total
end
local function first(spec: any, kind: string): any
	for _, beat in spec.beats do
		if beat.kind == kind then
			return beat
		end
	end
	return nil
end

local function build(fromIndex: number, toIndex: number, reduceMotion: boolean, phone: boolean): any
	return Cinematic.build({
		fromRealm = Realms[fromIndex],
		toRealm = Realms[toIndex],
		toIndex = toIndex,
		gains = Cinematic.gains(Realms[fromIndex], Realms[toIndex]),
		reduceMotion = reduceMotion,
		phone = phone,
	})
end

-- The tier table stays small and inside the limits.
local tiers = 0
for index, tier in Cinematic.TIERS do
	tiers += 1
	check(Realms[index] ~= nil, `tier {index} is not a realm in Shared/Realms`)
	check(
		tier.strikes >= Cinematic.MIN_STRIKES and tier.strikes <= Cinematic.MAX_STRIKES,
		`tier {index} has {tier.strikes} strikes`
	)
	check(tier.glow == "jade" or tier.glow == "violet", `tier {index} glow is {tostring(tier.glow)}`)
end
check(tiers <= #Realms, "more tiers than realms")
equal(Cinematic.DEFAULT_TIER.strikes, 3, "default strike count")
check(Cinematic.MAX_FLASH_HZ <= 3, "flash rate limit is above 3 Hz")
check(1 / Cinematic.MIN_STRIKE_GAP <= Cinematic.MAX_FLASH_HZ, "the minimum strike gap allows more than 3 Hz")

for toIndex = 2, #Realms do
	local from, to = Realms[toIndex - 1], Realms[toIndex]
	for _, phone in { false, true } do
		for _, still in { false, true } do
			local spec = build(toIndex - 1, toIndex, still, phone)
			local name = `{to.id} phone={phone} reduceMotion={still}`

			-- Beats: known kinds, in time order, inside the timeline, ending in the fade.
			local previous = 0
			for index, beat in spec.beats do
				check(KINDS[beat.kind], `{name}: beat {index} has unknown kind "{tostring(beat.kind)}"`)
				check(type(beat.params) == "table", `{name}: beat {index} has no params`)
				check(type(beat.t) == "number" and beat.t >= previous, `{name}: beat {index} is out of order`)
				check(beat.t <= spec.duration, `{name}: beat {index} starts after the end`)
				previous = beat.t
				if beat.kind == "cue" then
					check(CUES[beat.params.name], `{name}: unknown audio cue "{tostring(beat.params.name)}"`)
				end
			end
			equal(spec.beats[1].kind, "darken", `{name}: first beat`)
			equal(spec.beats[1].t, 0, `{name}: first beat time`)
			local fade = spec.beats[#spec.beats]
			equal(fade.kind, "fade", `{name}: last beat`)
			check(math.abs(fade.t + fade.params.seconds - spec.duration) < 1e-6, `{name}: the fade does not end it`)
			for _, kind in { "darken", "seal", "plaque", "fade" } do
				equal(count(spec, kind), 1, `{name}: {kind} beats`)
			end
			check(first(spec, "seal").t < first(spec, "plaque").t, `{name}: the plaque comes before the seal`)
			check(first(spec, "plaque").t + 1.5 <= fade.t, `{name}: the plaque is readable for under 1.5s`)

			check(
				spec.duration >= Cinematic.MIN_SECONDS and spec.duration <= Cinematic.MAX_SECONDS,
				`{name}: lasts {spec.duration}s, outside {Cinematic.MIN_SECONDS}-{Cinematic.MAX_SECONDS}s`
			)
			equal(spec.skipAfter, 1.5, `{name}: skip window`)
			check(spec.skipAfter < fade.t, `{name}: cannot be skipped before it ends`)

			-- Seal and gains come from the config, untouched.
			equal(spec.seal.hanzi, to.hanzi, `{name}: seal hanzi`)
			equal(spec.seal.english, to.name, `{name}: seal English name`)
			check(spec.seal.size >= (if phone then 60 else 120), `{name}: seal hanzi is {spec.seal.size}px`)
			check(spec.text.name >= Cinematic.MIN_TEXT_PIXELS, `{name}: realm name is {spec.text.name}px`)
			check(spec.text.gain >= Cinematic.MIN_TEXT_PIXELS, `{name}: gains are {spec.text.gain}px`)
			equal(#spec.gains, #Cinematic.GAIN_FIELDS, `{name}: gain lines`)
			for index, field in Cinematic.GAIN_FIELDS do
				local gain = spec.gains[index]
				equal(gain.id, field.id, `{name}: gain {index} field`)
				equal(gain.from, from[field.id], `{name}: {field.id} before`)
				equal(gain.to, to[field.id], `{name}: {field.id} after`)
				check(type(gain.label) == "string" and #gain.label >= 4, `{name}: gain {index} has no label`)
			end

			local times = Cinematic.luminanceTimes(spec)
			if still then
				-- ReduceMotion: a calm fade of the seal and plaque. Nothing shakes, flashes or flies.
				for _, kind in { "strike", "flash", "shake", "burst", "clouds", "vortex", "motes" } do
					equal(count(spec, kind), 0, `{name}: {kind} beats under ReduceMotion`)
				end
				equal(#times, 0, `{name}: screen brightenings under ReduceMotion`)
				equal(first(spec, "seal").params.slam, false, `{name}: the seal slams under ReduceMotion`)
			else
				local strikes = Cinematic.tierFor(toIndex).strikes
				equal(count(spec, "strike"), strikes, `{name}: strikes`)
				equal(count(spec, "flash"), strikes, `{name}: one flash per strike`)
				check(count(spec, "shake") >= strikes, `{name}: one shake per strike`)
				equal(count(spec, "burst"), 1, `{name}: burst beats`)
				equal(first(spec, "seal").params.slam, true, `{name}: the seal does not slam`)
				-- Escalation: each strike is at least as strong as the one before, the last the strongest.
				local power, alpha = -1, 0
				for _, beat in spec.beats do
					if beat.kind == "strike" then
						check(beat.params.power > power, `{name}: strike {beat.params.index} does not escalate`)
						power = beat.params.power
						check(beat.t < first(spec, "burst").t, `{name}: a strike lands after the burst`)
					elseif beat.kind == "flash" then
						check(beat.params.alpha >= alpha and beat.params.alpha <= 0.7, `{name}: flash strength`)
						alpha = beat.params.alpha
					elseif beat.kind == "shake" then
						check(beat.params.pixels > 0 and beat.params.pixels <= 12, `{name}: shake strength`)
					end
				end
				equal(power, 1, `{name}: last strike power`)
				check(first(spec, "vortex").t < first(spec, "burst").t, `{name}: the vortex follows the burst`)
				check(first(spec, "burst").t < first(spec, "seal").t, `{name}: the seal precedes the burst`)
				check(first(spec, "motes").t > first(spec, "seal").t, `{name}: motes precede the seal`)

				-- Photosensitivity: no two brightenings closer than 1/3 s, and no more than 3 in any second.
				for index = 2, #times do
					local gap = times[index] - times[index - 1]
					check(gap >= 1 / Cinematic.MAX_FLASH_HZ - 1e-6, `{name}: flashes {gap}s apart (over 3 Hz)`)
				end
				for index = 1, #times do
					local within = 0
					for other = index, #times do
						if times[other] - times[index] < 1 then
							within += 1
						end
					end
					check(within <= 3, `{name}: {within} flashes within one second`)
				end
			end
		end
	end
end

-- Later realms scale the storm from the tier table.
equal(count(build(1, 2, false, false), "strike"), 3, "an early realm has three strikes")
equal(first(build(1, 2, false, false), "strike").params.glow, "jade", "an early realm glows jade")
equal(first(build(#Realms - 1, #Realms, false, false), "strike").params.glow, "violet", "the last realm glows violet")
check(
	count(build(#Realms - 1, #Realms, false, false), "strike") >= count(build(1, 2, false, false), "strike"),
	"the last realm has fewer strikes than the first"
)
check(build(1, 2, false, true).seal.size < build(1, 2, false, false).seal.size, "phone seal is not smaller")

-- Bad input never invents numbers or breaks the timeline.
equal(#Cinematic.gains(nil, Realms[2]), 0, "no gains without a previous realm")
equal(#Cinematic.gains(Realms[1], { passiveQiPerSec = 0 / 0, meditateQiBonus = "9" }), 0, "nan / string gains")
equal(#Cinematic.gains(Realms[1], { passiveQiPerSec = math.huge, meditateQiBonus = 3 }), 1, "infinite gain is dropped")
for _, index in { 0, -2, 99, 2.5, 0 / 0, math.huge, "3", false } do
	equal(Cinematic.tierFor(index).strikes, Cinematic.DEFAULT_TIER.strikes, `tier for realm {tostring(index)}`)
	local spec = Cinematic.build({
		toRealm = Realms[2],
		toIndex = index :: any,
		gains = {},
		reduceMotion = false,
		phone = false,
	})
	check(spec.duration >= 4 and spec.duration <= 6, `duration for realm index {tostring(index)}`)
end
equal(Cinematic.formatNumber(1500), "1,500", "thousands")
equal(Cinematic.formatNumber(8), "8", "small number")
equal(Cinematic.formatNumber(0 / 0), "0", "nan number")
equal(Cinematic.formatNumber(1234567), "1,234,567", "millions")

print(`breakthroughcinematic: {checks} checks`)
if #failures > 0 then
	print(`breakthroughcinematic: {#failures} failure(s)`)
	for _, message in failures do
		print("  " .. message)
	end
	process.exit(1)
end
print("breakthroughcinematic: OK")
