--!strict

-- Remote names and payload types for Sect Rebirth / Dao Seals.
-- Client -> server: RebirthAction:FireServer(action, nodeId?). Server -> client: RebirthSync:FireClient(snapshot, notice?, summary?).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type Snapshot = {
	count: number,
	daoSeals: number,
	bestStage: number, -- 破境 record: the highest stage a rebirth was made from
	multiplier: number,
	highestCleared: number,
	requiredStage: number,
	sealsOnRebirth: number, -- what a rebirth right now would grant (record seals included); 0 = not eligible
	recordSeals: number, -- the 破境 share of sealsOnRebirth
	cooldownSeconds: number, -- seconds until the next rebirth is allowed
	runStart: number, -- the stage this run started from (Rebirth Head Start)
	restartStage: number, -- the stage the next rebirth would restart from
	-- 悟道 Dao Tree.
	insight: number, -- Dao Seals not yet spent on the tree
	ranks: { [string]: number },
	canRespec: boolean,
}

export type Notice = {
	ok: boolean,
	text: string,
}

export type Summary = {
	sealsGained: number,
	recordSeals: number, -- the 破境 share of sealsGained
	fromStage: number, -- the stage this rebirth was made from
	newRecord: boolean,
	count: number,
	daoSeals: number,
	bestStage: number,
}

local RebirthRemotes = {
	FOLDER_NAME = "RebirthRemotes",
	ACTION = "RebirthAction",
	SYNC = "RebirthSync",
}

RebirthRemotes.Actions = {
	Sync = "Sync",
	Rebirth = "Rebirth", -- no args; the server checks eligibility from its own records
	BuyNode = "BuyNode", -- nodeId; the server checks the node, its rank, its parent and the Insight left
	Respec = "Respec", -- no args; refunds every rank, once per rebirth
}

function RebirthRemotes.getRemote(name: string): RemoteEvent
	local folder = ReplicatedStorage:WaitForChild(RebirthRemotes.FOLDER_NAME)
	return folder:WaitForChild(name) :: RemoteEvent
end

return RebirthRemotes
