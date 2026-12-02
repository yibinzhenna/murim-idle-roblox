--[[
	Headless test of the Alchemy Pavilion's pill refining cinematic timeline (run with Lune from the repo
	root):

	  lune run tools/verify/alchemycinematic.luau

	Shared/AlchemyCinematic is pure Luau (no Roblox APIs), so it is loaded straight from source and checked
	against the pills in Shared/PillConfig. For every pill, on desktop and phone, with and without
	ReduceMotion, it checks beat order, total length, the skip window, that ReduceMotion has nothing that
	flies, rattles, flashes or crackles, that the stage never brightens faster than 3 Hz, that rarer pills
	get the bigger flourish and that only the top grade gets 丹雷. Drawing is covered by smoke.luau.
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local SHARED = "src/ReplicatedStorage/Shared/"
local Cinematic = luau.load(fs.readFile(SHARED .. "AlchemyCinematic.luau"), { debugName = "AlchemyCinematic" })()
local PillConfig = luau.load(fs.readFile(SHARED .. "PillConfig.luau"), { debugName = "PillConfig" })()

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

local KINDS = {}
for _, kind in
	{
		"cue",
		"herbs",
		"fire",
		"smoke",
		"rattle",
		"thunder",
		"flash",
		"burst",
		"reveal",
		"sparks",
		"stamp",
		"card",
		"fade",
	}
do
	KINDS[kind] = true
end
-- Cues the timeline may ask AudioManager for; all exist in AudioConfig (some silent).
local CUES = { loot_collect = true, summon_reveal = true, gong = true, thunder = true }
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
local function build(rarity: any, fire: any, reduceMotion: boolean, phone: boolean): any
	return Cinematic.build({ rarity = rarity, fire = fire, reduceMotion = reduceMotion, phone = phone })
end

-- Every pill's display fields have a flourish, a grade name and a flame behind them.
local rarities: { string } = {}
for _, pill in PillConfig.List do
	check(Cinematic.TIERS[pill.rarity] ~= nil, `{pill.id}: rarity "{pill.rarity}" has no flourish tier`)
	check(Cinematic.GRADES[pill.rarity] ~= nil, `{pill.id}: rarity "{pill.rarity}" has no grade name`)
	check(Cinematic.FIRES[pill.fire] ~= nil, `{pill.id}: fire "{tostring(pill.fire)}" is not 文火 / 武火`)
	if not table.find(rarities, pill.rarity) then
		table.insert(rarities, pill.rarity)
	end
end
for _, labels in { Cinematic.GRADES, Cinematic.FIRES, { Cinematic.STAMP, Cinematic.THUNDER } } do
	for key, label in labels do
		check(#label.hanzi == 6 and #label.name >= 4, `label {tostring(key)} needs two hanzi and an English name`)
	end
end
equal(Cinematic.STAMP.hanzi, "丹成", "stamp")
equal(Cinematic.THUNDER.hanzi, "丹雷", "thunder name")
check(Cinematic.MAX_FLASH_HZ <= 3, "flash rate limit is above 3 Hz")
check(1 / Cinematic.MIN_GAP <= Cinematic.MAX_FLASH_HZ, "the minimum gap allows more than 3 Hz")

for _, pill in PillConfig.List do
	for _, phone in { false, true } do
		for _, still in { false, true } do
			local spec = build(pill.rarity, pill.fire, still, phone)
			local name = `{pill.id} phone={phone} reduceMotion={still}`
			local tier = Cinematic.TIERS[pill.rarity]

			local previous = 0
			for index, beat in spec.beats do
				check(KINDS[beat.kind], `{name}: beat {index} has unknown kind "{tostring(beat.kind)}"`)
				check(type(beat.params) == "table", `{name}: beat {index} has no params`)
				check(type(beat.t) == "number" and beat.t >= previous, `{name}: beat {index} is out of order`)
				previous = beat.t
				if beat.kind == "cue" then
					check(CUES[beat.params.name], `{name}: unknown audio cue "{tostring(beat.params.name)}"`)
				end
			end
			equal(spec.beats[1].t, 0, `{name}: first beat time`)
			local fade = spec.beats[#spec.beats]
			equal(fade.kind, "fade", `{name}: last beat`)
			check(math.abs(fade.t + fade.params.seconds - spec.duration) < 1e-6, `{name}: the fade does not end it`)
			check(
				spec.duration >= Cinematic.MIN_SECONDS and spec.duration <= Cinematic.MAX_SECONDS,
				`{name}: lasts {spec.duration}s, outside {Cinematic.MIN_SECONDS}-{Cinematic.MAX_SECONDS}s`
			)
			check(spec.skipAfter <= 1.5 and spec.skipAfter < fade.t, `{name}: skip window`)
			for _, kind in { "fire", "stamp", "card", "fade" } do
				equal(count(spec, kind), 1, `{name}: {kind} beats`)
			end
			check(first(spec, "stamp").t < first(spec, "card").t, `{name}: the card comes before the stamp`)
			check(first(spec, "card").t + 1.5 <= fade.t, `{name}: the card is readable for under 1.5s`)
			equal(spec.rarity, pill.rarity, `{name}: grade`)
			equal(spec.grade, Cinematic.GRADES[pill.rarity], `{name}: grade name`)
			equal(spec.fire, Cinematic.FIRES[pill.fire], `{name}: flame name`)
			equal(first(spec, "fire").params.fire, pill.fire, `{name}: flame`)

			local times = Cinematic.luminanceTimes(spec)
			if still then
				for _, kind in { "herbs", "smoke", "rattle", "thunder", "flash", "burst", "sparks" } do
					equal(count(spec, kind), 0, `{name}: {kind} beats under ReduceMotion`)
				end
				equal(#times, 0, `{name}: stage brightenings under ReduceMotion`)
				equal(count(spec, "reveal"), 1, `{name}: reveal beats`)
				equal(first(spec, "stamp").params.slam, false, `{name}: the stamp slams under ReduceMotion`)
				equal(first(spec, "fire").params.calm, true, `{name}: the fire flickers under ReduceMotion`)
			else
				equal(count(spec, "herbs"), 1, `{name}: herbs beats`)
				equal(count(spec, "burst"), 1, `{name}: burst beats`)
				equal(count(spec, "reveal"), 0, `{name}: reveal beats`)
				equal(count(spec, "rattle"), tier.rattles, `{name}: lid rattles`)
				equal(count(spec, "thunder"), tier.thunder, `{name}: 丹雷 crackles`)
				equal(count(spec, "flash"), tier.thunder, `{name}: one flash per crackle`)
				equal(first(spec, "stamp").params.slam, true, `{name}: the stamp does not slam`)
				local burst = first(spec, "burst").t
				check(first(spec, "herbs").t < first(spec, "fire").t, `{name}: fire before the herbs go in`)
				check(first(spec, "stamp").t > burst, `{name}: the stamp precedes the pill`)
				local power = -1
				for _, beat in spec.beats do
					if beat.kind == "rattle" then
						check(beat.params.power > power, `{name}: rattle {beat.params.index} does not escalate`)
						power = beat.params.power
					end
					if beat.kind == "rattle" or beat.kind == "thunder" then
						check(beat.t < burst, `{name}: a {beat.kind} lands after the burst`)
					elseif beat.kind == "flash" then
						check(beat.params.alpha > 0 and beat.params.alpha <= 0.4, `{name}: flash strength`)
					end
				end
				equal(power, 1, `{name}: last rattle power`)
				local wisps, sparks = first(spec, "smoke").params.count, first(spec, "sparks").params.count
				if phone then
					check(wisps <= Cinematic.PHONE_WISPS, `{name}: {wisps} wisps on a phone`)
					check(sparks <= Cinematic.PHONE_SPARKS, `{name}: {sparks} sparks on a phone`)
				else
					equal(wisps, tier.wisps, `{name}: wisps`)
					equal(sparks, tier.sparks, `{name}: sparks`)
				end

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
					check(within <= 3, `{name}: {within} brightenings within one second`)
				end
			end
		end
	end
end

-- Rarer pills get the bigger flourish; only the top grade gets 丹雷.
table.sort(rarities, function(a: string, b: string): boolean
	return Cinematic.TIERS[a].halo < Cinematic.TIERS[b].halo
end)
equal(rarities[1], "common", "plainest grade")
equal(rarities[#rarities], "legendary", "top grade")
for index = 2, #rarities do
	local lower, higher = Cinematic.TIERS[rarities[index - 1]], Cinematic.TIERS[rarities[index]]
	local what = `{rarities[index]} over {rarities[index - 1]}`
	check(higher.rattles >= lower.rattles and higher.sparks > lower.sparks, `{what}: flourish does not grow`)
	check(
		build(rarities[index], "wen", false, false).duration > build(rarities[index - 1], "wen", false, false).duration,
		`{what}: cinematic is not longer`
	)
	equal(lower.thunder, 0, `{rarities[index - 1]}: 丹雷 crackles`)
end
check(Cinematic.TIERS.legendary.thunder >= 1, "the top grade has no 丹雷")

-- A reply with an unknown grade or flame never breaks the timeline: it plays the plainest one.
for _, bad in { "mythic", "", 3, false, 0 / 0, {} } do
	local spec = build(bad, bad, false, false)
	equal(spec.rarity, Cinematic.DEFAULT_RARITY, `grade for {tostring(bad)}`)
	equal(spec.fireId, Cinematic.DEFAULT_FIRE, `flame for {tostring(bad)}`)
	equal(count(spec, "thunder"), 0, `丹雷 for grade {tostring(bad)}`)
	check(spec.duration >= Cinematic.MIN_SECONDS and spec.duration <= Cinematic.MAX_SECONDS, "bad input duration")
end
equal(build(nil, nil, true, true).rarity, Cinematic.DEFAULT_RARITY, "grade for nil")

print(`alchemycinematic: {checks} checks`)
if #failures > 0 then
	print(`alchemycinematic: {#failures} failure(s)`)
	for _, message in failures do
		print("  " .. message)
	end
	process.exit(1)
end
print("alchemycinematic: OK")
