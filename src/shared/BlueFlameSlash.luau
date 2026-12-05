--!nonstrict
-- Blue Flame Slash (client visual). One cast, about 1.2 s:
--   wind-up  blue light gathers at the blade's side, the view widens a little
--   slash    a wide crescent of blue fire sweeps round the caster (a thinner second one inside it), flame licks and
--            curling tongues tear off the blade's path, a camera kick
--   wave     a crescent of blue fire flies on along the floor, shedding flames; the floor it crosses burns with low
--            blue flames and a burn for a moment
--   hits     each enemy struck flares in a blue burst with flames thrown along the cut; hit stop on the first
-- Built on the RoDesigner fx kit (ReplicatedStorage.Fx.FxLayers) and RoDesigner's white flame sheets, tinted blue.
-- No EditableImage or EditableMesh: it runs in a published game as it is.
--   BlueFlameSlash.play(casterCFrame, hits, castByMe)   hits: { { pos = Vector3, along = number } } from the server
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FxLayers -- required on first play: the server reads the numbers only

local Skill = {}
Skill.SLASH = 0.14 -- the blade sweeps
Skill.WAVE = 0.2 -- the crescent leaves the blade
Skill.SPEED = 80 -- studs a second
Skill.REACH = 12 -- the sweep's radius
Skill.LENGTH = 38 -- how far the wave runs
Skill.LANE = 7 -- half the wave's width
-- when an enemy `along` studs in front is struck: by the sweep up close, by the wave further out
function Skill.hitTime(along: number): number
	if along <= Skill.REACH then
		return Skill.SLASH + 0.05
	end
	return Skill.WAVE + (along - 3) / Skill.SPEED
end

local V3, UP = Vector3.new, Vector3.yAxis
local rng = Random.new()
-- RoDesigner sheets (white glow, tinted by the emitter): 4 tall flame licks (2x2) and 16 curling fire tongues (4x4)
local FLAME_LICKS = "rbxassetid://88931658061111"
local FIRE_CURLS = "rbxassetid://138661624398112"
local BLUE: any = { hot = { 236, 250, 255 }, light = { 130, 215, 255 }, mid = { 30, 140, 255 }, deep = { 22, 62, 214 }, dark = { 6, 12, 70 } }
-- for the crescents: their under band in a mid-dark blue, not near-black (black reads as a hard dark slab on the floor)
local BLADE: any = { hot = { 236, 250, 255 }, light = { 130, 215, 255 }, mid = { 40, 150, 255 }, deep = { 22, 62, 214 }, dark = { 30, 80, 200 } }

