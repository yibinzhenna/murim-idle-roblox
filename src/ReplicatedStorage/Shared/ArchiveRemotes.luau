--!strict

-- Remote names and payload types for the Archive of Deeds (see ArchiveConfig).
-- Client -> server: ArchiveAction:FireServer(action, ...). Server -> client: ArchiveSync:FireClient(snapshot, notice?).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type Snapshot = {
	bestStage: number,
	heroLevels: { number }, -- every owned hero's level, highest first
	claimed: { [string]: boolean },
}

export type Notice = {
	ok: boolean,
	text: string,
}

local ArchiveRemotes = {
	FOLDER_NAME = "ArchiveRemotes",
	ACTION = "ArchiveAction",
	SYNC = "ArchiveSync",
	PANEL_NAME = "ArchiveDeeds",
}

ArchiveRemotes.Actions = {
	Sync = "Sync",
	Claim = "Claim", -- (milestoneId: string) the server re-checks progress from its own records
}

function ArchiveRemotes.getRemote(name: string): RemoteEvent
	local folder = ReplicatedStorage:WaitForChild(ArchiveRemotes.FOLDER_NAME)
	return folder:WaitForChild(name) :: RemoteEvent
end

return ArchiveRemotes
