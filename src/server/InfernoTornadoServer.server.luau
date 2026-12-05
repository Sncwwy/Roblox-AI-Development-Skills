-- Inferno Tornado (server): checks a cast and tells every client to draw it. Visual only: no damage yet.
local Players = game:GetService("Players")
local Skills = game:GetService("ReplicatedStorage"):WaitForChild("Skills")
local Skill = require(Skills:WaitForChild("InfernoTornado"))
local remote = Skills:WaitForChild("InfernoCast") :: RemoteEvent

local COOLDOWN = Skill.DURATION + 0.5 -- one standing tornado per player
local RANGE = 90                      -- how far from the caster it may erupt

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
	remote:FireAllClients(if hit then hit.Position else pos, player)
end)
