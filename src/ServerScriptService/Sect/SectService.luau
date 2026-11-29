--!strict

-- Server-authoritative Sect & Disciples. Players assign owned characters as disciples; each adds flat
-- passive Qi/sec (see SectConfig). Clients only send (action, characterId); every number is the server's.
--
-- CultivationService calls `SectService.getQiPerSecond(player, state)` each tick, which also hands this
-- service a read-only view of the live owned characters and realm used for recruit/slot checks.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Characters = require(ReplicatedStorage.Shared.Characters)
local SectConfig = require(ReplicatedStorage.Shared.SectConfig)

local PlayerData = require(script.Parent.Parent.Persistence.PlayerData)

export type Cultivator = {
	ownedCharacters: { [string]: number },
	realmIndex: number,
}

type State = {
	sect: SectConfig.Sect,
	cultivator: Cultivator?,
	joinedOwned: { [string]: number },
	joinedRealm: number,
	lastActionTime: number,
	busy: boolean,
}

local SECTION_NAME = "sect"
local RATE_LIMIT = 0.25
local Actions = SectConfig.Actions

local SectService = {}

local states: { [Player]: State } = {}
local syncRemote: RemoteEvent
local started = false

function SectService.getQiPerSecond(player: Player, cultivator: Cultivator): number
	local state = states[player]
	if not state then
		return 0
	end
	state.cultivator = cultivator
	return SectConfig.getQiPerSecond(state.sect)
end

local function getOwned(state: State): { [string]: number }
	local cultivator = state.cultivator
	return if cultivator then cultivator.ownedCharacters else state.joinedOwned
end

local function refreshSlots(state: State)
	local cultivator = state.cultivator
	state.sect.slots = SectConfig.getSlots(if cultivator then cultivator.realmIndex else state.joinedRealm)
end

local function buildSnapshot(state: State): SectConfig.Snapshot
	refreshSlots(state)
	local sect = state.sect
	local owned = getOwned(state)

	local disciples: { SectConfig.DiscipleView } = {}
	local candidates: { string } = {}
	for _, character in Characters.List do
		local disciple = sect.disciples[character.id]
		if disciple then
			table.insert(disciples, {
				characterId = character.id,
				level = disciple.level,
				qiPerSecond = SectConfig.getDiscipleQiPerSecond(character.id, disciple.level),
				levelUpCost = SectConfig.getLevelUpCost(character.id, disciple.level),
			})
		elseif (owned[character.id] or 0) > 0 then
			table.insert(candidates, character.id)
		end
	end

	local cultivator = state.cultivator
	return {
		slots = sect.slots,
		nextSlotRealm = SectConfig.getNextSlotRealm(if cultivator then cultivator.realmIndex else state.joinedRealm),
		qiPerSecond = SectConfig.getQiPerSecond(sect),
		disciples = disciples,
		candidates = candidates,
	}
end

local function sync(player: Player, notice: SectConfig.Notice?)
	local state = states[player]
	if state then
		syncRemote:FireClient(player, buildSnapshot(state), notice)
	end
end

local function spendCoins(player: Player, amount: number): boolean
	local bridge = ServerStorage:FindFirstChild("StoryEconomyBridge")
	local spend = bridge and bridge:FindFirstChild("SpendCoins")
	if not spend or not spend:IsA("BindableFunction") then
		warn("[SectService] StoryEconomyBridge.SpendCoins missing; cannot level disciples")
		return false
	end
	local ok, spent = pcall(function(): boolean
		return spend:Invoke(player, amount) == true
	end)
	return ok and spent
end

local function recruit(state: State, characterId: string, name: string): SectConfig.Notice
	refreshSlots(state)
	local sect = state.sect
	if sect.disciples[characterId] then
		return { ok = false, text = `{name} already serves the sect.` }
	end
	if (getOwned(state)[characterId] or 0) <= 0 then
		return { ok = false, text = `{name} has not answered your summons.` }
	end
	if SectConfig.countDisciples(sect) >= sect.slots then
		return { ok = false, text = "Every seat in the hall is taken. Break through to open another." }
	end
	sect.disciples[characterId] = { level = 1, assignedAt = os.time() }
	return { ok = true, text = `{name} bows and joins the sect.` }
