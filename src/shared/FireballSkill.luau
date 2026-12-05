-- Fireball (client visual): a stylized anime fireball. A short charge at the hand, a yellow-orange ball with a
-- flaming tail that arcs onto the ground, then an explosion with a fire dome, rays, a shock ring and a scorched,
-- cracked floor. Built on the RoDesigner fx kit (ReplicatedStorage.Fx.FxLayers) and RoDesigner fire sheets.
--   FireballSkill.play(from, landing, castByMe) -> the cast (fx:stop() ends it)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FxLayers -- required on the first play, so the server can require this module for the timings alone

local Skill = {}
Skill.CHARGE = 0.22  -- seconds of wind-up at the hand
Skill.SPEED = 55     -- studs a second in flight
Skill.RADIUS = 12    -- blast reach (studs)
function Skill.flightTime(from: Vector3, to: Vector3): number
	return math.clamp((to - from).Magnitude / Skill.SPEED, 0.3, 1.2)
end

local V3, UP = Vector3.new, Vector3.yAxis
local rng = Random.new()
local SIZE = 3.2 -- the ball, studs across

local FIRE: any = { -- yellow-orange: white-hot heart, golden body, orange edges
	hot = Color3.fromRGB(255, 246, 196), light = Color3.fromRGB(255, 204, 56), mid = Color3.fromRGB(255, 138, 18),
	deep = Color3.fromRGB(232, 74, 10), dark = Color3.fromRGB(120, 32, 8),
}
-- RoDesigner sheets (white glow, tinted by the emitter): 4 tall flame licks (2x2) and 16 curling fire tongues (4x4)
local FLAME_LICKS = "rbxassetid://88931658061111"
local FIRE_CURLS = "rbxassetid://138661624398112"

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

-- flame licks streaming back off the ball, laid along their flight: the fireball's mane
local function licksSpec(P, k)
	return {
		Texture = FLAME_LICKS,
		Grid = 2,
		Parallel = true,
		Lifetime = NumberRange.new(0.12, 0.2),
		Speed = NumberRange.new(14 * k, 24 * k),
		SpreadAngle = Vector2.new(18, 18),
		Drag = 3,
		Size = ns({ { 0, 1.6 * k }, { 0.4, 2.2 * k }, { 1, 1 * k } }),
		Transparency = ns({ { 0, 0.05 }, { 0.6, 0.25 }, { 1, 1 } }),
		Color = cs({ { 0, P.light }, { 0.4, P.mid }, { 1, P.deep } }),
		LightEmission = 0.7,
		Brightness = 2.6,
		ZOffset = 0.8,
	}
end
-- curling fire tongues: left behind in the trail and thrown out by the explosion
local function curlSpec(P, k)
	return {
		Texture = FIRE_CURLS,
		Grid = 4,
		Lifetime = NumberRange.new(0.22, 0.38),
		Speed = NumberRange.new(3 * k, 8 * k),
		SpreadAngle = Vector2.new(25, 25),
		Acceleration = V3(0, 6, 0),
		Drag = 2,
		Rotation = NumberRange.new(-25, 25),
		RotSpeed = NumberRange.new(-140, 140),
		Size = ns({ { 0, 1.4 * k }, { 0.5, 2.2 * k }, { 1, 1.6 * k } }),
		Transparency = ns({ { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } }),
		Color = cs({ { 0, P.hot }, { 0.4, P.light }, { 1, P.deep } }),
		LightEmission = 0.75,
		Brightness = 2.6,
		ZOffset = 0.5,
	}
end

local function init()
	FxLayers = require(ReplicatedStorage:WaitForChild("Fx"):WaitForChild("FxLayers"))
	FxLayers.SPECS.fireballLicks = licksSpec
	FxLayers.SPECS.fireballCurl = curlSpec
	FIRE = FxLayers.palette(FIRE) -- once: each palette made gets its own emitter pools
