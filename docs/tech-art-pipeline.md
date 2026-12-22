# Technical art pipeline

Version 0.2, 2026-12-18, Claude. Milestones TA0 and TA1 of the plan for MISSION 004. Petra owns art direction and Henry approves; nothing here changes how an asset should look. These tools check and place what Petra makes, so approved designs can fill larger areas without per-asset engineering.

## What exists now

| Piece | Where | What it does |
| --- | --- | --- |
| Budgets | `game/pipeline/asset_budgets.json` | One file for both Blender and Godot: triangles, materials, texture size, distance culling and LOD bias per category. Values are proposals until measured on Henry's laptop. |
| Blender checker and exporter | `pipeline/blender/cpa_asset.py` | Checks any `.blend` against [asset-specs.md](asset-specs.md) and the budgets, then exports the `.glb` with its category. Never changes the source file. |
| Godot import policy | `game/addons/cpa_pipeline/` + `game/pipeline/render_policy.gd` | Runs on every model import. Sets the category, visibility range and LOD bias. Godot itself builds the LOD chain. |
| Asset report | `game/tools/asset_report.gd`, test `tests/run.gd -- assets` | Lists every model under `game/assets/` with triangles per LOD, materials, texture size, collision and culling distance, and fails if anything is over budget. Kits and libraries are listed per piece, with how many are placed in the world. Approved art that is over budget is a note for review, not a failure. |
| Manual LODs | `render_policy.gd` `apply_manual_lods`, `cpa_asset.py` | Pieces named `<name>_LOD0`, `_LOD1` ... switch by distance at the category's `lod_switch_m`. The checker counts triangles on LOD0 only and warns when a level is skipped or isn't smaller than the one before. |
| Distant impostors | `game/tools/bake_impostor.gd`, `game/pipeline/impostor.gdshader` | Bakes a model's colour and normals from 8 directions into two atlases. On the next import a turning card takes over beyond the last LOD distance and still takes the game's lighting. Only for models someone bakes on purpose. |
| ENV-003 route benchmark | `game/debug/route_benchmark.gd` (F7) | Walks a fixed route from the supper table through the lane, market, boardwalk and harbor and back, once per lighting or vegetation setting with baseline repeated between them, and writes frame times, stutters, draw counts, display state and per-pass memory and object counts. |
| Scatter cells | `game/pipeline/scatter_cells.gd` | Splits one region-wide vegetation batch into 16 m cells so Godot can cull them and pick detail per cell. Benchmark and capture option only; not switched on in the game. |
| Census captures | `game/tests/test_census.gd` | Same five views, screenshots plus draw calls and primitives per vegetation setting, for before-and-after comparison. |
| Golden Hours rebuild runner | `pipeline/blender/rebuild_golden_hours.sh` | Runs Petra's v0.7 rebuild scripts unchanged, into a scratch copy unless `--in-place`. |

## Categories

`prop_small`, `prop_medium`, `building`, `hero`, `character`, `npc_background`, `foliage_small`, `foliage_shrub`, `tree`, and two proposed in TA1: `landmark` and `vista` (see below). See the budget file for numbers. A category is chosen, in order, by:

1. The **cpa/category** option in Godot's Import dock (stored in the `.import` file).
2. The asset's entry under `assets` in the budget file. An entry can split a kit into groups (Petra's `market_art.glb` holds the cottage, two stalls and the boardwalk) and can turn distance culling off for approved art until it has been compared and reviewed (`"apply_ranges": false`).
3. `--category` when exporting with `cpa_asset.py` (glTF extras), else the asset's size.

## Use

```
# Check only (Blender 4.3+, or python with the bpy module)
python3 pipeline/blender/cpa_asset.py art/source/bellhaven/fish_stall/fish_stall.blend check --category hero

# Check and export
python3 pipeline/blender/cpa_asset.py ASSET.blend export game/assets/AREA/ASSET/ASSET.glb --category prop_medium

# Godot: import, then report
cd game
godot --headless --editor --import
godot --headless --script tests/run.gd -- assets

# Bake an impostor (needs a window or xvfb, not --headless), then reimport
godot --path . --script tools/bake_impostor.gd -- res://assets/AREA/ASSET.glb 8 256
```

Exit codes from `cpa_asset.py`: 0 clean, 1 warnings, 2 errors. Export stops on errors unless `--force` is given.

What the checker catches: wrong scene units, unapplied scale (error) or rotation (warning), names outside lowercase and underscores, empties not named `interact_`, `socket_` or `pivot_`, triangles over budget (after modifiers), too many materials, textures over the size limit or not power of two, colour maps not in sRGB and data maps not in Non-Color, textured meshes without UVs, heavy collision meshes, and an origin that isn't on the ground.

## First results (container, no GPU)

Run on Petra's fish stall revision 1 (commit 81f6b97) with Blender 5.3.1 as the `bpy` module and Godot 4.8 headless. These are counts, not frame times.

