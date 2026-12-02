--!strict

--[[
	Storyline balance report: fights the starter squad against Storyline stages with the real combat rules
	(BattleConfig.act), the way StorylineService builds the two sides, and prints win rates by squad level.

	  lune run tools/verify/storybalance.luau [firstStage] [lastStage]

	A report, not a gate: verify.luau does not run it. It only reads src; nothing here is shipped.
	The squad is BattleConfig.StarterSquad at one squad level, so gear, stars and summoned heroes are not
	modelled: read the levels as "starter-equivalent strength", not as the level a real save needs.
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local ROOT = "src/ReplicatedStorage/"
local SEEDS = 200

-- Loads the pure-data modules straight from src, resolving `script.Parent.X` requires by file.
local loaded: { [string]: any } = {}
local function node(path: string, parent: any): any
	return { path = path, Parent = parent }
end
local replicated: any = {}
local shared: any = { Parent = replicated }
replicated.Shared = shared
for _, name in fs.readDir(ROOT) do
	local stem = string.match(name, "^(.+)%.luau$")
	if stem then
		replicated[stem] = node(ROOT .. name, replicated)
	end
end
for _, name in fs.readDir(ROOT .. "Shared") do
	local stem = string.match(name, "^(.+)%.luau$")
	if stem then
		shared[stem] = node(ROOT .. "Shared/" .. name, shared)
	end
end
local function load(target: any): any
	if loaded[target.path] == nil then
		loaded[target.path] = luau.load(fs.readFile(target.path), {
			debugName = target.path,
			environment = {
				script = { Parent = target.Parent },
				require = load,
				Color3 = {
					fromRGB = function(r: number, g: number, b: number)
						return { r, g, b }
					end,
				},
			},
		})()
	end
	return loaded[target.path]
end

local BattleConfig = load(replicated.BattleConfig)
local StorylineConfig = load(shared.StorylineConfig)

local function seeded(seed: number): () -> number
	local state = seed
	return function(): number
		state = (state * 1103515245 + 12345) % 2147483648
		return state / 2147483648
	end
end

-- Same as StorylineService.buildEnemies.
local function buildEnemies(stage: number): { any }
	local enemies = BattleConfig.buildSquad(StorylineConfig.buildEnemyTemplates(stage), 1)
	for slot, unit in enemies do
		unit.side = "enemy"
		unit.uid = `e{slot}`
		unit.isBoss = slot == 1
	end
	return enemies
end

local function wins(stage: number, level: number): number
	local won = 0
	for seed = 1, SEEDS do
		local random = seeded(seed)
		local battle =
			BattleConfig.newBattle(BattleConfig.buildSquad(BattleConfig.StarterSquad, level), buildEnemies(stage))
		local outcome: string? = nil
		for _ = 1, BattleConfig.STORY_ROUND_CAP do
			for _, actor in BattleConfig.turnOrder(battle) do
				BattleConfig.act(battle, actor, random)
			end
			outcome = BattleConfig.outcome(battle)
			if outcome then
				break
			end
		end
		if outcome == "victory" then
			won += 1
		end
	end
	return won / SEEDS
end

local function squadPower(level: number): number
	local total = 0
	for _, unit in BattleConfig.buildSquad(BattleConfig.StarterSquad, level) do
		total += BattleConfig.unitPower(unit)
	end
	return total
end

local first = tonumber(process.args[1]) or 1
local last = tonumber(process.args[2]) or StorylineConfig.STAGE_COUNT
print(`starter squad, {SEEDS} seeded fights per cell, round cap {BattleConfig.STORY_ROUND_CAP}`)
print("stage  rec.power  boss                       level for 50% (squad power, win%)   -1 level   +1 level")
local level = 1
local flat: { number } = {}
for stage = first, last do
	local before = level
	-- Win rate rises with level, so walk up from the level the stage before needed.
	local rate = wins(stage, level)
	while rate < 0.5 and level < 200 do
		level += 1
		rate = wins(stage, level)
	end
	print(
		string.format(
			"%5d  %9d  %-26s Lv %-3d (%d, %.0f%%)%s %.0f%%      %.0f%%",
			stage,
			StorylineConfig.recommendedPower(stage),
			StorylineConfig.getStage(stage).boss.id,
			level,
			squadPower(level),
			rate * 100,
			string.rep(" ", 6),
			(if level > 1 then wins(stage, level - 1) else 0) * 100,
			wins(stage, level + 1) * 100
		)
	)
	-- The first stage of the range starts the walk at level 1, so it has no stage before it to compare with.
	if stage > first and level == before then
		table.insert(flat, stage)
	end
end
-- A stage that needs no more levels than the one before it is a free clear: worth retuning its boss.
if #flat == 0 then
	print("0-level stages: none")
else
	print(`0-level stages: {table.concat(flat, ", ")}`)
end
