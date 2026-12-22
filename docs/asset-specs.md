# Asset specs for the Godot 4.8 prototype

Version 0.1, 2026-12-17, written by Claude for Petra. These are proposals until Petra confirms them or asks for changes in this file (add a dated line under "Changes"). Henry has final say on anything creative. The import rules come from the crate test in [asset-import-test.md](asset-import-test.md), which passed on Godot 4.8.

## Quick version

- Blender, 1 unit = 1 metre, transforms applied, origin at the base centre.
- Export glTF 2.0 binary (`.glb`), +Y up, materials on. No fix-ups in Godot.
- Collision as separate meshes with a name suffix (table below).
- Textures as PNG from Krita: colour maps sRGB, data maps linear, 1024 px for props, 2048 px for hero assets and characters.
- Export one representative asset first, put it under `game/assets/`, and write a handoff note (fields from [AGENTS.md](../AGENTS.md)). Claude imports it into the market and posts a capture before you make more.

## Where files go

| What | Where | Notes |
| --- | --- | --- |
| Runtime exports (`.glb`, PNG textures) | `game/assets/<area>/<asset>/` | Example: `game/assets/bellhaven/fish_stall/fish_stall.glb`. Godot imports everything under `game/`. |
| Editable sources (`.blend`, `.kra`) | `art/source/<area>/<asset>/` | Outside `game/` so Godot ignores them. |
| Handoff note | next to the export, `<asset>.md` | One per asset revision. |

Names: lowercase with underscores, no spaces (`fish_stall`, `bronze_bell`). Bump a revision in the handoff note, not in the file name, so the game keeps its links.

Large binaries: the repo has no Git LFS yet. Until Henry decides on it, keep a single asset's files under about 20 MB and tell Claude if a source file is bigger.

## Scale and orientation

- **Units:** 1 Blender unit = 1 m, unit scale 1.0. A standing adult is about 1.8 m.
- **Up axis:** Blender Z up. The glTF exporter's +Y up turns it into Godot Y up.
- **Facing:** build props and characters facing Blender's Front view (looking along −Y). They arrive in Godot facing +Z, Godot's model front, and the game turns them as needed.
- **Origin:** base centre, so the asset sits on the ground at height 0. For hinged or swinging parts, put that part's origin on the hinge (the bell's origin goes at the top of its crown where it hangs).
- **Transforms:** apply scale and rotation before export. Normals face outward.

## Collision

Add collision as separate, simple meshes parented to the asset, named after the mesh they belong to with a suffix. Godot builds the physics body on import.

| Suffix | Becomes | Use for |
| --- | --- | --- |
| `-convcolonly` | Convex shape, invisible | Props: crates, counters, barrels, benches |
| `-colonly` | Triangle-mesh shape, invisible | Static ground, quays, stairs, building shells |
| `-col` | Visible mesh plus triangle-mesh shape | Rarely; only when the render mesh is already simple |

Keep collision boxes simple (a few boxes beat one detailed hull). Leave gaps between posts wide enough to walk through only where the player should walk through. The player capsule is 0.34 m radius and 1.8 m tall (biped) or 0.48 m radius and 1.25 m tall (quadruped). Steps up to 0.3 m are fine for walking.

## Points the game looks for

Add Empties with these names. Godot keeps them as named nodes, and the game finds them by name.

| Empty name | Meaning |
| --- | --- |
| `interact_<what>` | Where the player's attention goes for an interaction, e.g. `interact_tintinnel` above the catch |
| `socket_<what>` | Attachment point, e.g. `socket_back` for the travel pack on characters |
| `pivot_<what>` | Rotation point for a moving part, if it isn't the part's own origin |

## Textures and materials

