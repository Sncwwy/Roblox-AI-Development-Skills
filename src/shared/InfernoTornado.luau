-- Inferno Tornado (client visual): a tall, narrow fire spiral erupts from a glowing ring on the floor, flares wide at
-- the top, spins in place with crimson ribbons and spiralling embers, then fades out. Built on the RoDesigner fx kit
-- (ReplicatedStorage.Fx.FxLayers).   InfernoTornado.play(floorPosition, castByMe) -> the cast (fx:stop() ends it)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FxLayers -- required on the first play, so the server can require this module for the timings alone

local Skill = {}
Skill.DURATION = 3.6 -- seconds the tornado stands
Skill.RADIUS = 8     -- the floor ring's radius (studs)
local R = 6.5        -- funnel radius at its widest (the top lip)
local H = 26         -- funnel height
local V3, UP = Vector3.new, Vector3.yAxis
local rng = Random.new()

local INFERNO: any = { -- white-yellow heart, orange body, crimson edges
	hot = Color3.fromRGB(255, 255, 240), light = Color3.fromRGB(255, 226, 130), mid = Color3.fromRGB(255, 112, 30),
	deep = Color3.fromRGB(214, 32, 18), dark = Color3.fromRGB(120, 8, 8),
}
local CORE: any = { -- the inner surface: white-yellow streaks over a solid orange-red lining (reads on a bright floor)
	hot = Color3.fromRGB(255, 255, 255), light = Color3.fromRGB(255, 255, 230), mid = Color3.fromRGB(255, 226, 120),
	deep = Color3.fromRGB(255, 120, 20), dark = Color3.fromRGB(210, 40, 10),
}
local CRIMSON = Color3.fromRGB(205, 22, 22)
local RING_RED = Color3.fromRGB(225, 46, 20)
local RING_ORANGE = Color3.fromRGB(255, 140, 40)

-- hourglass: a flared skirt at the foot, a narrow waist, a trumpet lip at the top (share of R at height share v)
local function profile(v: number): number
	return 0.42 + 0.75 * (1 - v) ^ 5 + 0.62 * v ^ 2.4
end

local function emberSpec(P, k)
	return {
		Texture = "glow",
		Lifetime = NumberRange.new(0.4, 0.8),
		Speed = NumberRange.new(8 * k, 15 * k),
		SpreadAngle = Vector2.new(12, 12),
		Acceleration = V3(0, 6, 0),
		Drag = 1.6,
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.45 * k), NumberSequenceKeypoint.new(0.6, 0.3 * k), NumberSequenceKeypoint.new(1, 0),
		}),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.6) }),
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, P.hot), ColorSequenceKeypoint.new(0.35, P.mid), ColorSequenceKeypoint.new(1, P.deep),
		}),
		LightEmission = 1,
		Brightness = 3,
		ZOffset = 0.5,
	}
end
-- RoDesigner sheets (white glow, tinted here): 4 tall flame licks (2x2) and 16 curling fire tongues (4x4)
local FLAME_LICKS = "rbxassetid://88931658061111"
local FIRE_CURLS = "rbxassetid://138661624398112"

-- a tall flame lick streaming along the funnel wall, laid along its flight: the body's flowing, torn fire
local function streakSpec(P, k)
	return {
		Texture = FLAME_LICKS,
		Grid = 2,
		Parallel = true,
		Lifetime = NumberRange.new(0.22, 0.38),
		Speed = NumberRange.new(12 * k, 20 * k),
		SpreadAngle = Vector2.new(6, 6),
		Drag = 1.2,
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 3 * k), NumberSequenceKeypoint.new(0.5, 5 * k), NumberSequenceKeypoint.new(1, 4 * k),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.1), NumberSequenceKeypoint.new(0.7, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, P.hot), ColorSequenceKeypoint.new(0.4, P.light), ColorSequenceKeypoint.new(1, P.mid),
		}),
		LightEmission = 0.8,
		Brightness = 2.4,
		ZOffset = 0.6,
	}