| Asset | Category | Triangles by LOD | Materials | Status |
| --- | --- | --- | --- | --- |
| fish_stall.glb (Petra, rev 1) | hero | 10,196 / 6,626 / 5,718 / 5,586 | 2 | Within budget. Checker clean. |
| import_test_crate.glb | prop_small | 12 | 1 | Within budget. |

The checker's count matches Petra's note (10,196). Petra's approved `.glb` was not re-exported or changed. Its category is set in `fish_stall.glb.import`. A test export to a scratch folder carried the `hero` category into Godot automatically.

**Correction (TA1):** v0.1 of this page gave the stall's LODs as 7,550 / 7,446 / 7,438. The report summed them wrongly; the counts above are right. **Finding:** Godot's automatic LOD removes about a third of the stall's triangles at LOD1 and less than half at its last level. The faceted, flat-shaded, vertex-coloured style splits every face's vertices, which blocks simplification. That is fine for one hero asset seen up close. It is not enough for scattered props and trees across larger areas, so the plan adds hand-made or Blender-generated LODs and impostors for those categories (TA5), pending Petra's view on how far shapes may simplify.

## TA1: Golden Hours v0.7 in the pipeline

Henry tested and approved Petra's Bellhaven Golden Hours v0.7 on 2026-12-18. It is imported unchanged in commit c698d5e: her scenes, scripts, shaders, models and textures, with her Blender sources in `art/source/bellhaven/golden_hours/`. v0.7 turned out to be Petra's fish stall branch plus an overlay (lighting, vegetation, paving, the market art kit), so nothing in PR #4 or TA0 had to be undone.

**The look is unchanged.** The same five views rendered from v0.7 as delivered and from this branch match pixel for pixel (at most 0.06% of pixels differ by more than 8 levels, all from animation), with identical draw calls and primitives. Captures: `godot --fixed-fps 60 --script tests/run.gd -- census OUT baseline` in each copy, under a renderer.

### Conflicts with TA0 and what changed

| Conflict | What I did |
| --- | --- |
| The asset report treated `market_art.glb` (cottage, two stalls, boardwalk in one file) and `grove.glb` (ten plants) as one asset each, so both failed their budget. | Budget entries can now split a kit into groups with a category each. The report lists every piece, and for the plant library how many are placed in the world. |
| The import policy would have put distance culling on approved art. | `"apply_ranges": false` on both v0.7 files: categories are recorded, nothing is culled or simplified until Petra and Henry compare it. |
| The boardwalk is 15,728 triangles against the 12,000 building budget. | Listed as approved and over budget, for review before the piece is reused elsewhere. Not changed. |
| The fisherman's cottage (82,664 triangles at full detail) has no category that fits. | Proposed `landmark` category, below. |
| Vegetation is placed at run time by `grove.gd` from `grove.json`, so the import policy never sees it. | The report counts it from the placement data; the benchmark and captures test it in place. No second scatter system. |
| `hours.gd` is the only lighting system: it owns the sky, sun, moon, ambient light, lanterns and windows and overwrites the market scene's environment at run time. | TA1's planned lighting work is dropped. The benchmark drives Petra's presets (F2) and economy mode (F4) instead of adding its own. |
| Petra's leaves shader already sways trees and grass. | It is the base for TA2 wind; no second wind system. |
| The water shader has the shoreline hard-coded at x = 7.93. | Left as is; a TA3 item. |
| `grove.json` is read at run time. | It must be in the export filter (`*.json`) when making an executable. |
| Petra's rebuild scripts expect to start in a folder holding `Source/`, `Textures/` and `game/`. | `pipeline/blender/rebuild_golden_hours.sh` builds that folder from links. `plant` rebuilt `grove.json` byte for byte. |
| The hidden graybox nodes in `market.tscn` keep their collision. | Left as Petra set it; worth checking when the market gets its final layout. |
| `market_art.glb` is 25 MB. | Under GitHub's 50 MB warning. Git LFS is Henry's decision before more art arrives. |

### Landmark and vista categories (proposed)

| Category | Triangles | Materials | Texture | Culling | LOD switch | For |
| --- | --- | --- | --- | --- | --- | --- |
| building | 12,000 | 4 | 2048 | never | 35 / 90 m | Ordinary houses, sheds, pier sections. |
| landmark | 90,000 | 8 | 2048 | never | 40 / 120 m | A detailed building the player walks up to and that gives a place its identity: the fisherman's cottage, a bell tower, a cliff gate. Counted with its attached dressing. At most three at full detail in one view. Seen from far away, it needs a LOD1 (about 40% of LOD0 as a starting point) and an impostor. |
| vista | 3,000 | 1 | 1024 | never | none | Distant scenery never reached: the mountain ring, far cliffs. No collision or shadows. |

Both are marked `"status": "proposed"` in the budget file until Petra and Henry agree.

### Manual LODs and impostors

Name sibling pieces `<name>_LOD0`, `<name>_LOD1` ... and optionally `<name>_Impostor`. The import policy shows each level between the category's `lod_switch_m` distances with a 10% hysteresis margin, keeps every level inside the culling distance, turns Godot's own simplification off for them and turns shadows off for the impostor. `cpa_asset.py` checks the set in Blender.

