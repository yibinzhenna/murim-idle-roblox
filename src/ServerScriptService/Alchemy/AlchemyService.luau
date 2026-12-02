--!strict

-- Server-authoritative Spirit Herbs & Pills. Herbs grow over time (and while away, capped); pills are
-- crafted from herbs + Coins and consumed for a timed Qi/sec multiplier or a one-time Qi grant.
-- Clients only send (action, pillId); every number is the server's.
--
-- CultivationService calls `AlchemyService.getQiMultiplier(player, state)` and
-- `AlchemyService.claimQiGrant(player)` each tick; the first also hands this service the live realm.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local AlchemyConfig = require(ReplicatedStorage.Shared.AlchemyConfig)
local HerbConfig = require(ReplicatedStorage.Shared.HerbConfig)
local PillConfig = require(ReplicatedStorage.Shared.PillConfig)
local Realms = require(ReplicatedStorage.Shared.Realms)

local PlayerData = require(script.Parent.Parent.Persistence.PlayerData)

export type Cultivator = {
	realmIndex: number,
}

type State = {
	alchemy: AlchemyConfig.Alchemy,
	realmIndex: number,
	lastGatherClock: number,
	lastActionTime: number,
	pendingQi: number,
	busy: boolean,
}

local SECTION_NAME = "alchemy"
local RATE_LIMIT = 0.25
local GROW_INTERVAL = 5
local Actions = AlchemyConfig.Actions
local Effects = PillConfig.Effects

local AlchemyService = {}

local states: { [Player]: State } = {}
local syncRemote: RemoteEvent
local started = false

function AlchemyService.getQiMultiplier(player: Player, cultivator: Cultivator): number
	local state = states[player]
	if not state then
		return 1
	end
	state.realmIndex = cultivator.realmIndex
	return PillConfig.getMultiplier(state.alchemy.buffs, os.time())
end

-- Returns and clears Qi granted by consumed pills since the last call.
function AlchemyService.claimQiGrant(player: Player): number
	local state = states[player]
	if not state or state.pendingQi <= 0 then
		return 0
	end
	local amount = state.pendingQi
	state.pendingQi = 0
	return amount
end

local function countWholeHerbs(herbs: { [string]: number }): number
	local total = 0
	for _, count in herbs do
		total += math.floor(count)
	end
	return total
end

-- Grows herbs up to now and drops expired buffs. Returns whether anything visible changed.
local function settle(state: State): boolean
	local now = os.clock()
	local before = countWholeHerbs(state.alchemy.herbs)
	HerbConfig.gather(state.alchemy.herbs, state.realmIndex, now - state.lastGatherClock)
	state.lastGatherClock = now

	local expired = false
	local wallNow = os.time()
	for pillId, expiresAt in state.alchemy.buffs do
		if expiresAt <= wallNow then
			state.alchemy.buffs[pillId] = nil
			expired = true
		end
	end
	return expired or countWholeHerbs(state.alchemy.herbs) ~= before
end

local function buildSnapshot(state: State): AlchemyConfig.Snapshot
	local alchemy = state.alchemy
	local herbs: { [string]: number } = {}
	local herbRates: { [string]: number } = {}
	for _, herb in HerbConfig.List do
		herbs[herb.id] = math.floor(alchemy.herbs[herb.id] or 0)
		herbRates[herb.id] = HerbConfig.getPerHour(herb.id, state.realmIndex)
	end
	local now = os.time()
	local buffs: { [string]: number } = {}
	for pillId, expiresAt in alchemy.buffs do
		if expiresAt > now then
			buffs[pillId] = expiresAt - now
		end
	end
	return {
		herbs = herbs,
		herbRates = herbRates,
		pills = table.clone(alchemy.pills),
		buffs = buffs,
		multiplier = PillConfig.getMultiplier(alchemy.buffs, now),
		realmIndex = state.realmIndex,
	}
end

local function sync(player: Player, notice: AlchemyConfig.Notice?)
	local state = states[player]
	if state then
		syncRemote:FireClient(player, buildSnapshot(state), notice)
	end
end