end
-- a curl of flame thrown off the funnel's side
local function curlSpec(P, k)
	return {
		Texture = FIRE_CURLS,
		Grid = 4,
		Lifetime = NumberRange.new(0.22, 0.36),
		Speed = NumberRange.new(5 * k, 10 * k),
		SpreadAngle = Vector2.new(10, 10),
		Rotation = NumberRange.new(-30, 30),
		RotSpeed = NumberRange.new(-160, 160),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2 * k), NumberSequenceKeypoint.new(1, 3.4 * k) }),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.3), NumberSequenceKeypoint.new(1, 1),
		}),
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, P.hot), ColorSequenceKeypoint.new(0.5, P.mid), ColorSequenceKeypoint.new(1, P.deep),
		}),
		LightEmission = 0.7,
		Brightness = 2.6,
		ZOffset = 0.4,
	}
end

local function init()
	FxLayers = require(ReplicatedStorage:WaitForChild("Fx"):WaitForChild("FxLayers"))
	FxLayers.SPECS.infernoEmber = emberSpec
	FxLayers.SPECS.infernoCurl = curlSpec
	FxLayers.SPECS.infernoStreak = streakSpec
	-- this skill peaks at ~125 Beams (the VoidTornado hazard ~96); the kit's default cap (140) leaves nothing for other effects on screen
	-- shortcut: raised cap = more draw calls on phones; lower it again if low-end devices drop frames
	FxLayers.maxBeams = math.max(FxLayers.maxBeams, 260)
	INFERNO = FxLayers.palette(INFERNO) -- once: each palette made gets its own emitter pools
	CORE = FxLayers.palette(CORE)
end