`tools/bake_impostor.gd` bakes a model from 8 directions (colour and normals) into `game/assets/impostors/`. On the next import a card joins the model's LOD set, or takes over beyond the last switch distance if it has none, and still takes the sun, moon and lanterns. Tested on the LOD test pillar: the lit side follows the sun the same way as the real model. With 8 views the shading can be up to 22° off the true angle, which is why it is for distance only. Nothing is baked for Petra's art; that waits for her LOD tolerance and a side-by-side review.

### Profiling (counts in the container; timings need Henry's laptop)

- **ENV-003 route benchmark.** F7 in the market, or launch with `-- --route-benchmark`. It walks from the supper table through the lane, the fish stall and bell, the boardwalk, the harbor and back, about 30 seconds a pass, for: baseline, moonlight, economy, no_vegetation, veg_no_shadows, quality_low, quality_medium, quality_ultra, no_volumetric, sky_held and no_outskirts (ENV-004 replaced the two veg_cells passes: plants are always in cells now). Since TA1.1 baseline runs first and again after every other pass, and the other passes run in a seeded random order (21 passes, about 11 minutes). Options: `--passes=a,b`, `--seed=N` (F7 picks one and logs it), `--rounds=N`, `--fixed-order`; `--passes=baseline --rounds=6` is a pure drift test. The game clock is paused during the run. The report logs, per pass and while it runs, the window size and mode, the size 3D is actually drawn at, V-Sync, refresh rate and display scale; engine RAM, VRAM, texture and buffer memory, object, resource, node, orphan and tween counts at the start and end of each pass; frame percentiles, frames over 16.67 ms, stutters, GPU time, render CPU time, draw calls and primitives. Each pass is compared with the baselines either side of it, and the first and last baselines are compared to show drift. The frame CSV is written as frames happen, with time into the run. Files: `perf/route_benchmark_*.txt` and `route_frames_*.csv` in the game's user folder.
- **North Road route.** Shift+F7, or `-- --route-benchmark --route=north_road`, walks the same passes along North Road instead (plaza hold looking north, the stone crossing, the road, the climb to the lookout, back down and the shore road to the beach, about 35 seconds a pass). Its files are `route_benchmark_north_road_*.txt` and `route_frames_north_road_*.csv`. Both routes have one more pass, `no_outskirts`, which hides North Road so its cost shows against the baselines either side; its collision stays, so the walk is the same. `no_vegetation` and `veg_no_shadows` cover North Road's plants too.
- **Vegetation.** `grove.gd` makes one MultiMesh per plant for the whole region. Godot culls and picks detail for a MultiMesh as a whole, and the camera is always inside it, so every plant is drawn at full detail every frame, and the shadow casters again in each shadow pass. From the placement data that is about 785,000 triangles in the main pass and 701,000 per shadow pass. Split into 16 m cells, the cells in view hold 93% of that at the ENV-003 start, 75% in the lane, 33% at the fish stall, 11% on the boardwalk and 56% at the cottage, before any detail reduction. A synthetic test confirmed the whole-region batch draws every instance (1.86 million triangles) and 16 m cells draw only those in view (0.83 million). `pipeline/scatter_cells.gd` does the split; it is a benchmark option only, because more cells mean more draw calls (+150 at the ENV-003 start) and the trade-off needs real GPU times.
- **Godot's primitive counter undercounts vegetation.** It counts one instance per draw for a MultiMesh whose mesh has LODs (9,308 reported for 441 trees). Judge vegetation by GPU time, not primitives.
- **Frame pacing.** Not established. Petra's ENV-003 runs on Godot 4.8 (254 FPS baseline, 238 moonlight, 144 with vegetation cells; seven of eight passes under 16.67 ms worst 1%) don't show what causes the spikes. A first read of the 4.8 log suggests render CPU rising from about 0.7 ms at baseline to about 2 ms by sky_held, the last pass, and engine RAM from 148 to 166 MB, so the run may slow down as it goes. The benchmark now repeats baseline between passes and randomizes the order to separate that drift from the cost of each pass. `sky_held` stays as one pass among the others; it is not evidence about the sky update on its own. Two things in the code could build up over a run and are now fixed: the benchmark kept every frame's log line in memory until the end (roughly 60,000 strings at 250 FPS), and the game clock kept running, so the noon bell rang during whichever pass was on at 12:00.
- **Shadows.** At the ENV-003 start, vegetation adds 47 draw calls (471 with it, 424 without) and 26 of them are shadow passes (445 with vegetation shadows off). With every plant in every shadow pass, vegetation shadows are the first thing to time on the laptop.


## Changes

- 2026-12-18 v0.1: TA0 foundation (Claude).
- 2026-12-18 v0.2: TA1, Golden Hours v0.7 integration, benchmark route, manual LODs, impostors, landmark proposal; stall LOD counts corrected (Claude).
