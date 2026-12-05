# How this is built

This repo is built with AI coding agents working directly in Roblox Studio and Blender. Here is the setup and the loop we use, so you can reproduce it or adapt it.

## Tools

| Tool | Used for |
|---|---|
| [Claude Code](https://claude.com/claude-code) | the agent: writes and edits the Luau, drives the other tools, checks results |
| RoDesigner (MCP) | VFX design guidance, the fx kit the skills are built on (`FxLayers`, `FxSolid`, `SkillGlow`…), and generated particle sheets |
| Ropilot (MCP) | running Luau in Studio's edit context, installing scripts, playtests |
| Roblox Studio MCP | screenshots and video captures, start/stop play, image uploads |
| Blender (MCP) | the skybox: scene building and Cycles renders |
| [Rojo](https://rojo.space) | syncing this repo into a place |

## The loop

1. **Brief.** Describe the effect in plain words: what it looks like, its beats and timing, and the gameplay.
2. **Guidance first.** The agent reads the RoDesigner effects guide for the kind of effect (slash, projectile, aura, AoE) before writing any code.
3. **Build.** It writes the shared module, then the server and client scripts, following the three-file layout in [CONTRIBUTING](../CONTRIBUTING.md).
4. **Install and record.** It installs the scripts into a test place, triggers the skill, and records a short clip.
5. **Check the frames.** It pulls frames out of the clip and inspects them for readability, timing, white-out from stacked additive particles, and dark slabs or seams.
6. **Fix and repeat.** Each fix is checked against a new capture, never assumed.

## Lessons so far

- **Additive white-out:** several bright additive layers stacked together turn pure white and lose all colour. Keep each layer's brightness low and let colour, not intensity, carry the read.
- **Under-bands read as slabs:** the dark under-layer of a slash shows as a black rectangle on bright floors. Give it a lighter, saturated "dark" colour instead.
- **Hit-stop sells impact:** freezing the effect's clock for about 0.07 s on the first hit does more than adding particles.
- **Capture, don't guess:** a still frame right after a change can be stale. Preload the assets and capture again before judging.
- **Sky faces:** Roblox's `Lf`/`Rt` faces are the reverse of what most guides assume, and the up face needs a 90° turn. Check the seams in-game.

See the [dev log](DEVLOG.md) for what changed and when.
