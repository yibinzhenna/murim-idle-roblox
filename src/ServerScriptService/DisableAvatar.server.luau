--!strict

-- The game is a full-screen idle battler: no Roblox avatar ever spawns, so nobody can fall or die.

local Players = game:GetService("Players")

Players.CharacterAutoLoads = false

local function removeCharacter(character: Model?)
	if character then
		task.defer(function()
			character:Destroy()
		end)
	end
end

local function onPlayerAdded(player: Player)
	removeCharacter(player.Character)
	player.CharacterAdded:Connect(removeCharacter)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end
