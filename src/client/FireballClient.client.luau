-- Draws every fireball the server announces. Keep this; the test key below is the part to replace.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Skills = game:GetService("ReplicatedStorage"):WaitForChild("Skills")
local Skill = require(Skills:WaitForChild("FireballSkill"))
local remote = Skills:WaitForChild("FireballCast") :: RemoteEvent
local player = Players.LocalPlayer

remote.OnClientEvent:Connect(function(from: Vector3, landing: Vector3, caster: Player)
	Skill.play(from, landing, caster == player)
end)

-- TEST BINDING: press V to throw at the nearest enemy (or 40 studs ahead). Replace with the game's skill input.
local RANGE = 80
local function nearestEnemy(from: Vector3): Model?
	local best, bestD = nil, RANGE
	for _, h in workspace:GetDescendants() do
		if h:IsA("Humanoid") and h.Health > 0 and Players:GetPlayerFromCharacter(h.Parent) == nil then
			local m = h.Parent
			if m and m:IsA("Model") then
				local d = (m:GetPivot().Position - from).Magnitude
				if d < bestD then best, bestD = m, d end
			end
		end
	end
	return best
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= Enum.KeyCode.V then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local target = nearestEnemy(root.Position)
	remote:FireServer(if target then target:GetPivot().Position else root.Position + root.CFrame.LookVector * 40)
end)
