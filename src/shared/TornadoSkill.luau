-- Tornado skill (client visual): a funnel forms at a point, pulls dust, rocks and leaves into a climbing spiral, grows
-- taller and spins faster, then collapses inward and releases a circular shockwave. Built on the RoDesigner fx kit
-- (ReplicatedStorage.Fx.FxLayers). The server (TornadoSkillServer) moves the enemies on the same clock.
--   TornadoSkill.play(floorPosition, castByMe)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FxLayers -- required on the first play, so the server can require this module for the timings alone

local Skill = {}
-- shared with the server so the pull, the lift and the toss land on the visual's beats
Skill.FORM = 0.3      -- the funnel starts to rise
Skill.COLLAPSE = 2.8  -- it snaps inward and the shockwave goes out
Skill.DURATION = 3.9
Skill.RADIUS = 30     -- pull reach (studs)
Skill.HEIGHT = 64     -- full funnel height
local R = 15          -- funnel's widest radius
local RISE = 1.4      -- seconds the funnel takes to reach full height
local SQUEEZE = 0.45  -- seconds of inward pull before the collapse

local V3, UP = Vector3.new, Vector3.yAxis
local rng = Random.new()
local SWOOSH = "rbxassetid://119369550183907" -- the wind swoosh sheet made for VoidTornado (4x4)

local function swooshSpec(P, k)
	return {
		Texture = SWOOSH,
		Grid = 4,
		Lifetime = NumberRange.new(0.3, 0.5),
		Speed = NumberRange.new(4 * k, 9 * k),
		SpreadAngle = Vector2.new(10, 10),
		Drag = 2,
		Rotation = NumberRange.new(-30, 30),
		RotSpeed = NumberRange.new(-120, 120),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 3 * k),
			NumberSequenceKeypoint.new(0.5, 5.5 * k),
			NumberSequenceKeypoint.new(1, 7 * k),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.35),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Color = ColorSequence.new(P.hot:Lerp(P.light, 0.3)),
		LightEmission = 0.6,
		Brightness = 1.6,
		ZOffset = 0.3,
	}
end

-- storm grey: dark enough to read as a solid funnel on a bright, sunny map
local STORM: any = {
	hot = Color3.fromRGB(250, 252, 255), light = Color3.fromRGB(196, 210, 220), mid = Color3.fromRGB(128, 146, 160),
	deep = Color3.fromRGB(74, 86, 100), dark = Color3.fromRGB(30, 36, 46),
}
-- a dark copy for the shock ring's underlay, so the ring reads on a bright floor
local SHADOW: any = { hot = Color3.fromRGB(150, 165, 178), light = Color3.fromRGB(84, 96, 110), mid = Color3.fromRGB(52, 60, 72),
	deep = Color3.fromRGB(30, 36, 44), dark = Color3.fromRGB(16, 20, 26) }
-- rolling smoke that rides the funnel wall: its bulk
local function cloudSpec(P, k)
	return {
		Texture = "sim_smoke_body",
		Grid = 4,
		Play = true,
		Lifetime = NumberRange.new(0.5, 0.8),
		Speed = NumberRange.new(10 * k, 18 * k),
		SpreadAngle = Vector2.new(6, 6),
		Drag = 2.5,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-90, 90),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 3 * k),
			NumberSequenceKeypoint.new(1, 6.5 * k),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, 0.3),
			NumberSequenceKeypoint.new(0.6, 0.5),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Color = ColorSequence.new(P.mid:Lerp(P.light, 0.4), P.deep),
		LightEmission = 0,
		LightInfluence = 0.3,
		Brightness = 1.4,
	}
end

local LEAF_COLORS = {
	Color3.fromRGB(96, 140, 52), Color3.fromRGB(128, 162, 60), Color3.fromRGB(176, 140, 58),
	Color3.fromRGB(150, 92, 40), Color3.fromRGB(70, 110, 44),
}
local fxFolder: Folder? = nil
local function folder(): Folder
	if fxFolder == nil or fxFolder.Parent == nil then
		local f = Instance.new("Folder")
		f.Name = "TornadoSkillFx" -- client-only parts: leaves
		f.Parent = workspace
		fxFolder = f
	end
	return fxFolder :: Folder
end

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function outCubic(x: number): number
	return 1 - (1 - x) ^ 3
end

