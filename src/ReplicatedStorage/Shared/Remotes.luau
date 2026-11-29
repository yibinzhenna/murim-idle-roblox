--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {
	ToggleMeditate = "ToggleMeditate",
	RequestBreakthrough = "RequestBreakthrough",
	StateSync = "StateSync",
	RequestSummon = "RequestSummon",
	SummonResult = "SummonResult",
	CompletePrologue = "CompletePrologue",
	RequestTutorialSummon = "RequestTutorialSummon",
}

function Remotes.GetRemote(remoteName: string): RemoteEvent
	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotesFolder:FindFirstChild(remoteName) :: RemoteEvent?
	if not remote then
		error(`Remote {remoteName} not found in ReplicatedStorage.Remotes`)
	end
	return remote
end

return Remotes
