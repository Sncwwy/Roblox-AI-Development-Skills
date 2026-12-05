# Roblox AI Development Skills

Combat skills, VFX and world art for Roblox, built with AI coding agents working directly in Roblox Studio and Blender, and published here as we go.

Each skill is a ready-to-drop-in set of Luau scripts. A server script validates the cast and moves the enemies. A shared module draws the effect on every client, using the same timings as the server.

| Tornado | Inferno Tornado |
|---|---|
| ![Tornado](docs/media/tornado.gif) | ![Inferno Tornado](docs/media/inferno.gif) |
| **Fireball** | **Blue Flame Slash** |
| ![Fireball](docs/media/fireball.gif) | ![Blue Flame Slash](docs/media/slash.gif) |
| **Flame Aura** | **PastelPlanetSky** |
| ![Flame Aura](docs/media/aura.gif) | ![PastelPlanetSky](docs/media/sky-planet.png) |

*Recorded in a Studio playtest with default R15 dummies standing in for enemies.*

## What's here

| | Type | Description |
|---|---|---|
| [Tornado](docs/skills.md#tornado) | skill | a debris funnel that pulls enemies in, lifts them, and throws them out on collapse |
| [Inferno Tornado](docs/skills.md#inferno-tornado) | skill | a standing fire spiral with crimson ribbons and embers |
| [Fireball](docs/skills.md#fireball) | skill | charge, an arcing fireball, and an explosion that scorches the floor |
| [Blue Flame Slash](docs/skills.md#blue-flame-slash) | skill | a blue fire crescent sweep plus a ground wave, with knockback and hit-stop |
| [Flame Aura](docs/skills.md#flame-aura) | aura | an always-on layered anime fire around a character |
| [PastelPlanetSky](world/PastelPlanetSky) | skybox | an original pastel sky with a ringed planet, rendered in Blender |

## Install

### Requirements

- The skills are built on the **RoDesigner fx kit** (`FxLayers`, `ItemAura` and friends). It isn't included here; install it so that it sits at `ReplicatedStorage.Fx`.
- The skills use a few image sheets by asset id. If one doesn't load in your place, upload your own copy and swap the id at the top of the module.

### With Rojo

```bash
rojo serve
```

Then connect from the Rojo plugin in Studio. [`default.project.json`](default.project.json) maps everything:

| Folder | Goes to |
|---|---|
| `src/shared` | `ReplicatedStorage.Skills`, along with each skill's `RemoteEvent` |
| `src/server` | `ServerScriptService.Skills` |
| `src/client` | `StarterPlayer.StarterPlayerScripts.Skills` |

### By hand

1. Create a `Folder` named `Skills` in `ReplicatedStorage`.
2. Put each module from `src/shared` in it as a `ModuleScript`.
3. Add the skill's `RemoteEvent` in the same folder, for example `TornadoCast`. See [`default.project.json`](default.project.json) for the names.
4. Put the server scripts in `ServerScriptService` and the client scripts in `StarterPlayerScripts`.

Press Play and use the test keys: **F** Tornado, **G** Inferno Tornado, **V** Fireball, **C** Blue Flame Slash. Remap them to your game's input before shipping.

## How it's built

These skills are made by an AI agent (Claude Code) driving Roblox Studio, Blender and a VFX design kit. It records each effect, inspects the frames, and fixes what it sees. [docs/WORKFLOW.md](docs/WORKFLOW.md) covers the tools, the loop and the lessons learned, and [docs/DEVLOG.md](docs/DEVLOG.md) tracks what changed and when.

## Roadmap

- [x] Preview GIFs for every skill
- [ ] Damage hooks wired to a simple health/combat module
- [ ] Mobile buttons for the test bindings
- [ ] Dark Portal and Ice Spike, once their kit-derived parts are cleared for release

## Contributing

Issues and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE). The RoDesigner fx kit, which the skills depend on, is not covered by this license and is not distributed here.