-- at: the floor point. mine: true when the local player cast it (a stronger camera kick).
function Skill.play(at: Vector3, mine: boolean?)
	if FxLayers == nil then
		FxLayers = require(ReplicatedStorage:WaitForChild("Fx"):WaitForChild("FxLayers"))
		FxLayers.SPECS.tornadoSwoosh = swooshSpec
		FxLayers.SPECS.tornadoCloud = cloudSpec
		-- the funnel needs ~115 Beams and the VoidTornado hazard ~117: the kit's default cap (140) fits only one of them
		-- shortcut: raised cap = more draw calls on phones; lower it again if low-end devices drop frames
		FxLayers.maxBeams = math.max(FxLayers.maxBeams, 260)
		SHADOW = FxLayers.palette(SHADOW)
		STORM = FxLayers.palette(STORM) -- once: each palette made gets its own emitter pools
	end
	local fx = FxLayers.cast(STORM, { mine = mine == true })
	local life = Skill.COLLAPSE - Skill.FORM
	local H = Skill.HEIGHT

	-- the funnel's shape at cast time e, matching fx:revolve's own growth and squeeze
	local function shape(e: number): (number, number, number)
		local f = e - Skill.FORM
		local g = outCubic(math.clamp(f / RISE, 0, 1))
		local sq = smooth(life - SQUEEZE, life, f)
		return H * (0.25 + 0.75 * g), (0.45 + 0.55 * g) * (1 - 0.45 * sq), sq
	end
	local function radius(v: number, wide: number): number
		return R * (0.24 + 0.76 * v ^ 1.5) * wide
	end
	-- spin angle: speeds up from 1.2 to 4 turns a second as the storm builds
	local function spin(e: number): number
		local u = math.clamp(e / Skill.COLLAPSE, 0, 1)
		return math.pi * 2 * (1.2 * e + 1.4 * Skill.COLLAPSE * u * u)
	end

	-- 1. form: a ring closing on the spot, wind arcs on the floor, dust and air drawn in
	fx:ring(at, Skill.RADIUS, 3, 0.5, { ease = "in", alpha = 0.8 })
	fx:swirl(at, 8, 18, Skill.COLLAPSE, { spin = 520, alpha = 0.55 })
	fx:gather(at + UP * 2, 10, 0.4)
	fx:dust(at, 16)

	-- 2. the funnel: grows out of the floor over RISE seconds, squeezes tight before the collapse
	fx:after(Skill.FORM, function()
		fx:revolve(at, R, life, {
			profile = "funnel", h = H, spin = 1.6, lean = 0.06, bands = 7, ribbons = 3,
			rise = RISE, squeeze = SQUEEZE,
		})
		-- an outer veil of thin air, wider and slower: the storm's edge
		fx:revolve(at, R * 1.3, life, {
			profile = "funnel", h = H * 0.9, spin = 0.9, lean = 0.08, bands = 4, ribbons = 0,
			rise = RISE * 1.1, squeeze = SQUEEZE, lining = false, alpha = 0.45,
		})
		-- two long wind streaks climbing the funnel
		for i = 0, 1 do
			fx:ribbon(function(s: number, e: number): Vector3
				local t = e + Skill.FORM
				local hh, wide = shape(t)
				local v = s
				local a = v * 4 * math.pi + spin(t) * 1.15 + i * math.pi
				local rr = radius(v, wide) * 1.18 + 1
				return at + UP * (hh * v) + V3(math.cos(a), 0, math.sin(a)) * rr
			end, life, { n = 8, width = 1.8, dark = true, bright = 2.4 })
		end
	end)

	-- 3. the storm: streaks, swooshes, dust, rocks and leaves circling and climbing, faster as it builds
	local acc = 0
	fx:run(function(e: number, dt: number): boolean
		if e >= Skill.COLLAPSE then
			return false
		end
		if e < Skill.FORM then
			return true
		end
		local u = (e - Skill.FORM) / life
		local hh, wide = shape(e)
		acc += (22 + 34 * u) * dt
		while acc >= 1 do
			acc -= 1
			local v = rng:NextNumber() ^ 0.8
			local a = rng:NextNumber() * math.pi * 2
			local rr = radius(v, wide) * (1.05 + 0.35 * rng:NextNumber())
			local out, tan = V3(math.cos(a), 0, math.sin(a)), V3(-math.sin(a), 0, math.cos(a))
			local p = at + UP * (hh * v) + out * rr
			local roll = rng:NextNumber()
			if roll < 0.4 then
				fx:emit("tornadoCloud", p, 1, { size = 1 + 1.4 * v, dir = (tan + UP * 0.2).Unit })
			elseif roll < 0.75 then
				fx:emit("wind", p, 2, { size = 1 + 1.6 * v, dir = (tan + UP * 0.25 - out * 0.15).Unit })
			else
				fx:emit("tornadoSwoosh", p, 1, { size = 0.8 + 1.4 * v, dir = tan })
			end
		end
		return true
	end)
	for k = 0, 6 do
		local t = Skill.FORM + k * 0.34
		fx:after(t, function()
			local u = (t - Skill.FORM) / life
			fx:orbit(at, Skill.RADIUS * 0.8, 1.4, {
				n = 8, h = H * (0.35 + 0.4 * u), spin = 1.2 + 1.6 * u, size = 1.6,
				to = function(v: number) return radius(v, 1) * 0.9 end,
			})
			fx:wind(at, 18 + 10 * u)
			fx:dust(at, 12 + 6 * u)
		end)
	end

	-- leaves: thin client-only chips that spiral in and climb, then fly out with the shockwave
	local leaves = {}
	for i = 1, 22 do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size = V3(0.9, 0.05, 0.55) * (0.8 + 0.6 * rng:NextNumber())
		p.Color = LEAF_COLORS[rng:NextInteger(1, #LEAF_COLORS)]
		p.Material = Enum.Material.SmoothPlastic
		p.CFrame = CFrame.new(at - UP * 50)
		p.Parent = folder()
		leaves[i] = {
			p = p,
			a = rng:NextNumber() * math.pi * 2,
			far = Skill.RADIUS * (0.6 + 0.5 * rng:NextNumber()),
			t0 = Skill.FORM + 1.2 * rng:NextNumber(),
			top = 0.25 + 0.6 * rng:NextNumber(),
			tum = V3(rng:NextNumber() - 0.5, rng:NextNumber() - 0.5, rng:NextNumber() - 0.5) * 18,
			vel = nil :: Vector3?,
			pos = nil :: Vector3?,
		}
	end
	fx:run(function(e: number, dt: number): boolean
		if e >= Skill.DURATION then
			return false
		end
		for _, l in leaves do
			if e < l.t0 then
				continue
			end
			local spinCF = CFrame.Angles(l.tum.X * e, l.tum.Y * e, l.tum.Z * e)
			if e < Skill.COLLAPSE then
				local hh, wide = shape(e)
				local u = math.clamp((e - l.t0) / (Skill.COLLAPSE - l.t0), 0, 1)
				local v = l.top * u ^ 1.4
				local rho = l.far + (radius(v, wide) * 1.25 - l.far) * smooth(0, 0.5, u)
				local a = l.a + spin(e) * 1.1
				l.pos = at + UP * (hh * v + 0.3) + V3(math.cos(a), 0, math.sin(a)) * rho
				l.p.CFrame = CFrame.new(l.pos :: Vector3) * spinCF
			else
				if l.vel == nil then -- thrown out by the shockwave, with a little lift
					local out = ((l.pos :: Vector3) - at) * V3(1, 0, 1)
					out = if out.Magnitude > 1e-3 then out.Unit else V3(1, 0, 0)
					l.vel = out * (55 + 30 * rng:NextNumber()) + UP * (10 + 18 * rng:NextNumber())
				end
				l.vel = (l.vel :: Vector3) * (1 - 2.2 * dt) - UP * 30 * dt
				l.pos = (l.pos :: Vector3) + (l.vel :: Vector3) * dt
				l.p.CFrame = CFrame.new(l.pos :: Vector3) * spinCF
				l.p.Transparency = smooth(Skill.DURATION - 0.5, Skill.DURATION, e)
			end
		end
		return true
	end, function()
		for _, l in leaves do
			l.p:Destroy()
		end
	end)

	-- 4. collapse: the funnel snaps in (its squeeze), then a circular shockwave tears outward
	fx:after(Skill.COLLAPSE, function()
		local c = at + UP * 3
		fx:impact(c, 14, { weight = 1, column = false, floor = false })
		fx:ring(at, 3, Skill.RADIUS + 6, 0.65, { width = 8, palette = SHADOW, alpha = 0.85 })
		fx:ring(at, 3, Skill.RADIUS + 8, 0.6, { width = 4.5 })
		fx:ring(at, 2, Skill.RADIUS * 0.7, 0.45, { width = 2.5, alpha = 0.8 })
		fx:shell(at, 4, Skill.RADIUS + 4, 16, 0.6)
		for i = 1, 18 do -- a rolling wall of smoke thrown out all round
			local a = (i + rng:NextNumber() * 0.5) / 18 * math.pi * 2
			local out = V3(math.cos(a), 0.08, math.sin(a)).Unit
			fx:emit("tornadoCloud", at + out * 4 + UP * 1.5, 2, { size = 2.6, dir = out })
		end
		fx:swirl(at, 6, 30, 0.6, { spin = 900, alpha = 0.8 })
		fx:wind(at, Skill.RADIUS)
		fx:dust(at, 24)
		fx:debris(at + UP, 16, { size = 1.4 })
		fx:shake(if mine then 1 else 0.6, 0.45)
	end)
	return fx -- fx:stop() ends it early (the caster died, a cutscene)
end

return Skill
