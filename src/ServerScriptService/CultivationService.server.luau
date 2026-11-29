--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Realms = require(ReplicatedStorage.Shared.Realms)
local RemotesModule = require(ReplicatedStorage.Shared.Remotes)
local Summons = require(ReplicatedStorage.Shared.Summons)

type Realm = typeof(Realms[1])

type PlayerState = {
	qi: number,
	realmIndex: number,
	isMeditating: boolean,
	lastTickTime: number,
	totalQiEarned: number,
	lastToggleTime: number,
	lastBreakthroughTime: number,
	spiritStones: number,
	ownedSummons: { [string]: number },
	qiMultiplier: number,
	lastSummonTime: number,
}

local playerStates: { [Player]: PlayerState } = {}

local TICK_INTERVAL = 0.5
local RATE_LIMIT_TOGGLE = 0.3
local RATE_LIMIT_BREAKTHROUGH = 0.5
local RATE_LIMIT_SUMMON = 1.0

local function createRemotes()
	local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
	if not remotesFolder then
		remotesFolder = Instance.new("Folder")
		remotesFolder.Name = "Remotes"
		remotesFolder.Parent = ReplicatedStorage
	end

	for _, remoteName in
		{
			RemotesModule.ToggleMeditate,
			RemotesModule.RequestBreakthrough,
			RemotesModule.StateSync,
			RemotesModule.RequestSummon,
			RemotesModule.SummonResult,
		}
	do
		if not remotesFolder:FindFirstChild(remoteName) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = remoteName
			remote.Parent = remotesFolder
		end
	end
end

local function getRemote(remoteName: string): RemoteEvent
	return RemotesModule.GetRemote(remoteName)
end

local function initializePlayerState(_player: Player): PlayerState
	local now = os.clock()
	return {
		qi = 0,
		realmIndex = 1,
		isMeditating = false,
		lastTickTime = now,
		totalQiEarned = 0,
		lastToggleTime = now,
		lastBreakthroughTime = now,
		spiritStones = Summons.STARTER_GRANT,
		ownedSummons = {},
		qiMultiplier = 1.0,
		lastSummonTime = now,
	}
end

local function getCurrentRealm(state: PlayerState): Realm
	return Realms[state.realmIndex]
end

local function getNextRealm(state: PlayerState): Realm?
	return Realms[state.realmIndex + 1]
end

local function calculateQiMultiplier(ownedSummons: { [string]: number }): number
	local bestMultiplier = 1.0
	for manualId, _count in ownedSummons do
		local manual = Summons.getManual(manualId)
		if manual and manual.qiMultiplier > bestMultiplier then
			bestMultiplier = manual.qiMultiplier
		end
	end
	return bestMultiplier
end

local function sendStateSync(player: Player, state: PlayerState)
	local currentRealm = getCurrentRealm(state)
	local nextRealm = getNextRealm(state)

	local stateData = {
		qi = state.qi,
		realmIndex = state.realmIndex,
		realmName = currentRealm.name,
		isMeditating = state.isMeditating,
		passiveQiPerSec = currentRealm.passiveQiPerSec,
		meditateQiBonus = currentRealm.meditateQiBonus,
		nextRealmName = if nextRealm then nextRealm.name else nil,
		nextRealmQiRequired = if nextRealm then nextRealm.qiRequired else nil,
		spiritStones = state.spiritStones,
		qiMultiplier = state.qiMultiplier,
	}

	getRemote(RemotesModule.StateSync):FireClient(player, stateData)
end

local function onPlayerAdded(player: Player)
	local state = initializePlayerState(player)
	playerStates[player] = state
	task.wait(0.1)
	sendStateSync(player, state)
end

local function onPlayerRemoving(player: Player)
	playerStates[player] = nil
end

local function onToggleMeditate(player: Player)
	local state = playerStates[player]
	if not state then
		return
	end

	local now = os.clock()
	if now - state.lastToggleTime < RATE_LIMIT_TOGGLE then
		return
	end

	state.lastToggleTime = now
	state.isMeditating = not state.isMeditating
	sendStateSync(player, state)
end