local function spendCoins(player: Player, amount: number): boolean
	local bridge = ServerStorage:FindFirstChild("StoryEconomyBridge")
	local spend = bridge and bridge:FindFirstChild("SpendCoins")
	if not spend or not spend:IsA("BindableFunction") then
		warn("[AlchemyService] StoryEconomyBridge.SpendCoins missing; cannot craft pills")
		return false
	end
	local ok, spent = pcall(function(): boolean
		return spend:Invoke(player, amount) == true
	end)
	return ok and spent
end

-- herbId -> how many more whole herbs the recipe needs; empty when the herbs are all there.
local function missingHerbs(state: State, pill: PillConfig.Pill): { [string]: number }
	local missing: { [string]: number } = {}
	for herbId, needed in pill.herbs do
		local short = needed - math.floor(state.alchemy.herbs[herbId] or 0)
		if short > 0 then
			missing[herbId] = short
		end
	end
	return missing
end

local function describeMissing(missing: { [string]: number }): string
	local parts: { string } = {}
	for _, herb in HerbConfig.List do
		local short = missing[herb.id]
		if short then
			table.insert(parts, `{short} more {herb.name}`)
		end
	end
	return table.concat(parts, " and ")
end

local function craft(player: Player, state: State, pill: PillConfig.Pill): AlchemyConfig.Notice?
	local alchemy = state.alchemy
	local Reasons = AlchemyConfig.Reasons
	if (alchemy.pills[pill.id] or 0) >= PillConfig.MAX_HELD then
		return { ok = false, text = `Your gourd cannot hold more {pill.name}s.`, reason = Reasons.Full }
	end
	local missing = missingHerbs(state, pill)
	if next(missing) then
		return {
			ok = false,
			text = `The furnace needs {describeMissing(missing)}.`,
			reason = Reasons.Herbs,
			missing = missing,
		}
	end

	state.busy = true
	local spent = spendCoins(player, pill.coins)
	state.busy = false
	if states[player] ~= state then
		return nil
	end
	if not spent then
		return { ok = false, text = `Refining a {pill.name} needs {pill.coins} Coins.`, reason = Reasons.Coins }
	end
	-- Herbs only grow while busy, so the earlier check still holds.
	for herbId, needed in pill.herbs do
		alchemy.herbs[herbId] = (alchemy.herbs[herbId] or 0) - needed
	end
	local held = (alchemy.pills[pill.id] or 0) + 1
	alchemy.pills[pill.id] = held
	return {
		ok = true,
		text = `A {pill.name} settles from the furnace.`,
		effect = "craft",
		-- Everything the Pavilion's refining cinematic shows. Reply only: none of it is saved.
		refine = {
			pillId = pill.id,
			rarity = pill.rarity,
			fire = pill.fire,
			herbs = table.clone(pill.herbs),
			coins = pill.coins,
			held = held,
		},
	}
end

local function consume(state: State, pill: PillConfig.Pill): AlchemyConfig.Notice?
	local alchemy = state.alchemy
	local held = alchemy.pills[pill.id] or 0
	if held < 1 then
		return { ok = false, text = `You hold no {pill.name}.` }
	end

	local text: string
	if pill.effect == Effects.Buff and pill.durationSeconds and pill.multiplier then
		local now = os.time()
		local current = math.max(alchemy.buffs[pill.id] or now, now)
		if current - now >= PillConfig.MAX_BUFF_SECONDS then
			return { ok = false, text = "Your meridians are saturated. Let the elixir settle first." }
		end
		alchemy.buffs[pill.id] = math.min(current + pill.durationSeconds, now + PillConfig.MAX_BUFF_SECONDS)
		text = `Qi flows {AlchemyConfig.formatMultiplier(pill.multiplier)} faster.`
	elseif pill.effect == Effects.Qi and pill.qiGrantSeconds then
		local realm = Realms[state.realmIndex] or Realms[1]
		local grant = math.floor(realm.passiveQiPerSec * pill.qiGrantSeconds)
		state.pendingQi += grant
		text = `Warmth spreads through your meridians: +{grant} Qi.`
	else
		return nil
	end

	if held <= 1 then
		alchemy.pills[pill.id] = nil
	else
		alchemy.pills[pill.id] = held - 1
	end
	return { ok = true, text = text, effect = "consume" }
