-- Fireball (server): checks a cast and tells every client to draw it from the caster's hand to the landing point.
-- Visual only: no damage yet (the hit lands Skill.CHARGE + Skill.flightTime(from, landing) seconds after the cast).
local Players = game:GetService("Players")
local Skills = game:GetService("ReplicatedStorage"):WaitForChild("Skills")
local remote = Skills:WaitForChild("FireballCast") :: RemoteEvent

local COOLDOWN = 1.2 -- seconds between casts per player
local RANGE = 90     -- how far from the caster it may land

local lastCast: { [Player]: number } = {}
Players.PlayerRemoving:Connect(function(p) lastCast[p] = nil end)

remote.OnServerEvent:Connect(function(player: Player, pos: any)
	if typeof(pos) ~= "Vector3" or pos ~= pos or pos.Magnitude > 1e6 then
		return
	end
	local now = os.clock()
	if now - (lastCast[player] or -math.huge) < COOLDOWN then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or (pos - root.Position).Magnitude > RANGE then
		return
	end
	lastCast[player] = now
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(pos + Vector3.yAxis * 6, Vector3.yAxis * -80, params)
	local landing = if hit then hit.Position else pos
	-- the hand: in front of the chest, toward the landing point
	local flat = (landing - root.Position) * Vector3.new(1, 0, 1)
	local dir = if flat.Magnitude > 0.1 then flat.Unit else root.CFrame.LookVector
	remote:FireAllClients(root.Position + dir * 2.5 + Vector3.yAxis * 1.2, landing, player)
end)
