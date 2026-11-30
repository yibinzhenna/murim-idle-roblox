--!strict

-- Remote names and payload types for Sect Rebirth / Dao Seals.
-- Client -> server: RebirthAction:FireServer(action). Server -> client: RebirthSync:FireClient(snapshot, notice?, summary?).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type Snapshot = {
	count: number,
	daoSeals: number,
	multiplier: number,
	highestCleared: number,
	requiredStage: number,
	sealsOnRebirth: number, -- what a rebirth right now would grant; 0 = not eligible
	cooldownSeconds: number, -- seconds until the next rebirth is allowed
}

export type Notice = {
	ok: boolean,
	text: string,
}

export type Summary = {
	sealsGained: number,
	count: number,
	daoSeals: number,
}

local RebirthRemotes = {
	FOLDER_NAME = "RebirthRemotes",
	ACTION = "RebirthAction",
	SYNC = "RebirthSync",
}

RebirthRemotes.Actions = {
	Sync = "Sync",
	Rebirth = "Rebirth", -- no args; the server checks eligibility from its own records
}

function RebirthRemotes.getRemote(name: string): RemoteEvent
	local folder = ReplicatedStorage:WaitForChild(RebirthRemotes.FOLDER_NAME)
	return folder:WaitForChild(name) :: RemoteEvent
end

return RebirthRemotes