function Skill.play(at: Vector3, mine: boolean?)
	if FxLayers == nil then
		init()
	end
	local fx = FxLayers.cast(INFERNO, { mine = mine == true })
	local LIFE = Skill.DURATION
	local RISE = 0.3
	local spinRate = math.pi * 2 * 1.5
	-- the funnel's height and width at e, as fx:revolve grows it
	local function hNow(e: number): (number, number)
		local g = 1 - (1 - math.min(1, e / RISE)) ^ 3
		return H * (0.25 + 0.75 * g), 0.45 + 0.55 * g
	end

	-- the ring on the floor: a red outer band, an orange inner one, light on the floor, a slow pulse outward
	fx:floorPic("shock_ring", at, Skill.RADIUS, LIFE, { cut = 0.8, cutColor = Color3.fromRGB(150, 20, 5), glow = 1,
		color = RING_RED, spin = 25, open = 0.15, grow = 0.4, fade = 0.93, gone = 1, bright = 1.4 })
	fx:floorPic("shock_ring", at, Skill.RADIUS * 0.78, LIFE, { cut = 0.6, cutColor = Color3.fromRGB(230, 80, 10), glow = 0.9, color = RING_ORANGE, spin = -40,
		open = 0.12, grow = 0.3, fade = 0.93, gone = 1, bright = 1.6, lift = 0.1 })
	fx:floorGlow(at, Skill.RADIUS * 1.2, LIFE, { color = RING_ORANGE, alpha = 0.5 })
	for k = 0, math.floor(LIFE / 0.5) - 1 do
		fx:after(k * 0.5, function()
			fx:ring(at, Skill.RADIUS * 0.85, Skill.RADIUS * 1.15, 0.45, { width = 1.3, alpha = 0.55, ease = "out" })
		end)
	end

	-- eruption
	fx:flash(at + UP * 2, 9)
	fx:sparks(at + UP, 26, { dir = UP })
	fx:flames(at, 6, { size = 2.2, dir = UP })

	-- the funnel: a white-hot body over an orange lining, a bright veil of flame streaks turning round it
	fx:revolve(at, R * 0.9, LIFE, { profile = profile, h = H * 0.97, spin = 2.1, lean = 0.05, bands = 6, ribbons = 0,
		rise = RISE, palette = CORE })
	fx:revolve(at, R, LIFE, { profile = profile, h = H, spin = 1.5, lean = 0.05, bands = 5, ribbons = 3, rise = RISE,
		lining = false })
	-- crimson ribbons of molten fire wrapping up it
	for i = 0, 2 do
		fx:ribbon(function(s: number, e: number): Vector3
			local hh, wide = hNow(e)
			local v = 0.05 + 0.9 * s
			local a = v * 3.2 * math.pi + e * spinRate * 1.2 + i * math.pi * 2 / 3
			local rr = R * profile(v) * wide * 1.14
			return at + UP * (hh * v) + V3(math.cos(a), 0, math.sin(a)) * rr
		end, LIFE, { n = 6, width = 2.2, color = CRIMSON, bright = 0.9, taper = "both", dark = true })
	end

	-- the live loop: the flame skirt at the foot, curls off the sides, embers spiralling up and round
	local aSkirt, aCurl, aEmber, aStreak = 0, 0, 0, 0
	fx:run(function(e: number, dt: number): boolean
		if e >= LIFE - 0.1 then
			return false
		end
		local hh, wide = hNow(e)
		aSkirt += 26 * dt
		aCurl += 9 * dt
		aEmber += 32 * dt
		aStreak += 46 * dt
		while aStreak >= 1 do
			aStreak -= 1
			local v = 0.04 + 0.85 * rng:NextNumber()
			local a = rng:NextNumber() * math.pi * 2
			local out, tan = V3(math.cos(a), 0, math.sin(a)), V3(-math.sin(a), 0, math.cos(a))
			local p = at + UP * (hh * v) + out * (R * profile(v) * wide * 0.98)
			fx:emit("infernoStreak", p, 1, { size = 0.7 + 0.6 * profile(v), dir = (tan * 0.75 + UP * 0.65).Unit })
		end
		while aSkirt >= 1 do
			aSkirt -= 1
			local a = rng:NextNumber() * math.pi * 2
			local out, tan = V3(math.cos(a), 0, math.sin(a)), V3(-math.sin(a), 0, math.cos(a))
			fx:emit("infernoCurl", at + out * (R * 0.8 * wide) + UP * 0.8, 1, { size = 1.3, dir = (out * 0.6 + tan * 0.6 + UP * 0.5).Unit })
		end
		while aCurl >= 1 do
			aCurl -= 1
			local v = 0.2 + 0.75 * rng:NextNumber()
			local a = rng:NextNumber() * math.pi * 2
			local out, tan = V3(math.cos(a), 0, math.sin(a)), V3(-math.sin(a), 0, math.cos(a))
			local p = at + UP * (hh * v) + out * (R * profile(v) * wide)
			fx:emit("infernoCurl", p, 1, { size = 0.8 + 0.6 * v, dir = (tan + out * 0.3).Unit })
		end
		while aEmber >= 1 do
			aEmber -= 1
			local v = rng:NextNumber()
			local a = rng:NextNumber() * math.pi * 2
			local out, tan = V3(math.cos(a), 0, math.sin(a)), V3(-math.sin(a), 0, math.cos(a))
			local p = at + UP * (hh * v) + out * (R * profile(v) * wide * (1.1 + 0.4 * rng:NextNumber()))
			fx:emit("infernoEmber", p, 1, { size = 1, dir = (tan + UP * 0.45).Unit })
		end
		return true
	end)

	-- end: the spiral fades and lets go of its embers
	fx:after(LIFE - 0.15, function()
		fx:embers(at + UP * (H * 0.5), 28, { r = R * 0.8 })
		fx:embers(at + UP * (H * 0.9), 14, { r = R })
		fx:sparks(at + UP * 2, 14)
	end)
	return fx
end

return Skill