end

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- from: the hand (where the ball forms). landing: a point on or above the floor. mine: the local player cast it.
function Skill.play(from: Vector3, landing: Vector3, mine: boolean?)
	if FxLayers == nil then
		init()
	end
	local fx = FxLayers.cast(FIRE, { mine = mine == true })
	local at = FxLayers.floor(landing)
	local T = Skill.flightTime(from, at)
	local arc = math.clamp((at - from).Magnitude * 0.16, 2, 12) -- a low lob: it lands, it does not just fly level
	local function head(e: number): Vector3
		local u = math.clamp(e / T, 0, 1)
		return from:Lerp(at + UP * (SIZE * 0.35), u) + UP * (arc * 4 * u * (1 - u))
	end

	-- 1. charge at the hand: light gathers, a small ball swells
	fx:windup(from, Skill.CHARGE, { r = 2.4 })

	fx:after(Skill.CHARGE, function()
		local way = (at - from).Unit
		-- release: a muzzle ring and a spit of sparks
		fx:ring(from, 0.5, 3.2, 0.2, { normal = way })
		fx:sparks(from, 10, { dir = way, size = 0.8 })
		fx:kick(-1.2)

		-- 2. flight: the ball (a white-hot orb with its flame wake), its mane of licks, a smooth tail
		fx:body(head, T, { size = SIZE, look = "orb" })
		fx:glow(head, SIZE * 1.25, T, { hold = true, color = FIRE.mid })
		for _, w in { { 2.6 * SIZE / 3.2, 0.2, FIRE.mid }, { 1.1 * SIZE / 3.2, 0.12, FIRE.light } } do
			local width, lag, color = w[1], w[2], w[3]
			fx:ribbon(function(s: number, e: number): Vector3
				return head(math.max(0, e - (1 - s) * lag))
			end, T, {
				n = 7, width = width, taper = "tail", color = color, bright = if color == FIRE.light then 2.4 else 1.6,
				show = function(e: number): number
					return smooth(0, 0.06, e) * (1 - smooth(T - 0.04, T, e))
				end,
			})
		end
		local aL, aC = 0, 0
		local last = head(0)
		fx:run(function(e: number, dt: number): boolean
			if e >= T then
				return false
			end
			local p = head(e)
			local v = p - last
			last = p
			if v.Magnitude < 1e-3 then
				return true
			end
			local back = -v.Unit
			aL += 70 * dt
			aC += 26 * dt
			while aL >= 1 do
				aL -= 1
				local jitter = V3(rng:NextNumber() - 0.5, rng:NextNumber() - 0.5, rng:NextNumber() - 0.5) * SIZE * 0.5
				fx:emit("fireballLicks", p + jitter * 0.6, 1, { size = SIZE / 3, dir = (back + jitter * 0.12).Unit })
			end
			while aC >= 1 do
				aC -= 1
				fx:emit("fireballCurl", p + back * SIZE * 0.8, 1, { size = SIZE / 3.4, dir = (back * 0.4 + UP * 0.6).Unit })
			end
			return true
		end)

		-- 3. landing: the explosion
		fx:after(T, function()
			local R = Skill.RADIUS
			fx:impact(at, R, { weight = 1.25, column = false }) -- flash, rays, sparks, rings, cracks, scorch, feel
			fx:blast(at, R * 0.78, 0.6) -- the fire dome, swelling and rising, then smoke
			for i = 1, 16 do -- an anime starburst: flame licks shot out and up all round
				local a = (i + rng:NextNumber() * 0.5) / 16 * math.pi * 2
				local out = V3(math.cos(a), 0.55 + 0.5 * rng:NextNumber(), math.sin(a)).Unit
				fx:emit("fireballLicks", at + UP * 1.5 + out, 2, { size = 2.6, dir = out })
			end
			fx:ring(at, 1, R * 1.6, 0.45, { width = R * 0.22 })
			for i = 1, 14 do -- tongues of fire thrown out low all round
				local a = (i + rng:NextNumber() * 0.6) / 14 * math.pi * 2
				local out = V3(math.cos(a), 0.35, math.sin(a)).Unit
				fx:emit("fireballCurl", at + out * 2 + UP, 1, { size = 2.3, dir = out })
			end
			fx:embers(at + UP * 3, 24, { r = R * 0.5 })
			fx:aftermath(at, R * 0.8, 1.6)
		end)
	end)
	return fx
end

return Skill