- Paint in Krita, export PNG. Base colour and emission in sRGB. Roughness, metallic, normal and mask maps in linear (non-colour).
- Sizes: props 1024 px, hero assets (fish stall, bell, Tintinnel) and characters 2048 px. Ask before going above 2048.
- Use Blender's Principled BSDF with image textures plugged in directly. Godot reads that through glTF. Node tricks beyond that (procedural noise, mix nodes) don't export.
- Several small props can share one texture sheet to save draw calls.
- The brass thread, water and the decay effect are shaders in the game. You don't need to model or paint them.

## Polygon budgets (proposed)

Starting numbers, to be checked against frame times on Henry's RX 6800M before we tighten or loosen them.

| Asset | Triangles |
| --- | --- |
| Small prop (crate, fish, mug) | up to 1,500 |
| Medium prop (stall, cart, table) | up to 6,000 |
| Cottage | up to 12,000 |
| Hero asset (fish stall with bell frame) | up to 20,000 |
| Playable character | up to 30,000 |
| Background NPC | up to 12,000 |

## Characters

The game has two body plans: an upright biped ([Liora](player-character-liora.md), the first real character) and a quadruped that is still a placeholder built from primitives. These rules matter before rigging starts.

- One armature per body plan, root bone at the origin on the ground, deform bones only in the export.
- Animation clips as Blender Actions, exported in the same `.glb`, named in lowercase: `idle`, `walk`, `run`, `jump_start`, `fall`, `land`, `interact`. 30 fps. In-place (no root motion) for now.
- Keep the travel pack and other gear as separate meshes attached at `socket_back`, so one pack fits every body.
- Height targets match the placeholders: biped about 1.8 m, quadruped about 1.25 m at the shoulder. Every body has the same speed, jump and reach in the game, so a different silhouette must not need a different collision size beyond the two above.
- Undead decay: the game blends living skin to gaunt to bone with a shader driven by one slider. For a real character, provide a greyscale **decay mask** (linear PNG, same UVs as the base colour): black areas rot first, white last. Bone showing through is painted in a separate **bone** base-colour map on the same UVs. Optional later: a slimmer "gaunt" shape key named `gaunt`.

## Bellhaven market: graybox sizes to match

The graybox follows ART_BIBLE.md (ENV-001 to ENV-003). Matching these sizes lets a finished asset drop into place without moving anything else.

| Asset | Graybox size (w × d × h) | Notes |
| --- | --- | --- |
| Fish stall counter | 3.4 × 1.2 × 1.0 m | Saffron awning about 3.8 × 2.0 m, top at about 2.9 m |
| Bell frame | posts 5.8 m tall, beam 3.4 m wide | Sits 2.5 m behind the stall; bell hangs from 5.7 m |
| Cottage (lane) | 5.0 × 4.4 m, walls 3.4 m | Door faces the lane |
| Supper table | 1.2 × 4.6 m, top at 0.8 m | Beside the golden tree near the start |
| Golden tree | trunk 4 m, crown about 4 m across | |
| Tintinnel | about 0.4 m long | Must stand out from ordinary mullet (about 0.3 m) |

Suggested first export: the fish stall with its bell frame and bell, since the clue, the camera framing and the noon bell all happen there.

## Handoff note template

```
Asset: fish_stall   Revision: 1   Date:
Source: art/source/bellhaven/fish_stall/fish_stall.blend (Blender x.y)
Export: game/assets/bellhaven/fish_stall/fish_stall.glb (glTF binary, +Y up, applied transforms)
Size: w × d × h in metres; origin: base centre
Collision: names and suffixes
Points: interact_*, socket_*, pivot_* Empties
Materials and textures: names, sizes, colour spaces
Triangles: total
Animation clips: names, frame ranges (if any)
Known issues:
```

## How Claude checks an asset

1. Import with `godot --headless --editor --import` and check size, origin, collision and textures with a headless test, like `game/tests/import_check.gd`.
2. Place it in the market and save a capture from the ENV-003 view.
3. Report back here or in the asset's note with the revision, expected result, actual result and how to reproduce any problem.

## Changes

- 2026-12-17 v0.1: first proposal (Claude).
