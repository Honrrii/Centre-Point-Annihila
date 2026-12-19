# Blender to Godot import test and Godot 4.8 check

Run on 2026-12-17 by Claude in a Linux cloud container, not on Henry's laptop. Timings and rendering here say nothing about performance on the RX 6800M.

## Result

The Blender test crate imports into Godot 4.8 and 4.6.1 at real scale, with its texture and collision, and the existing prototype checks pass unchanged on Godot 4.8.

| Check | Godot 4.6.1 | Godot 4.8 |
| --- | --- | --- |
| `--headless --editor --import` | Clean | Clean, no project files rewritten |
| `check.gd` (locomotion, hazard, respawn, gathering, shrine) | PASS | PASS |
| `check.gd -- host` / `-- guest` (LAN pair) | PASS | PASS |
| `tests/import_check.gd` (crate scale, origin, texture, collision) | PASS | PASS |

Versions: Godot 4.6.1.stable.official.14d19694e and 4.8.stable.official.6b1d9928d (official Linux builds, SHA-512 matched the release checksums); Blender 5.3.1 as the `bpy` Python module.

`tests/import_check.gd` output on Godot 4.8:

```
mesh import_test_crate size (1.0, 0.5, 0.6) min (-0.5, 0.0, -0.3)
material crate_wood texture (64.0, 64.0)
collision import_test_crate shape ConvexPolygonShape3D
ray hit top at y=0.5
PASS import scale, origin, texture, collision
```

![Test crate beside a 1.8 m post, Godot 4.8 Compatibility renderer, software OpenGL in the container](images/import-test-2026-12-17-container.png)

The picture uses software OpenGL (Mesa llvmpipe), so it shows placement and texture only, not final lighting. Forward+ could not be tested here because the container has no GPU.

## Export settings that worked

These are a starting point to agree with Petra, per AGENTS.md.

- **Units:** 1 Blender unit = 1 metre; scene unit scale 1.0.
- **Transforms:** applied before export (scale and rotation).
- **Origin:** base centre of the asset, so it sits on the ground at y = 0 in Godot.
- **Axes:** glTF export with +Y up. Blender X stays X, Blender Z becomes Godot Y, and Blender Y becomes Godot −Z. No fix-up is needed in Godot.
- **Format:** glTF 2.0 binary (.glb) with materials exported. Godot extracts embedded textures next to the .glb on import (`import_test_crate_crate_albedo.png`).
- **Collision:** a separate box parented to the asset and named `<asset>-convcolonly` becomes a convex, collision-only StaticBody3D. `-colonly` also works but makes a triangle-mesh shape, which suits static level geometry, not props.
- **Textures:** painted textures (Krita PNGs) plug into the Principled BSDF base colour. Keep colour maps in sRGB and data maps (roughness, masks) in linear.

## Reproduce

```
python pipeline/blender/make_import_test.py game/assets/pipeline_test/import_test_crate.glb   # bpy 5.3.1
# or: blender --background --python pipeline/blender/make_import_test.py -- game/assets/pipeline_test/import_test_crate.glb
cd game
godot --headless --editor --import
godot --headless --script tests/import_check.gd
```

## Not covered yet

- Skinned characters and animation clips from Blender, which the character pipeline needs next.
- A Tripo-generated mesh, which needs a cleanup pass in Blender before import.
- Anything on Henry's or Petra's hardware, including Forward+ rendering and frame times.
