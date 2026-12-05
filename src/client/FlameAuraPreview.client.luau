-- PREVIEW: puts the flame aura on workspace.FlameAuraDummy. Delete this script (and the dummy) once the aura is
-- wired to the game's own trigger: FlameAura.attach(character) on each client.
local FlameAura = require(game:GetService("ReplicatedStorage"):WaitForChild("Skills"):WaitForChild("FlameAura"))
local dummy = workspace:WaitForChild("FlameAuraDummy")
FlameAura.attach(dummy)
