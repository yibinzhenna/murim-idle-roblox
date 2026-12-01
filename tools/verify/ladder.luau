--[[
	Headless test of the Heavenly Tribulation Ladder rules (run with Lune from the repo root):

	  lune run tools/verify/ladder.luau

	Shared/RealmLadder and Shared/Realms are pure Luau (no Roblox APIs), so both are loaded straight from
	source. Checks that every realm in the config gets exactly one rung with the display fields the panel
	shows, that exactly one rung is current at every realm, and that the ETA never prints inf / nan.
	Drawing (rungs on screen, hanzi size, the climb) is covered by smoke.luau.
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local function load(name: string): any
	return luau.load(fs.readFile(`src/ReplicatedStorage/Shared/{name}.luau`), { debugName = name })()
end
local Realms = load("Realms")
local Ladder = load("RealmLadder")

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

-- Config: display fields, and thresholds that only go up.
check(#Realms >= 2, "Shared/Realms needs at least two realms")
local seen: { [string]: boolean } = {}
for index, realm in Realms do
	check(type(realm.id) == "string" and not seen[realm.id], `realm {index} id is missing or repeated`)
	seen[realm.id] = true
	check(type(realm.name) == "string" and realm.name ~= "", `realm {realm.id} has no English name`)
	check(
		type(realm.hanzi) == "string" and string.find(realm.hanzi, "[\128-\255]") ~= nil,
		`realm {realm.id} has no hanzi name`
	)
	check(type(realm.flavor) == "string" and #realm.flavor >= 10, `realm {realm.id} has no flavour line`)
	check(#(realm.flavor or "") <= 44, `realm {realm.id} flavour line is over 44 characters (it is one line)`)
	check(
		index == 1 or realm.qiRequired > Realms[index - 1].qiRequired,
		`realm {realm.id} threshold does not rise above the realm before it`
	)
end

-- Every realm has a rung, and exactly one is current, whatever the server says the realm is.
for _, realmIndex in { 1, 2, #Realms - 1, #Realms, 0, -3, #Realms + 5, 2.7, 0 / 0, math.huge, "3", false } do
	local rungs = Ladder.rungs(#Realms, realmIndex)
	equal(#rungs, #Realms, `rung count at realm {tostring(realmIndex)}`)
	local current, nextCount, currentIndex = 0, 0, 0
	for index, rung in rungs do
		equal(rung.index, index, "rung order")
		if rung.state == "current" then
			current += 1
			currentIndex = index
		elseif rung.state == "next" then
			nextCount += 1
		end
	end
	equal(current, 1, `current rungs at realm {tostring(realmIndex)}`)
	equal(nextCount, if currentIndex < #Realms then 1 else 0, `next rungs at realm {tostring(realmIndex)}`)
	for index, rung in rungs do
		local expected = if index < currentIndex
			then "passed"
			elseif index == currentIndex then "current"
			elseif index == currentIndex + 1 then "next"
			else "locked"
		equal(rung.state, expected, `rung {index} at realm {tostring(realmIndex)}`)
	end
end
equal(Ladder.rungs(#Realms, 3)[3].state, "current", "realm 3 is the current rung")

-- ETA text.
equal(Ladder.formatEta(0, 2000, 0), "—", "ETA at 0 Qi/sec")
equal(Ladder.formatEta(0, 2000, -5), "—", "ETA at negative Qi/sec")
equal(Ladder.formatEta(0, 2000, nil), "—", "ETA before Qi/sec is known")
equal(Ladder.formatEta(0, 2000, 0 / 0), "—", "ETA at nan Qi/sec")
equal(Ladder.formatEta(0, 2000, math.huge), "—", "ETA at inf Qi/sec")
equal(Ladder.formatEta(0, 2000, 1e-9), "—", "ETA beyond a year")
equal(Ladder.formatEta(0 / 0, 2000, 4), "—", "ETA at nan Qi")
equal(Ladder.formatEta(2000, 2000, 0), "Ready", "ETA with the threshold met")
equal(Ladder.formatEta(9000, 2000, 4), "Ready", "ETA past the threshold")
equal(Ladder.formatEta(992, 2000, 4), "~4m 12s", "ETA in minutes")
equal(Ladder.formatEta(1760, 2000, 4), "~1m 00s", "ETA at a whole minute")
equal(Ladder.formatEta(1958, 2000, 1), "~42s", "ETA in seconds")
equal(Ladder.formatEta(1999.9, 2000, 1), "~1s", "ETA rounds up")
equal(Ladder.formatEta(0, 11100, 1), "~3h 05m", "ETA in hours")
equal(Ladder.formatEta(0, 187200, 1), "~2d 4h", "ETA in days")
for _, rate in { 0, 0.001, 0.5, 1, 7.25, 60, 1e6, 0 / 0, math.huge, -1 } do
	for _, realm in Realms do
		local text = Ladder.formatEta(realm.qiRequired / 3, realm.qiRequired + 1, rate)
		check(
			not string.find(text, "inf") and not string.find(text, "nan") and not string.find(text, "%-"),
			`ETA "{text}" at {rate} Qi/sec is not sane`
		)
		check(text == "—" or string.match(text, "^~%d+[smhd]") ~= nil, `ETA "{text}" has an unknown shape`)
	end
end

-- Qi/sec from two syncs, progress and number text.
equal(Ladder.rateBetween(100, 104, 0.5), 8, "Qi/sec over half a second")
equal(Ladder.rateBetween(100, 100, 1), 0, "Qi/sec with no income")
equal(Ladder.rateBetween(100, 104, 0.05), nil, "syncs too close together are not measured")
equal(Ladder.rateBetween(100, 90, 1), nil, "Qi going down is not a rate")
equal(Ladder.rateBetween(100, 0 / 0, 1), nil, "nan Qi is not a rate")
equal(Ladder.progress(500, 2000), 0.25, "progress")
equal(Ladder.progress(5000, 2000), 1, "progress is capped")
equal(Ladder.progress(-5, 2000), 0, "progress is never negative")
equal(Ladder.progress(0 / 0, 2000), 0, "progress at nan Qi")
equal(Ladder.progress(0, 0), 1, "progress toward a zero threshold")
equal(Ladder.formatQi(15000), "15,000", "thousands separator")
equal(Ladder.formatQi(999), "999", "no separator under 1,000")
equal(Ladder.formatQi(1234567.9), "1,234,567", "millions")
equal(Ladder.formatQi(100000), "100,000", "no leading separator")
equal(Ladder.formatQi(0 / 0), "0", "nan Qi")

print(`ladder: {#Realms} realms, {#Realms} rungs, {checks} checks`)
if #failures > 0 then
	print(`ladder: {#failures} failure(s)`)
	for _, message in failures do
		print("  " .. message)
	end
	process.exit(1)
end
print("ladder: OK")
