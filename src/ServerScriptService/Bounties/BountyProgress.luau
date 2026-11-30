--!strict

-- Dependency-free hook other server systems call when a bounty-relevant action completes:
--   BountyProgress.record(player, BountyConfig.Kinds.Forge)
-- BountyService binds the listener at startup; records before then are dropped. The listener runs in its own
-- thread so a hook can never yield or error inside the caller.

local BountyProgress = {}

local listener: ((Player, string, number) -> ())? = nil

function BountyProgress.bind(callback: (Player, string, number) -> ())
	listener = callback
end

function BountyProgress.record(player: Player, kind: string, amount: number?)
	local callback = listener
	if callback then
		task.spawn(callback, player, kind, amount or 1)
	end
end

return BountyProgress