end

local function onAction(player: Player, action: unknown, pillId: unknown)
	local state = states[player]
	if not state or state.busy or typeof(action) ~= "string" then
		return
	end
	local now = os.clock()
	if now - state.lastActionTime < RATE_LIMIT then
		return
	end
	state.lastActionTime = now
	settle(state)

	if action == Actions.Sync then
		sync(player)
		return
	end

	local pill = if typeof(pillId) == "string" then PillConfig.get(pillId) else nil
	if not pill then
		return
	end

	local notice: AlchemyConfig.Notice? = nil
	if action == Actions.Craft then
		notice = craft(player, state, pill)
	elseif action == Actions.Consume then
		notice = consume(state, pill)
	else
		return
	end
	sync(player, notice)
end

local function writeProfile(player: Player, profile: PlayerData.Profile)
	local state = states[player]
	if not state then
		return
	end
	settle(state)
	profile.alchemy = {
		herbs = table.clone(state.alchemy.herbs),
		pills = table.clone(state.alchemy.pills),
		buffs = table.clone(state.alchemy.buffs),
	}
end

-- Herbs that grew while away: same cap and efficiency as offline Qi, anchored on the last save time.
local function growOffline(alchemy: AlchemyConfig.Alchemy, profile: PlayerData.Profile): number
	if profile.lastSeen <= 0 then
		return 0
	end
	local elapsed = math.clamp(os.time() - profile.lastSeen, 0, HerbConfig.OFFLINE_MAX_SECONDS)
	local before = countWholeHerbs(alchemy.herbs)
	HerbConfig.gather(alchemy.herbs, profile.realm, elapsed * HerbConfig.OFFLINE_EFFICIENCY)
	return countWholeHerbs(alchemy.herbs) - before
end

local function onPlayerAdded(player: Player)
	local profile = PlayerData.waitForProfile(player)
	if not profile then
		return
	end
	local alchemy = AlchemyConfig.sanitize(profile.alchemy, os.time())
	local grown = growOffline(alchemy, profile)
	states[player] = {
		alchemy = alchemy,
		realmIndex = profile.realm,
		lastGatherClock = os.clock(),
		lastActionTime = -math.huge,
		pendingQi = 0,
		busy = false,
	}
	local notice: AlchemyConfig.Notice? = if grown > 0
		then { ok = true, text = `While you were in seclusion, {grown} spirit herbs ripened.` }
		else nil
	sync(player, notice)
end

local function onPlayerRemoving(player: Player)
	PlayerData.releaseSection(player, SECTION_NAME)
	states[player] = nil
end

local function growLoop()
	while true do
		task.wait(GROW_INTERVAL)
		for player, state in states do
			if not state.busy and settle(state) then
				sync(player)
			end
		end
	end
end

local function createRemotes(): RemoteEvent
	local folder = ReplicatedStorage:FindFirstChild(AlchemyConfig.REMOTES_FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = AlchemyConfig.REMOTES_FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end
	assert(folder, "AlchemyRemotes folder missing")

	local remotes: { [string]: RemoteEvent } = {}
	for _, name in { AlchemyConfig.ACTION_REMOTE_NAME, AlchemyConfig.SYNC_REMOTE_NAME } do
		local remote = folder:FindFirstChild(name) :: RemoteEvent?
		if not remote then
			local created = Instance.new("RemoteEvent")
			created.Name = name
			created.Parent = folder
			remote = created
		end
		remotes[name] = remote :: RemoteEvent
	end
	remotes[AlchemyConfig.ACTION_REMOTE_NAME].OnServerEvent:Connect(onAction)
	return remotes[AlchemyConfig.SYNC_REMOTE_NAME]
end

function AlchemyService.start()
	if started then
		return
	end
	started = true
	syncRemote = createRemotes()
	PlayerData.registerSection(SECTION_NAME, writeProfile)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	task.spawn(growLoop)
end

return AlchemyService
