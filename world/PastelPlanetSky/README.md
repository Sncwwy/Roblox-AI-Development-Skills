# PastelPlanetSky

An original stylized skybox: a pastel gradient from periwinkle overhead through lilac and pink to a cream horizon, with toon clouds, a banded ringed planet, a pale moon and a few stars near the top.

![Sky preview](../../docs/media/sky-preview.png)

## Faces

| File | Roblox `Sky` property |
|---|---|
| `sky_ft.png` | `SkyboxFt` |
| `sky_bk.png` | `SkyboxBk` |
| `sky_lf.png` | `SkyboxLf` |
| `sky_rt.png` | `SkyboxRt` |
| `sky_up.png` | `SkyboxUp` |
| `sky_dn.png` | `SkyboxDn` |

The faces are 1024×1024 and already rotated for Roblox, so upload them as they are.

## Install

1. Upload the six PNGs as Images (Asset Manager or Creator Hub).
2. Add a `Sky` to `Lighting` and set each `Skybox*` property to its `rbxassetid://<id>`.
3. Turn `CelestialBodiesShown` off: the planet and moon are painted into the sky.
4. Optional: to blend the horizon into the sky, add an `Atmosphere` with `Color` `(246, 214, 232)`, `Decay` `(176, 170, 240)`, `Density` around `0.22` and `Haze` `0`.

## How it was made

The sky was rendered in Blender 5 with Cycles, using six 90° cube-face renders from a camera at the origin:

- **World shader:** a colour ramp driven by elevation, which gives the gradient.
- **Clouds:** metaball clouds with a three-step toon ramp and a rim.
- **Planet and moon:** a planet with pastel bands and a toon terminator, an annulus ring, and a pale moon.
- **Stars:** small star meshes, kept to the upper sky.

Cycles was used because EEVEE samples the world at low resolution and blurs the cloud edges. The view transform is Standard, so the colours stay as designed.

Blender to Roblox face mapping, as confirmed in Studio:

- Blender's +Y render is `SkyboxFt` and its −Y render is `SkyboxBk`.
- Its +X render is `SkyboxLf` and its −X render is `SkyboxRt`.
- The up render is rotated 90° counter-clockwise for `SkyboxUp`.