local function ns(t)
	local k = {}
	for _, p in t do
		table.insert(k, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(k)
end
local function cs(t)
	local k = {}
	for _, p in t do
		table.insert(k, ColorSequenceKeypoint.new(p[1], p[2]))
	end
	return ColorSequence.new(k)
end

-- tall flame licks laid along their flight: the fire torn off the blade and the wave
local function licksSpec(P, k)
	return {
		Texture = FLAME_LICKS, Grid = 2, Parallel = true,
		Lifetime = NumberRange.new(0.16, 0.28), Speed = NumberRange.new(8 * k, 16 * k), SpreadAngle = Vector2.new(20, 20),
		Acceleration = V3(0, 14 * k, 0), Drag = 3,
		Size = ns({ { 0, 1.4 * k }, { 0.4, 2.3 * k }, { 1, 1.1 * k } }),
		Transparency = ns({ { 0, 0.05 }, { 0.6, 0.25 }, { 1, 1 } }),
		Color = cs({ { 0, P.light }, { 0.4, P.mid }, { 1, P.deep } }),
		LightEmission = 0.6, Brightness = 2.2, ZOffset = 0.8,
	}
end
-- upright blue fire: the flames that burn along the crescent and the wave (facing the camera, rising)
local function fireSpec(P, k)
	return {
		Texture = FLAME_LICKS, Grid = 2,
		Lifetime = NumberRange.new(0.22, 0.38), Speed = NumberRange.new(2 * k, 5 * k), SpreadAngle = Vector2.new(12, 12),
		Acceleration = V3(0, 16 * k, 0), Drag = 2, Rotation = NumberRange.new(-12, 12),
		Size = ns({ { 0, 1.6 * k }, { 0.35, 3 * k }, { 1, 1.4 * k } }),
		Transparency = ns({ { 0, 0.1 }, { 0.15, 0 }, { 0.65, 0.2 }, { 1, 1 } }),
		Color = cs({ { 0, P.light }, { 0.3, P.mid }, { 1, P.deep } }), -- blue all through: additive white-hot stacks to a white-out
		LightEmission = 0.6, Brightness = 2.2, ZOffset = 1,
	}
end
-- curling tongues: thrown off the sweep and left burning on the floor
local function curlSpec(P, k)
	return {
		Texture = FIRE_CURLS, Grid = 4,
		Lifetime = NumberRange.new(0.25, 0.42), Speed = NumberRange.new(2 * k, 6 * k), SpreadAngle = Vector2.new(25, 25),
		Acceleration = V3(0, 7, 0), Drag = 2, Rotation = NumberRange.new(-25, 25), RotSpeed = NumberRange.new(-140, 140),
		Size = ns({ { 0, 1.2 * k }, { 0.5, 2 * k }, { 1, 1.4 * k } }),
		Transparency = ns({ { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } }),
		Color = cs({ { 0, P.hot }, { 0.4, P.light }, { 1, P.deep } }),
		LightEmission = 0.8, Brightness = 2.6, ZOffset = 0.5,
	}
end

local function init()
	FxLayers = require(ReplicatedStorage:WaitForChild("Fx"):WaitForChild("FxLayers"))
	FxLayers.SPECS.blueLicks = licksSpec
	FxLayers.SPECS.blueCurl = curlSpec
	FxLayers.SPECS.blueFire = fireSpec
	BLUE = FxLayers.palette(BLUE) -- once: each palette made gets its own emitter pools
	BLADE = FxLayers.palette(BLADE)
end
function Skill.preload()
	if FxLayers == nil then
		init()
	end
end

local function outCubic(u: number): number
	return 1 - (1 - math.clamp(u, 0, 1)) ^ 3
end

-- cf: the caster's HumanoidRootPart CFrame at the cast. hits: the server's list. mine: the local player cast it.
function Skill.play(cf: CFrame, hits: { { pos: Vector3, along: number } }?, mine: boolean?)
	Skill.preload()
	local fx = FxLayers.cast(BLUE, { mine = mine == true })
	local fwd = (cf.LookVector * V3(1, 0, 1)).Unit
	local right = fwd:Cross(UP)
	local chest = cf.Position + UP * 0.4
	local floorY = FxLayers.floor(cf.Position).Y
	local R, SLASH, WAVE = Skill.REACH, Skill.SLASH, Skill.WAVE
	local A0, A1 = -115, 100 -- the sweep: from behind the left shoulder round to the right

	-- 1. wind-up: light gathers where the swing starts
	local startDir = fwd * math.cos(math.rad(A0)) + right * math.sin(math.rad(A0))
	fx:windup(chest + startDir * 2.4 + UP * 0.5, SLASH, { r = 3 })
	fx:fov(4, SLASH)

	fx:after(SLASH, function()
		-- 2. the slash: two crescents (a wide one and a thin one leaning the other way), flames torn off the blade
		fx:fov(0, 0.12)
		fx:slash(chest, R, { forward = fwd, from = A0, to = A1, roll = -12, dur = 0.09, life = 0.34, width = R * 0.7, palette = BLADE })
		fx:slash(chest + UP * 0.5, R * 0.82, { forward = fwd, from = A0 + 10, to = A1 - 10, roll = 9, dur = 0.11, life = 0.24, width = R * 0.4, sparks = false, palette = BLADE })
		fx:slash(chest - UP * 0.3, R * 1.08, { forward = fwd, from = A0 + 20, to = A1, roll = -4, dur = 0.08, life = 0.2, width = R * 0.25, sparks = false, palette = BLADE })
		fx:kick(-3)
		fx:shake(0.45, 0.2)
		fx:light(chest + fwd * 4, 26, 3, 0.03, 0.3)
		local aL, aC = 0, 0
		fx:run(function(e: number, dt: number): boolean
			if e > 0.38 then
				return false
			end
			-- during the sweep the flames come off its head; after it, from anywhere along the hanging crescent
			local sweeping = e < 0.09
			local a = if sweeping then math.rad(A0 + (A1 - A0) * outCubic(e / 0.09)) else math.rad(rng:NextNumber(A0, A1))
			local out = fwd * math.cos(a) + right * math.sin(a)
			local tan = right * math.cos(a) - fwd * math.sin(a)
			local p = chest + out * R * rng:NextNumber(0.55, 1) + UP * rng:NextNumber(-0.6, 0.6)
			aL += (if sweeping then 240 else 90) * dt
			aC += (if sweeping then 70 else 18) * dt
			while aL >= 1 do
				aL -= 1
				if rng:NextNumber() < 0.6 then
					fx:emit("blueFire", p, 1, { size = 1.4, dir = UP })
				else
					fx:emit("blueLicks", p, 1, { size = 1.5, dir = (-tan * 0.6 + out * 0.3 + UP * 0.6).Unit })
				end
			end
			while aC >= 1 do
				aC -= 1
				fx:emit("blueCurl", p, 1, { size = 1.1, dir = (out + UP).Unit })
			end
			return true
		end)
	end)

	-- 3. the wave: a crescent of blue fire running on over the floor, the floor burning behind it
	fx:after(WAVE, function()
		local dur = (Skill.LENGTH - 3) / Skill.SPEED
		local h0 = chest - UP * 1.2 + fwd * 3
		local function head(e: number): Vector3
			return h0 + fwd * (Skill.SPEED * e)
		end
		fx:fly("blade", head, dur, { size = 2 * Skill.LANE + 4, wide = 0.95, grow = 0.6, palette = BLADE })
		fx:fly("blade", function(e)
			return head(e) - fwd * 1.5 + UP * 0.4
		end, dur, { size = 2 * Skill.LANE - 2, wide = 0.7, grow = 0.5, wake = false })
		fx:trail(head, dur, { rate = 70, glow = 4.5 })
		local aL, nextBurn = 0, 0
		fx:run(function(e: number, dt: number): boolean
			if e >= dur then
				return false
			end
			local p = head(e)
			aL += 170 * dt
			while aL >= 1 do
				aL -= 1
				-- fire along the crescent's edge: the tips trail behind the middle
				local s = rng:NextNumber(-1, 1)
				local q = p + right * (s * Skill.LANE) - fwd * (3 * s * s) + UP * rng:NextNumber(-0.3, 0.8)
				if rng:NextNumber() < 0.65 then
					fx:emit("blueFire", q, 1, { size = 1.5, dir = UP })
				else
					fx:emit("blueLicks", q, 1, { size = 1.7, dir = (-fwd * 0.6 + UP * 0.5).Unit })
				end
			end
			-- every few studs: low flames and a burn left on the floor
			local run = Skill.SPEED * e
			while run >= nextBurn do
				local fp = V3(p.X, floorY, p.Z) - fwd * (Skill.SPEED * e - nextBurn)
				for _, s in { -0.45, 0, 0.45 } do
					local q = fp + right * (s * Skill.LANE + rng:NextNumber(-0.8, 0.8))
					fx:emit("blueCurl", q + UP * 0.4, 1, { size = 1.1, dir = UP })
					fx:emit("blueFire", q + UP * 0.3, 2, { size = 0.9, dir = UP })
				end
				fx:scorch(fp, 2.6, 1.3)
				nextBurn += 3
			end
			return true
		end)
		fx:floorGlow(V3(chest.X, floorY, chest.Z) + fwd * (Skill.LENGTH * 0.5), Skill.LANE + 2, dur + 0.5)
	end)

	-- 4. the hits: a blue burst and flames thrown along the cut; hit stop and a heavier shake on the first
	local first = math.huge
	for _, h in hits or {} do
		first = math.min(first, Skill.hitTime(h.along))
	end
	for _, h in hits or {} do
		local t = Skill.hitTime(h.along)
		fx:after(t, function()
			fx:burst(h.pos, 5, { weight = 0.5, feel = false })
			fx:emit("blueFire", h.pos - UP * 1.5, 10, { size = 1.6, dir = UP, box = V3(3, 0.5, 3) })
			fx:emit("blueLicks", h.pos, 8, { size = 1.8, dir = (fwd + UP * 0.4).Unit })
			fx:emit("blueCurl", h.pos, 5, { size = 1.4, dir = (fwd + UP).Unit })
			fx:sparks(h.pos, 14, { dir = fwd, size = 0.9 })
			if t == first then
				fx:hitStop(0.06)
				fx:shake(0.7, 0.25)
				fx:kick(-2)
			end
		end)
	end
	return fx
end

return Skill
