--[[
	Headless test of the prologue cinematic's state machine (run with Lune from the repo root):

	  lune run tools/verify/prologue.luau

	Shared/PrologueTimeline is pure Luau (no Roblox APIs), so it is loaded straight from source. Checks the
	beat order, the 20-30s runtime, that no cue is dropped or reordered at any frame rate, reduced motion,
	skipping, the 1s hold-to-skip gate and the new-players-only rule. Drawing is covered by smoke.luau.
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local SOURCE = "src/ReplicatedStorage/Shared/PrologueTimeline.luau"
local Timeline = luau.load(fs.readFile(SOURCE), { debugName = "PrologueTimeline" })()

local failures: { string } = {}
local checks = 0
local function check(condition: any, message: string)
	checks += 1
	if not condition then
		table.insert(failures, message)
	end
end

local EXPECTED_BEATS = { "ink", "betrayal", "tear", "rebirth", "title", "handoff" }

-- Runs a whole playthrough at a fixed step and returns the ordered event log.
local function playthrough(dt: number, reduceMotion: boolean?)
	local machine = Timeline.new(reduceMotion)
	local log = {}
	local guard = 0
	while machine.status ~= "done" and guard < 100000 do
		guard += 1
		for _, event in Timeline.step(machine, dt) do
			table.insert(log, event)
		end
	end
	return machine, log
end

local function describe(event: any): string
	if event.kind == "cue" then
		local cue = event.cue
		return `{event.beat}:{cue.kind}:{cue.name or cue.text or cue.pixels}@{cue.at}`
	end
	return `{event.kind}:{event.beat or tostring(event.skipped)}`
end

local function signature(log: { any }): string
	local parts = {}
	for _, event in log do
		table.insert(parts, describe(event))
	end
	return table.concat(parts, "|")
end

-- Data shape
check(#Timeline.Beats == #EXPECTED_BEATS, "beat count changed")
for index, id in EXPECTED_BEATS do
	check(Timeline.Beats[index] and Timeline.Beats[index].id == id, `beat {index} should be "{id}"`)
end
check(
	Timeline.TOTAL_SECONDS >= 20 and Timeline.TOTAL_SECONDS <= 30,
	`runtime {Timeline.TOTAL_SECONDS}s is outside 20-30s`
)
check(Timeline.TITLE_HANZI == "江湖傳說", "title hanzi changed")
check(Timeline.HOLD_SECONDS == 1, "hold-to-skip must take 1s")

local cueTotal, subtitles, shakes = 0, 0, 0
local meiLanCry = false
local sfxNames: { [string]: boolean } = {}
for _, name in Timeline.Sfx do
	sfxNames[name] = true
end
for _, beat in Timeline.Beats do
	for _, cue in beat.cues do
		cueTotal += 1
		if cue.kind == "subtitle" then
			subtitles += 1
			check(type(cue.text) == "string" and #cue.text > 0, `{beat.id}: empty subtitle`)
			check(#cue.text <= 90, `{beat.id}: subtitle over 90 characters: {cue.text}`)
			check((cue.hold or 0) >= 1, `{beat.id}: subtitle held under 1s`)
			if cue.speaker == "Mei Lan" and cue.shout then
				meiLanCry = true
			end
		elseif cue.kind == "shake" then
			shakes += 1
			check((cue.pixels or 0) > 0, `{beat.id}: shake without pixels`)
		elseif cue.kind == "sfx" then
			check(sfxNames[cue.name] == true, `{beat.id}: sfx "{cue.name}" is not in PrologueTimeline.Sfx`)
		elseif cue.kind == "fx" then
			check(type(cue.name) == "string", `{beat.id}: fx without a name`)
		end
	end
end
check(meiLanCry, "Mei Lan's cry is missing from the betrayal beat")
check(shakes >= 2, "expected camera shakes on the betrayal and the title")

-- Every sound hook has an AudioConfig cue, and the prologue ones are silent placeholders (id "0").
local audioSource = fs.readFile("src/ReplicatedStorage/AudioConfig.luau")
for name in sfxNames do
	check(
		string.find(audioSource, name .. ' = cue%("0"') ~= nil,
		`AudioConfig.Cues.{name} must exist with the silent placeholder id "0"`
	)
end

-- Every effect the timeline names is drawn by the client module.
local clientSource = fs.readFile("src/StarterPlayer/StarterPlayerScripts/PrologueCinematic.luau")
for _, beat in Timeline.Beats do
	for _, cue in beat.cues do
		if cue.kind == "fx" then
			check(
				string.find(clientSource, "%f[%w]" .. cue.name .. "%f[%W]") ~= nil,
				`PrologueCinematic has no effect for fx "{cue.name}"`
			)
		end
	end
end

-- A normal run: beats in order, every cue once, ends unskipped at the total runtime.
local machine, log = playthrough(1 / 60)
local beatsSeen, cuesSeen = {}, 0
for _, event in log do
	if event.kind == "beat" then
		table.insert(beatsSeen, event.beat)
	elseif event.kind == "cue" then
		cuesSeen += 1
	end
end
check(table.concat(beatsSeen, ",") == table.concat(EXPECTED_BEATS, ","), "beats fired out of order at 60fps")
check(cuesSeen == cueTotal, `60fps run fired {cuesSeen} of {cueTotal} cues`)
check(log[#log].kind == "done" and log[#log].skipped == false, "run should end with an unskipped done event")
check(math.abs(machine.elapsed - Timeline.TOTAL_SECONDS) < 1e-6, "elapsed time should equal the total runtime")
check(#Timeline.step(machine, 1) == 0, "a finished machine must stay silent")

-- Frame-rate independence: a slideshow, the smoke harness's 25x clock and one giant step all report the
-- same events in the same order.
local reference = signature(log)
for _, dt in { 1 / 240, 1 / 30, 0.25, 25 / 30, 3, 1000 } do
	local _, other = playthrough(dt)
	check(signature(other) == reference, `event order differs at dt={dt}`)
end

-- Reduced motion: no shakes, everything else intact.
local _, calm = playthrough(1 / 60, true)
local calmShakes, calmCues = 0, 0
for _, event in calm do
	if event.kind == "cue" then
		calmCues += 1
		if event.cue.kind == "shake" then
			calmShakes += 1
		end
	end
end
check(calmShakes == 0, "reduced motion must not shake the screen")
check(calmCues == cueTotal - shakes, "reduced motion should only drop the shakes")

-- Skipping mid-run ends at once and reports it.
local skipping = Timeline.new(false)
Timeline.step(skipping, 7)
check(Timeline.currentBeat(skipping).id == "betrayal", "7s in should be the betrayal beat")
local skipEvents = Timeline.skip(skipping)
check(#skipEvents == 1 and skipEvents[1].kind == "done" and skipEvents[1].skipped == true, "skip should report done")
check(skipping.status == "done" and skipping.skipped, "skipped machine should be done")
check(#Timeline.skip(skipping) == 0 and #Timeline.step(skipping, 5) == 0, "skip twice / step after skip is a no-op")
check(Timeline.currentBeat(skipping) == nil, "a finished machine has no current beat")

-- Hold-to-skip: a tap never fires; a full second does, once; letting go empties the ring.
local hold = Timeline.newHold()
check(not Timeline.stepHold(hold, 5), "an unpressed plaque must never fire")
Timeline.press(hold)
check(not Timeline.stepHold(hold, 0.4) and math.abs(hold.progress - 0.4) < 1e-6, "0.4s hold should be 40%")
check(not Timeline.stepHold(hold, 0.5), "0.9s hold must not fire")
Timeline.release(hold)
check(hold.progress == 0 and not hold.held, "releasing empties the ring")
check(not Timeline.stepHold(hold, 2), "a released plaque must not fire")
Timeline.press(hold)
local fired = 0
for _ = 1, 90 do
	if Timeline.stepHold(hold, 1 / 60) then
		fired += 1
	end
end
check(fired == 1 and hold.fired and hold.progress == 1, "a 1s hold fires exactly once")
Timeline.press(hold)
check(not Timeline.stepHold(hold, 5), "a fired plaque cannot fire again until reset")
Timeline.resetHold(hold)
Timeline.press(hold)
check(not Timeline.stepHold(hold, 0.99) and Timeline.stepHold(hold, 0.02), "reset plaque needs a fresh full hold")

-- New players only, from state the server already replicates.
check(Timeline.shouldPlay({ prologueCompleted = false, onboardingStep = 0 }), "new player should see the prologue")
check(Timeline.shouldPlay({ prologueCompleted = false, onboardingStep = nil }), "missing attribute counts as new")
check(not Timeline.shouldPlay({ prologueCompleted = true, onboardingStep = 0 }), "completed prologue must skip")
check(not Timeline.shouldPlay({ prologueCompleted = false, onboardingStep = 3 }), "onboardingStep > 0 must skip")
check(not Timeline.shouldPlay({ prologueCompleted = false, onboardingStep = 999 }), "finished onboarding must skip")

print(
	`prologue: {#Timeline.Beats} beats, {cueTotal} cues ({subtitles} subtitles), {Timeline.TOTAL_SECONDS}s, {checks} checks`
)
if #failures > 0 then
	print(`prologue: {#failures} failure(s)`)
	for _, message in failures do
		print("  " .. message)
	end
	process.exit(1)
end
print("prologue: OK")
