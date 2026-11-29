--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Realms = require(ReplicatedStorage.Shared.Realms)
local RemotesModule = require(ReplicatedStorage.Shared.Remotes)

type Realm = typeof(Realms[1])

type PlayerState = {
	qi: number,
	realmIndex: number,
	isMeditating: boolean,
	lastTickTime: number,
	totalQiEarned: number,
	lastToggleTime: number,
	lastBreakthroughTime: number,
}

local playerStates: { [Player]: PlayerState } = {}

local TICK_INTERVAL = 0.5
local RATE_LIMIT_TOGGLE = 0.3
local RATE_LIMIT_BREAKTHROUGH = 0.5

local function createRemotes()
	local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
	if not remotesFolder then
		remotesFolder = Instance.new("Folder")
		remotesFolder.Name = "Remotes"
		remotesFolder.Parent = ReplicatedStorage
	end

	for _, remoteName in { RemotesModule.ToggleMeditate, RemotesModule.RequestBreakthrough, RemotesModule.StateSync } do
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
	}
end

local function getCurrentRealm(state: PlayerState): Realm
	return Realms[state.realmIndex]
end

local function getNextRealm(state: PlayerState): Realm?
	return Realms[state.realmIndex + 1]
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
		sendStateSync(player, state)
	end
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

	task.spawn(tickLoop)
end

initialize()
