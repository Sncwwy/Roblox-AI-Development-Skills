# Dev log

Newest first. Each entry covers what was built or changed, and what was learned.

## 2026-12-05: preview GIFs

- Recorded every skill in a Studio playtest against R15 dummies, and added the GIFs to the README and the skill docs.
- Staging notes: a scripted camera has to be bound after the game's own camera, at `RenderPriority.Last + 10`, or the game overrides it. World billboards near the camera, like a queue pad's timer, show up as stray HUD in the shot, so they're hidden on the client while recording.

## 2026-12-05: repo opened

- Published the first set of skills (Tornado, Inferno Tornado, Fireball, Blue Flame Slash, Flame Aura) and the PastelPlanetSky skybox.
- Added a Rojo project, an MIT license, contribution notes, and the [workflow](WORKFLOW.md) write-up.
- Not yet published: Dark Portal and Ice Spike. They are built on code from the RoDesigner fx kit, which doesn't come with a license, so they stay private until that's cleared.

## 2026-12-04: first build session

- **Tornado:** a dust-and-debris funnel that pulls enemies in and throws them out on collapse. The server moves enemies on the same clock as the visual.
- **Inferno Tornado:** a standing fire spiral with crimson ribbons and embers.
- **Fireball:** charge, an arcing ball with a flaming tail, and an explosion that leaves a scorched floor.
- **Flame Aura:** an always-on layered character fire, built as a theme on the kit's aura engine.
- **Blue Flame Slash:** the first version was too faint and its flames read as streaks. The second whited out from stacked additive layers and showed a dark slab under the slash. The third uses blue-only colours, fewer particles and a lighter under-band.
- **PastelPlanetSky:** the first sky was rejected for looking like Studio's default sky in a cartoon style. It was replaced with an original pastel sky with a ringed planet, rendered in Blender Cycles. Two face orientations were fixed after checking the seams in Studio.
