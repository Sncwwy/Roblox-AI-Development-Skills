--!nonstrict
-- Flame aura: an always-on anime fire that engulfs a character. A theme for the RoDesigner fx kit's ItemAura engine
-- (ReplicatedStorage.Fx.ItemAura), with the body as the "blade": feet to head along +Y of the HumanoidRootPart.
-- Back to front: big crimson flames drawn as paint (the dark shadow side), orange flames, a yellow-white core over the
-- chest and head, curls flicked off the sides, small tongues at the feet; then ash, embers, star glints, a chest glow
-- and a flickering light on the floor.
--   FlameAura.attach(character) -> handle (handle:stop(), handle:setShare(0.4) for other players)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ItemAura = require(ReplicatedStorage:WaitForChild("Fx"):WaitForChild("ItemAura"))

-- RoDesigner sheets (white glow, tinted here): 4 tall flame licks (2x2) and 16 curling fire tongues (4x4)
local FLAME_LICKS = "rbxassetid://88931658061111"
local FIRE_CURLS = "rbxassetid://138661624398112"

local FlameAura = {}

FlameAura.theme = {
	colors = {
		hot = Color3.fromRGB(255, 250, 215),
		gold = Color3.fromRGB(255, 200, 60),
		orange = Color3.fromRGB(255, 120, 20),
		red = Color3.fromRGB(235, 45, 15),
		crimson = Color3.fromRGB(170, 14, 10),
		shadow = Color3.fromRGB(95, 6, 8),
		ash = Color3.fromRGB(25, 10, 10),
		light = Color3.fromRGB(255, 130, 40),
	},
	-- { width, length, thickness, centre along the body (0 feet, 1 head top), across (-1 left, 1 right) }
	zones = {
		body = { { 1.9, 0.55, 1.6, 0.32 } }, -- legs to chest: where the big flames are born
		crown = { { 1.0, 0.35, 1.0, 0.55 } }, -- chest and head: the hot core
		sides = { { 0.2, 0.55, 0.7, 0.45, -1.2 }, { 0.2, 0.55, 0.7, 0.45, 1.2 } },
		feet = { { 1.8, 0.05, 1.8, 0.04 } },
		chest = { { 0.3, 0.06, 0.3, 0.62 } },
	},
	layers = {
		-- the shadow side: big crimson flames with no light of their own, behind everything (lives past 0.35 s on purpose)
		{ name = "Shadow", far = true, zone = "body", tex = "sim_flame_a_body", grid = "4x4", flip = "play", rate = 11, life = { 0.45, 0.65 },
			size = { { 0, 4.4, 0.6 }, { 0.4, 6.4, 0.8 }, { 1, 5.2, 0.6 } }, alpha = { { 0, 0.05 }, { 0.6, 0.1 }, { 1, 1 } }, color = { { 0, "red" }, { 0.4, "crimson" }, { 1, "shadow" } },
			speed = { 2, 5 }, spread = 18, rise = 9, drag = 1.2, rot = { -15, 15 }, bright = 1.2, emission = 0, z = -1, gust = 1.4 },
		-- red flames as paint: keep the mass and colour on a bright day
		{ name = "RedLicks", zone = "body", tex = FLAME_LICKS, grid = "2x2", rate = 22, life = { 0.3, 0.45 },
			size = { { 0, 3.0, 0.5 }, { 0.4, 4.8, 0.6 }, { 1, 3.8, 0.5 } }, alpha = { { 0, 0.1 }, { 0.6, 0.2 }, { 1, 1 } }, color = { "red", "crimson" },
			speed = { 4, 8 }, spread = 20, rise = 12, drag = 1.3, bright = 1.6, emission = 0.25, z = -0.5, parallel = true, squash = { { 0, -0.2 }, { 1, -0.5 } }, gust = 1.5 },
		-- the orange body, lit
		{ name = "Flames", far = true, zone = "body", tex = "sim_flame_a_body", grid = "4x4", flip = "play", rate = 12, life = { 0.3, 0.45 },
			size = { { 0, 2.8, 0.5 }, { 0.4, 4.2, 0.6 }, { 1, 3.4, 0.5 } }, alpha = { { 0, 0.05 }, { 0.6, 0.15 }, { 1, 1 } }, color = { { 0, "gold" }, { 0.35, "orange" }, { 1, "red" } },
			speed = { 2, 5 }, spread = 16, rise = 9, drag = 1.3, rot = { -10, 10 }, bright = 2.4, emission = 0.7, z = 1, gust = 1.5 },
		-- the hot core over the chest and head
		{ name = "Core", far = true, zone = "crown", tex = FLAME_LICKS, grid = "2x2", rate = 14, life = { 0.2, 0.32 },
			size = { { 0, 1.5, 0.3 }, { 0.4, 2.4, 0.4 }, { 1, 1.9, 0.3 } }, alpha = { { 0, 0.1 }, { 0.7, 0.2 }, { 1, 1 } }, color = { { 0, "hot" }, { 0.3, "gold" }, { 1, "orange" } },
			speed = { 3, 7 }, spread = 14, rise = 8, drag = 1.2, bright = 2.2, emission = 1, z = 1.6, parallel = true, squash = { { 0, -0.3 }, { 1, -0.6 } }, gust = 1.4 },
		-- curls flicked off the sides
		{ name = "Curls", zone = "sides", tex = FIRE_CURLS, grid = "4x4", rate = 7, life = { 0.25, 0.4 },
			size = { { 0, 1.0, 0.2 }, { 0.4, 1.8, 0.3 }, { 1, 1.4, 0.2 } }, alpha = { { 0, 0.05 }, { 0.6, 0.2 }, { 1, 1 } }, color = { { 0, "gold" }, { 0.5, "orange" }, { 1, "red" } },
			dir = "out", speed = { 5, 10 }, spread = 30, rise = 10, drag = 2, rot = { -30, 30 }, rotSpeed = { -90, 90 }, bright = 2.6, emission = 0.75, z = 1.2, gust = 1.8 },
		-- small tongues licking up round the feet
		{ name = "Tongues", zone = "feet", tex = "flame_lick_a", grid = "4x4", flip = "play", rate = 16, life = { 0.2, 0.32 },
			size = { { 0, 1.2, 0.2 }, { 0.4, 1.8, 0.3 }, { 1, 1.2, 0.2 } }, alpha = { { 0, 0.05 }, { 0.7, 0.1 }, { 1, 1 } }, color = { "gold", "red" },
			speed = { 2, 4 }, spread = 10, rise = 6, bright = 2.6, emission = 0.8, z = 1.2, gust = 1.3 },
		-- ash: dark flecks drifting up and away (named long life)
		{ name = "Ash", zone = "body", tex = "flecks", grid = "2x2", rate = 7, life = { 0.8, 1.3 },
			size = { { 0, 0.5, 0.15 }, { 1, 0.3, 0.1 } }, alpha = { { 0, 0.2 }, { 0.7, 0.3 }, { 1, 1 } }, color = { "ash", "ash" },
			speed = { 4, 8 }, spread = 35, rise = 5, drag = 0.8, rot = { 0, 360 }, rotSpeed = { -120, 120 }, bright = 1, emission = 0, z = 2 },
		-- embers: orange specks carried up
		{ name = "Embers", zone = "body", tex = "glow", rate = 14, life = { 0.5, 0.9 },
			size = { { 0, 0.14, 0.04 }, { 0.6, 0.1, 0.03 }, { 1, 0.03 } }, alpha = { { 0, 0 }, { 0.5, 0.25 }, { 1, 1 } }, color = { "gold", "orange" },
			speed = { 5, 11 }, spread = 40, rise = 6, drag = 1, bright = 3, emission = 1, z = 2 },
		-- glints: brief four-point stars inside the fire
		{ name = "Stars", zone = "body", tex = "star", rate = 5, life = { 0.16, 0.26 },
			size = { { 0, 0 }, { 0.25, 0.9, 0.3 }, { 1, 0 } }, alpha = { { 0, 0 }, { 1, 0 } }, color = { "hot", "hot" }, rot = { 0, 90 }, rotSpeed = { -120, 120 },
			bright = 5, emission = 1, z = 2.5, locked = true },
		-- the chest glow
		{ name = "ChestGlow", zone = "chest", tex = "glow", rate = 8, life = { 0.25, 0.35 },
			size = { { 0, 2.2, 0.3 }, { 1, 2.6, 0.3 } }, alpha = { { 0, 0.55 }, { 0.5, 0.65 }, { 1, 1 } }, color = { "orange", "red" },
			bright = 2, emission = 1, z = 0.8, locked = true },
	},
	light = { peak = 3, range = 14, flicker = 0.35, zone = "feet" },
	gust = { every = { 1.2, 2.6 }, dur = 0.35 },
}

-- The character's body as the item: grip at the HumanoidRootPart, feet to head top along +Y.
function FlameAura.attach(character: Model, opts: any?)
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	local hum = character:FindFirstChildOfClass("Humanoid")
	local hip = if hum then hum.HipHeight + root.Size.Y / 2 else 3
	character.PrimaryPart = character.PrimaryPart or root
	character:SetAttribute("BladeBase", -hip)
	character:SetAttribute("BladeTip", 3.3)
	character:SetAttribute("BladeWidth", 2.2)
	character:SetAttribute("BladeThick", 1.4)
	return ItemAura.attach(character, FlameAura.theme, opts)
end

return FlameAura
