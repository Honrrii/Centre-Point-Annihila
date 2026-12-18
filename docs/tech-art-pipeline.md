# Technical art pipeline

Version 0.1, 2026-12-18, Claude. Milestone TA0 of the plan for MISSION 004. Petra owns art direction and Henry approves; nothing here changes how an asset should look. These tools check and place what Petra makes, so approved designs can fill larger areas without per-asset engineering.

## What exists now

| Piece | Where | What it does |
| --- | --- | --- |
| Budgets | `game/pipeline/asset_budgets.json` | One file for both Blender and Godot: triangles, materials, texture size, distance culling and LOD bias per category. Values are proposals until measured on Henry's laptop. |
| Blender checker and exporter | `pipeline/blender/cpa_asset.py` | Checks any `.blend` against [asset-specs.md](asset-specs.md) and the budgets, then exports the `.glb` with its category. Never changes the source file. |
| Godot import policy | `game/addons/cpa_pipeline/` + `game/pipeline/render_policy.gd` | Runs on every model import. Sets the category, visibility range and LOD bias. Godot itself builds the LOD chain. |
| Asset report | `game/tools/asset_report.gd`, test `tests/run.gd -- assets` | Lists every model under `game/assets/` with triangles per LOD, materials, texture size, collision and culling distance, and fails if anything is over budget. |

## Categories

`prop_small`, `prop_medium`, `building`, `hero`, `character`, `npc_background`, `foliage_small`, `foliage_shrub`, `tree`. See the budget file for numbers. A category is chosen, in order, by:

1. `--category` when exporting with `cpa_asset.py`, or a `cpa_category` custom property on the Blender scene.
2. The **cpa/category** option in Godot's Import dock (stored in the `.import` file).
3. The asset's size, as a fallback.

## Use

```
# Check only (Blender 4.3+, or python with the bpy module)
blender -b art/source/bellhaven/fish_stall/fish_stall.blend -P pipeline/blender/cpa_asset.py -- check --category hero

# Check and export
blender -b ASSET.blend -P pipeline/blender/cpa_asset.py -- export game/assets/AREA/ASSET/ASSET.glb --category prop_medium

# Godot: import, then report
cd game
godot --headless --editor --import
godot --headless --script tests/run.gd -- assets
```

Exit codes from `cpa_asset.py`: 0 clean, 1 warnings, 2 errors. Export stops on errors unless `--force` is given.

What the checker catches: wrong scene units, unapplied scale (error) or rotation (warning), names outside lowercase and underscores, empties not named `interact_`, `socket_` or `pivot_`, triangles over budget (after modifiers), too many materials, textures over the size limit or not power of two, colour maps not in sRGB and data maps not in Non-Color, textured meshes without UVs, heavy collision meshes, and an origin that isn't on the ground.

## First results (container, no GPU)

Run on Petra's fish stall revision 1 (commit 81f6b97) with Blender 5.3.1 as the `bpy` module and Godot 4.8 headless. These are counts, not frame times.

| Asset | Category | Triangles by LOD | Materials | Status |
| --- | --- | --- | --- | --- |
| fish_stall.glb (Petra, rev 1) | hero | 10,196 / 7,550 / 7,446 / 7,438 | 2 | Within budget. Checker clean. |
| import_test_crate.glb | prop_small | 12 | 1 | Within budget. |

The checker's count matches Petra's note (10,196). Petra's approved `.glb` was not re-exported or changed. Its category is set in `fish_stall.glb.import`. A test export to a scratch folder carried the `hero` category into Godot automatically.

**Finding:** Godot's automatic LOD only removes about a quarter of the stall's triangles. The faceted, flat-shaded, vertex-coloured style splits every face's vertices, which blocks simplification. That is fine for one hero asset seen up close. It is not enough for scattered props and trees across larger areas, so the plan adds hand-made or Blender-generated LODs and impostors for those categories (TA5), pending Petra's view on how far shapes may simplify.

## Changes

- 2026-12-18 v0.1: TA0 foundation (Claude).
