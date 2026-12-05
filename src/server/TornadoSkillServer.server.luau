-- Tornado skill (server): checks a cast, tells every client to draw it, and moves the enemies it catches:
-- pulled in on a spiral, lifted and tumbled, then thrown outward by the collapse's shockwave.
-- Enemies: any Humanoid model that is not a player's character.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Skills = game:GetService("ReplicatedStorage"):WaitForChild("Skills")
local Skill = require(Skills:WaitForChild("TornadoSkill"))
local remote = Skills:WaitForChild("TornadoCast") :: RemoteEvent

local COOLDOWN = 4  -- seconds between casts per player
local RANGE = 90    -- how far from the caster the tornado may form
local TOSS_OUT, TOSS_UP = 75, 48
local V3, UP = Vector3.new, Vector3.yAxis

local lastCast: { [Player]: number } = {}
Players.PlayerRemoving:Connect(function(p) lastCast[p] = nil end)

local function finite(v: Vector3): boolean
	return v == v and v.Magnitude < 1e6
end

local function enemiesNear(at: Vector3, r: number, caught): { Model }
	local found, seen = {}, {}
	local params = OverlapParams.new()
	for _, part in workspace:GetPartBoundsInRadius(at, r, params) do
		local m = part:FindFirstAncestorOfClass("Model")
		if m and not seen[m] and not caught[m] then
			seen[m] = true
			local hum = m:FindFirstChildOfClass("Humanoid")
			local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hum and hum.Health > 0 and root and not root.Anchored and Players:GetPlayerFromCharacter(m) == nil then
				table.insert(found, m)
			end
		end
	end
	return found
end

local function storm(at: Vector3)
	local caught = {}
	local t0 = os.clock()
	local life = Skill.COLLAPSE - Skill.FORM
	local nextScan = 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		local t = os.clock() - t0
		if t >= Skill.COLLAPSE then
			conn:Disconnect()
			for m, c in caught do -- the shockwave: out and up, then let them get back up
				if c.root.Parent then
					local out = (c.root.Position - at) * V3(1, 0, 1)
					out = if out.Magnitude > 0.1 then out.Unit else V3(1, 0, 0)
					c.root.AssemblyLinearVelocity = out * TOSS_OUT + UP * TOSS_UP
				end
			end
			task.delay(1.4, function()
				for m, c in caught do
					if c.hum.Parent then
						c.hum.PlatformStand = false
						c.hum:ChangeState(Enum.HumanoidStateType.GettingUp)
					end
					if c.root.Parent then
						pcall(function() c.root:SetNetworkOwnershipAuto() end)
					end
				end
			end)
			return
		end
		if t < Skill.FORM then
			return
		end
		local u = (t - Skill.FORM) / life
		if t >= nextScan then -- the pull reaches a little further as the storm grows
			nextScan = t + 0.15
			for _, m in enemiesNear(at, Skill.RADIUS * (0.7 + 0.3 * u), caught) do
				local root = m:FindFirstChild("HumanoidRootPart") :: BasePart
				local hum = m:FindFirstChildOfClass("Humanoid") :: Humanoid
				pcall(function() root:SetNetworkOwner(nil) end)
				hum.PlatformStand = true
				local d = (root.Position - at) * V3(1, 0, 1)
				caught[m] = {
					root = root, hum = hum,
					a = math.atan2(d.Z, d.X), r = d.Magnitude,
					lift = 6 + 10 * math.random(), bob = math.random() * 6,
					tum = V3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16,
				}
			end
		end
		local w = math.pi * 2 * (0.5 + 1.5 * u) -- turns faster as it builds
		for m, c in caught do
			if not c.root.Parent then
				caught[m] = nil
				continue
			end
			c.r += (5 + 2 * math.sin(t * 3 + c.bob) - c.r) * math.min(1, 2.5 * dt)
			c.a += w * dt
			local h = (c.lift + 10 * u) * math.min(1, (t - Skill.FORM) * 1.5) + 2 * math.sin(t * 4 + c.bob)
			local want = at + V3(math.cos(c.a), 0, math.sin(c.a)) * c.r + UP * (3 + h)
			local v = (want - c.root.Position) / math.max(dt, 1 / 60) * 0.35
			if v.Magnitude > 140 then
				v = v.Unit * 140
			end
			c.root.AssemblyLinearVelocity = v
			c.root.AssemblyAngularVelocity = c.tum
		end
	end)
end

remote.OnServerEvent:Connect(function(player: Player, pos: any)
	if typeof(pos) ~= "Vector3" or not finite(pos) then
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
	local hit = workspace:Raycast(pos + UP * 6, UP * -80, params)
	local at = if hit then hit.Position else pos
	remote:FireAllClients(at, player)
	storm(at)
end)