local function onRequestBreakthrough(player: Player)
	local state = playerStates[player]
	if not state then
		return
	end

	local now = os.clock()
	if now - state.lastBreakthroughTime < RATE_LIMIT_BREAKTHROUGH then
		return
	end

	local nextRealm = getNextRealm(state)
	if not nextRealm then
		return
	end

	if state.qi >= nextRealm.qiRequired then
		state.lastBreakthroughTime = now
		state.realmIndex += 1
		state.spiritStones += Summons.BREAKTHROUGH_REWARD
		sendStateSync(player, state)
	end
end

local function rollSummon(rng: Random, guaranteeRarePlus: boolean): string
	local totalWeight = 0
	for _, tier in Summons.RarityTiers do
		totalWeight += tier.weight
	end

	local roll = rng:NextNumber(0, totalWeight)
	local accumulator = 0
	local selectedRarity = "common"

	for _, tier in Summons.RarityTiers do
		accumulator += tier.weight
		if roll <= accumulator then
			selectedRarity = tier.id
			break
		end
	end

	if guaranteeRarePlus and selectedRarity == "common" then
		selectedRarity = "rare"
	end

	local manualsInRarity = {}
	for _, manual in Summons.Manuals do
		if manual.rarity == selectedRarity then
			table.insert(manualsInRarity, manual)
		end
	end

	if #manualsInRarity == 0 then
		return Summons.Manuals[1].id
	end

	return manualsInRarity[rng:NextInteger(1, #manualsInRarity)].id
end

local function onRequestSummon(player: Player, summonType: string)
	local state = playerStates[player]
	if not state then
		return
	end

	local now = os.clock()
	if now - state.lastSummonTime < RATE_LIMIT_SUMMON then
		return
	end

	if summonType ~= "single" and summonType ~= "multi" then
		return
	end

	local cost = if summonType == "single" then Summons.SINGLE_COST else Summons.MULTI_COST
	if state.spiritStones < cost then
		return
	end

	state.lastSummonTime = now
	state.spiritStones -= cost

	local rng = Random.new()
	local pulledManuals = {}
	local highestRarity = "common"
	local rarityOrder = { "common", "rare", "epic", "legendary", "heavenly" }
	local highestRarityIndex = 1

	if summonType == "single" then
		local manualId = rollSummon(rng, false)
		table.insert(pulledManuals, manualId)

		local manual = Summons.getManual(manualId)
		if manual then
			highestRarity = manual.rarity
		end
	else
		for i = 1, Summons.MULTI_COUNT do
			local guaranteeRarePlus = (i == Summons.MULTI_COUNT)
			local manualId = rollSummon(rng, guaranteeRarePlus)
			table.insert(pulledManuals, manualId)

			local manual = Summons.getManual(manualId)
			if manual then
				local rarityIndex = table.find(rarityOrder, manual.rarity) or 1
				if rarityIndex > highestRarityIndex then
					highestRarityIndex = rarityIndex
					highestRarity = manual.rarity
				end
			end
		end
	end

	for _, manualId in pulledManuals do
		state.ownedSummons[manualId] = (state.ownedSummons[manualId] or 0) + 1
	end

	state.qiMultiplier = calculateQiMultiplier(state.ownedSummons)

	sendStateSync(player, state)

	getRemote(RemotesModule.SummonResult):FireClient(player, {
		pulledManuals = pulledManuals,
		highestRarity = highestRarity,
	})
end

local function tickLoop()
	while true do
		task.wait(TICK_INTERVAL)

		local now = os.clock()
		for player, state in playerStates do
			local deltaTime = now - state.lastTickTime
			state.lastTickTime = now

			local currentRealm = getCurrentRealm(state)
			local qiGain = currentRealm.passiveQiPerSec * deltaTime

			if state.isMeditating then
				qiGain += currentRealm.meditateQiBonus * deltaTime
			end

			qiGain *= state.qiMultiplier

			state.qi += qiGain
			state.totalQiEarned += qiGain

			sendStateSync(player, state)
		end
	end
end

local function initialize()
	createRemotes()

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	getRemote(RemotesModule.ToggleMeditate).OnServerEvent:Connect(onToggleMeditate)
	getRemote(RemotesModule.RequestBreakthrough).OnServerEvent:Connect(onRequestBreakthrough)
	getRemote(RemotesModule.RequestSummon).OnServerEvent:Connect(onRequestSummon)

	task.spawn(tickLoop)
end

initialize()
