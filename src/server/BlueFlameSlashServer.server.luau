-- Blue Flame Slash (server): checks a cast, finds the enemies the sweep and the wave reach, tells every client to draw
-- it, and knocks each enemy back when its hit lands. Enemies: any Humanoid model that is not a player's.
-- No damage yet: add it where the knockback is if the game's combat wants it.
local Players = game:GetService("Players")
local Skills = game:GetService("ReplicatedStorage"):WaitForChild("Skills")
local Skill = require(Skills:WaitForChild("BlueFlameSlash"))
local remote = Skills:WaitForChild("BlueFlameSlashCast") :: RemoteEvent

local COOLDOWN = 1.2
local lastCast: { [Player]: number } = {}
Players.PlayerRemoving:Connect(function(p)
	lastCast[p] = nil
end)

-- enemies in the sweep (a half circle round the caster) or the wave's lane in front
local function struck(cf: CFrame): { { model: Model, root: BasePart, along: number } }
	local fwd = (cf.LookVector * Vector3.new(1, 0, 1)).Unit
	local right = fwd:Cross(Vector3.yAxis)
	local found, seen = {}, {}
	local centre = cf.Position + fwd * (Skill.LENGTH * 0.5)
	for _, part in workspace:GetPartBoundsInRadius(centre, Skill.LENGTH * 0.5 + Skill.REACH) do
		local m = part:FindFirstAncestorOfClass("Model")
		if m and not seen[m] then
			seen[m] = true
			local hum = m:FindFirstChildOfClass("Humanoid")
			local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hum and hum.Health > 0 and root and Players:GetPlayerFromCharacter(m) == nil then
				local d = root.Position - cf.Position
				local along, across = d:Dot(fwd), math.abs(d:Dot(right))
				local inSweep = (d * Vector3.new(1, 0, 1)).Magnitude <= Skill.REACH + 1 and along > -2
				local inWave = along > 0 and along <= Skill.LENGTH and across <= Skill.LANE + 1
				if math.abs(d.Y) < 8 and (inSweep or inWave) then
					table.insert(found, { model = m, root = root, along = math.max(along, 0) })
				end
			end
		end
	end
	return found
end

remote.OnServerEvent:Connect(function(player: Player)
	local now = os.clock()
	if now - (lastCast[player] or -math.huge) < COOLDOWN then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then
		return
	end
	lastCast[player] = now
	local cf = root.CFrame
	local fwd = (cf.LookVector * Vector3.new(1, 0, 1)).Unit
	local hits, list = {}, struck(cf)
	for _, h in list do
		table.insert(hits, { pos = h.root.Position, along = h.along })
	end
	remote:FireAllClients(player, cf, hits)

	for _, h in list do
		task.delay(Skill.hitTime(h.along), function()
			if h.root.Parent and not h.root.Anchored then
				h.root.AssemblyLinearVelocity = fwd * 42 + Vector3.yAxis * 18
			end
		end)
	end
end)
