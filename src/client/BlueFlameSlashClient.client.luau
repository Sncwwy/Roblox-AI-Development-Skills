-- Draws every blue flame slash the server announces. Keep this; the test key below is the part to replace.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Skills = game:GetService("ReplicatedStorage"):WaitForChild("Skills")
local BlueFlameSlash = require(Skills:WaitForChild("BlueFlameSlash"))
local remote = Skills:WaitForChild("BlueFlameSlashCast") :: RemoteEvent
local player = Players.LocalPlayer

task.spawn(BlueFlameSlash.preload)

remote.OnClientEvent:Connect(function(caster: Player, cf: CFrame, hits)
	BlueFlameSlash.play(cf, hits, caster == player)
end)

-- TEST BINDING: press C to slash the way your character faces. Replace with the game's skill input.
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.C then
		remote:FireServer()
	end
end)