end

local function dismiss(state: State, characterId: string, name: string): SectConfig.Notice?
	if not state.sect.disciples[characterId] then
		return nil
	end
	state.sect.disciples[characterId] = nil
	return { ok = true, text = `{name} leaves the hall. Their training is set aside.` }
end

local function levelUp(player: Player, state: State, characterId: string, name: string): SectConfig.Notice?
	local disciple = state.sect.disciples[characterId]
	if not disciple then
		return nil
	end
	local cost = SectConfig.getLevelUpCost(characterId, disciple.level)
	if not cost then
		return { ok = false, text = `{name} has mastered all you can teach.` }
	end

	state.busy = true
	local spent = spendCoins(player, cost)
	state.busy = false
	if states[player] ~= state or state.sect.disciples[characterId] ~= disciple then
		return nil
	end
	if not spent then
		return { ok = false, text = `Training {name} needs {cost} Coins.` }
	end
	disciple.level += 1
	return { ok = true, text = `{name} reaches level {disciple.level}.` }
end

local function onAction(player: Player, action: unknown, characterId: unknown)
	local state = states[player]
	if not state or state.busy or typeof(action) ~= "string" then
		return
	end
	local now = os.clock()
	if now - state.lastActionTime < RATE_LIMIT then
		return
	end
	state.lastActionTime = now

	if action == Actions.Sync then
		sync(player)
		return
	end

	local character = if typeof(characterId) == "string" then Characters.get(characterId) else nil
	if not character then
		return
	end

	local notice: SectConfig.Notice? = nil
	if action == Actions.Recruit then
		notice = recruit(state, character.id, character.name)
	elseif action == Actions.Dismiss then
		notice = dismiss(state, character.id, character.name)
	elseif action == Actions.LevelUp then
		notice = levelUp(player, state, character.id, character.name)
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
	refreshSlots(state)
	local disciples: { [string]: SectConfig.Disciple } = {}
	for characterId, disciple in state.sect.disciples do
		disciples[characterId] = table.clone(disciple)
	end
	profile.sect = { disciples = disciples, slots = state.sect.slots }
end

local function onPlayerAdded(player: Player)
	local profile = PlayerData.waitForProfile(player)
	if not profile then
		return
	end
	states[player] = {
		sect = SectConfig.sanitize(profile.sect, profile.characters, profile.realm),
		cultivator = nil,
		joinedOwned = table.clone(profile.characters),
		joinedRealm = profile.realm,
		lastActionTime = -math.huge,
		busy = false,
	}
	sync(player)
end

local function onPlayerRemoving(player: Player)
	PlayerData.releaseSection(player, SECTION_NAME)
	states[player] = nil
end

local function createRemotes(): RemoteEvent
	local folder = ReplicatedStorage:FindFirstChild(SectConfig.REMOTES_FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = SectConfig.REMOTES_FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end
	assert(folder, "SectRemotes folder missing")

	local remotes: { [string]: RemoteEvent } = {}
	for _, name in { SectConfig.ACTION_REMOTE_NAME, SectConfig.SYNC_REMOTE_NAME } do
		local remote = folder:FindFirstChild(name) :: RemoteEvent?
		if not remote then
			local created = Instance.new("RemoteEvent")
			created.Name = name
			created.Parent = folder
			remote = created
		end
		remotes[name] = remote :: RemoteEvent
	end
	remotes[SectConfig.ACTION_REMOTE_NAME].OnServerEvent:Connect(onAction)
	return remotes[SectConfig.SYNC_REMOTE_NAME]
end

function SectService.start()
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
end

return SectService
