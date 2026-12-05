# Skills

Every skill is split in three: a shared module (the visual, plus the timings the server needs), a server script that validates the cast and applies the gameplay, and a client script that plays the visual when the server announces a cast. The test keys are placeholders: swap them for your game's own input.

| Skill | Test key | Cooldown | Gameplay |
|---|---|---|---|
| [Tornado](#tornado) | F | 4 s | pulls, lifts and throws enemies |
| [Inferno Tornado](#inferno-tornado) | G | 4.1 s | visual only |
| [Fireball](#fireball) | V | 1.2 s | visual only |
| [Blue Flame Slash](#blue-flame-slash) | C | 1.2 s | knockback |
| [Flame Aura](#flame-aura) | n/a | n/a | always-on character aura |

"Enemies" means any model with a living `Humanoid` and a `HumanoidRootPart` that isn't a player's character. None of the skills deal damage yet: each server script marks where to add it.

---

## Tornado

![Tornado](media/tornado.gif)

A funnel forms at a point, pulls dust, rocks and leaves into a climbing spiral, grows taller and spins faster, then collapses inward and releases a circular shockwave.

- **Files:** `src/shared/TornadoSkill.luau`, `src/server/TornadoSkillServer.server.luau`, `src/client/TornadoSkillClient.client.luau`
- **Remote:** `ReplicatedStorage.Skills.TornadoCast`
- **API:** `TornadoSkill.play(floorPosition, castByMe)`
- **Timing:** forms at 0.3 s, collapses at 2.8 s, done at 3.9 s.
- **Gameplay:** enemies within 30 studs are pulled in on a spiral, lifted and tumbled, then thrown outward by the shockwave. The server moves them on the same clock as the visual.
- **Tuning (server):** `COOLDOWN = 4`, `RANGE = 90` (how far from the caster it may form), `TOSS_OUT, TOSS_UP = 75, 48`.

## Inferno Tornado

![Inferno Tornado](media/inferno.gif)

A tall, narrow fire spiral erupts from a glowing ring on the floor, flares wide at the top and spins in place with crimson ribbons and spiralling embers, then fades out.

- **Files:** `src/shared/InfernoTornado.luau`, `src/server/InfernoTornadoServer.server.luau`, `src/client/InfernoTornadoClient.client.luau`
- **Remote:** `ReplicatedStorage.Skills.InfernoCast`
- **API:** `InfernoTornado.play(floorPosition, castByMe)` returns the cast; `cast:stop()` ends it early.
- **Timing:** stands for `DURATION = 3.6` s. One tornado per player at a time.
- **Tuning:** `RADIUS = 8` (floor ring), funnel 26 studs tall and 6.5 studs wide at the lip.

## Fireball

![Fireball](media/fireball.gif)

A stylized anime fireball. It starts with a short charge at the hand. A yellow-orange ball with a flaming tail then arcs onto the ground. It ends in an explosion with a fire dome, rays, a shock ring and a scorched, cracked floor.

- **Files:** `src/shared/FireballSkill.luau`, `src/server/FireballServer.server.luau`, `src/client/FireballClient.client.luau`
- **Remote:** `ReplicatedStorage.Skills.FireballCast`
- **API:** `FireballSkill.play(from, landing, castByMe)` returns the cast.
- **Timing:** `CHARGE = 0.22` s, then flight at `SPEED = 55` studs/s. The hit lands at `CHARGE + FireballSkill.flightTime(from, landing)`; use that to time damage.
- **Tuning:** `RADIUS = 12` (blast reach); server `RANGE = 90`.

## Blue Flame Slash

![Blue Flame Slash](media/slash.gif)

A wide crescent of blue fire sweeps round the caster, with a thinner second crescent inside it. Flame licks and curling tongues tear off the blade's path. A blue fire wave then runs forward along the ground and leaves a burning trail.

- **Files:** `src/shared/BlueFlameSlash.luau`, `src/server/BlueFlameSlashServer.server.luau`, `src/client/BlueFlameSlashClient.client.luau`
- **Remote:** `ReplicatedStorage.Skills.BlueFlameSlashCast`
- **API:** `BlueFlameSlash.play(casterCFrame, hits, castByMe)`, `BlueFlameSlash.preload()`, `BlueFlameSlash.hitTime(distanceAlong)`
- **Gameplay:** enemies in the sweep (12 studs round the caster) or the wave's lane (38 studs long, 14 wide) are knocked back when the blade or the wave reaches them. The first hit gets a short hit-stop.
- **Tuning:** `SLASH = 0.14`, `WAVE = 0.2`, `SPEED = 80`, `REACH = 12`, `LENGTH = 38`, `LANE = 7`.

## Flame Aura

![Flame Aura](media/aura.gif)

An always-on anime fire that engulfs a character. From back to front: big crimson flames drawn as paint for the shadow side, then orange flames, a yellow-white core over the chest and head, curls flicked off the sides, and small tongues at the feet. Ash, embers, star glints and a chest glow sit on top.

- **Files:** `src/shared/FlameAura.luau`, `src/client/FlameAuraPreview.client.luau`
- **API:** `FlameAura.attach(character, opts?)`
- **Preview:** `FlameAuraPreview` puts the aura on `workspace.FlameAuraDummy`. Delete it once you call `FlameAura.attach` from your game's own trigger, such as an equipped item or a power-up.
