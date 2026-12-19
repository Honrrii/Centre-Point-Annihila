# Bellhaven integration, CI and performance (19 December 2026)

Branch `claude/project-thread-xfftkx`. Measured by Claude in a Linux cloud container with the official Godot 4.8 stable build (6b1d9928d). The container has no GPU: draw call and object counts below are the same on any machine, but no frame time from here says anything about the RX 6800M. Henry's laptop runs are listed at the end.

## Where the branches stand

| Branch | What it is | Ahead of main | Merges into main |
| --- | --- | --- | --- |
| `petra/bellhaven-fish-stall` (draft PR #7) | Petra's saffron fish stall and bell (1 commit) | 1 | clean |
| `claude/project-thread-3p3ipk` (draft PR #5) | Petra's stall, TA0 + TA1, Golden Hours v0.7 | 8 | clean |
| `claude/project-thread-p8cez0` (draft PR #6) | All of #5 plus North Road | 13 | clean |
| `claude/project-thread-xfftkx` (draft PR #8) | All of #6, main merged in, fixes, CI | 20 | clean |

main gained only `ART_BIBLE.md` since these branches were made (Petra's PR #3; PR #4 was already their base), so nothing needed rebasing and no history was rewritten. PR #5 and #6 are untouched and still draft.

**Petra's art is byte for byte unchanged.** Every file her stall commit (81f6b97) and the v0.7 import (c698d5e) added, 43 files including `fish_stall.glb`, `grove.glb`, `market_art.glb`, the Golden Hours sources, textures and shaders, has the same Git blob in #5, #6 and this branch. The one exception is `game/world/bellhaven/market.tscn`, the shared scene: later commits only trimmed the graybox ground and terraces at the North Road seam, opened the north wall, and added the North Road and route benchmark nodes. No node of Petra's art moved. (North Road moves one of her backdrop birches off the stone crossing at load, as before; the file isn't changed.)

## Recommended integration sequence

1. **Decide Git LFS first** ([git-lfs-plan.md](git-lfs-plan.md)). PR #5 brings about 40 MB of binaries into main's history; once merged they stay there for good.
2. **PR #7, Petra's fish stall** (one commit, 81f6b97, the same commit #5 is built on).
3. **PR #5 TA0 + TA1.** Once #7 is in, change #5's base to main; its diff then shows only the pipeline and v0.7 import. Before merging: Henry's F7 run (below).
4. **PR #6 North Road**, base changed to main once #5 is in.
5. **PR #8, this branch.** It is the whole stack integrated with today's main, so its green CI run says #7 + #5 + #6 + main pass together. From here on CI checks every push and pull request.

Each branch merges cleanly into main on its own; I tested each merge locally.

## CI

`.github/workflows/godot-ci.yml` runs on pushes to main, `claude/**` and `petra/**`, on every pull request, and by hand. It downloads Godot 4.8 Linux, checks its SHA-512, caches it, and runs `game/tools/ci.sh`. The same script runs locally (`GODOT=/path/to/godot game/tools/ci.sh`; Git Bash on Windows).

| Check | Catches |
| --- | --- |
| Fresh import (`--editor --import`) | Any import error in the log fails the run |
| `scenes` (new) | Every imported file has its output and loads; every shipped `.tscn` loads, enters the tree and runs |
| `import_check` | Blender crate scale, origin, texture, collision |
| `market`, `characters`, `regions`, `outskirts`, `hours`, `route_plan` | Gameplay regression: movement, camera, clue cycle, NPCs, bounds, body types, streaming, realm jump, North Road, lighting |
| `interaction` (new) | Cooldown on game time: hitch, pause, slow motion |
| `leaks` (new) | Object count stays flat over 4 realm jumps and 4 harbor streams |
| `market` and `interaction` at `--fixed-fps 60` | Anything timed by the wall clock |
| `assets` | Budgets in `pipeline/asset_budgets.json`, render policy |
| `legacy_first_steps` | The old grove |
| Asset report | Triangles per LOD, LODs present, materials, textures, VRAM; in the job summary and as an artifact (Markdown and JSON) |
| Atlas job | `node bundle.mjs` validates `lore.js` and builds the single-file edition on Node 20 |

Every step has a time limit, and any `SCRIPT ERROR` or "ObjectDB instances were leaked" in any log fails the run. A full local run takes about 2 minutes.

## Interaction cooldown timing

**Cause:** `Interactable` measured its 0.4 s cooldown with `Time.get_ticks_msec()`, the wall clock, while physics, the hum timer and the tests run on game time. So the cooldown was shorter in game time whenever frames were slow, kept running while paused, and would ignore `Engine.time_scale` (the planned tactical slow motion). Under `--fixed-fps 60` frames run faster than real time, so the hum after a reset was refused and the market test failed 5 checks (one real failure; the NPC checks failed after it because dialogue was left open). That is the failure Petra noted in `fish_stall.md`.

**Fix:** the cooldown now counts physics ticks. The market test passes at normal speed and at `--fixed-fps 60`. The new `interaction` test fails on the old code.

## ObjectDB leak at shutdown

**Cause:** `ResourceLoader.load_threaded_request(path, "PackedScene", true)`, with loader sub-threads, leaves RefCounted objects behind in Godot 4.8. Every realm jump added more: object count 3109, 3113, 3117, 3121 over four jumps, 5 left at exit after one jump, 25 after six. Loading the same scene without sub-threads, or synchronously, leaves nothing. I didn't find an upstream Godot issue for it; this is my diagnosis from isolating it.

**Fix:** `Realms.jump` and `RegionStreamer` load without sub-threads. The scene still loads on a background thread; its dependencies load one after another on that thread instead of in parallel. Realm load in the container: about 90 ms either way. The F10 load times on the laptop will show whether it costs anything there. The new `leaks` test fails with the old setting.

## North Road draw calls

Counted with `tests/test_drawcalls.gd` on software Vulkan (Forward+, 1920×1080, Petra's midday preset). Draw calls split into the main pass and the shadow passes (the sun uses 4 shadow splits, 70 m).

**At the fish stall view: 171 → 284 draw calls (+113).** 60 are main pass and 53 shadow. From the stall North Road is almost entirely hidden behind the stalls, houses and trees, so nearly all of the 113 draw something nobody sees.

| North Road part | Instances | Adds at the stall |
| --- | --- | --- |
| Plants (32 m cells, one per plant type per cell) | 52 | 75 (45 main, 30 shadow) |
| Props (one mesh each) | 27 | 33 (13 main, 20 shadow) |
| Land | 1 | 4 |
| Brook | 1 | 1 |

Options, each measured as total draw calls at four views:

| Option | Look | Fish stall | North gate | Forest road | Lookout |
| --- | --- | --- | --- | --- | --- |
| Now | | 284 | 201 | 125 | 361 |
| Merge the 27 props into one mesh (all share one material) | Unchanged | 255 | 168 | 110 | 322 |
| Occlusion culling, buildings and land as occluders | Unchanged | 275 | 183 | 125 | 359 |
| Plant cells hidden beyond 60 m | Changes: far trees pop out | 232 | 149 | 113 | 361 |
| North Road casts no shadows | Changes | 231 | | | |
| Sun shadows to 30 m instead of 70 m | Changes everywhere | 244 | | | |
| Without North Road | | 171 | 74 | 30 | 248 |

What I'd do:

- **Keep perspective.** 284 draw calls is low for Forward+ on an RX 6800M; Petra's ENV-003 runs were 238 to 254 FPS. The 66% is a big rise on a small number. The laptop F7 and Shift+F7 runs say whether it costs frame time at all.
- **Merge North Road's props per cell.** Same pixels, about 30 to 40 fewer draws at every view. North Road is my code, not Petra's art, so this is routine; it needs a pixel comparison before it lands.
- **Occlusion culling gains little here** because 32 m plant cells are rarely fully hidden. Worth revisiting with smaller cells or bigger town sections.
- **Anything that changes the look** (visibility ranges, shadow settings) waits for Petra's review and Henry's yes, as agreed.

### Texture memory, found by the new report

Petra's `market_art.glb` uses three 2048×2048 textures that import uncompressed (RGBA8): about 64 MB of VRAM with mipmaps. VRAM compression would bring that to about 16 MB, but changes the look slightly, so it's Petra's call after a side-by-side. On the laptop the editor may already switch them to VRAM compression when it sees them used in 3D; the F1 overlay's VRAM line shows it.

## Henry's laptop runs

1. **F7** (about 8 minutes) and **Shift+F7** on this branch: frame times with the fixes, and North Road's real cost. Send `route_benchmark_*.txt` from the perf folder (F8).
2. **F10** twice: the realm jump load time without loader sub-threads.

## Henry's decisions

- Git LFS: which option in [git-lfs-plan.md](git-lfs-plan.md), before PR #5 merges.
- PR #7 (Petra's stall) first, then #5's base changed to main. I can change the bases on your word.
- Merge order above, when ready. Nothing has been merged.
