--[[
	Headless check of the info seals (run with Lune from the repo root):

	  lune run tools/verify/infotip.luau [-v]

	Loads Shared/InfoContent straight from source, together with the real config modules it reads its numbers
	from, and checks that
	  * every entry has a title, a "what it is" line, 2-4 "how it works" bullets and a tip, with no unfilled
	    value in the text and nothing too long to scan;
	  * every seal placed in src/ (`InfoTip.attach` / `InfoTip.attachDock`) names an entry, every entry is
	    placed, and each HUD dock plaque (MurimFrame.DOCK_SLOTS) carries exactly one seal;
	  * the card's text sizes, the seal's size and its tap target follow the house rules.
	-v prints every entry as the player reads it.
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local VERBOSE = table.find(process.args, "-v") ~= nil

local ROOT = "src/ReplicatedStorage"
local SHARED = ROOT .. "/Shared"
local MIN_TEXT = 15
local MIN_BODY_TEXT = 17 -- phones; the card uses one size on every screen
local SEAL_MIN, SEAL_MAX = 22, 26
local MAX_LINE = { title = 28, what = 120, bullet = 180, tip = 120 }

local failures: { string } = {}
local checks = 0
local function check(condition: any, message: string)
	checks += 1
	if not condition then
		table.insert(failures, message)
	end
end

-- ReplicatedStorage as a tree of stand-in instances -----------------------------------------------------

type Node = { name: string, parent: Node?, children: { [string]: Node }, path: string?, proxy: any }

local nodeOf: { [any]: Node } = {}

local function newNode(name: string, parent: Node?): Node
	local node: Node = { name = name, parent = parent, children = {}, proxy = nil }
	node.proxy = setmetatable({}, {
		__index = function(_, key: string): any
			if key == "Parent" then
				return if node.parent then node.parent.proxy else nil
			elseif key == "Name" then
				return node.name
			end
			local child = node.children[key]
			return if child then child.proxy else nil
		end,
	})
	nodeOf[node.proxy] = node
	return node
end

local function scan(dir: string, node: Node)
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			local child = newNode(name, node)
			node.children[name] = child
			scan(path, child)
		else
			local moduleName = string.match(name, "^([%w_]+)%.luau$")
			if moduleName then
				local child = newNode(moduleName, node)
				child.path = path
				node.children[moduleName] = child
			end
		end
	end
end

local replicatedStorage = newNode("ReplicatedStorage", nil)
scan(ROOT, replicatedStorage)

local warnings: { string } = {}
local loaded: { [Node]: any } = {}

-- Any other service or global the config modules touch while loading: an object that accepts everything.
local function inert(): any
	local stub = {}
	return setmetatable(stub, {
		__index = function(): any
			return function(): any
				return inert()
			end
		end,
	})
end

local function requireNode(proxy: any): any
	local node = nodeOf[proxy]
	assert(node and node.path, "require of something that is not a ReplicatedStorage module")
	if loaded[node] == nil then
		local environment = {
			script = proxy,
			game = {
				GetService = function(_, name: string): any
					return if name == "ReplicatedStorage" then replicatedStorage.proxy else inert()
				end,
			},
			require = requireNode,
			warn = function(...: any)
				local parts = {}
				for _, part in { ... } do
					table.insert(parts, tostring(part))
				end
				table.insert(warnings, table.concat(parts, " "))
			end,
			typeof = function(value: any): string
				return type(value)
			end,
			Color3 = roblox.Color3,
			ColorSequence = roblox.ColorSequence,
			ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
			Enum = roblox.Enum,
			Font = roblox.Font,
			TweenInfo = inert(),
			UDim = roblox.UDim,
			UDim2 = roblox.UDim2,
			Vector2 = roblox.Vector2,
		}
		loaded[node] = luau.load(fs.readFile(node.path), { debugName = node.path, environment = environment })()
	end
	return loaded[node]
end

local shared = replicatedStorage.children.Shared
local InfoContent = requireNode(shared.children.InfoContent.proxy)
local UITheme = requireNode(shared.children.UITheme.proxy)

for _, message in warnings do
	check(false, "warning while loading InfoContent: " .. message)
end

-- 1. Entries --------------------------------------------------------------------------------------------

local ids: { string } = {}
for id in InfoContent.Entries do
	table.insert(ids, id)
end
table.sort(ids)
check(#ids > 0, "InfoContent has no entries")

local function checkText(id: string, field: string, text: any, limit: number)
	local where = `{id}.{field}`
	if type(text) ~= "string" or string.match(text, "^%s*$") then
		check(false, `{where} is empty`)
		return
	end
	check(#text <= limit, `{where} is {#text} characters, over the {limit} limit: keep it short`)
	check(text == string.match(text, "^%s*(.-)%s*$"), `{where} has stray spaces at an end`)
	for _, bad in { "nil", "nan", "inf", "table:", "function:", "{", "}", "  " } do
		local padded = " " .. string.lower(text) .. " "
		local found = if #bad > 3 or not string.match(bad, "^%a+$")
			then string.find(padded, bad, 1, true)
			else string.find(padded, "%f[%a]" .. bad .. "%f[%A]")
		check(not found, `{where} contains "{bad}": a value did not fill in ("{text}")`)
	end
end

for _, id in ids do
	local entry = InfoContent.Entries[id]
	checkText(id, "title", entry.title, MAX_LINE.title)
	checkText(id, "what", entry.what, MAX_LINE.what)
	checkText(id, "tip", entry.tip, MAX_LINE.tip)
	local how = if type(entry.how) == "table" then entry.how else {}
	check(
		#how >= InfoContent.MIN_BULLETS and #how <= InfoContent.MAX_BULLETS,
		`{id}.how has {#how} bullets, expected {InfoContent.MIN_BULLETS}-{InfoContent.MAX_BULLETS}`
	)
	for index, bullet in how do
		checkText(id, `how[{index}]`, bullet, MAX_LINE.bullet)
	end
	check(InfoContent.get(id) == entry, `InfoContent.get("{id}") does not return the entry`)
	if VERBOSE then
		print(`[{id}] {entry.title}`)
		print(`  What it is: {entry.what}`)
		for _, bullet in how do
			print(`  - {bullet}`)
		end
		print(`  Tip: {entry.tip}`)
	end
end

-- 2. Placements -----------------------------------------------------------------------------------------

local function listSources(dir: string, out: { string })
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			listSources(path, out)
		elseif string.match(name, "%.luau$") then
			table.insert(out, path)
		end
	end
end

local sources: { string } = {}
listSources("src", sources)
table.sort(sources)

local placed: { [string]: number } = {}
local docked: { [string]: number } = {}
local placements = 0
for _, file in sources do
	if file == SHARED .. "/InfoTip.luau" then
		continue
	end
	for lineNumber, line in string.split(fs.readFile(file), "\n") do
		local code = string.gsub(line, "%-%-.*$", "")
		for method, args in string.gmatch(code, "InfoTip%.(attach%a*)(%b())") do
			placements += 1
			local id = string.match(args, '^%([%w_%.]+,%s*"([%w_]+)"')
			if not id then
				check(false, `{file}:{lineNumber}: InfoTip.{method} takes a plain variable, then a literal section id`)
				continue
			end
			check(InfoContent.Entries[id] ~= nil, `{file}:{lineNumber}: seal "{id}" has no InfoContent entry`)
			placed[id] = (placed[id] or 0) + 1
			if method == "attachDock" then
				docked[id] = (docked[id] or 0) + 1
			end
		end
	end
end

for _, id in ids do
	check(placed[id] ~= nil, `InfoContent entry "{id}" is not placed anywhere`)
	check((placed[id] or 0) <= 1, `seal "{id}" is placed {placed[id]} times: each section's copy is its own`)
end

-- The dock: InfoContent.DOCK_IDS must be exactly MurimFrame.DOCK_SLOTS, and each plaque has one seal.
local frameSource = fs.readFile(SHARED .. "/MurimFrame.luau")
local slotBlock = string.match(frameSource, "MurimFrame%.DOCK_SLOTS%s*=%s*(%b{})") or ""
local slots: { string } = {}
for name in string.gmatch(slotBlock, "([%a_]+)%s*=%s*%d+") do
	table.insert(slots, name)
end
check(#slots >= 8, `expected at least 8 dock slots in MurimFrame.DOCK_SLOTS, found {#slots}`)
check(#InfoContent.DOCK_IDS == #slots, `InfoContent.DOCK_IDS lists {#InfoContent.DOCK_IDS} ids for {#slots} dock slots`)
for _, name in slots do
	check(table.find(InfoContent.DOCK_IDS, name) ~= nil, `dock slot {name} is missing from InfoContent.DOCK_IDS`)
	check(docked[name] == 1, `dock plaque {name} has {docked[name] or 0} info seals, expected 1`)
end
for id in docked do
	check(table.find(slots, id) ~= nil, `"{id}" is placed with attachDock but is not a dock slot`)
end

-- 3. Sizes ----------------------------------------------------------------------------------------------

local tipSource = fs.readFile(SHARED .. "/InfoTip.luau")
local viewportSource = fs.readFile(SHARED .. "/Viewport.luau")

-- A number literal or a `UITheme.TextSize.<Key>` reference.
local function resolve(expression: string): number?
	local key = string.match(expression, "^UITheme%.TextSize%.([%w_]+)$")
	if key then
		return UITheme.TextSize[key]
	end
	return tonumber(expression)
end

local constants: { [string]: number } = {}
for name, expression in string.gmatch(tipSource, "\nInfoTip%.([%u_]+)%s*=%s*([^\n]+)") do
	local value = resolve(expression)
	if value then
		constants[name] = value
	end
end
local function numberOf(source: string, pattern: string): number
	return tonumber(string.match(source, pattern) or "") or 0
end

for _, name in { "TITLE_TEXT_SIZE", "LABEL_TEXT_SIZE", "BODY_TEXT_SIZE", "GLYPH_TEXT_SIZE" } do
	local size = constants[name]
	check(size ~= nil, `InfoTip.{name} is not a number or a UITheme.TextSize key`)
	check((size or MIN_TEXT) >= MIN_TEXT, `InfoTip.{name} is {size}px, under the {MIN_TEXT}px minimum`)
end
for _, name in { "LABEL_TEXT_SIZE", "BODY_TEXT_SIZE" } do
	check(
		(constants[name] or 0) >= MIN_BODY_TEXT,
		`InfoTip.{name} is {constants[name]}px: card text is at least {MIN_BODY_TEXT}px on phones`
	)
end
-- Every TextSize the module assigns goes through those constants or the theme scale.
for lineNumber, line in string.split(tipSource, "\n") do
	local expression = string.match(line, "TextSize%s*=%s*(.-),?%s*$")
	if expression and not string.match(line, "^InfoTip%.") then
		local sized = false
		for name in string.gmatch(expression, "InfoTip%.([%u_]+)") do
			sized = sized or constants[name] ~= nil
		end
		local themed = resolve(expression)
		check(
			sized or (themed ~= nil and themed >= MIN_TEXT),
			`InfoTip.luau:{lineNumber}: TextSize "{expression}" is not an InfoTip text-size constant or a UITheme.TextSize of {MIN_TEXT}px+`
		)
	end
end

local seal, hit = constants.SEAL_SIZE or 0, constants.HIT_SIZE or 0
local touchMin = numberOf(viewportSource, "Viewport%.TOUCH_MIN%s*=%s*(%d+)")
local gapMin = numberOf(viewportSource, "Viewport%.GAP_MIN%s*=%s*(%d+)")
local dockGap = numberOf(frameSource, "MurimFrame%.DOCK_GAP%s*=%s*(%d+)")
local dockPad = numberOf(frameSource, "MurimFrame%.DOCK_PAD%s*=%s*(%d+)")
local overhang = numberOf(tipSource, "\nlocal DOCK_OVERHANG%s*=%s*(%d+)")
check(seal >= SEAL_MIN and seal <= SEAL_MAX, `InfoTip.SEAL_SIZE is {seal}px, expected {SEAL_MIN}-{SEAL_MAX}px`)
check(hit >= seal, `InfoTip.HIT_SIZE ({hit}px) is smaller than the seal ({seal}px)`)
check(touchMin >= 44, `Viewport.TOUCH_MIN is {touchMin}px, under 44px`)
check(
	string.find(tipSource, "if phone then Viewport.TOUCH_MIN else InfoTip.HIT_SIZE", 1, true) ~= nil,
	"InfoTip no longer sizes a phone seal's tap target with Viewport.TOUCH_MIN"
)
-- A seal's tap target only reaches up and to the right of its plaque, and never further than the dock board's own
-- padding, so it stays on the board at every size (the board is what sits beside the Story medallion).
check(overhang <= dockPad, `DOCK_OVERHANG {overhang}px reaches past the dock board's {dockPad}px padding`)
check(gapMin / 2 <= dockPad, `the phone overhang {gapMin / 2}px reaches past the dock board's {dockPad}px padding`)
check(
	string.find(tipSource, "placement.button.Position = UDim2.new(1, over, 0, -over)", 1, true) ~= nil,
	"a dock seal's tap target must hang off the plaque's top-right corner only"
)
-- Two neighbouring plaques' seals may each reach at most half of the gap between them.
check(overhang * 2 <= dockGap, `DOCK_OVERHANG {overhang}px reaches past half of the {dockGap}px dock gap`)
check(
	string.find(tipSource, "local DOCK_OVERHANG_PHONE = Viewport.GAP_MIN / 2", 1, true) ~= nil and gapMin > 0,
	"DOCK_OVERHANG_PHONE must stay Viewport.GAP_MIN / 2 so a seal never reaches the next plaque"
)

-- Report ------------------------------------------------------------------------------------------------

if #failures > 0 then
	print(`infotip: {#failures} problem(s)`)
	for _, message in failures do
		print("  " .. message)
	end
	process.exit(1)
end
print(`infotip: {#ids} entries, {placements} seals placed ({#slots} on the dock), {checks} checks`)
print(`infotip: card text {constants.BODY_TEXT_SIZE}px, seal {seal}px, tap {hit}px / {touchMin}px on phones`)
print("infotip: OK")
